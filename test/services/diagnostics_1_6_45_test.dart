// 1.6.45 — lag/freeze diagnostics: the main-thread watchdog's gap
// probe (I5), the debounced ring write (I7), the previous-run snapshot
// file (I1), and the frame-jank probe (I6). Paper §9 acceptance tests
// T1–T3: T3 lives here (a simulated UI-thread stall names its op);
// T1 (harness: guide + search + Down, ring holds the notes) and T2
// (the submit text carries the ANR trace) live in the export test and
// the beta-guide harness respectively.
//
// Failing-first: on base `cc300d79f` this file fails to compile —
// holdPreviousSnapshot / persistPreviousSnapshot / readPreviousSnapshot
// / summaryLineForSnapshot / summarizeGapLines / shouldLogJank and the
// worst-gap snapshot fields do not exist there, and the gap probe never
// logs a WATCHDOG long-task line.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:plezy/services/main_thread_watchdog.dart';
import 'package:plezy/utils/app_logger.dart';

import '../test_helpers/prefs.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;

  setUp(() async {
    resetSharedPreferencesForTest();
    tempDir = await Directory.systemTemp.createTemp('diagnostics-1-6-45-');
    MainThreadWatchdog.debugDirectoryOverride = tempDir;
    FileLogOutput.debugDirectoryOverride = tempDir;
    await FileLogOutput.prime();
  });

  tearDown(() async {
    MainThreadWatchdog.instance.debugResetForTesting();
    await FileLogOutput.resetForTesting();
    FileLogOutput.debugDirectoryOverride = null;
    if (tempDir.existsSync()) await tempDir.delete(recursive: true);
  });

  group('diagnostics 1.6.45 — watchdog gap probe (I5, paper T3)', () {
    test(
      'T3: a ~6 s UI-thread block with lastOp assign-open is measured, logged and persisted',
      () async {
        final watchdog = MainThreadWatchdog.instance;
        watchdog.start();
        watchdog.note('assign-open');

        // The simulated stall: a synchronous busy loop. No awaits, no
        // yields — the event loop cannot run, so the 2 s beat timer
        // cannot fire until the loop ends, exactly like a real
        // synchronous block on the UI thread (the #23 Assign sort).
        final blockedUntil = DateTime.now().add(const Duration(seconds: 6));
        while (DateTime.now().isBefore(blockedUntil)) {
          // Spin: this IS the stall under test.
        }

        // Let the overdue beat fire and flush.
        await Future.delayed(const Duration(seconds: 3));

        final snapshot = await MainThreadWatchdog.readSnapshot();
        expect(
          snapshot.lastOp?.label,
          'assign-open',
          reason: 'the op the thread entered survives the stall',
        );
        expect(
          snapshot.worstGapMs,
          // 1.6.52 (F1): the worst gap is now the LATENESS — the ~6 s
          // beat-to-beat gap minus the 2 s heartbeat interval, so a
          // ~6 s block measures ~4 s. The old >= 5000 bound asserted
          // the raw gap and failed against the lateness value (4006).
          allOf(greaterThanOrEqualTo(3000), lessThan(6000)),
          reason: 'the ~6 s block is measured, not guessed',
        );
        expect(snapshot.worstGapOp, 'assign-open');

        final logs = await FileLogOutput.readFullLog();
        expect(
          logs,
          contains('WATCHDOG long-task gap='),
          reason: 'the survived block is in the rolling log',
        );
        expect(logs, contains('lastOp=assign-open'));

        final line = MainThreadWatchdog.summaryLineForSnapshot(
          snapshot,
          label: 'Previous run main thread',
        );
        expect(line, contains('longest block'));
        expect(line, contains('assign-open'));
      },
      timeout: const Timeout(Duration(seconds: 60)),
    );

    test('summarizeGapLines counts survived blocks with the worst op', () {
      const logs = '''
2026-11-29 WATCHDOG long-task gap=6100ms lastOp=assign-open
2026-11-29 WATCHDOG long-task gap=900ms lastOp=search-filter
2026-11-29 something else entirely
''';
      // 1.6.52 (F1): the block is the lateness, not the raw gap — the
      // 6.1 s gap is a 4.1 s block, and the 900 ms gap is a healthy
      // heartbeat (under the 2 s interval), not a block at all.
      expect(
        MainThreadWatchdog.summarizeGapLines(logs),
        'UI blocks: 1 over 500ms — longest 4100ms (assign-open)',
      );
      expect(
        MainThreadWatchdog.summarizeGapLines('nothing blocked here'),
        'UI blocks: none recorded',
      );
    });

    test('summarizeGapLines ignores healthy heartbeats at the threshold', () {
      // A gap of exactly 2.5 s is lateness 500 ms — at the threshold,
      // not over it, so it counts as nothing; 2.501 s is a 501 ms block.
      const logs = '''
2026-11-29 WATCHDOG long-task gap=2500ms lastOp=boundary
2026-11-29 WATCHDOG long-task gap=2000ms lastOp=healthy
''';
      expect(
        MainThreadWatchdog.summarizeGapLines(logs),
        'UI blocks: none recorded',
      );
      expect(
        MainThreadWatchdog.summarizeGapLines(
          '2026-11-29 WATCHDOG long-task gap=2501ms lastOp=just-over\n',
        ),
        'UI blocks: 1 over 500ms — longest 501ms (just-over)',
      );
    });

    test('summaryLineForSnapshot renders the worst gap with its op', () {
      final t0 = DateTime.utc(2026, 11, 29, 22, 0, 0);
      final withGap = (
        ring: [(at: t0, label: 'heartbeat')],
        lastOp: (at: t0, label: 'assign-open'),
        worstGapMs: 6100,
        worstGapOp: 'assign-open',
      );
      final line = MainThreadWatchdog.summaryLineForSnapshot(
        withGap,
        now: t0.add(const Duration(seconds: 2)),
        label: 'Previous run main thread',
      );
      expect(line, contains('last operation assign-open'));
      expect(line, contains('longest block 6100ms (assign-open)'));
    });
  });

  group('diagnostics 1.6.45 — debounced ring write (I7)', () {
    test('a note updates memory only — the ring file is written at most once per beat', () async {
      final watchdog = MainThreadWatchdog.instance;
      watchdog.debugBeatForTesting();
      final ringFile = File('${tempDir.path}/main_thread_watchdog.json');
      expect(ringFile.existsSync(), isTrue);
      final before = await ringFile.readAsString();

      // A per-keystroke note: memory only, no disk write.
      watchdog.note('search-filter');
      expect(await ringFile.readAsString(), before);
      expect(watchdog.currentOpLabel, 'search-filter');

      // The next beat flushes it.
      watchdog.debugBeatForTesting();
      expect(await ringFile.readAsString(), contains('search-filter'));
    });

    test('flushRing writes a dirty ring on backgrounding without a beat', () async {
      final watchdog = MainThreadWatchdog.instance;
      watchdog.debugBeatForTesting();
      final ringFile = File('${tempDir.path}/main_thread_watchdog.json');
      final before = await ringFile.readAsString();
      watchdog.note('guide-open');
      expect(await ringFile.readAsString(), before);
      watchdog.flushRing();
      expect(await ringFile.readAsString(), contains('guide-open'));
    });
  });

  group('diagnostics 1.6.45 — previous-run snapshot file (I1)', () {
    test('the previous-run snapshot survives a persist/read round-trip with its worst gap', () async {
      final t0 = DateTime.utc(2026, 11, 29, 22, 0, 0);
      final snapshot = (
        ring: [
          (at: t0, label: 'heartbeat'),
          (at: t0.add(const Duration(seconds: 2)), label: 'heartbeat'),
        ],
        lastOp: (at: t0.add(const Duration(seconds: 1)), label: 'assign-open'),
        worstGapMs: 6100,
        worstGapOp: 'assign-open',
      );
      await MainThreadWatchdog.persistPreviousSnapshot(snapshot);
      final back = await MainThreadWatchdog.readPreviousSnapshot();
      expect(back.ring, hasLength(2));
      expect(back.lastOp?.label, 'assign-open');
      expect(back.worstGapMs, 6100);
      expect(back.worstGapOp, 'assign-open');

      // Holding it is what main() does with the early read — the held
      // snapshot is what the summary and the Logs screen read.
      MainThreadWatchdog.holdPreviousSnapshot(back);
      expect(MainThreadWatchdog.heldPreviousSnapshot?.worstGapMs, 6100);
      MainThreadWatchdog.debugClearHeldSnapshotForTesting();
      expect(MainThreadWatchdog.heldPreviousSnapshot, isNull);
    });

    test('a missing previous-run file reads as an empty snapshot, never throws', () async {
      final back = await MainThreadWatchdog.readPreviousSnapshot();
      expect(back.ring, isEmpty);
      expect(back.lastOp, isNull);
      expect(back.worstGapMs, isNull);
      expect(back.worstGapOp, isNull);
    });
  });

  group('diagnostics 1.6.45 — frame-jank probe (I6)', () {
    test('shouldLogJank fires over 250 ms, at most once per second', () {
      final now = DateTime.utc(2026, 11, 29, 22, 0, 0);
      expect(
        MainThreadWatchdog.shouldLogJank(frameMs: 251, now: now, lastLogAt: null),
        isTrue,
      );
      expect(
        MainThreadWatchdog.shouldLogJank(frameMs: 250, now: now, lastLogAt: null),
        isFalse,
        reason: 'exactly at threshold is not over it',
      );
      expect(
        MainThreadWatchdog.shouldLogJank(
          frameMs: 400,
          now: now,
          lastLogAt: now.subtract(const Duration(milliseconds: 500)),
        ),
        isFalse,
        reason: 'a jank line half a second ago suppresses the next',
      );
      expect(
        MainThreadWatchdog.shouldLogJank(
          frameMs: 400,
          now: now,
          lastLogAt: now.subtract(const Duration(seconds: 1)),
        ),
        isTrue,
        reason: 'a second later it fires again',
      );
    });
  });
}
