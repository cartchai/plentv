import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../utils/device_channel.dart';

/// A snapshot of the watchdog ring file: the heartbeat ring plus the last
/// operation the main thread entered. The two are separate on purpose —
/// heartbeats keep coming while a heavy job runs, so the last ring entry
/// is usually a heartbeat, while the op is what the main thread was
/// actually doing when it stopped answering.
typedef WatchdogSnapshot = ({List<({DateTime at, String label})> ring, ({DateTime at, String label})? lastOp});

/// Main-thread watchdog (1.2.22 §63.6): the ANR in the phone log appears
/// only as a "previous exit" record, never as log lines — a 22 s gap
/// with no evidence of what the main thread was doing. The watchdog
/// beats every 2 s on the main isolate and persists a small ring of
/// (time, label) breadcrumbs to disk, so the next launch's dump can say
/// when the main thread last proved itself alive and what it was doing.
///
/// 1.6.39: the ring file also carries the last operation in its own
/// field, which heartbeats never touch, and every [note] pushes the
/// label to the system via ActivityManager.setProcessStateSummary, so
/// the dead process itself reports what it was doing. `note()` is a
/// no-op until started, for the same reason (the saver launch marks
/// startup phases too).
///
/// Started ONLY by the normal startup path — never on a saver launch,
/// or the new run's beats would overwrite the previous run's ring
/// before the dump reads it. `note()` is a no-op until started, for the
/// same reason (the saver launch marks startup phases too).
///
/// The ring file is tiny (16 entries plus one op label); every beat
/// rewrites it sync, best-effort — a failed write never throws and
/// never blocks the beat.
class MainThreadWatchdog {
  MainThreadWatchdog._();

  static final MainThreadWatchdog instance = MainThreadWatchdog._();

  /// How often the main thread proves itself alive.
  static const Duration heartbeatInterval = Duration(seconds: 2);

  /// Breadcrumbs kept — enough to see the last half-minute of activity.
  static const int maxEntries = 16;

  /// A gap this long past the last beat says the main thread was stuck,
  /// not merely busy between beats.
  static const Duration unresponsiveAfter = Duration(seconds: 5);

  static const String _ringFileName = 'main_thread_watchdog.json';

  @visibleForTesting
  static Directory? debugDirectoryOverride;

  static Directory? _directory;
  bool _started = false;
  Timer? _timer;
  final List<({DateTime at, String label})> _ring = [];

  /// The last operation the main thread entered — set by [note] only,
  /// never by a heartbeat, so it survives the beats that follow it.
  ({DateTime at, String label})? _lastOp;

  /// The last label pushed to the system process-state summary, so the
  /// push happens once per label change, not once per breadcrumb.
  String? _lastPushedSummaryLabel;

  bool get isStarted => _started;

  /// Start beating. Idempotent; safe to call unawaited from startup.
  /// The directory resolves async — beats before it lands buffer in
  /// memory and flush once it does.
  void start() {
    if (_started) return;
    _started = true;
    _timer = Timer.periodic(heartbeatInterval, (_) => _beat());
    _beat();
    unawaited(
      _resolveDirectory().then((dir) {
        _directory = dir;
        _persistRingSync();
      }),
    );
  }

  /// Stop beating (tests / shutdown). The ring file is left behind for
  /// the next launch to read.
  void stop() {
    _timer?.cancel();
    _timer = null;
    _started = false;
  }

  /// One labelled breadcrumb ("startup:binding", "player", ...). No-op
  /// until [start] — a saver launch must never write into the previous
  /// run's ring. Records the label as the last operation (heartbeats
  /// never do) and pushes it to the system process-state summary, so
  /// the dead process itself can report what it was doing.
  void note(String label) {
    if (!_started) return;
    _note(DateTime.now(), label);
  }

  void _note(DateTime at, String label) {
    if (label != 'heartbeat') {
      _lastOp = (at: at, label: label);
      _pushProcessStateSummary(label);
    }
    _append(at, label);
  }

  /// Push the current op label to the system (1.6.39, Option 3), once
  /// per label change. Best-effort and Android-only: a rejected or
  /// missing channel never throws and never blocks the breadcrumb.
  void _pushProcessStateSummary(String label) {
    if (!Platform.isAndroid) return;
    if (_lastPushedSummaryLabel == label) return;
    _lastPushedSummaryLabel = label;
    unawaited(deviceChannel.invokeMethod<bool>('setProcessStateSummary', label).catchError((_) => false));
  }

