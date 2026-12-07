// Failing-first tests for 1.6.58 F8 (issue #49, Track B) — the
// endpoint race is capped and waved, and failure logging is coalesced.
//
// #49's resume ran the full 54-endpoint race in lockstep: every
// candidate probed at once, every failure logged, the platform thread
// starved behind it. The race now probes in waves of 8, bounded by the
// 6.5 s per-server cap, stops after the first winning wave, and logs
// per-candidate failures at debug with ONE summary warning per race.
import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plezy/utils/app_logger.dart';
import 'package:plezy/utils/endpoint_race.dart';
import 'package:plezy/utils/log_redaction_manager.dart';

typedef _Result = ({String url, bool ok});

void main() {
  setUp(() {
    MemoryLogOutput.clearLogs();
    LogRedactionManager.clearTrackedValues();
    setLoggerLevel(true);
  });
  tearDown(() {
    MemoryLogOutput.clearLogs();
    LogRedactionManager.clearTrackedValues();
  });

  Stream<EndpointRaceSelection<String, _Result>> race({
    required List<String> candidates,
    String? preferred,
    int Function(String url)? tierOf,
    required Future<_Result> Function(String url) probe,
    Future<_Result> Function(String url)? measure,
    String? Function(Map<String, _Result> results)? selectBest,
    Map<String, Object?> Function(String candidate, _Result result)? failureLogFields,
  }) {
    return raceEndpointCandidates<String, _Result>(
      label: 'test',
      candidates: candidates,
      urlOf: (c) => c,
      preferredUrl: preferred,
      tierOf: tierOf,
      failureLogFields: failureLogFields,
      probe: (c, _) => probe(c),
      measure: measure ?? (c) async => (url: c, ok: false),
      isSuccess: (r) => r.ok,
      selectBestCandidate: selectBest ?? (results) => results.keys.first,
      preferredTimeout: const Duration(milliseconds: 500),
      preferredHeadStart: const Duration(milliseconds: 60),
      raceTimeout: const Duration(milliseconds: 500),
    );
  }

  test('twenty candidates race in waves of 8 and stop after the winning wave', () {
    fakeAsync((async) {
      final candidates = List<String>.generate(20, (i) => 'c$i');
      final probeCounts = <String, int>{};
      final gates = <String, Completer<_Result>>{};
      final selections = <EndpointRaceSelection<String, _Result>>[];

      race(
        candidates: candidates,
        probe: (url) {
          probeCounts[url] = (probeCounts[url] ?? 0) + 1;
          final gate = Completer<_Result>();
          gates[url] = gate;
          return gate.future;
        },
      ).listen(selections.add);
      async.flushMicrotasks();

      // Wave 1 only: the first 8 candidates probe; the rest wait.
      expect(probeCounts.keys.toSet(), {'c0', 'c1', 'c2', 'c3', 'c4', 'c5', 'c6', 'c7'});
      expect(probeCounts.containsKey('c8'), isFalse);

      // Wave 1 drains with no success — wave 2 starts, wave 3 does not.
      for (var i = 0; i < 8; i++) {
        gates['c$i']!.complete((url: 'c$i', ok: false));
      }
      async.flushMicrotasks();
      expect(probeCounts.keys.toSet(), {'c0', 'c1', 'c2', 'c3', 'c4', 'c5', 'c6', 'c7', 'c8', 'c9', 'c10', 'c11', 'c12', 'c13', 'c14', 'c15'});
      expect(probeCounts.containsKey('c16'), isFalse);

      // Wave 2 wins on c14 — wave 3 never probes.
      gates['c14']!.complete((url: 'c14', ok: true));
      async.flushMicrotasks();

      expect(selections, hasLength(1));
      expect(selections.first.candidate, 'c14');
      expect(probeCounts.containsKey('c16'), isFalse, reason: 'the race stops after the first winning wave');
      expect(probeCounts.containsKey('c19'), isFalse);
    });
  });

  test('a failed race logs one summary warning, not one warning per candidate', () async {
    final selections = await race(
      candidates: const ['a', 'b', 'c'],
      probe: (url) async => (url: url, ok: false),
    ).toList();
    expect(selections, isEmpty);

    final entries = MemoryLogOutput.getLogs();
    final summaryWarnings = entries.where(
      (e) => e.level.name == 'warning' && e.message.contains('candidate failures'),
    );
    expect(summaryWarnings, hasLength(1), reason: 'one summary warning per race, however many candidates failed');
    final summary = summaryWarnings.single;
    expect(summary.error.toString(), contains('candidateCount'));
    expect(summary.error.toString(), contains('failuresByType'));
    final failureWarnings = entries.where(
      (e) => e.level.name == 'warning' && e.message.contains('endpoint race') && !e.message.contains('candidate failures'),
    );
    expect(failureWarnings, isEmpty, reason: 'per-candidate failures must not each warn');
  });
}
