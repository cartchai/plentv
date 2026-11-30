// 1.6.45 — ANR evidence hardening in the submit/export path (paper §8
// I2/I3, §9 acceptance test T2): a manual submit after an ANR must
// carry the trace, the previous run's process-state line must survive
// a restart, and a missing trace must say WHY instead of silently
// omitting the section.
//
// Failing-first: on base `cc300d79f` this file fails behaviourally —
// `buildSubmitLogText` does not exist there (the submit path never
// calls `buildAnrTraceSection`), the no-trace reason lines do not
// exist, and the process-state line has no log-scan fallback.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:plezy/services/debug_log_export_service.dart';
import 'package:plezy/services/main_thread_watchdog.dart';

import '../test_helpers/io_fakes.dart';
import '../test_helpers/prefs.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;
  late PathProviderPlatform originalPathProvider;

  setUp(() async {
    resetSharedPreferencesForTest();
    tempDir = await Directory.systemTemp.createTemp('diagnostics-export-1-6-45-');
    originalPathProvider = PathProviderPlatform.instance;
    PathProviderPlatform.instance = FakePathProvider(tempDir);
  });

  tearDown(() async {
    MainThreadWatchdog.instance.debugResetForTesting();
    PathProviderPlatform.instance = originalPathProvider;
    if (tempDir.existsSync()) await tempDir.delete(recursive: true);
  });

  // The 1.6.39 trace shape (traces.txt-shaped, synthetic): the main
  // thread blocked on a monitor another thread holds.
  const trace = '''
"main" prio=5 tid=1 Waiting
  | group="main" sCount=1 dsCount=0 flags=1 obj=0x12eb0000 self=0xb400007a12345678
  | sysTid=1001 nice=0 cgrp=default sched=0/0 handle=0x7a12345000
  | state=S schedstat=( 0 0 0 ) utm=10 stm=5 core=1 HZ=100
  | stack=0x7a12345000 stackSize=8MB
  | held mutexes=
  at java.lang.Object.wait(Native method)
  - waiting to lock <0x0a1b2c3d> (a java.lang.Object)
  at com.example.Foo.bar(Foo.java:42)
  at com.example.Foo.run(Foo.java:10)
"pool-1-thread-1" prio=5 tid=20 Runnable
  | group="main" sCount=1 dsCount=0 flags=1 obj=0x12eb1000 self=0xb400007a12346000
  | sysTid=1020 nice=0 cgrp=default sched=0/0 handle=0x7a12346000
  | state=R schedstat=( 0 0 0 ) utm=50 stm=2 core=2 HZ=100
  | stack=0x7a12346000 stackSize=8MB
  | held mutexes=
  - locked <0x0a1b2c3d> (a java.lang.Object)
  at com.example.Bar.baz(Bar.java:17)
''';

  const formattedLogs = '== Summary ==\nApp: test\n---\n2026-11-29 some log line\n';

  group('diagnostics 1.6.45 — submit carries the ANR trace (I3, paper T2)', () {
    test('T2: a fabricated ANR report + persisted trace lands in the submit text', () async {
      final traceFile = File('${tempDir.path}/anr_trace_1792000000000.txt');
      await traceFile.writeAsString(trace);
      final text = await DebugLogExportService.buildSubmitLogText(
        formattedLogs: formattedLogs,
        previousExitReport: {'reason': 'anr', 'tracePath': traceFile.path},
      );
      expect(text, contains('== ANR trace =='));
      expect(text, contains('com.example.Foo.bar'));
      expect(text, contains('== JVM crash =='));
      expect(
        text.indexOf('== ANR trace =='),
        lessThan(text.indexOf('\n---\n')),
        reason: 'the trace sits in the protected header, ahead of the trimmer cut',
      );
      expect(
        traceFile.existsSync(),
        isFalse,
        reason: 'the trace is consumed on read — the first submit gets it, the next says so',
      );
    });

    test('a submit after a non-ANR exit says none recorded, never a stale trace', () async {
      final text = await DebugLogExportService.buildSubmitLogText(
        formattedLogs: formattedLogs,
        previousExitReport: {'reason': 'crash'},
      );
      expect(text, contains('== ANR trace ==\nANR trace: none recorded'));
    });
  });

  group('diagnostics 1.6.45 — a missing trace says why (I3)', () {
    test('no-trace / persist-failed / kept / absent each name their reason', () async {
      final cases = {
        'no-trace': 'the system kept no trace for this exit',
        'persist-failed': 'the trace existed but could not be saved',
        'kept': 'the trace file was already consumed or deleted',
      };
      for (final entry in cases.entries) {
        final section = await DebugLogExportService.buildAnrTraceSection(
          previousExitReport: {'reason': 'anr', 'traceStatus': entry.key},
          baseLogsText: '',
        );
        expect(
          section,
          '== ANR trace ==\nANR trace: unavailable — ${entry.value}',
        );
      }
      final absent = await DebugLogExportService.buildAnrTraceSection(
        previousExitReport: const {'reason': 'anr'},
        baseLogsText: '',
      );
      expect(absent, '== ANR trace ==\nANR trace: unavailable — no trace file found');
    });
  });

  group('diagnostics 1.6.45 — process-state line survives a restart (I2)', () {
    test('the log-scan fallback reads the op from the previous-exit line', () {
      const baseLogsText =
          '2026-11-29T21:59:09Z Previous Android application exit: reason=anr processStateSummary=assign-open traceStatus=kept\n';
      expect(
        DebugLogExportService.buildProcessStateSummaryLine(null, baseLogsText: baseLogsText),
        'Process state at exit: assign-open',
      );
    });

    test('an omitted summary in the log falls through to none recorded', () {
      const baseLogsText =
          '2026-11-29T21:59:09Z Previous Android application exit: reason=anr processStateSummary=omitted traceStatus=no-trace\n';
      expect(
        DebugLogExportService.buildProcessStateSummaryLine(null, baseLogsText: baseLogsText),
        'Process state at exit: none recorded',
      );
    });

    test('the held report wins over the log scan when both exist', () {
      const baseLogsText =
          '2026-11-29T21:59:09Z Previous Android application exit: reason=anr processStateSummary=search-filter traceStatus=kept\n';
      expect(
        DebugLogExportService.buildProcessStateSummaryLine(
          const {'processStateSummary': 'assign-open'},
          baseLogsText: baseLogsText,
        ),
        'Process state at exit: assign-open',
      );
    });
  });

  group('diagnostics 1.6.45 — summary defaults to the held snapshot (I1/I2)', () {
    test('buildSummarySection names the held previous run without an explicit ring', () async {
      final t0 = DateTime.utc(2026, 11, 29, 22, 0, 0);
      MainThreadWatchdog.holdPreviousSnapshot((
        ring: [(at: t0, label: 'heartbeat')],
        lastOp: (at: t0, label: 'assign-open'),
        worstGapMs: 6100,
        worstGapOp: 'assign-open',
      ));
      final section = await DebugLogExportService.buildSummarySection(
        baseLogsText: 'some logs\n',
        dumpReason: 'manual',
        failedStarts: 0,
      );
      expect(section, contains('last operation assign-open'));
      expect(section, contains('longest block 6100ms (assign-open)'));
    });
  });
}
