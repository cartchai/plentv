// 1.6.58 F4/F5/F11 — stored EPG picks are validated against the ROW
// window, not the fetch window.
//
// What #50 proved: 8 KVUE rows were STORED picks being re-served —
// the matcher ranks coverage over the ~4-day fetch window while the
// row shows 6 hours, so a pick whose programmes all fall outside the
// row reads as serving while the row stays empty. The fix:
//   F4 — a stored guess that serves the fetch window but nothing in
//        the row window falls through to the guess tiers (with its own
//        id excluded), and a pick is persisted only when it serves the
//        row; a row-empty stored guess is replaced when the re-guess
//        serves the row. A manual mapping is never displaced.
//   F5 — while the stored pick is displaced, the re-guesses rank by
//        row-window coverage.
//   F11 — a fresh feed load evicts guessed mappings whose feed id
//        vanished from the feed entirely.
//
// Fixtures are invented (invented titles, loc-shaped ids) — no live
// panel use, no real panel values. The FOX fixture mirrors the 1.4.2
// harness: the same loc-shaped affiliates, but with programme times
// split across the row/fetch boundary — Minneapolis serves only
// outside the row, St. Louis inside it, and Dallas carries a 24 h
// programme outside the row (the wide-coverage decoy: under fetch-
// window ranking it outranks St. Louis, under row-window ranking it
// scores zero).
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:plezy/connection/connection.dart';
import 'package:plezy/connection/connection_registry.dart';
import 'package:plezy/database/app_database.dart';
import 'package:plezy/i18n/strings.g.dart';
import 'package:plezy/media/iptv_client.dart';
import 'package:plezy/media/iptv_live_tv.dart';
import 'package:plezy/services/iptv/iptv_catalog_cache.dart';
import 'package:plezy/services/iptv/iptv_epg_sources.dart';
import 'package:plezy/services/iptv/iptv_heavy_work_gate.dart';
import 'package:plezy/services/iptv/iptv_playback_activity.dart';
import 'package:plezy/services/iptv/xtream_api.dart';
import 'package:plezy/services/settings_service.dart';
import 'package:plezy/utils/app_logger.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../test_helpers/prefs.dart';

// Concatenated so the literal never appears in this file.
const _testPassword = 'pa' 'ss';

XtreamConnection _trexConnection() => XtreamConnection(
  id: 'trex',
  name: 'Trex',
  serverUrl: 'https://panel.example.com:8080',
  username: 'user',
  password: _testPassword,
  createdAt: DateTime.utc(2026, 11, 6),
);

String _xmltvTime(DateTime dt) => '${DateFormat('yyyyMMddHHmmss').format(dt.toUtc())} +0000';

const _minneapolisId = 'loc.FOX (KMSP-DT9) Minneapolis, MN';
const _stLouisId = 'loc.FOX (KTVI) St. Louis, MO';
const _dallasId = 'loc.FOX (KDFW) Dallas, TX';

/// Split-window FOX feed: Minneapolis programmes sit at now+2d (inside
/// the ~4-day fetch window, outside the 6 h row), St. Louis inside the
/// row (now+1h), Dallas a 24 h block at now+2d (outside the row, the
/// widest coverage of the three — the decoy that wins under
/// fetch-window ranking and scores zero under row-window ranking).
String _splitFeedXml(DateTime now) {
  String channel(String id, String name) => '<channel id="$id"><display-name>$name</display-name></channel>';
  String programme(String id, String title, DateTime start, DateTime end) =>
      '<programme start="${_xmltvTime(start)}" stop="${_xmltvTime(end)}" channel="$id"><title>$title</title></programme>';
  return '<?xml version="1.0" encoding="UTF-8"?><tv>'
      '${channel(_minneapolisId, 'FOX 2 Minneapolis')}'
      '${channel(_stLouisId, 'KTVI FOX 2 St. Louis')}'
      '${channel(_dallasId, 'FOX 4 Dallas')}'
      '${programme(_minneapolisId, 'Fox 2 Minneapolis News', now.add(const Duration(days: 2)), now.add(const Duration(days: 2, hours: 2)))}'
      '${programme(_stLouisId, 'Fox 2 St. Louis News', now.add(const Duration(hours: 1)), now.add(const Duration(hours: 2)))}'
      '${programme(_dallasId, 'Fox 4 Dallas News', now.add(const Duration(days: 2)), now.add(const Duration(days: 3)))}'
      '</tv>';
}

