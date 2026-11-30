// 1.6.45 F5 — the EPG fetch-completion batcher (S3 / #18: 26 fetch
// completions each fired a setState + full-list scan + data bump).
//
// Written failing-first against the 1.6.45 base (6aa1e19cc):
// `EpgCompletionBatcher` does not exist on base, so this file fails
// to LOAD there — that load failure IS the failing-first evidence.
// On the fix it proves 26 adds flush once, with all 26 items — the
// cycle-count proof the widget test cannot observe directly (one
// flush = one setState + one data bump for the whole burst).
//
// HARNESS RULE (probed 2026-11-30): in testWidgets, a post-frame
// callback registered DURING a build fires at the end of that frame,
// but one registered BETWEEN frames never fires on pump() or
// pumpAndSettle(). So the adds below happen inside a Builder's build
// (the production path registers the callback from async completion
// handlers, which land inside frames). This is a harness limit, not
// a batcher bug — the F5 widget test proves the batcher flushes in a
// real widget tree (the guide settles with the right rows).

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plezy/screens/livetv/cable_box/epg_completion_batcher.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('26 adds flush once, with all 26 items', (tester) async {
    await tester.pumpWidget(const SizedBox());
    final flushed = <List<int>>[];
    final batcher = EpgCompletionBatcher<int>(onFlush: flushed.add);
    // The adds happen during this build, so the batcher's post-frame
    // callback fires at the end of this frame.
    await tester.pumpWidget(Builder(
      builder: (context) {
        for (var i = 0; i < 26; i++) {
          batcher.add(i);
        }
        return const SizedBox();
      },
    ));
    expect(flushed, hasLength(1), reason: '26 completions must apply in one flush, not 26 setState/data-bump cycles');
    expect(flushed.single, List.generate(26, (i) => i));

    // A later add starts a new batch, flushed by the next frame.
    await tester.pumpWidget(Builder(
      builder: (context) {
        batcher.add(100);
        return const SizedBox();
      },
    ));
    expect(flushed, hasLength(2));
    expect(flushed[1], [100]);
  });

  testWidgets('adds do not flush synchronously', (tester) async {
    await tester.pumpWidget(const SizedBox());
    final flushed = <List<int>>[];
    final batcher = EpgCompletionBatcher<int>(onFlush: flushed.add);
    for (var i = 0; i < 26; i++) {
      batcher.add(i);
    }
    // Nothing flushes synchronously — the batch waits for the frame.
    expect(flushed, isEmpty);
  });

  testWidgets('adds spread across frames flush once per frame', (tester) async {
    await tester.pumpWidget(const SizedBox());
    final flushed = <List<int>>[];
    final batcher = EpgCompletionBatcher<int>(onFlush: flushed.add);
    await tester.pumpWidget(Builder(
      builder: (context) {
        batcher.add(1);
        batcher.add(2);
        return const SizedBox();
      },
    ));
    await tester.pumpWidget(Builder(
      builder: (context) {
        batcher.add(3);
        return const SizedBox();
      },
    ));
    expect(flushed, [
      [1, 2],
      [3],
    ]);
  });

  testWidgets('dispose drops the pending batch and ignores later adds', (tester) async {
    await tester.pumpWidget(const SizedBox());
    final flushed = <List<int>>[];
    final batcher = EpgCompletionBatcher<int>(onFlush: flushed.add);
    // Add during the build (so a flush is scheduled for end of frame),
    // then dispose before the frame ends — the flush must be dropped.
    await tester.pumpWidget(Builder(
      builder: (context) {
        batcher.add(1);
        batcher.dispose();
        batcher.add(2); // ignored: already disposed
        return const SizedBox();
      },
    ));
    expect(flushed, isEmpty);
  });
}