  /// The ring the previous run left behind, for the dump builder. Read
  /// BEFORE the saver decision — and before [start], so a new run never
  /// overwrites it first. Tolerates a missing or corrupt file, and a
  /// pre-1.6.39 bare-list file (last operation unknown then).
  static Future<WatchdogSnapshot> readSnapshot() async {
    const emptyRing = <({DateTime at, String label})>[];
    final dir = await _resolveDirectory();
    if (dir == null) return (ring: emptyRing, lastOp: null);
    try {
      final file = File(p.join(dir.path, _ringFileName));
      if (!file.existsSync()) return (ring: emptyRing, lastOp: null);
      final decoded = jsonDecode(file.readAsStringSync());
      final entries = decoded is List
          ? decoded
          : decoded is Map
          ? decoded['ring'] as List? ?? const []
          : const [];
      final ring = <({DateTime at, String label})>[];
      for (final entry in entries) {
        if (entry is! Map) continue;
        final ms = (entry['t'] as num?)?.toInt();
        final label = entry['label'];
        if (ms == null || label is! String) continue;
        ring.add((at: DateTime.fromMillisecondsSinceEpoch(ms), label: label));
      }
      ({DateTime at, String label})? lastOp;
      if (decoded is Map) {
        final op = decoded['lastOp'];
        if (op is Map) {
          final ms = (op['t'] as num?)?.toInt();
          final label = op['label'];
          if (ms != null && label is String) {
            lastOp = (at: DateTime.fromMillisecondsSinceEpoch(ms), label: label);
          }
        }
      }
      return (ring: ring, lastOp: lastOp);
    } catch (_) {
      return (ring: emptyRing, lastOp: null);
    }
  }

  /// The last operation the previous run left behind, if any.
  static Future<({DateTime at, String label})?> readLastOp() async {
    return (await readSnapshot()).lastOp;
  }

  /// The ring the previous run left behind, for the dump builder. Read
  /// BEFORE the saver decision — and before [start], so a new run never
  /// overwrites it first. Tolerates a missing or corrupt file.
  static Future<List<({DateTime at, String label})>> readRingSnapshot() async {
    return (await readSnapshot()).ring;
  }

  /// The dump's watchdog line for [ring]: unresponsive with the last
  /// activity when the gap says so, else the last heartbeat. Pure and
  /// testable — [now] is injectable so tests need no clock. When the
  /// last operation is known and differs from the last activity, it is
  /// named too — the heartbeat after a heavy job started says the
  /// thread was alive, not what it was doing.
  static String summaryLine(
    List<({DateTime at, String label})> ring, {
    DateTime? now,
    ({DateTime at, String label})? lastOp,
  }) {
    if (ring.isEmpty) return 'Main thread: no heartbeat record';
    final last = ring.last;
    final at = now ?? DateTime.now();
    final gap = at.difference(last.at);
    final stamp = last.at.toUtc().toIso8601String();
    final opSuffix = lastOp != null && lastOp.label != last.label ? ', last operation ${lastOp.label}' : '';
    if (gap > unresponsiveAfter) {
      return 'Main thread: unresponsive since $stamp, last activity ${last.label} (${gap.inSeconds}s ago)$opSuffix';
    }
    return 'Main thread: last heartbeat $stamp (${last.label})$opSuffix';
  }

  @visibleForTesting
  void debugBeatForTesting({DateTime? at, String label = 'heartbeat'}) {
    _started = true;
    _note(at ?? DateTime.now(), label);
  }

  @visibleForTesting
  void debugResetForTesting() {
    stop();
    _ring.clear();
    _lastOp = null;
    _lastPushedSummaryLabel = null;
    _directory = null;
    debugDirectoryOverride = null;
  }

  void _beat() => _append(DateTime.now(), 'heartbeat');

  void _append(DateTime at, String label) {
    _ring.add((at: at, label: label));
    while (_ring.length > maxEntries) {
      _ring.removeAt(0);
    }
    _persistRingSync();
  }

  void _persistRingSync() {
    final dir = _directory ?? debugDirectoryOverride;
    if (dir == null) return;
    try {
      if (!dir.existsSync()) dir.createSync(recursive: true);
      // 1.6.39: object format — the ring plus the last operation in its
      // own field, which heartbeats never touch. Readers tolerate the
      // pre-1.6.39 bare-list shape too.
      final lastOp = _lastOp;
      File(p.join(dir.path, _ringFileName)).writeAsStringSync(
        jsonEncode({
          'ring': [
            for (final e in _ring) {'t': e.at.millisecondsSinceEpoch, 'label': e.label},
          ],
          if (lastOp != null) 'lastOp': {'t': lastOp.at.millisecondsSinceEpoch, 'label': lastOp.label},
        }),
      );
    } catch (_) {
      // Best effort: a watchdog that throws is worse than no watchdog.
    }
  }

  static Future<Directory?> _resolveDirectory() async {
    if (debugDirectoryOverride != null) return debugDirectoryOverride;
    if (_directory != null) return _directory;
    try {
      final dir = await getApplicationSupportDirectory();
      _directory = dir;
      return dir;
    } catch (_) {
      return null;
    }
  }
}