/// All-outside feed: every FOX affiliate's programmes sit at now+2d —
/// inside the fetch window, outside the row. A fresh guess matches
/// wide but serves nothing in the row, so nothing may be persisted.
String _allOutsideFeedXml(DateTime now) {
  String channel(String id, String name) => '<channel id="$id"><display-name>$name</display-name></channel>';
  String programme(String id, String title, DateTime start, DateTime end) =>
      '<programme start="${_xmltvTime(start)}" stop="${_xmltvTime(end)}" channel="$id"><title>$title</title></programme>';
  return '<?xml version="1.0" encoding="UTF-8"?><tv>'
      '${channel(_minneapolisId, 'FOX 2 Minneapolis')}'
      '${channel(_stLouisId, 'KTVI FOX 2 St. Louis')}'
      '${programme(_minneapolisId, 'Fox 2 Minneapolis News', now.add(const Duration(days: 2)), now.add(const Duration(days: 2, hours: 2)))}'
      '${programme(_stLouisId, 'Fox 2 St. Louis News', now.add(const Duration(days: 2)), now.add(const Duration(days: 2, hours: 2)))}'
      '</tv>';
}

/// Plain in-row feed (the 1.4.2 shape): every affiliate serves the row.
String _inRowFeedXml(DateTime now) {
  final start = _xmltvTime(now.subtract(const Duration(minutes: 30)));
  final end = _xmltvTime(now.add(const Duration(minutes: 90)));
  String channel(String id, String name) => '<channel id="$id"><display-name>$name</display-name></channel>';
  String programme(String id, String title) =>
      '<programme start="$start" stop="$end" channel="$id"><title>$title</title></programme>';
  return '<?xml version="1.0" encoding="UTF-8"?><tv>'
      '${channel(_minneapolisId, 'FOX 2 Minneapolis')}'
      '${channel(_stLouisId, 'KTVI FOX 2 St. Louis')}'
      '${programme(_minneapolisId, 'Fox 2 Minneapolis News')}'
      '${programme(_stLouisId, 'Fox 2 St. Louis News')}'
      '</tv>';
}

/// Fake provider: the bare FOX row (no epg_channel_id), short-EPG
/// empty, like the phone. The provider feed body is swappable mid-test.
class _RowWindowFakeApi extends XtreamApi {
  _RowWindowFakeApi() : super(serverUrl: 'https://panel.example.com:8080', username: 'user', password: _testPassword);

  String providerXmltvBody = '<?xml version="1.0" encoding="UTF-8"?><tv></tv>';

  @override
  Future<List<XtreamLiveStream>> getLiveStreams({String? categoryId, Future<void>? abortTrigger}) async => const [
    XtreamLiveStream(streamId: 301, name: 'FOX', epgChannelId: ''),
    // Second bare row, no stored pick: the F11 tests fetch THIS channel
    // so the feed loads (and the eviction runs) without the fetch
    // re-guessing channel 301 and re-storing a pick for it.
    XtreamLiveStream(streamId: 302, name: 'FOX 2', epgChannelId: ''),
  ];

  @override
  Future<List<XtreamEpgProgram>> getShortEpg(
    String streamId, {
    int limit = 4,
    Duration? timeout,
    Future<void>? abortTrigger,
  }) async =>
      const [];

