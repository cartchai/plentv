import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../utils/app_logger.dart';
import '../utils/device_channel.dart';

/// A snapshot of the watchdog ring file: the heartbeat ring plus the last
/// operation the main thread entered. The two are separate on purpose —
/// heartbeats keep coming while a heavy job runs, so the last ring entry
/// is usually a heartbeat, while the op is what the main thread was
/// actually doing when it stopped answering.
typedef WatchdogSnapshot = ({
  List<({DateTime at, String label})> ring,
  ({DateTime at, String label})? lastOp,
  // 1.6.45 I5: the longest UI-thread block the beats measured, with the
  // op current when it ended — null when no beat ever saw a gap.
  int? worstGapMs,
  String? worstGapOp,
  // 1.6.58 F12c: the last resume after a background trip, as its own
  // field — the ring only keeps 16 entries, so the resume breadcrumb
  // scrolls off within half a minute, and the next freeze's log could
  // no longer say it followed a resume or how long the trip was (#49:
  // a 2.5-hour trip, ANR 14.5 s after resume).
  ({DateTime at, int awaySeconds})? resume,
});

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
/// 1.6.45 I7: the ring file is NOT written on every note any more —
/// notes update memory only, and the file is written at most once per
/// heartbeat (2 s) and once when the app backgrounds. The
/// process-state-summary push still happens per note immediately, so
/// the "Process state at exit" evidence stays fresh even if the file
/// lags by up to 2 s. A note can no longer cost a sync disk write.
///
/// 1.6.45 I5: each beat measures the gap since the previous beat. A gap
/// over 500 ms IS a UI-thread block the app survived, so it logs one
/// `WATCHDOG long-task gap=<ms> late=<ms> lastOp=<label>` line and
/// records the worst gap in the ring file. A timeout guard cannot
/// interrupt a synchronous Dart block — this probe measures it after
/// the fact, and never pretends otherwise.
///
/// 1.6.45 I1: main() holds the early-read snapshot in memory AND
/// persists it to `main_thread_watchdog.prev.json`, so a later export
/// can still read the dead run's ring after the new run has been
/// beating for hours.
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

  /// 1.6.45 I5: a beat-to-beat gap longer than this is a UI-thread
  /// block worth one log line. 500 ms is well below the 5 s ANR line
  /// and above ordinary beat jitter on a slow device.
  static const int longTaskGapThresholdMs = 500;

  /// 1.6.45 I6: a frame whose build + raster exceeds this is jank
  /// worth one (capped) log line, with the current op attached.
  static const int jankFrameThresholdMs = 250;

  static const String _ringFileName = 'main_thread_watchdog.json';

  /// 1.6.45 I1: the previous run's ring, persisted at startup from the
  /// early read — the live ring file is overwritten within ~2 s of a
  /// normal restart, so without this the dead run's evidence is gone
  /// before anyone looks at it.
  static const String _prevRingFileName = 'main_thread_watchdog.prev.json';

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

  /// 1.6.45 I7: set by every note/beat, cleared by the flush. The file
  /// is written only while this is true.
  bool _ringDirty = false;

  /// 1.6.45 I5: the previous beat's time, for the gap measurement.
  DateTime? _lastBeatAt;

  /// 1.6.45 I5: the worst beat-to-beat gap seen, with the op current
  /// when it ended. Kept in the ring file so the summary can report it.
  int? _worstGapMs;
  String? _worstGapOp;

  /// 1.6.58 F12c: the last resume after a background trip, kept as its
  /// own field so it survives the ring's 16-entry churn.
  ({DateTime at, int awaySeconds})? _resume;

  /// 1.6.45 I6: frame-timings probe state.
  bool _jankProbeStarted = false;
  DateTime? _lastJankLogAt;

  bool get isStarted => _started;

  /// The label of the last operation the main thread entered, or null
  /// when nothing has been noted yet. The stall detector's pong
  /// carries this, so a stall record names the op the thread was in.
  String? get currentOpLabel => _lastOp?.label;

  /// The previous run's snapshot, held by main() right after the
  /// early read — the ring file is overwritten once the new run's
  /// watchdog starts, so without this the export and the Logs screen
  /// can only ever show the LIVE run's ring (the #21/#23 gap: the
  /// submitted header's watchdog line described the run doing the
  /// submitting, not the run that died). Null when main() never read
  /// one (saver launches, non-Android, no previous ring).
  static WatchdogSnapshot? _heldPreviousSnapshot;

  static void holdPreviousSnapshot(WatchdogSnapshot snapshot) {
    _heldPreviousSnapshot = snapshot;
  }

  static WatchdogSnapshot? get heldPreviousSnapshot => _heldPreviousSnapshot;

  @visibleForTesting
  static void debugClearHeldSnapshotForTesting() {
    _heldPreviousSnapshot = null;
  }

  /// Start beating. Idempotent; safe to call unawaited from startup.
  /// The directory resolves async — beats before it lands buffer in
  /// memory and flush once it does.
  void start() {
    if (_started) return;
    _started = true;
    _lastBeatAt = DateTime.now();
    _timer = Timer.periodic(heartbeatInterval, (_) => _beat());
    _beat();
    unawaited(
      _resolveDirectory().then((dir) {
        _directory = dir;
        _flushRingIfDirty();
      }),
    );
  }

  /// Stop beating (tests / shutdown). The ring file is left behind for
  /// the next launch to read.
  void stop() {
    _timer?.cancel();
    _timer = null;
    _started = false;
    stopFrameJankProbe();
  }

  /// 1.6.45 I6: start the frame-jank probe. Separate from [start] so
  /// tests that start the watchdog do not also subscribe to frame
  /// timings. The callback already fires per frame; the probe only
  /// logs over threshold, capped to one line per second.
  void startFrameJankProbe() {
    if (_jankProbeStarted) return;
    _jankProbeStarted = true;
    SchedulerBinding.instance.addTimingsCallback(_onFrameTimings);
  }

  void stopFrameJankProbe() {
    if (!_jankProbeStarted) return;
    _jankProbeStarted = false;
    SchedulerBinding.instance.removeTimingsCallback(_onFrameTimings);
  }

  void _onFrameTimings(List<FrameTiming> timings) {
    final now = DateTime.now();
    for (final timing in timings) {
      final frameMs = timing.totalSpan.inMilliseconds;
      if (!shouldLogJank(frameMs: frameMs, now: now, lastLogAt: _lastJankLogAt)) continue;
      _lastJankLogAt = now;
      try {
        appLogger.w('WATCHDOG jank frameMs=${frameMs}ms lastOp=${_lastOp?.label ?? 'none'}');
      } catch (_) {
        // Telemetry must never break the frame it measures.
      }
    }
  }

  /// 1.6.45 I6, testable half of the jank probe: a frame over
  /// threshold, and at least a second since the last jank line.
  @visibleForTesting
  static bool shouldLogJank({required int frameMs, required DateTime now, required DateTime? lastLogAt}) {
    if (frameMs <= jankFrameThresholdMs) return false;
    if (lastLogAt == null) return true;
    return now.difference(lastLogAt).inSeconds >= 1;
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

  /// 1.6.58 F12c: a resume after a background trip — the breadcrumb
  /// lands in the ring as before (`resume-after-<s>s`), AND the trip
  /// is kept in its own field, so the dump can still name it after
  /// the ring has churned past it. No-op until [start], like [note].
  void noteResume({required int awaySeconds}) {
    if (!_started) return;
    final now = DateTime.now();
    _resume = (at: now, awaySeconds: awaySeconds);
    _note(now, 'resume-after-${awaySeconds}s');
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
    const empty = (ring: <({DateTime at, String label})>[], lastOp: null, worstGapMs: null, worstGapOp: null, resume: null);
    final dir = await _resolveDirectory();
    if (dir == null) return empty;
    try {
      final file = File(p.join(dir.path, _ringFileName));
      if (!file.existsSync()) return empty;
      return _parseSnapshot(jsonDecode(file.readAsStringSync()));
    } catch (_) {
      return empty;
    }
  }

  /// 1.6.45 I1: the previous run's ring as [persistPreviousSnapshot]
  /// saved it at startup — the durable copy, readable long after the
  /// live ring file has been overwritten by the new run's beats.
  /// Tolerates a missing or corrupt file.
  static Future<WatchdogSnapshot> readPreviousSnapshot() async {
    const empty = (ring: <({DateTime at, String label})>[], lastOp: null, worstGapMs: null, worstGapOp: null, resume: null);
    final dir = await _resolveDirectory();
    if (dir == null) return empty;
    try {
      final file = File(p.join(dir.path, _prevRingFileName));
      if (!file.existsSync()) return empty;
      return _parseSnapshot(jsonDecode(file.readAsStringSync()));
    } catch (_) {
      return empty;
    }
  }

  /// 1.6.45 I1: persist the early-read snapshot to the prev file, so
  /// the dead run's ring survives the new run's beats. One small write
  /// at startup only; best-effort, never throws.
  static Future<void> persistPreviousSnapshot(WatchdogSnapshot snapshot) async {
    final dir = await _resolveDirectory();
    if (dir == null) return;
    try {
      File(p.join(dir.path, _prevRingFileName)).writeAsStringSync(
        jsonEncode(_snapshotJson(snapshot.ring, snapshot.lastOp, snapshot.worstGapMs, snapshot.worstGapOp, snapshot.resume)),
      );
    } catch (_) {
      // Best effort: a watchdog that throws is worse than no watchdog.
    }
  }

  static Map<String, Object?> _snapshotJson(
    List<({DateTime at, String label})> ring,
    ({DateTime at, String label})? lastOp,
    int? worstGapMs,
    String? worstGapOp,
    ({DateTime at, int awaySeconds})? resume,
  ) => {
    'ring': [
      for (final e in ring) {'t': e.at.millisecondsSinceEpoch, 'label': e.label},
    ],
    if (lastOp != null) 'lastOp': {'t': lastOp.at.millisecondsSinceEpoch, 'label': lastOp.label},
    'worstGapMs': ?worstGapMs,
    'worstGapOp': ?worstGapOp,
    if (resume != null) 'resume': {'t': resume.at.millisecondsSinceEpoch, 'awaySeconds': resume.awaySeconds},
  };

  static WatchdogSnapshot _parseSnapshot(dynamic decoded) {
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
    int? worstGapMs;
    String? worstGapOp;
    ({DateTime at, int awaySeconds})? resume;
    if (decoded is Map) {
      final op = decoded['lastOp'];
      if (op is Map) {
        final ms = (op['t'] as num?)?.toInt();
        final label = op['label'];
        if (ms != null && label is String) {
          lastOp = (at: DateTime.fromMillisecondsSinceEpoch(ms), label: label);
        }
      }
      final gap = decoded['worstGapMs'];
      if (gap is int && gap > 0) worstGapMs = gap;
      final gapOp = decoded['worstGapOp'];
      if (gapOp is String && gapOp.isNotEmpty) worstGapOp = gapOp;
      final res = decoded['resume'];
      if (res is Map) {
        final ms = (res['t'] as num?)?.toInt();
        final away = (res['awaySeconds'] as num?)?.toInt();
        if (ms != null && away != null && away >= 0) {
          resume = (at: DateTime.fromMillisecondsSinceEpoch(ms), awaySeconds: away);
        }
      }
    }
    return (ring: ring, lastOp: lastOp, worstGapMs: worstGapMs, worstGapOp: worstGapOp, resume: resume);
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
  /// thread was alive, not what it was doing. [label] names the run
  /// ('Main thread' for the live run, 'Previous run main thread' for
  /// the held snapshot); [worstGapMs]/[worstGapOp] report the longest
  /// block the beats measured (I5).
  ///
  /// [resume] names the last resume after a background trip (1.6.58
  /// F12c) — the trip length is what the next freeze's log must say.
  static String summaryLine(
    List<({DateTime at, String label})> ring, {
    DateTime? now,
    ({DateTime at, String label})? lastOp,
    String label = 'Main thread',
    int? worstGapMs,
    String? worstGapOp,
    ({DateTime at, int awaySeconds})? resume,
  }) {
    if (ring.isEmpty) return '$label: no heartbeat record';
    final last = ring.last;
    final at = now ?? DateTime.now();
    final gap = at.difference(last.at);
    final stamp = last.at.toUtc().toIso8601String();
    final opSuffix = lastOp != null && lastOp.label != last.label ? ', last operation ${lastOp.label}' : '';
    final gapSuffix = worstGapMs != null
        ? ', longest block ${worstGapMs}ms${worstGapOp == null ? '' : ' ($worstGapOp)'}'
        : '';
    final resumeSuffix = resume != null ? ', resumed after ${resume.awaySeconds}s' : '';
    if (gap > unresponsiveAfter) {
      return '$label: unresponsive since $stamp, last activity ${last.label} (${gap.inSeconds}s ago)$opSuffix$gapSuffix$resumeSuffix';
    }
    return '$label: last heartbeat $stamp (${last.label})$opSuffix$gapSuffix$resumeSuffix';
  }

  /// The dump's watchdog line for a whole [snapshot] (ring + last op +
  /// worst gap), with the run labelled. The Logs screen uses this for
  /// the held previous-run snapshot; the live run uses [summaryLine]
  /// directly.
  static String summaryLineForSnapshot(
    WatchdogSnapshot snapshot, {
    DateTime? now,
    String label = 'Main thread',
  }) => summaryLine(
    snapshot.ring,
    now: now,
    lastOp: snapshot.lastOp,
    label: label,
    worstGapMs: snapshot.worstGapMs,
    worstGapOp: snapshot.worstGapOp,
    resume: snapshot.resume,
  );

  /// 1.6.52 (F1): the lateness of a beat-to-beat gap — a 2 s gap is a
  /// healthy heartbeat (the timer fires every 2 s), not a block. The
  /// block is only the time BEYOND the interval. Every "long task"
  /// the app ever reported as a raw gap was overstated by 2 s, and
  /// every healthy 2 s beat was logged as a "UI block".
  static int latenessMsForGap(int gapMs) => gapMs - heartbeatInterval.inMilliseconds;

  /// 1.6.45 I5: one summary line for the `WATCHDOG long-task gap=`
  /// lines in a log text — the blocks the live run survived, counted
  /// the same way [SlowOpLog.summarizeLogText] counts slow ops.
  /// 1.6.52 (F1): only lines whose gap LATENESS clears the threshold
  /// count, and the longest reported is the worst lateness. A healthy
  /// 2 s heartbeat (gap=2000ms) counts as nothing; a 6.1 s gap is a
  /// 4.1 s block.
  /// 1.6.57 F11: the emitted line carries `late=<ms>` between `gap=`
  /// and `lastOp=` — the old regex never matched a current-format
  /// line, so every report said "UI blocks: none recorded". The
  /// regex reads the emitted lateness when present (old-format lines
  /// without it still count, computed from the gap).
  static String summarizeGapLines(String logsText) {
    var count = 0;
    int? worst;
    String? worstOp;
    for (final line in logsText.split('\n')) {
      final match = RegExp(r'WATCHDOG long-task gap=(\d+)ms(?: late=(\d+)ms)? lastOp=(\S+)').firstMatch(line);
      if (match == null) continue;
      final gapMs = int.tryParse(match.group(1)!) ?? 0;
      final latenessMs = match.group(2) == null
          ? latenessMsForGap(gapMs)
          : int.tryParse(match.group(2)!) ?? latenessMsForGap(gapMs);
      if (latenessMs <= longTaskGapThresholdMs) continue;
      count++;
      if (worst == null || latenessMs > worst) {
        worst = latenessMs;
        worstOp = match.group(3);
      }
    }
    if (count == 0) return 'UI blocks: none recorded';
    return 'UI blocks: $count over ${longTaskGapThresholdMs}ms — longest ${worst}ms${worstOp == null ? '' : ' ($worstOp)'}';
  }

  @visibleForTesting
  void debugBeatForTesting({DateTime? at, String label = 'heartbeat'}) {
    _started = true;
    _note(at ?? DateTime.now(), label);
    // Tests read the file right after the beat — flush, as the real
    // periodic beat does.
    _flushRingIfDirty();
  }

  @visibleForTesting
  void debugResetForTesting() {
    stop();
    _ring.clear();
    _lastOp = null;
    _lastPushedSummaryLabel = null;
    _directory = null;
    debugDirectoryOverride = null;
    _heldPreviousSnapshot = null;
    _ringDirty = false;
    _lastBeatAt = null;
    _worstGapMs = null;
    _worstGapOp = null;
    _resume = null;
    _lastJankLogAt = null;
  }

  void _beat() {
    final now = DateTime.now();
    // 1.6.45 I5: the gap since the previous beat IS the measurement of
    // a UI-thread block the app survived. A Timer cannot fire while the
    // event loop is blocked, so the gap is only known after the fact —
    // this probe never pretends to interrupt a synchronous block.
    final previous = _lastBeatAt;
    _lastBeatAt = now;
    if (previous != null) {
      final gapMs = now.difference(previous).inMilliseconds;
      // 1.6.52 (F1): the block is the lateness, not the raw gap — a
      // healthy 2 s heartbeat is gap=2000ms and lateness 0, not a
      // "UI block". Log only when the lateness clears the threshold,
      // and store the lateness as the worst gap.
      final latenessMs = latenessMsForGap(gapMs);
      if (latenessMs > longTaskGapThresholdMs) {
        if (_worstGapMs == null || latenessMs > _worstGapMs!) {
          _worstGapMs = latenessMs;
          _worstGapOp = _lastOp?.label;
        }
        try {
          appLogger.w('WATCHDOG long-task gap=${gapMs}ms late=${latenessMs}ms lastOp=${_lastOp?.label ?? 'none'}');
        } catch (_) {
          // Telemetry must never break the beat it measures.
        }
      }
    }
    _append(now, 'heartbeat');
    _flushRingIfDirty();
  }

  void _append(DateTime at, String label) {
    _ring.add((at: at, label: label));
    while (_ring.length > maxEntries) {
      _ring.removeAt(0);
    }
    // 1.6.45 I7: memory only — the file is written at most once per
    // beat (see [_beat]) and once on backgrounding (see [flushRing]).
    // A per-keystroke note must never cost a sync disk write.
    _ringDirty = true;
  }

  /// Write the ring file now when a note or beat has dirtied it.
  /// Called by the beat and by the app-backgrounding hook in main.dart.
  void flushRing() => _flushRingIfDirty();

  void _flushRingIfDirty() {
    if (!_ringDirty) return;
    _ringDirty = false;
    _persistRingSync();
  }

  void _persistRingSync() {
    final dir = _directory ?? debugDirectoryOverride;
    if (dir == null) return;
    try {
      if (!dir.existsSync()) dir.createSync(recursive: true);
      // 1.6.39: object format — the ring plus the last operation in its
      // own field, which heartbeats never touch. Readers tolerate the
      // pre-1.6.39 bare-list shape too. 1.6.45 I5 adds the worst
      // beat-to-beat gap, with the op current when it ended.
      File(p.join(dir.path, _ringFileName)).writeAsStringSync(
        jsonEncode(_snapshotJson(_ring, _lastOp, _worstGapMs, _worstGapOp, _resume)),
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
