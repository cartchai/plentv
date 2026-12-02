// Failing-first tests for 1.6.52 (F3) — ANR trace thread ordering.
//
// The old renderer truncated the raw trace text to the cap BEFORE parsing
// thread blocks, so a long trace could cap the Dart UI thread out of the
// submitted issue entirely: the thread that froze was not in the report
// of the freeze. The fix parses the full trace, orders the blocks (main,
// then R-state/runnable, then lock holders, then the rest), and only then
// caps the render — main survives any cap.
//
// These tests go through the public `buildDebugText` with a trace file on
// disk, the same route the existing 1.6.39 ANR tests use. On the 1.6.51
// base the ordering test fails (main is cut out by the pre-parse
// truncation) and passes on the fix.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:plezy/services/debug_log_export_service.dart';

import '../test_helpers/prefs.dart';

Map<String, Object?> _freshReport({String reason = 'anr'}) => {
  'reason': reason,
  'timestampMs': 1792000000000,
  'traceStatus': 'kept',
};

/// One filler thread block, ~1 KiB of frames — the bulk that used to push
/// the main thread past the cap.
String _fillerBlock(int i) {
  final frames = List.generate(
    15,
    (f) => '  at com.example.worker.Worker.run$f(Worker.java:${100 + f})',
  ).join('\n');
  return '''
"filler-$i" prio=5 tid=${100 + i} Waiting
  | group="main" sCount=1 dsCount=0 flags=1 obj=0x12eb0000 self=0xb400007a12345678
  | sysTid=${2000 + i} nice=0 cgrp=default sched=0/0 handle=0x7a12345000
  | state=S schedstat=( 0 0 0 ) utm=10 stm=5 core=1 HZ=100
  | stack=0x7a12345000 stackSize=8MB
  | held mutexes=
$frames
''';
}

void main() {
  late Directory tempDir;

  setUp(() async {
    resetSharedPreferencesForTest();
    tempDir = await Directory.systemTemp.createTemp('anr_1_6_52_');
  });

  tearDown(() async {
    if (await tempDir.exists()) await tempDir.delete(recursive: true);
  });

  test('main thread survives a 32 KiB cap when it sits past it in the raw trace (F3)', () async {
    // 40 filler threads (~40 KiB) BEFORE main: on the old code the
    // pre-parse truncation at 32 KiB cut main out of the issue.
    final fillers = List.generate(40, _fillerBlock).join('\n');
    const mainBlock = '''
"main" prio=5 tid=1 Blocked
  | group="main" sCount=1 dsCount=0 flags=1 obj=0x12eb0000 self=0xb400007a12345678
  | sysTid=1001 nice=0 cgrp=default sched=0/0 handle=0x7a12345000
  | state=S schedstat=( 0 0 0 ) utm=10 stm=5 core=1 HZ=100
  | stack=0x7a12345000 stackSize=8MB
  | held mutexes=
  - waiting to lock <0x0a1b2c3d> (a java.lang.Object) held by thread 7
  at com.example.frozen.FrozenCall.block(FrozenCall.java:42)
  at com.example.frozen.FrozenCall.run(FrozenCall.java:17)
''';
    const lockOwnerBlock = '''
"pool-1-thread-1" prio=5 tid=7 Runnable
  | group="main" sCount=1 dsCount=0 flags=1 obj=0x12eb0000 self=0xb400007a12345678
  | sysTid=1007 nice=0 cgrp=default sched=0/0 handle=0x7a12345000
  | state=R schedstat=( 0 0 0 ) utm=10 stm=5 core=1 HZ=100
  | stack=0x7a12345000 stackSize=8MB
  | held mutexes=
  - locked <0x0a1b2c3d> (a java.lang.Object)
  at com.example.holder.Holder.work(Holder.java:9)
''';
    final trace = '$fillers\n$mainBlock\n$lockOwnerBlock';
    expect(trace.length, greaterThan(32 * 1024), reason: 'the fixture must exceed the cap');

    final traceFile = File('${tempDir.path}/anr_trace_1792000000010.txt');
    await traceFile.writeAsString(trace);
    final text = await DebugLogExportService.buildDebugText(
      baseLogsText: '',
      dumpReason: '1.6.52 F3 probe',
      failedStarts: 0,
      previousExitReport: {..._freshReport(reason: 'anr'), 'tracePath': traceFile.path},
    );

    expect(text, contains('== ANR trace =='));
    expect(text, contains('"main"'), reason: 'main survives the cap');
    expect(text, contains('waiting to lock <0x0a1b2c3d>'));
    expect(text, contains('Lock owner: "pool-1-thread-1"'), reason: 'the lock holder survives too');
    expect(text, contains('... trace truncated at 32768 chars'));

    // Ordering: in the rendered trace section main comes before the
    // filler threads that preceded it in the raw file.
    final rendered = text.substring(text.indexOf('--- trace ---'));
    expect(rendered.indexOf('"main"'), lessThan(rendered.indexOf('"filler-0"')));
    expect(rendered.indexOf('"pool-1-thread-1"'), lessThan(rendered.indexOf('"filler-0"')));
  });

  test('a short trace renders whole with no truncation marker (F3)', () async {
    const trace = '''
"main" prio=5 tid=1 Native
  | group="main" sCount=1 dsCount=0 flags=1 obj=0x12eb0000 self=0xb400007a12345678
  | sysTid=1001 nice=0 cgrp=default sched=0/0 handle=0x7a12345000
  | state=S schedstat=( 0 0 0 ) utm=10 stm=5 core=1 HZ=100
  | stack=0x7a12345000 stackSize=8MB
  | held mutexes=
  at android.os.MessageQueue.nativePollOnce(Native method)
''';
    final traceFile = File('${tempDir.path}/anr_trace_1792000000011.txt');
    await traceFile.writeAsString(trace);
    final text = await DebugLogExportService.buildDebugText(
      baseLogsText: '',
      dumpReason: '1.6.52 F3 short probe',
      failedStarts: 0,
      previousExitReport: {..._freshReport(reason: 'anr'), 'tracePath': traceFile.path},
    );
    expect(text, contains('"main"'));
    expect(text, contains('main thread idle at capture'));
    expect(text, isNot(contains('trace truncated')));
  });
}
