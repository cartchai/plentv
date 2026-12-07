// 1.6.58 F12a/F12b — ANR trace rendering: the Dart UI thread is
// promoted ahead of the rest, and a D-state main thread is reported as
// blocked, never idle.
//
// #49's ANR trace was misread: the platform thread sat in state D
// inside `pread64` at capture, and the dump called the main thread
// idle. The trace also buried the Dart UI thread below the cap. The
// render now orders main → Dart → R-state → lock holders → rest, caps
// at 64 KiB, and labels a D-state main thread blocked with its top
// frame — idle only when the thread is parked in a poll AND not in
// uninterruptible sleep.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:plezy/services/debug_log_export_service.dart';
import 'package:plezy/services/last_crash_store.dart';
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
    tempDir = await Directory.systemTemp.createTemp('plezy_debug_log_1_6_58_');
    LastCrashStore.debugDirectoryOverride = tempDir;
    FileLogOutput.debugDirectoryOverride = tempDir;
    MainThreadWatchdog.debugDirectoryOverride = tempDir;
  });

  tearDown(() async {
    LastCrashStore.debugDirectoryOverride = null;
    FileLogOutput.debugDirectoryOverride = null;
    MainThreadWatchdog.debugDirectoryOverride = null;
    if (tempDir.existsSync()) await tempDir.delete(recursive: true);
  });

  Future<String> renderTrace(String trace) async {
    final traceFile = File('${tempDir.path}/anr_trace_${DateTime.now().millisecondsSinceEpoch}.txt');
    await traceFile.writeAsString(trace);
    return DebugLogExportService.buildDebugText(
      baseLogsText: '',
      dumpReason: '1.6.58 trace probe',
      failedStarts: 0,
      previousExitReport: {..._freshReport(reason: 'anr'), 'tracePath': traceFile.path},
    );
  }

  test('1.6.58 F12a the Dart UI thread renders ahead of the runnable threads', () async {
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
  at libflutter.so (Dart_IsolateRun)
''';
    final text = await renderTrace(trace);
    expect(text, contains('"1.ui"'));
    // Compare inside the trace section only — the summary lines above
    // it name the lock owner ("pool-1-thread-1") first.
    final traceSection = text.indexOf('--- trace ---');
    expect(traceSection, greaterThanOrEqualTo(0));
    final mainAt = text.indexOf('"main"', traceSection);
    final dartAt = text.indexOf('"1.ui"', traceSection);
    final poolAt = text.indexOf('"pool-1-thread-1"', traceSection);
    expect(mainAt, greaterThanOrEqualTo(0));
    expect(dartAt, greaterThanOrEqualTo(0));
    expect(poolAt, greaterThanOrEqualTo(0));
    expect(mainAt, lessThan(dartAt), reason: 'main still renders first');
    expect(
      dartAt,
      lessThan(poolAt),
      reason: 'the Dart UI thread must render ahead of the runnable threads, not below the cap',
    );
  });

  test('1.6.58 F12b a D-state main thread is blocked, never idle', () async {
    const trace = '''
"main" prio=5 tid=1 Native
  | group="main" sCount=1 dsCount=0 flags=1 obj=0x12eb0000 self=0xb400007a12345678
  | sysTid=1001 nice=0 cgrp=default sched=0/0 handle=0x7a12345000
  | state=D schedstat=( 0 0 0 ) utm=10 stm=5 core=1 HZ=100
  | stack=0x7a12345000 stackSize=8MB
  | held mutexes=
  at libcore.io.Linux.pread64(Native method)
  at libcore.io.BlockGuardOs.pread64(BlockGuardOs.java:123)
"1.ui" prio=5 tid=21 Native
  | state=S schedstat=( 0 0 0 ) utm=3 stm=1 core=0 HZ=100
  | held mutexes=
  at android.os.MessageQueue.nativePollOnce(Native method)
''';
    final text = await renderTrace(trace);
    expect(
      text,
      contains('main thread blocked at capture (state D, top frame at libcore.io.Linux.pread64(Native method))'),
      reason: '#49: state D inside pread64 is a block, not an idle thread',
    );
    expect(text, isNot(contains('main thread idle at capture')));
  });

  test('1.6.58 F12b a main thread parked in a poll with no D state still reads idle', () async {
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
    final text = await renderTrace(trace);
    expect(text, contains('main thread idle at capture'));
    expect(text, isNot(contains('main thread blocked at capture')));
  });
}
