// 1.6.39 — ANR evidence collection: the watchdog ring carries the last
// operation in its own field, which heartbeats never touch, so the
// summary line can name what the main thread was doing when it
// stopped answering.
//
// Failing-first: this file references MainThreadWatchdog.readSnapshot
// and the summaryLine lastOp parameter, which do not exist on base
// `231b77492` — it fails to compile there (the feature is absent).
// The trace-section tests in debug_log_1_2_22_test.dart are written
// against base APIs only and fail behaviourally on base instead.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:plezy/services/main_thread_watchdog.dart';

import '../test_helpers/prefs.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;

  setUp(() async {
    resetSharedPreferencesForTest();
    tempDir = await Directory.systemTemp.createTemp('watchdog-1-6-39-');
    MainThreadWatchdog.debugDirectoryOverride = tempDir;
  });

  tearDown(() async {
    MainThreadWatchdog.instance.debugResetForTesting();
    if (tempDir.existsSync()) await tempDir.delete(recursive: true);
  });

  test('1.6.39 the watchdog summary names the last operation, not the last heartbeat', () async {
    final t0 = DateTime.utc(2026, 11, 28, 19, 12, 0);
    // A ring whose beats kept coming after the last heavy job started:
    // the op lives in its own field, which heartbeats never touch.
    final ringFile = File('${tempDir.path}/main_thread_watchdog.json');
    await ringFile.writeAsString(
      jsonEncode({
        'ring': [
          {'t': t0.millisecondsSinceEpoch, 'label': 'heartbeat'},
          {'t': t0.add(const Duration(seconds: 2)).millisecondsSinceEpoch, 'label': 'heartbeat'},
        ],
        'lastOp': {'t': t0.add(const Duration(seconds: 1)).millisecondsSinceEpoch, 'label': 'feed-parse:slide'},
      }),
    );
    final snapshot = await MainThreadWatchdog.readSnapshot();
    expect(snapshot.ring, hasLength(2));
    expect(snapshot.lastOp?.label, 'feed-parse:slide');

    final stale = MainThreadWatchdog.summaryLine(
      snapshot.ring,
      lastOp: snapshot.lastOp,
      now: t0.add(const Duration(seconds: 12)),
    );
    expect(stale, contains('unresponsive'), reason: '10 s past the last beat is stuck, not busy');
    expect(stale, contains('heartbeat'), reason: 'the last activity is still named');
    expect(
      stale,
      contains('last operation feed-parse:slide'),
      reason: 'the op the main thread entered survives the beats after it',
    );
  });

  test('1.6.39 the ring file stays small when the op label is separate', () async {
    final t0 = DateTime.utc(2026, 11, 28, 19, 12, 0);
    for (var i = 0; i < 40; i++) {
      MainThreadWatchdog.instance.debugBeatForTesting(
        at: t0.add(Duration(seconds: 2 * i)),
        label: i.isEven ? 'heartbeat' : 'feed-parse:slide',
      );
    }
    final ringFile = File('${tempDir.path}/main_thread_watchdog.json');
    expect(ringFile.existsSync(), isTrue);
    expect(ringFile.lengthSync(), lessThan(2048), reason: '16 beats plus one op label stay ~1 KiB');
    final snapshot = await MainThreadWatchdog.readSnapshot();
    expect(snapshot.ring, hasLength(16));
    expect(snapshot.lastOp?.label, 'feed-parse:slide');
  });
}
