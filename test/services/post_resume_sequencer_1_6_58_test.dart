// Unit tests for 1.6.58 F10 (issue #49, Track B) — the post-resume
// fan-in, phased.
//
// #49's resume fired ~8 triggers in one synchronized burst (player
// reload, stale-content refresh, Discover pass, the 54-probe race, 54
// sync log writes) 14.5 s after a 2.5-hour background trip. The fan-in
// now runs as explicit phases after the first resumed frame — health,
// reconnect, re-optimize, then the index sync — each step yielding to
// the event loop before the next starts, with a watchdog note per
// phase, so the resumed frame is never starved behind the next probe
// and the next freeze's log names where the resume stopped.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:plezy/services/post_resume_sequencer.dart';

void main() {
  test('the phases run in order with a note per phase', () async {
    final events = <String>[];
    final sequencer = PostResumeSequencer(
      note: (label) => events.add('note:$label'),
      checkServerHealth: () async => events.add('health'),
      reconnectOfflineServers: () async => events.add('reconnect'),
      reoptimizeDemotedServers: () async => events.add('probe'),
      ensureIptvSearchIndexesSynced: () async => events.add('indexes'),
    );

    await sequencer.run(includeIndexes: true);

    expect(events, [
      'health',
      'note:resume:health-done',
      'reconnect',
      'note:resume:reconnect-done',
      'probe',
      'note:resume:probe-done',
      'indexes',
      'note:resume:indexes-done',
    ]);
  });

  test('a plain focus regain skips the index sync', () async {
    final events = <String>[];
    final sequencer = PostResumeSequencer(
      note: (label) => events.add('note:$label'),
      checkServerHealth: () async => events.add('health'),
      reconnectOfflineServers: () async => events.add('reconnect'),
      reoptimizeDemotedServers: () async => events.add('probe'),
      ensureIptvSearchIndexesSynced: () async => events.add('indexes'),
    );

    await sequencer.run(includeIndexes: false);

    expect(events, [
      'health',
      'note:resume:health-done',
      'reconnect',
      'note:resume:reconnect-done',
      'probe',
      'note:resume:probe-done',
    ]);
  });

  test('each phase yields to the event loop before the next starts', () async {
    // A zero-delay timer scheduled inside the health step must fire
    // between the health-done note and the reconnect step — that only
    // happens when run() awaits a yield between phases, so the resumed
    // frame (and any other queued work) is never starved behind the
    // next probe.
    final events = <String>[];
    final sequencer = PostResumeSequencer(
      note: (label) => events.add('note:$label'),
      checkServerHealth: () async {
        events.add('health');
        unawaited(Future.delayed(Duration.zero, () => events.add('yielded')));
      },
      reconnectOfflineServers: () async => events.add('reconnect'),
      reoptimizeDemotedServers: () async => events.add('probe'),
      ensureIptvSearchIndexesSynced: () async => events.add('indexes'),
    );

    await sequencer.run(includeIndexes: true);

    expect(events.indexOf('yielded'), greaterThan(events.indexOf('note:resume:health-done')));
    expect(events.indexOf('yielded'), lessThan(events.indexOf('reconnect')));
  });
}