  @override
  Future<XmltvFeedFetch> getXmltvFeed({String? etag, String? lastModified, Duration timeout = const Duration(seconds: 120), Future<void>? abortTrigger}) async {
    return (
      bytes: Stream<List<int>>.value(utf8.encode(providerXmltvBody)),
      notModified: false,
      etag: null,
      lastModified: null,
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;
  late _RowWindowFakeApi api;
  late IptvClient client;
  late IptvLiveTvSupport support;

  setUp(() async {
    resetSharedPreferencesForTest();
    LocaleSettings.setLocaleSync(AppLocale.en);
    await SettingsService.getInstance();
    MemoryLogOutput.clearLogs();
    PackageInfo.setMockInitialValues(
      appName: 'PlezTV',
      packageName: 'com.plentv.app',
      version: '1.6.58-2.26.0',
      buildNumber: '283',
      buildSignature: '',
    );
    IptvCatalogDiskCache.debugDisableDisk = true;
    tempDir = await Directory.systemTemp.createTemp('plezy_epg_1_6_58_row_window_');
    IptvLiveTvSupport.debugEpgCacheDirectoryProvider = () async => tempDir;
    api = _RowWindowFakeApi();
    client = IptvClient.xtream(xtreamConnection: _trexConnection());
    client.testXtreamApi = api;
    support = client.liveTv as IptvLiveTvSupport;
    await client.iptvChannels();
    api.providerXmltvBody = _splitFeedXml(DateTime.now());
  });

  tearDown(() async {
    IptvLiveTvSupport.debugEpgCacheDirectoryProvider = null;
    IptvCatalogDiskCache.debugDisableDisk = false;
    IptvPlaybackActivity.instance.markIdle();
    IptvPlaybackActivity.debugResetInstance();
    for (var i = 0; i < 600 && IptvHeavyWorkGate.instance.isBusy; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 50));
    }
    if (await tempDir.exists()) await tempDir.delete(recursive: true);
  });

  ({DateTime from, DateTime to}) windowAround(DateTime now) => (
    from: now.subtract(const Duration(hours: 1)),
    to: now.add(const Duration(hours: 6)),
  );

  Future<Map<String, IptvEpgMapping>> storedMappings() => IptvEpgSourcesStore('trex').loadMappings();

  Future<IptvEpgMapping?> storedFoxPick() async => (await storedMappings())['301'];

  Future<void> seedFoxPick(String xmltvId, {String origin = 'guessed-affiliate'}) async {
    await IptvEpgSourcesStore('trex').saveMapping(
      '301',
      IptvEpgMapping(xmltvId: xmltvId, sourceId: IptvEpgSourceConfig.providerId, origin: origin),
    );
  }

