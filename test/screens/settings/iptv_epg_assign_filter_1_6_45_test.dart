// 1.6.45 F2 — the Assign picker's filter precomputes normalized
// keys once (S6 typing lag: every keystroke re-normalized every
// entry's id + display names).
//
// Written failing-first against the 1.6.45 base (6aa1e19cc):
// `EpgAssignFilter` does not exist on base, so this file fails to
// LOAD there — that load failure IS the failing-first evidence.
// On the fix it proves filtering costs one normalization per
// keystroke (the query), not one per entry.
//
// No live panel use — the fixture is invented.

import 'package:flutter_test/flutter_test.dart';
import 'package:plezy/media/iptv_live_tv.dart';
import 'package:plezy/screens/settings/iptv_epg_assign_screen.dart';
import 'package:plezy/services/iptv/iptv_epg_sources.dart';

List<IptvEpgFeedChannel> _hboEntries() => const [
  IptvEpgFeedChannel(sourceId: 'provider', sourceName: 'Provider', xmltvId: 'hbo.pl', programCount: 12, displayNames: ['HBO Polska']),
  IptvEpgFeedChannel(sourceId: 'provider', sourceName: 'Provider', xmltvId: 'hbo.de', programCount: 9, displayNames: ['HBO Deutschland']),
  IptvEpgFeedChannel(sourceId: 'provider', sourceName: 'Provider', xmltvId: 'hbo.us', programCount: 44, displayNames: ['HBO']),
  IptvEpgFeedChannel(sourceId: 'provider', sourceName: 'Provider', xmltvId: 'hbo-east.us', programCount: 38, displayNames: ['HBO East']),
  IptvEpgFeedChannel(sourceId: 'provider', sourceName: 'Provider', xmltvId: 'hbo.fr', programCount: 11, displayNames: ['HBO France']),
  IptvEpgFeedChannel(sourceId: 'provider', sourceName: 'Provider', xmltvId: 'hbo.nl', programCount: 8, displayNames: ['HBO Nederland']),
  IptvEpgFeedChannel(sourceId: 'provider', sourceName: 'Provider', xmltvId: 'hbo.au', programCount: 10, displayNames: ['HBO Australia']),
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('filtering costs one normalization per keystroke, not one per entry', () {
    var normalizeCalls = 0;
    String countingNormalize(String s) {
      normalizeCalls++;
      return normalizeEpgChannelName(s);
    }

    final filter = EpgAssignFilter(_hboEntries(), normalize: countingNormalize);
    // Building the filter normalizes each entry's id + display names
    // once — that is the whole normalization budget.
    final afterBuild = normalizeCalls;
    expect(afterBuild, greaterThan(0));

    expect(filter.filter('hbo').map((e) => e.xmltvId).toList(), hasLength(7));
    expect(filter.filter('polska').map((e) => e.xmltvId).toList(), ['hbo.pl']);
    expect(filter.filter('east').map((e) => e.xmltvId).toList(), ['hbo-east.us']);
    expect(filter.filter('zzz'), isEmpty);
    // Four filter calls, four more normalizations — one per query.
    // On the unfixed screen each keystroke re-normalized every entry
    // (7 entries x 2 strings = 14 calls per keystroke).
    expect(normalizeCalls - afterBuild, 4);
  });

  test('an empty query returns the entries in ranked order', () {
    final filter = EpgAssignFilter(_hboEntries());
    expect(filter.filter('').map((e) => e.xmltvId).toList(), _hboEntries().map((e) => e.xmltvId).toList());
    expect(filter.filter('   ').map((e) => e.xmltvId).toList(), hasLength(7));
  });
}
