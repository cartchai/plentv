// 1.2.22 §63.6 — debug-log completeness.
//
// 6a: the dump's Previous-exit line prefers the fresh report main()
// read before the saver decision over the stale log scan.
// 6b: the watchdog ring round-trips, and its summary line names an
// unresponsive main thread with its last activity.
// 6c: flushing the rolling file before the dump is built (lock-in:
// the line is readable after flush; the fsync itself is not
// observable in the VM).
// 6d: when crash reporting is off, the record is stamped as omitted,
// never silently dropped — and never included either.
// Plus: the native exit reason is recorded alongside the failed-start
// count, and a full buildDebugText carries the fresh report + ring.
//
// 1.6.39 — ANR evidence collection (failing-first: the base has no
// trace read, no op label, and a trimmable summary, so every test
// below fails on base `231b77492` first).
//
// Not testable in the VM: the held-report consumption in
// AndroidExitDiagnostics (the channel read returns early off Android),
// and the main() early-read wiring itself — verified by analyze +
// review, and by the device.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:plezy/services/auto_dump_service.dart';
import 'package:plezy/services/debug_log_export_service.dart';
import 'package:plezy/services/last_crash_store.dart';
import 'package:plezy/services/log_submit_service.dart';
import 'package:plezy/services/main_thread_watchdog.dart';
import 'package:plezy/utils/app_logger.dart';

import '../test_helpers/prefs.dart';