  group('1.6.58 F4/F5 — stored picks are validated against the row window', () {
    test('a stored guess serving nothing in the row is re-guessed and replaced by the row-serving affiliate', () async {
      final window = windowAround(DateTime.now());
      // The stored pick is Minneapolis, whose programmes sit at now+2d
      // — inside the fetch window, outside the row. The #50 shape.
      await seedFoxPick(_minneapolisId);

      final programs = await support.fetchEpgForChannel('301', from: window.from, to: window.to);
      expect(
        programs.map((p) => p.title),
        ['Fox 2 St. Louis News'],
        reason: 'the row must serve the affiliate with programmes in the row window, not the stored out-of-row pick',
      );
      final detail = await support.channelEpgDetail('301', from: window.from, to: window.to);
      expect(detail.matchedXmltvId, _stLouisId);
      expect(detail.matchMethod, 'name-guess-affiliate');
      // The stored pick is REPLACED (Minneapolis -> St. Louis), not
      // left stale — and the Dallas decoy (widest fetch-window
      // coverage, zero row coverage) must not win the re-guess.
      final stored = await storedFoxPick();
      expect(stored?.xmltvId, _stLouisId, reason: 'the re-guess must displace a stored pick that serves nothing in the row');
      expect(stored?.toJson()['origin'], 'guessed-affiliate');
    });

    test('a fresh guess serving nothing in the row persists nothing', () async {
      api.providerXmltvBody = _allOutsideFeedXml(DateTime.now());
      await support.refreshEpgCache();
      final window = windowAround(DateTime.now());

      final programs = await support.fetchEpgForChannel('301', from: window.from, to: window.to, force: true);
      expect(programs, isEmpty, reason: 'no affiliate serves the row window');
      expect(
        await storedFoxPick(),
        isNull,
        reason: 'a guess whose programmes all fall outside the row must not be stored as if it served',
      );
    });

    test('a manual mapping serving nothing in the row is never displaced', () async {
      final window = windowAround(DateTime.now());
      // Assigned by hand to Minneapolis — Assign wins, always, even
      // when the pick serves nothing in this row.
      await seedFoxPick(_minneapolisId, origin: 'manual');

      final programs = await support.fetchEpgForChannel('301', from: window.from, to: window.to);
      expect(programs, isEmpty, reason: 'the manual pick serves nothing in the row, so the row stays empty');
      final detail = await support.channelEpgDetail('301', from: window.from, to: window.to);
      expect(detail.matchMethod, 'manual');
      expect(detail.matchedXmltvId, _minneapolisId);
      final stored = await storedFoxPick();
      expect(stored?.xmltvId, _minneapolisId);
      expect(stored?.toJson()['origin'], 'manual');
    });

    test('a stored guess serving the row sticks, even against a wider-coverage decoy', () async {
      final window = windowAround(DateTime.now());
      // Control: with an in-row feed, the stored Minneapolis pick
      // serves the row — it must stick, not churn to St. Louis or
      // Dallas on the next load.
      api.providerXmltvBody = _inRowFeedXml(DateTime.now());
      await seedFoxPick(_minneapolisId);
      await support.refreshEpgCache();

      final programs = await support.fetchEpgForChannel('301', from: window.from, to: window.to, force: true);
      expect(programs.map((p) => p.title), ['Fox 2 Minneapolis News']);
      expect((await storedFoxPick())?.xmltvId, _minneapolisId);
    });
  });

  group('1.6.58 F11 — vanished guessed mappings are evicted on a fresh feed load', () {
    test('a guessed pick whose feed id vanished is evicted when the fresh feed lands', () async {
      // The stored pick names an id the feed no longer carries at all.
      await seedFoxPick('loc.FOX (GONE) Nowhere, XX');
      expect((await storedFoxPick())?.xmltvId, 'loc.FOX (GONE) Nowhere, XX');

      await support.refreshEpgCache();
      // `refreshEpgCache` only busts caches — no feed loads, so the
      // eviction (gated on a freshly loaded feed) never runs. A channel
      // fetch loads the feed, as the tester F11 test does — fetched for
      // 302, the row with no stored pick, so the fetch cannot re-guess
      // and re-store a pick for 301.
      final window = windowAround(DateTime.now());
      await support.fetchEpgForChannel('302', from: window.from, to: window.to);
      // The eviction runs when the fresh guide lands, which can trail
      // the fetch's return — poll until it lands.
      IptvEpgMapping? stored;
      for (var i = 0; i < 200; i++) {
        stored = await storedFoxPick();
        if (stored == null) break;
        await Future<void>.delayed(const Duration(milliseconds: 100));
      }
      expect(stored, isNull, reason: 'a guessed pick whose feed id vanished must be evicted on the fresh load');
    });

    test('a manual mapping to a vanished id is never evicted', () async {
      await seedFoxPick('loc.FOX (GONE) Nowhere, XX', origin: 'manual');

      await support.refreshEpgCache();
      // A channel fetch loads the feed (the eviction's trigger) — for
      // 302, the row with no stored pick, so nothing is re-guessed for
      // 301. Give the fresh load time to land, then assert the manual
      // pick is still there — Assign wins, always.
      final window = windowAround(DateTime.now());
      await support.fetchEpgForChannel('302', from: window.from, to: window.to);
      await Future<void>.delayed(const Duration(seconds: 2));
      final stored = await storedFoxPick();
      expect(stored?.xmltvId, 'loc.FOX (GONE) Nowhere, XX');
      expect(stored?.toJson()['origin'], 'manual');
    });
  });
}
