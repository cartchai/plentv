// 1.6.58 F12c — the resume record is its own ring field.
//
// #49 was a resume-after-2.5h ANR, but the ring only keeps 16 entries
// — the resume breadcrumb scrolled off within half a minute, so the
// next freeze's log could no longer say it followed a resume or how
// long the background trip was. The trip is now kept in its own
// field, persisted with the ring file, and named in the summary line.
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
    tempDir = await Directory.systemTemp.createTemp('watchdog-1-6-58-');
    MainThreadWatchdog.debugDirectoryOverride = tempDir;
  });

  tearDown(() async {
    MainThreadWatchdog.instance.debugResetForTesting();
    if (tempDir.existsSync()) await tempDir.delete(recursive: true);
  });

  test('1.6.58 F12c the resume record survives the ring churn and names the trip in the summary', () async {
    final t0 = DateTime.utc(2026, 12, 5, 7, 10, 0);
    // The resume after a 2.5 h background trip, then 40 more beats —
    // the ring churns past the resume breadcrumb within half a minute.
    MainThreadWatchdog.instance.debugBeatForTesting(at: t0, label: 'heartbeat');
    MainThreadWatchdog.instance.noteResume(awaySeconds: 9000);
    for (var i = 0; i < 40; i++) {
      MainThreadWatchdog.instance.debugBeatForTesting(
        at: t0.add(Duration(seconds: 2 * (i + 1))),
        label: 'heartbeat',
      );
    }
    final snapshot = await MainThreadWatchdog.readSnapshot();
    expect(snapshot.ring, hasLength(16));
    expect(
      snapshot.ring.any((e) => e.label.startsWith('resume-after-')),
      isFalse,
      reason: 'the resume breadcrumb itself has churned out of the 16-entry ring',
    );
    expect(snapshot.resume, isNotNull, reason: 'the resume record lives in its own field, not the ring');
    expect(snapshot.resume!.awaySeconds, 9000);

    final line = MainThreadWatchdog.summaryLineForSnapshot(
      snapshot,
      now: t0.add(const Duration(seconds: 90)),
    );
    expect(line, contains('resumed after 9000s'));
  });

  test('1.6.58 F12c an old ring file without a resume reads as no resume', () async {
    final t0 = DateTime.utc(2026, 11, 28, 19, 12, 0);
    final ringFile = File('${tempDir.path}/main_thread_watchdog.json');
    await ringFile.writeAsString(
      jsonEncode({
        'ring': [
          {'t': t0.millisecondsSinceEpoch, 'label': 'heartbeat'},
        ],
        'lastOp': {'t': t0.millisecondsSinceEpoch, 'label': 'feed-parse:slide'},
      }),
    );
    final snapshot = await MainThreadWatchdog.readSnapshot();
    expect(snapshot.resume, isNull);
    final line = MainThreadWatchdog.summaryLineForSnapshot(snapshot, now: t0.add(const Duration(seconds: 4)));
    expect(line, isNot(contains('resumed after')));
  });
}