Map<String, Object?> _freshReport({String reason = 'anr'}) => {
  'reason': reason,
  'status': 0,
  'importance': 100,
  'timestamp': 1792000000000,
  'deviceModel': 'Pixel Test',
  'apiLevel': 34,
  'abi': 'arm64-v8a',
  'lowRam': false,
  'startupPhase': 'main_screen',
  'description': 'Test exit',
  'pssKb': 123456,
  'rssKb': 234567,
  'uiState': 'main_screen',
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;

  setUp(() async {
    resetSharedPreferencesForTest();
    tempDir = await Directory.systemTemp.createTemp('plezy_debug_log_1_2_22_');
    LastCrashStore.debugDirectoryOverride = tempDir;
    FileLogOutput.debugDirectoryOverride = tempDir;
    MainThreadWatchdog.debugDirectoryOverride = tempDir;
  });

  tearDown(() async {
    await FileLogOutput.resetForTesting();
    MainThreadWatchdog.instance.debugResetForTesting();
    LastCrashStore.debugDirectoryOverride = null;
    LastCrashStore.resetForTesting();
    FileLogOutput.debugDirectoryOverride = null;
    if (tempDir.existsSync()) await tempDir.delete(recursive: true);
  });

  test('6a the fresh previous-exit report wins over the stale log line', () {
    const staleLog =
        '[2026-11-15] [W] Previous Android application exit: reason=low_memory status=0 importance=100 timestamp=1 deviceModel=Old apiLevel=33 abi=arm64-v8a lowRam=false startupPhase=omitted description=omitted pssKb=omitted rssKb=omitted codecContext=omitted channels=omitted sampleRate=omitted decoder=omitted passthrough=omitted downmix=omitted normalization=omitted uiState=omitted';
    final line = DebugLogExportService.buildPreviousExitSummaryLine(
      staleLog,
      previousExitReport: _freshReport(reason: 'anr'),
    );
    expect(line, contains('reason=anr'), reason: 'the fresh report names the exit that just happened');
    expect(line, isNot(contains('low_memory')), reason: 'the stale log line must not win');
  });

  test('6a without a fresh report the log scan still answers', () {
    const log =
        '[2026-11-15] [W] Previous Android application exit: reason=low_memory status=0 importance=100 timestamp=1';
    expect(
      DebugLogExportService.buildPreviousExitSummaryLine(log),
      contains('reason=low_memory'),
    );
    expect(
      DebugLogExportService.buildPreviousExitSummaryLine('no exit lines here'),
      'Previous exit: none recorded',
    );
  });

  test('6b the watchdog ring round-trips and names an unresponsive thread', () async {
    final t0 = DateTime.utc(2026, 11, 16, 7, 0, 0);
    MainThreadWatchdog.instance.debugBeatForTesting(at: t0, label: 'startup:binding');
    MainThreadWatchdog.instance.debugBeatForTesting(at: t0.add(const Duration(seconds: 2)), label: 'heartbeat');
    final ring = await MainThreadWatchdog.readRingSnapshot();
    expect(ring, hasLength(2));
    expect(ring.last.label, 'heartbeat');

    final stale = MainThreadWatchdog.summaryLine(ring, now: t0.add(const Duration(seconds: 12)));
    expect(stale, contains('unresponsive'), reason: '10 s past the last beat is stuck, not busy');
    expect(stale, contains('heartbeat'), reason: 'the last activity is named');

    final fresh = MainThreadWatchdog.summaryLine(ring, now: t0.add(const Duration(seconds: 3)));
    expect(fresh, contains('last heartbeat'));
    expect(fresh, isNot(contains('unresponsive')));
    expect(MainThreadWatchdog.summaryLine(const []), 'Main thread: no heartbeat record');
  });

  test('6c flushing the rolling file keeps the newest lines in the dump', () async {
    await FileLogOutput.prime();
    appLogger.i('6c flush probe line');
    FileLogOutput.flush();
    expect(await FileLogOutput.readFullLog(), contains('6c flush probe line'));
    // And the dump builder flushes too: the line is in the built text.
    final text = await AutoDumpService.buildDumpText(failedStarts: 0, dumpReason: '6c probe');
    expect(text, contains('6c flush probe line'));
  });

  test('6d the fresh report is always included — there is no gate any more', () {
    // 1.2.22 §66 (U4): the crash-reporting setting is gone (Sentry is
    // cut), so the stamp branch is gone with it — the report is always
    // in the dump. The log-scan fallback still answers without a report.
    final line = DebugLogExportService.buildPreviousExitSummaryLine(
      '',
      previousExitReport: _freshReport(reason: 'anr'),
    );
    expect(line, contains('reason=anr'));
    final scanned = DebugLogExportService.buildPreviousExitSummaryLine(
      'Previous Android application exit: reason=crash status=0 importance=100 timestamp=1 deviceModel=X apiLevel=34 abi=arm64-v8a lowRam=false',
    );
    expect(scanned, contains('reason=crash'));
  });

  test('the native exit reason is recorded alongside the failed-start count', () async {
    await LastCrashStore.markLaunchedAndCountFailedStarts(previousExitReason: 'anr');
    expect(await LastCrashStore.readPreviousExitReason(), 'anr');
    // A later launch without a fresh reason keeps the recorded one.
    await LastCrashStore.markLaunchedAndCountFailedStarts();
    expect(await LastCrashStore.readPreviousExitReason(), 'anr');
  });

  test('a full dump carries the fresh report and the watchdog ring', () async {
    final t0 = DateTime.utc(2026, 11, 16, 7, 0, 0);
    final ring = [(at: t0, label: 'startup:binding')];
    final text = await DebugLogExportService.buildDebugText(
      baseLogsText: '',
      dumpReason: '6 integration probe',
      failedStarts: 3,
      previousExitReport: _freshReport(reason: 'anr'),
      watchdogRing: ring,
    );
    expect(text, contains('Previous exit: reason=anr'));
    expect(text, contains('Main thread: '));
    expect(text, contains('Failed starts: 3 — 6 integration probe'));
  });

  // 1.6.39 — ANR evidence collection. Fixtures are traces.txt-shaped:
  // the main thread blocked on a monitor whose lock another thread
  // holds, and the same shape with the main thread parked idle.
  test('1.6.39 an ANR trace renders the blocked thread and the lock owner', () async {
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
"1.ui" prio=5 tid=21 Native
  | group="main" sCount=1 dsCount=0 flags=1 obj=0x12eb2000 self=0xb400007a12347000
  | sysTid=1021 nice=0 cgrp=default sched=0/0 handle=0x7a12347000
  | state=S schedstat=( 0 0 0 ) utm=3 stm=1 core=0 HZ=100
  | stack=0x7a12347000 stackSize=8MB
  | held mutexes=
  at android.os.MessageQueue.nativePollOnce(Native method)
''';
    final traceFile = File('${tempDir.path}/anr_trace_1792000000000.txt');
    await traceFile.writeAsString(trace);
    final text = await DebugLogExportService.buildDebugText(
      baseLogsText: '',
      dumpReason: '1.6.39 trace probe',
      failedStarts: 0,
      previousExitReport: {..._freshReport(reason: 'anr'), 'tracePath': traceFile.path},
    );
    expect(text, contains('== ANR trace =='));
    expect(text, contains('"main"'), reason: 'the blocked thread is named');
    expect(text, contains('waiting to lock <0x0a1b2c3d>'));
    expect(
      text,
      contains('pool-1-thread-1'),
      reason: 'the thread holding the lock the main thread waits on is named',
    );
    expect(text, isNot(contains('main thread idle at capture')), reason: 'a blocked main thread is not idle');
  });

  test('1.6.39 a main thread parked in nativePollOnce says so honestly', () async {
    const trace = '''
"main" prio=5 tid=1 Native
  | group="main" sCount=1 dsCount=0 flags=1 obj=0x12eb0000 self=0xb400007a12345678
  | sysTid=1001 nice=0 cgrp=default sched=0/0 handle=0x7a12345000
  | state=S schedstat=( 0 0 0 ) utm=10 stm=5 core=1 HZ=100
  | stack=0x7a12345000 stackSize=8MB
  | held mutexes=
  at android.os.MessageQueue.nativePollOnce(Native method)
  at android.os.MessageQueue.next(MessageQueue.java:326)
  at android.os.Looper.loop(Looper.java:181)
"1.ui" prio=5 tid=21 Native
  | state=S schedstat=( 0 0 0 ) utm=3 stm=1 core=0 HZ=100
  | held mutexes=
  at android.os.MessageQueue.nativePollOnce(Native method)
''';
    final traceFile = File('${tempDir.path}/anr_trace_1792000000001.txt');
    await traceFile.writeAsString(trace);
    final text = await DebugLogExportService.buildDebugText(
      baseLogsText: '',
      dumpReason: '1.6.39 idle probe',
      failedStarts: 0,
      previousExitReport: {..._freshReport(reason: 'anr'), 'tracePath': traceFile.path},
    );
    expect(text, contains('== ANR trace =='));
    expect(
      text,
      contains('main thread idle at capture'),
      reason: 'an idle-looking main thread must not be presented as the blocked call',
    );
  });

  test('1.6.39 the ANR trace section states its absence honestly', () async {
    final noTrace = await DebugLogExportService.buildDebugText(
      baseLogsText: '',
      dumpReason: '1.6.39 unavailable probe',
      failedStarts: 0,
      previousExitReport: _freshReport(reason: 'anr'),
    );
    expect(noTrace, contains('== ANR trace =='));
    expect(noTrace, contains('ANR trace: unavailable'));

    final noAnr = await DebugLogExportService.buildDebugText(
      baseLogsText: '',
      dumpReason: '1.6.39 none probe',
      failedStarts: 0,
    );
    expect(noAnr, contains('== ANR trace =='));
    expect(noAnr, contains('ANR trace: none recorded'));
  });

  test('1.6.39 a dump over 60 KiB keeps the summary and the ANR section after the submit cap', () async {
    const trace = '''
"main" prio=5 tid=1 Waiting
  | held mutexes=
  - waiting to lock <0x0a1b2c3d> (a java.lang.Object)
  at com.example.Foo.bar(Foo.java:42)
"pool-1-thread-1" prio=5 tid=20 Runnable
  | held mutexes=
  - locked <0x0a1b2c3d> (a java.lang.Object)
  at com.example.Bar.baz(Bar.java:17)
''';
    final traceFile = File('${tempDir.path}/anr_trace_1792000000002.txt');
    await traceFile.writeAsString(trace);
    final bigLog = List.filled(
      3000,
      '[2026-11-28] [I] filler log line with padding to take space................................',
    ).join('\n');
    final dump = await DebugLogExportService.buildDebugText(
      baseLogsText: bigLog,
      dumpReason: '1.6.39 cap probe',
      failedStarts: 0,
      previousExitReport: {..._freshReport(reason: 'anr'), 'tracePath': traceFile.path},
    );
    expect(dump.length, greaterThan(60 * 1024), reason: 'the probe dump must actually exceed the submit cap');
    final body = buildLogSubmitBody(dump);
    expect(body, contains('== Summary =='), reason: 'the summary sits in the protected header the trimmer keeps');
    expect(body, contains('== ANR trace =='), reason: 'the trace section sits in the protected header too');
    expect(body, contains('pool-1-thread-1'), reason: 'the lock owner survives the cap');
    expect(body, contains('Main thread: '), reason: 'the watchdog line survives the cap');
  });

  test('1.6.39 the trace is redacted like the rest of the dump', () async {
    const trace = '''
"main" prio=5 tid=1 Waiting
  | held mutexes=
  - waiting to lock <0x0a1b2c3d> (a java.lang.Object)
  at com.example.Foo.bar(Foo.java:42)
  | note: last request https://panel.example.test/player_api.php?username=alice&password=hunter2 from 192.0.2.55
"pool-1-thread-1" prio=5 tid=20 Runnable
  | held mutexes=
  - locked <0x0a1b2c3d> (a java.lang.Object)
  at com.example.Bar.baz(Bar.java:17)
''';
    final traceFile = File('${tempDir.path}/anr_trace_1792000000003.txt');
    await traceFile.writeAsString(trace);
    final dump = await DebugLogExportService.buildDebugText(
      baseLogsText: '',
      dumpReason: '1.6.39 redaction probe',
      failedStarts: 0,
      previousExitReport: {..._freshReport(reason: 'anr'), 'tracePath': traceFile.path},
    );
    expect(dump, contains('== ANR trace =='));
    // The dump layer masks the address; the submit layer masks the host.
    expect(dump, isNot(contains('192.0.2.55')), reason: 'the IPv4 in the trace is masked by the dump redactor');
    final submitted = redactDiagnosticLogForSubmit(dump);
    expect(submitted, isNot(contains('panel.example.test')), reason: 'a non-safe host in the trace is masked at submit');
    expect(submitted, isNot(contains('hunter2')), reason: 'a password-like value in the trace is masked');
    expect(submitted, isNot(contains('alice')), reason: 'a username value in the trace is masked');
    expect(submitted, contains('[REDACTED_HOST]'));
  });

  test('1.6.39 a corrupt or missing trace file never breaks the dump', () async {
    final corrupt = File('${tempDir.path}/anr_trace_1792000000004.txt');
    await corrupt.writeAsBytes([0xFF, 0xFE, 0x00, 0x01, 0x02]);
    final withCorrupt = await DebugLogExportService.buildDebugText(
      baseLogsText: '',
      dumpReason: '1.6.39 corrupt probe',
      failedStarts: 0,
      previousExitReport: {..._freshReport(reason: 'anr'), 'tracePath': corrupt.path},
    );
    expect(withCorrupt, contains('== Summary =='));
    expect(withCorrupt, contains('ANR trace: unavailable'));

    final withMissing = await DebugLogExportService.buildDebugText(
      baseLogsText: '',
      dumpReason: '1.6.39 missing probe',
      failedStarts: 0,
      previousExitReport: {..._freshReport(reason: 'anr'), 'tracePath': '${tempDir.path}/anr_trace_gone.txt'},
    );
    expect(withMissing, contains('== Summary =='));
    expect(withMissing, contains('ANR trace: unavailable'));
  });

  test('1.6.39 the watchdog ring file stays small', () async {
    final t0 = DateTime.utc(2026, 11, 28, 19, 12, 0);
    for (var i = 0; i < 40; i++) {
      MainThreadWatchdog.instance.debugBeatForTesting(
        at: t0.add(Duration(seconds: 2 * i)),
        label: i.isEven ? 'heartbeat' : 'feed-parse:slide',
      );
    }
    final ringFile = File('${tempDir.path}/main_thread_watchdog.json');
    expect(ringFile.existsSync(), isTrue);
    expect(ringFile.lengthSync(), lessThan(2048), reason: '16 entries plus one op label stay ~1 KiB');
    final ring = await MainThreadWatchdog.readRingSnapshot();
    expect(ring, hasLength(16));
  });
}
