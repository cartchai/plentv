// 1.6.45 F1 — Assign EPG ranking: score once, sort by the precomputed
// tuple, build off the UI thread (#23: opening Assign EPG froze the app
// twice, deterministically, on the Streamer).
//
// Written failing-first against the 1.6.45 base (6aa1e19cc):
// - The order tests pass on base AND fix (the fix must not change the
//   order — the reference oracle below IS the pre-1.6.45 logic, copied
//   verbatim, so any reordering is caught at Trex scale, not just on
//   the small fixtures).
// - The wall-time test FAILS on base (the unfixed ranking re-scores
//   every candidate inside the sort comparator — O(n log n) scorings,
//   each allocating strings and sets — and takes seconds at Trex
//   scale) and passes on the fix (score once, sort by tuple).
//
// No live panel use — every fixture is invented. No streams are
// ever opened.

import 'package:flutter_test/flutter_test.dart';
import 'package:plezy/media/iptv_live_tv.dart';
import 'package:plezy/services/iptv/iptv_epg_sources.dart';

/// The pre-1.6.45 ranking, copied verbatim from
/// `rankEpgFeedChannels` — the order oracle. The fix must produce
/// exactly this order on every input; the only change allowed is
/// HOW the scores are computed (once per candidate, not per
/// comparison).
List<IptvEpgFeedChannel> _referenceRankEpgFeedChannels({
  required List<IptvEpgFeedChannel> entries,
  required String channelName,
  String? channelEpgId,
  String? channelTvgId,
}) {
  final channelCountry =
      epgChannelCountry(channelName) ??
      epgFeedIdCountry(channelEpgId ?? '') ??
      epgFeedIdCountry(channelTvgId ?? '');
  final homeCountry = channelCountry ?? 'us';
  final nameWords = epgChannelNameWords(channelName).toSet();
  int idScore(IptvEpgFeedChannel entry) {
    final entryId = entry.xmltvId.toLowerCase();
    for (final id in [channelEpgId, channelTvgId]) {
      if (id == null || id.isEmpty) continue;
      final lower = id.toLowerCase();
      if (entryId == lower) return 2;
      if (_sharedPrefixLength(entryId, lower) >= 3) return 1;
    }
    return 0;
  }

  int regionScore(IptvEpgFeedChannel entry) {
    final countries = epgFeedChannelCountries(entry.xmltvId, entry.displayNames);
    if (countries.isEmpty) return 0;
    return countries.contains(homeCountry) ? 1 : -1;
  }

  int nameScore(IptvEpgFeedChannel entry) {
    final words = <String>{};
    for (final name in entry.displayNames) {
      words.addAll(epgChannelNameWords(name));
    }
    words.addAll(epgChannelNameWords(entry.xmltvId));
    return words.intersection(nameWords).where((w) => w.length >= 2 && int.tryParse(w) == null).length;
  }

  final ranked = entries.toList(growable: false);
  ranked.sort((a, b) {
    final id = idScore(b).compareTo(idScore(a));
    if (id != 0) return id;
    final region = regionScore(b).compareTo(regionScore(a));
    if (region != 0) return region;
    final name = nameScore(b).compareTo(nameScore(a));
    if (name != 0) return name;
    return a.xmltvId.toLowerCase().compareTo(b.xmltvId.toLowerCase());
  });
  return ranked;
}

/// The shared-prefix length of two lowercased ids, in code units —
/// inlined here because the production helper is private.
int _sharedPrefixLength(String a, String b) {
  var shared = 0;
  final length = a.length < b.length ? a.length : b.length;
  while (shared < length && a.codeUnitAt(shared) == b.codeUnitAt(shared)) {
    shared++;
  }
  return shared;
}

/// The #23 case, invented ids shaped like the real one: Assign opened
/// for a bare HBO (no tvg-id — the guesser had matched a Polish HBO
/// feed, so its listings came back in Polish). The US national entries
/// must sit above the Polish one.
List<IptvEpgFeedChannel> _polishHboEntries() => const [
  IptvEpgFeedChannel(sourceId: 'provider', sourceName: 'Provider', xmltvId: 'hbo.pl', programCount: 12, displayNames: ['HBO Polska']),
  IptvEpgFeedChannel(sourceId: 'provider', sourceName: 'Provider', xmltvId: 'hbo.de', programCount: 9, displayNames: ['HBO Deutschland']),
  IptvEpgFeedChannel(sourceId: 'provider', sourceName: 'Provider', xmltvId: 'hbo.us', programCount: 44, displayNames: ['HBO']),
  IptvEpgFeedChannel(sourceId: 'provider', sourceName: 'Provider', xmltvId: 'hbo-east.us', programCount: 38, displayNames: ['HBO East']),
  IptvEpgFeedChannel(sourceId: 'provider', sourceName: 'Provider', xmltvId: 'hbo.fr', programCount: 11, displayNames: ['HBO France']),
  IptvEpgFeedChannel(sourceId: 'provider', sourceName: 'Provider', xmltvId: 'hbo.nl', programCount: 8, displayNames: ['HBO Nederland']),
  IptvEpgFeedChannel(sourceId: 'provider', sourceName: 'Provider', xmltvId: 'hbo.au', programCount: 10, displayNames: ['HBO Australia']),
];

/// Trex scale: 55,205 feed entries (the panel's live-channel count),
/// mostly fillers with HBO variants mixed through.
List<IptvEpgFeedChannel> _trexScaleEntries() {
  const suffixes = ['us', 'pl', 'de', 'fr', 'nl', 'ca', 'au', 'il', 'mx', 'br'];
  final entries = <IptvEpgFeedChannel>[];
  for (var i = 0; i < 55000; i++) {
    final suffix = suffixes[i % suffixes.length];
    entries.add(
      IptvEpgFeedChannel(
        sourceId: 'provider',
        sourceName: 'Provider',
        xmltvId: 'filler$i.$suffix',
        programCount: 10,
        displayNames: ['Filler Channel $i'],
      ),
    );
  }
  for (var i = 0; i < 205; i++) {
    final suffix = suffixes[i % suffixes.length];
    entries.add(
      IptvEpgFeedChannel(
        sourceId: 'provider',
        sourceName: 'Provider',
        xmltvId: 'hbo$i.$suffix',
        programCount: 10,
        displayNames: i.isEven ? ['HBO $i'] : ['HBO Polska $i'],
      ),
    );
  }
  return entries;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('rankEpgFeedChannels — 1.6.45 F1 (issue #23)', () {
    test('Polish HBO sits below the region-correct US entries', () {
      final ids = rankEpgFeedChannels(entries: _polishHboEntries(), channelName: 'HBO')
          .map((e) => e.xmltvId)
          .toList();
      // The US national entries (region +1) top the list.
      expect(ids.take(2).toSet(), {'hbo.us', 'hbo-east.us'});
      // The Polish pick — the one the guesser had landed on — sits
      // below every US entry, not at the top.
      expect(ids.indexOf('hbo.pl'), greaterThan(ids.indexOf('hbo.us')));
      expect(ids.indexOf('hbo.pl'), greaterThan(ids.indexOf('hbo-east.us')));
      // And the fixed order is the reference order on this fixture.
      final reference = _referenceRankEpgFeedChannels(entries: _polishHboEntries(), channelName: 'HBO')
          .map((e) => e.xmltvId)
          .toList();
      expect(ids, reference);
    });

    test('Trex-scale order is identical to the reference ranking', () {
      final entries = _trexScaleEntries();
      final fixed = rankEpgFeedChannels(entries: entries, channelName: 'HBO')
          .map((e) => e.xmltvId)
          .toList();
      final reference = _referenceRankEpgFeedChannels(entries: entries, channelName: 'HBO')
          .map((e) => e.xmltvId)
          .toList();
      expect(fixed, reference);
      expect(fixed.length, 55205);
    });

    test('Trex-scale ranking fits the wall-time budget', () {
      final entries = _trexScaleEntries();
      // Warm the VM's caches with a throwaway run so the timed run
      // measures the ranking, not first-call JIT.
      rankEpgFeedChannels(entries: entries, channelName: 'HBO');
      final watch = Stopwatch()..start();
      rankEpgFeedChannels(entries: entries, channelName: 'HBO');
      watch.stop();
      // Calibrated from the failing-first runs: the unfixed ranking
      // takes ~32 s at this scale on this VM (O(n log n) scorings
      // inside the comparator — a guaranteed ANR); the fixed ranking
      // scores once and sorts by tuple in ~1.1 s. The budget is
      // 1/10th of the unfixed time (3,000 ms, rounded down from
      // ~3.2 s) with margin for VM load — the 2,000 ms budget flaked
      // at 2,065 ms in a loaded 6-file run while passing standalone.
      expect(
        watch.elapsedMilliseconds,
        lessThan(3000),
        reason: 'Trex-scale ranking took ${watch.elapsedMilliseconds} ms — the unfixed ranking takes ~32 s',
      );
    });
  });
}
