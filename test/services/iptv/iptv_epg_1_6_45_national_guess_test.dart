// 1.6.45 — NATIONAL-FEED GUESS (tier 5.5-national).
//
// The 2026-11-29 log showed the bare network rows (ABC, FOX, NBC,
// CBS, PBS, A&E, adult swim) filling from one town's local affiliate
// — or staying empty — while the national feed entry ('US-ABC (US) -
// Eastern Feed') sat in the same feed with a full primetime lineup.
// Two defects, both in lib/media/iptv_live_tv.dart:
//   D1: the tier 5.5 affiliate guess can only ever pick a local
//       affiliate, never the national feed (its gate requires
//       affiliate-shaped candidates; the national entry is unshaped
//       and shares exactly one word with a bare row, so it is thrown
//       out).
//   D2: the pick ignores coverage — only "any programme overlapping
//       the window" is checked, so a local with one stray late
//       programme ties a national feed with a full lineup and
//       first-sorted wins.
//
// The fix: a new tier 5.5-national before the affiliate guess (now
// 5.6), ranking by coverage first (most 30-minute slots of the
// window covered, from the slot bitmap), and coverage ranking inside
// the affiliate guess too. The pick is recorded as
// 'name-guess-national' and persists under the 1.4.2 stickiness
// rules (origin 'guessed-national'; manual never overwritten).
//
// No live panel use — every test serves a scripted feed from a fake
// Xtream API (panel.example.com). No streams are ever opened.
//
// Failing-first on the 1.6.45 Fire Stick base (91a042d85): T1, T2,
// T4, T5, T6, T7 and T8 fail by assertion — on base the bare rows
// fill from a local affiliate (or stay empty) and the method reads
// 'name-guess-affiliate'. T3, T10, T12 and T13 are guards and pass
// on base too. T9 (the Reload tally) lives in its own file,
// iptv_epg_1_6_45_national_guess_reload_test.dart: it asserts
// `matchTiers.nationalGuess`, which does not exist on base, so a
// single file would fail to LOAD there and T1–T8 could not fail by
// assertion — the same split the 1.3.29 suite already uses
// (affiliate_guess_test + affiliate_guess_reload_test).

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:plezy/connection/connection.dart';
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

String _xmlEscape(String s) =>
    s.replaceAll('&', '&amp;').replaceAll('<', '&lt;').replaceAll('>', '&gt;').replaceAll('"', '&quot;');

/// One feed channel: its id, its display names, and its programmes.
typedef _FeedChannel = ({
  String id,
  List<String> displayNames,
  List<({String title, DateTime start, DateTime end})> programmes,
});

String _feedFrom(List<_FeedChannel> channels) {
  final buf = StringBuffer('<?xml version="1.0" encoding="UTF-8"?><tv>');
  for (final channel in channels) {
    buf.write('<channel id="${_xmlEscape(channel.id)}">');
    for (final name in channel.displayNames) {
      buf.write('<display-name>${_xmlEscape(name)}</display-name>');
    }
    buf.write('</channel>');
  }
  for (final channel in channels) {
    for (final programme in channel.programmes) {
      buf.write('<programme start="${_xmltvTime(programme.start)}" stop="${_xmltvTime(programme.end)}" channel="${_xmlEscape(channel.id)}">'
          '<title>${_xmlEscape(programme.title)}</title></programme>');
    }
  }
  buf.write('</tv>');
  return buf.toString();
}

/// Fake provider: scripted short-EPG listings per stream id, a scripted
/// xmltv.php feed, and a MUTABLE live-streams list.
class _NationalFakeApi extends XtreamApi {
  _NationalFakeApi() : super(serverUrl: 'https://panel.example.com:8080', username: 'user', password: _testPassword);

  final Map<String, List<XtreamEpgProgram>> scripted = {};
  String xmltvBody = '<?xml version="1.0" encoding="UTF-8"?><tv></tv>';
  List<XtreamLiveStream> liveStreams = [];

  @override
  Future<List<XtreamEpgProgram>> getShortEpg(
    String streamId, {
    int limit = 4,
    Duration? timeout,
    Future<void>? abortTrigger,
  }) async {
    return (scripted[streamId] ?? const []).take(limit).toList();
  }

  @override
  Future<XmltvFeedFetch> getXmltvFeed({String? etag, String? lastModified, Duration timeout = const Duration(seconds: 120), Future<void>? abortTrigger}) async {
    return (
      bytes: Stream<List<int>>.value(utf8.encode(xmltvBody)),
      notModified: false,
      etag: null,
      lastModified: null,
    );
  }

  @override
  Future<List<XtreamLiveStream>> getLiveStreams({String? categoryId, Future<void>? abortTrigger}) async => liveStreams;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('national-feed guess fills the bare rows (1.6.45)', () {
    late Directory tempDir;
    late _NationalFakeApi api;
    late IptvClient client;
    late IptvLiveTvSupport support;

    setUp(() async {
      resetSharedPreferencesForTest();
      LocaleSettings.setLocaleSync(AppLocale.en);
      await SettingsService.getInstance();
      MemoryLogOutput.clearLogs();
      IptvCatalogDiskCache.debugDisableDisk = true;
      tempDir = await Directory.systemTemp.createTemp('plezy_epg_1_6_45_national_');
      IptvLiveTvSupport.debugEpgCacheDirectoryProvider = () async => tempDir;
      api = _NationalFakeApi();
      client = IptvClient.xtream(xtreamConnection: _trexConnection());
      client.testXtreamApi = api;
      support = client.liveTv as IptvLiveTvSupport;
    });

    tearDown(() async {
      IptvLiveTvSupport.debugEpgCacheDirectoryProvider = null;
      IptvCatalogDiskCache.debugDisableDisk = false;
      IptvPlaybackActivity.instance.markIdle();
      IptvPlaybackActivity.debugResetInstance();
      // Never delete the temp dir under a feed parse still in flight
      // in the process-global gate — it strands the gate and the NEXT
      // test's first feed load never parses (1.4.2).
      for (var i = 0; i < 600 && IptvHeavyWorkGate.instance.isBusy; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }
      for (var attempt = 0; attempt < 2; attempt++) {
        try {
          if (await tempDir.exists()) await tempDir.delete(recursive: true);
          break;
        } on FileSystemException {
          if (attempt == 1) rethrow;
          await Future<void>.delayed(const Duration(milliseconds: 100));
        }
      }
    });

    Future<void> loadChannels() async => client.iptvChannels();

    ({DateTime from, DateTime to}) windowAround(DateTime now) => (
      from: now.subtract(const Duration(hours: 1)),
      to: now.add(const Duration(hours: 6)),
    );

    Future<Map<String, IptvEpgMapping>> storedMappings() => IptvEpgSourcesStore('trex').loadMappings();

    /// A national feed entry with a full primetime lineup across the
    /// fetch window (now-1h .. now+5h): one six-hour programme, twelve
    /// 30-minute slots covered. [network] is the bare word ('ABC');
    /// the id is the shape the real feed carries.
    _FeedChannel nationalEntry(String network, DateTime now) => (
      id: 'US-$network (US) - Eastern Feed',
      displayNames: ['US-$network (US) - Eastern Feed'],
      programmes: [
        (title: '$network National Evening', start: now.subtract(const Duration(hours: 1)), end: now.add(const Duration(hours: 5))),
      ],
    );

    /// A local affiliate with exactly one stray late programme (one
    /// 30-minute slot at now+5h): in-window, but barely — the
    /// national feed's full lineup must beat it on coverage, and on
    /// base the first-sorted local wins the tie.
    _FeedChannel strayLocal(String id, String displayName, DateTime now) => (
      id: id,
      displayNames: [displayName],
      programmes: [
        (title: '$displayName Late', start: now.add(const Duration(hours: 5)), end: now.add(const Duration(hours: 5, minutes: 30))),
      ],
    );

    /// The seven bare network rows from the 2026-11-29 log: ABC, FOX,
    /// NBC, CBS, PBS, A&E, adult swim — no epg_channel_id, short-EPG
    /// empty, like the phone.
    final sevenBareRows = const <XtreamLiveStream>[
      XtreamLiveStream(streamId: 301, name: 'ABC', epgChannelId: ''),
      XtreamLiveStream(streamId: 302, name: 'FOX', epgChannelId: ''),
      XtreamLiveStream(streamId: 303, name: 'NBC', epgChannelId: ''),
      XtreamLiveStream(streamId: 304, name: 'CBS', epgChannelId: ''),
      XtreamLiveStream(streamId: 305, name: 'PBS', epgChannelId: ''),
      XtreamLiveStream(streamId: 306, name: 'A&E', epgChannelId: ''),
      XtreamLiveStream(streamId: 307, name: 'adult swim', epgChannelId: ''),
    ];

    /// The 2026-11-29 feed shape: the seven nationals with full
    /// lineups, plus the seven locals from the log with one stray
    /// late programme each.
    List<_FeedChannel> nationalPlusStrayFeed(DateTime now) => [
      nationalEntry('ABC', now),
      nationalEntry('FOX', now),
      nationalEntry('NBC', now),
      nationalEntry('CBS', now),
      nationalEntry('PBS', now),
      nationalEntry('A&E', now),
      nationalEntry('adult swim', now),
      strayLocal('loc.ABC (KFBB) Great Falls, MT', 'ABC (KFBB) Great Falls', now),
      strayLocal('loc.Fox 5 Plus (WDCA) DC', 'Fox 5 Plus', now),
      strayLocal('loc.NBC (WTOV) Steubenville, OH', 'NBC (WTOV) Steubenville', now),
      strayLocal('loc.CBS (KBNZ) Bend, OR', 'CBS (KBNZ) Bend', now),
      strayLocal('loc.PBS (KERA) Dallas, TX', 'PBS (KERA) Dallas', now),
      strayLocal('loc.A&E (KXYZ) Boise, ID', 'A&E (KXYZ) Boise', now),
      strayLocal('loc.Adult Swim (KASW) Boise, ID', 'Adult Swim (KASW) Boise', now),
    ];

    /// Spinoffs only, no affiliates and no national feed (the 1.3.29
    /// G4 shape): the bare rows must stay empty here. 'CBS West' is
    /// the trap — a bare region word describes a regional variant,
    /// not the national feed, so it must never guess for bare CBS.
    List<_FeedChannel> spinoffOnlyFeed(DateTime now) => [
      (
        id: 'Fox.News.Channel.HD',
        displayNames: ['Fox News Channel HD'],
        programmes: [(title: 'Fox News Tonight', start: now, end: now.add(const Duration(hours: 1)))],
      ),
      (
        id: 'foxnews.us',
        displayNames: ['Fox News'],
        programmes: [(title: 'Fox News Hour', start: now, end: now.add(const Duration(hours: 1)))],
      ),
      (
        id: 'Fox.Soccer.Plus.HD',
        displayNames: ['Fox Soccer Plus HD'],
        programmes: [(title: 'Soccer Plus Live', start: now, end: now.add(const Duration(hours: 1)))],
      ),
      (
        id: 'NBC.East.Stream',
        displayNames: ['NBC East Stream'],
        programmes: [(title: 'NBC East Tonight', start: now, end: now.add(const Duration(hours: 1)))],
      ),
      (
        id: 'CBS.West',
        displayNames: ['CBS West'],
        programmes: [(title: 'CBS West Tonight', start: now, end: now.add(const Duration(hours: 1)))],
      ),
      (
        id: 'PBS.KIDS.HD',
        displayNames: ['PBS KIDS HD'],
        programmes: [(title: 'PBS Kids Hour', start: now, end: now.add(const Duration(hours: 1)))],
      ),
    ];

    test('T1 bare ABC fills from the national feed, not the local', () async {
      api.liveStreams = [
        XtreamLiveStream(streamId: 301, name: 'ABC', epgChannelId: ''),
      ];
      final now = DateTime.now();
      api.xmltvBody = _feedFrom([
        nationalEntry('ABC', now),
        strayLocal('loc.ABC (KFBB) Great Falls, MT', 'ABC (KFBB) Great Falls', now),
      ]);
      await loadChannels();
      final window = windowAround(now);
      final programs = await support.fetchEpgForChannel('301', from: window.from, to: window.to);
      expect(programs.map((p) => p.title), ['ABC National Evening']);
      final detail = await support.channelEpgDetail('301', from: window.from, to: window.to);
      expect(detail.hasGuide, isTrue);
      // On base this reads 'name-guess-affiliate' with the KFBB
      // local — the national entry is unshaped and shares one word,
      // so the old gate throws it out (D1).
      expect(detail.matchMethod, 'name-guess-national');
      expect(detail.matchedXmltvId, 'US-ABC (US) - Eastern Feed');
      final without = await support.channelsWithoutGuide();
      expect(without.where((c) => c.channelKey == '301'), isEmpty);
    });

    test('T2 bare FOX, NBC, CBS and PBS fill from their national feeds', () async {
      api.liveStreams = [
        XtreamLiveStream(streamId: 302, name: 'FOX', epgChannelId: ''),
        XtreamLiveStream(streamId: 303, name: 'NBC', epgChannelId: ''),
        XtreamLiveStream(streamId: 304, name: 'CBS', epgChannelId: ''),
        XtreamLiveStream(streamId: 305, name: 'PBS', epgChannelId: ''),
      ];
      final now = DateTime.now();
      api.xmltvBody = _feedFrom([
        nationalEntry('FOX', now),
        nationalEntry('NBC', now),
        nationalEntry('CBS', now),
        nationalEntry('PBS', now),
        strayLocal('loc.Fox 5 Plus (WDCA) DC', 'Fox 5 Plus', now),
        strayLocal('loc.NBC (WTOV) Steubenville, OH', 'NBC (WTOV) Steubenville', now),
        strayLocal('loc.CBS (KBNZ) Bend, OR', 'CBS (KBNZ) Bend', now),
        strayLocal('loc.PBS (KERA) Dallas, TX', 'PBS (KERA) Dallas', now),
      ]);
      await loadChannels();
      final window = windowAround(now);
      for (final (key, network) in [
        ('302', 'FOX'),
        ('303', 'NBC'),
        ('304', 'CBS'),
        ('305', 'PBS'),
      ]) {
        final programs = await support.fetchEpgForChannel(key, from: window.from, to: window.to);
        expect(programs.map((p) => p.title), ['$network National Evening'], reason: 'row $key ($network) serves the national lineup');
        final detail = await support.channelEpgDetail(key, from: window.from, to: window.to);
        expect(detail.hasGuide, isTrue, reason: 'row $key has a guide');
        expect(detail.matchMethod, 'name-guess-national', reason: 'row $key is a national guess');
        expect(detail.matchedXmltvId, 'US-$network (US) - Eastern Feed', reason: 'row $key picks its national feed');
      }
    });

    test('T3 national feed empty in-window falls back to the local', () async {
      api.liveStreams = [
        XtreamLiveStream(streamId: 301, name: 'ABC', epgChannelId: ''),
      ];
      final now = DateTime.now();
      api.xmltvBody = _feedFrom([
        // The national entry exists but its only programme sits at
        // now+7d — inside the parse window so the id is retained,
        // but outside the match window, so nothing serves from it.
        (
          id: 'US-ABC (US) - Eastern Feed',
          displayNames: ['US-ABC (US) - Eastern Feed'],
          programmes: [
            (title: 'ABC National Next Week', start: now.add(const Duration(days: 7)), end: now.add(const Duration(days: 7, hours: 1))),
          ],
        ),
        (
          id: 'loc.ABC (KFBB) Great Falls, MT',
          displayNames: ['ABC (KFBB) Great Falls'],
          programmes: [
            (title: 'KFBB Primetime', start: now.subtract(const Duration(hours: 1)), end: now.add(const Duration(hours: 5))),
          ],
        ),
      ]);
      await loadChannels();
      final window = windowAround(now);
      final programs = await support.fetchEpgForChannel('301', from: window.from, to: window.to);
      expect(programs.map((p) => p.title), ['KFBB Primetime']);
      final detail = await support.channelEpgDetail('301', from: window.from, to: window.to);
      expect(detail.hasGuide, isTrue);
      expect(detail.matchMethod, 'name-guess-affiliate');
      expect(detail.matchedXmltvId, 'loc.ABC (KFBB) Great Falls, MT');
    });

    test('T4 coverage beats first-sorted among affiliates', () async {
      api.liveStreams = [
        XtreamLiveStream(streamId: 301, name: 'ABC', epgChannelId: ''),
      ];
      final now = DateTime.now();
      api.xmltvBody = _feedFrom([
        // First-sorted (KDNL) has one stray late programme; KFBB has
        // the full lineup. No national entry here — this is the
        // affiliate tier's own coverage ranking (D2).
        strayLocal('loc.ABC (KDNL) St. Louis, MO', 'ABC (KDNL) St. Louis', now),
        (
          id: 'loc.ABC (KFBB) Great Falls, MT',
          displayNames: ['ABC (KFBB) Great Falls'],
          programmes: [
            (title: 'KFBB Primetime', start: now.subtract(const Duration(hours: 1)), end: now.add(const Duration(hours: 5))),
          ],
        ),
      ]);
      await loadChannels();
      final window = windowAround(now);
      final programs = await support.fetchEpgForChannel('301', from: window.from, to: window.to);
      expect(programs.map((p) => p.title), ['KFBB Primetime']);
      final detail = await support.channelEpgDetail('301', from: window.from, to: window.to);
      expect(detail.hasGuide, isTrue);
      expect(detail.matchMethod, 'name-guess-affiliate');
      expect(detail.matchedXmltvId, 'loc.ABC (KFBB) Great Falls, MT');
    });

    test('T5 the seven bare rows log national matches (the 2026-11-29 log shape)', () async {
      api.liveStreams = sevenBareRows;
      final now = DateTime.now();
      api.xmltvBody = _feedFrom(nationalPlusStrayFeed(now));
      await loadChannels();
      final window = windowAround(now);
      for (final key in ['301', '302', '303', '304', '305', '306', '307']) {
        await support.fetchEpgForChannel(key, from: window.from, to: window.to);
      }
      final messages = MemoryLogOutput.getLogs().map((e) => e.message).toList();
      for (final (key, network) in [
        ('301', 'ABC'),
        ('302', 'FOX'),
        ('303', 'NBC'),
        ('304', 'CBS'),
        ('305', 'PBS'),
        ('306', 'A&E'),
        ('307', 'adult swim'),
      ]) {
        expect(
          messages.any((m) => m.contains('IPTV EPG $key: feed matched US-$network (US) - Eastern Feed via name-guess-national')),
          isTrue,
          reason: 'row $key ($network) logs its national match',
        );
      }
    });

    test('T6 A&E picks the national feed', () async {
      api.liveStreams = [
        XtreamLiveStream(streamId: 306, name: 'A&E', epgChannelId: ''),
      ];
      final now = DateTime.now();
      api.xmltvBody = _feedFrom([nationalEntry('A&E', now)]);
      await loadChannels();
      final window = windowAround(now);
      final programs = await support.fetchEpgForChannel('306', from: window.from, to: window.to);
      expect(programs.map((p) => p.title), ['A&E National Evening']);
      final detail = await support.channelEpgDetail('306', from: window.from, to: window.to);
      expect(detail.hasGuide, isTrue);
      // On base the affiliate guess already picks this id (three
      // shared words clear the two-word gate) — but as
      // 'name-guess-affiliate'. Only the method changes here.
      expect(detail.matchMethod, 'name-guess-national');
      expect(detail.matchedXmltvId, 'US-A&E (US) - Eastern Feed');
    });

    test('T7 adult swim picks the national feed', () async {
      api.liveStreams = [
        XtreamLiveStream(streamId: 307, name: 'adult swim', epgChannelId: ''),
      ];
      final now = DateTime.now();
      api.xmltvBody = _feedFrom([nationalEntry('adult swim', now)]);
      await loadChannels();
      final window = windowAround(now);
      final programs = await support.fetchEpgForChannel('307', from: window.from, to: window.to);
      expect(programs.map((p) => p.title), ['adult swim National Evening']);
      final detail = await support.channelEpgDetail('307', from: window.from, to: window.to);
      expect(detail.hasGuide, isTrue);
      // On base the affiliate guess already picks this id (two shared
      // words clear the gate) — but as 'name-guess-affiliate'.
      expect(detail.matchMethod, 'name-guess-national');
      expect(detail.matchedXmltvId, 'US-adult swim (US) - Eastern Feed');
    });

    test('T8 national pick persists, manual overrides it, removal re-guesses', timeout: const Timeout(Duration(minutes: 2)), () async {
      api.liveStreams = [
        XtreamLiveStream(streamId: 301, name: 'ABC', epgChannelId: ''),
      ];
      final now = DateTime.now();
      api.xmltvBody = _feedFrom([
        nationalEntry('ABC', now),
        strayLocal('loc.ABC (KFBB) Great Falls, MT', 'ABC (KFBB) Great Falls', now),
      ]);
      await loadChannels();
      final window = windowAround(now);

      // (a) First fetch guesses the national AND persists it.
      var programs = await support.fetchEpgForChannel('301', from: window.from, to: window.to);
      expect(programs.map((p) => p.title), ['ABC National Evening']);
      var stored = (await storedMappings())['301'];
      expect(stored, isNotNull, reason: 'the guessed national pick must be persisted, not re-guessed per load');
      expect(stored!.xmltvId, 'US-ABC (US) - Eastern Feed');
      expect(stored.sourceId, IptvEpgSourceConfig.providerId);
      expect(stored.toJson()['origin'], 'guessed-national');
      var detail = await support.channelEpgDetail('301', from: window.from, to: window.to);
      expect(detail.matchMethod, 'name-guess-national');

      // (d) Manual Assign overrides — and a later guess never
      // overwrites it. The rotated feed (the local's display name
      // gains words, so a fresh guess would score differently) must
      // still serve the manual pick.
      await support.assignEpg('301', xmltvId: 'loc.ABC (KFBB) Great Falls, MT', sourceId: IptvEpgSourceConfig.providerId);
      api.xmltvBody = _feedFrom([
        nationalEntry('ABC', now),
        (
          id: 'loc.ABC (KFBB) Great Falls, MT',
          displayNames: ['ABC (KFBB) Great Falls Vikings NFL Game Night'],
          programmes: [
            (title: 'ABC (KFBB) Great Falls Late', start: now.add(const Duration(hours: 5)), end: now.add(const Duration(hours: 5, minutes: 30))),
          ],
        ),
      ]);
      await support.refreshEpgCache();
      programs = await support.fetchEpgForChannel('301', from: window.from, to: window.to, force: true);
      expect(programs.map((p) => p.title), ['ABC (KFBB) Great Falls Late']);
      detail = await support.channelEpgDetail('301', from: window.from, to: window.to);
      expect(detail.matchMethod, 'manual');
      expect(detail.matchedXmltvId, 'loc.ABC (KFBB) Great Falls, MT');
      stored = (await storedMappings())['301'];
      expect(stored?.toJson()['origin'], 'manual');

      // (e) Clear re-guesses once: the next fetch guesses the
      // national again and persists it.
      await support.clearEpgAssignment('301');
      expect((await storedMappings())['301'], isNull, reason: 'clear removes the manual pick');
      api.xmltvBody = _feedFrom([
        nationalEntry('ABC', now),
        strayLocal('loc.ABC (KFBB) Great Falls, MT', 'ABC (KFBB) Great Falls', now),
      ]);
      await support.refreshEpgCache();
      programs = await support.fetchEpgForChannel('301', from: window.from, to: window.to, force: true);
      expect(programs.map((p) => p.title), ['ABC National Evening']);
      stored = (await storedMappings())['301'];
      expect(stored?.xmltvId, 'US-ABC (US) - Eastern Feed');
      expect(stored?.toJson()['origin'], 'guessed-national');

      // (f) Stored national removed from the feed — the stored pick
      // PERSISTS. The store is the cache of record and is merge-only
      // across feed downloads, and a stored pick is never re-validated
      // against the current feed (that holds for manual picks too, and
      // predates the national tier). So the fetch keeps serving the
      // national's stored rows. Evicting vanished entries /
      // re-validating stored picks is a known later item, not part
      // of 1.6.45.
      api.xmltvBody = _feedFrom([
        strayLocal('loc.ABC (KFBB) Great Falls, MT', 'ABC (KFBB) Great Falls', now),
      ]);
      await support.refreshEpgCache();
      // 1.4.4 F6: the forced fetch serves the kept guide while the
      // swapped feed downloads behind it — poll until the new feed
      // lands instead of asserting on the first fetch.
      programs = await support.fetchEpgForChannel('301', from: window.from, to: window.to, force: true);
      for (var i = 0; i < 200 && !programs.map((p) => p.title).contains('ABC National Evening'); i++) {
        await Future<void>.delayed(const Duration(milliseconds: 100));
        programs = await support.fetchEpgForChannel('301', from: window.from, to: window.to, force: true);
      }
      expect(
        programs.map((p) => p.title),
        ['ABC National Evening'],
        reason: 'the stored national pick persists after the feed drops it — picks are never re-validated',
      );
      detail = await support.channelEpgDetail('301', from: window.from, to: window.to);
      expect(detail.matchMethod, 'name-guess-national');
      stored = (await storedMappings())['301'];
      expect(stored?.xmltvId, 'US-ABC (US) - Eastern Feed');
      expect(stored?.toJson()['origin'], 'guessed-national');
      // 1.6.45 TEST REPAIR (same race as T11): the (f) refresh triggers
      // a detached background feed reload whose `_noteGuideCounts`
      // continuation fires after the test body ends; if the test tears
      // down first, the prefs mocks are gone and it throws an uncaught
      // MissingPluginException. Drain 2 s so it lands while the mocks
      // are still live.
      await Future<void>.delayed(const Duration(seconds: 2));
    });

    test('T10 spinoff-only feed stays empty — CBS West is not a national feed', () async {
      api.liveStreams = [
        XtreamLiveStream(streamId: 302, name: 'FOX', epgChannelId: ''),
        XtreamLiveStream(streamId: 303, name: 'NBC', epgChannelId: ''),
        XtreamLiveStream(streamId: 304, name: 'CBS', epgChannelId: ''),
        XtreamLiveStream(streamId: 305, name: 'PBS', epgChannelId: ''),
      ];
      final now = DateTime.now();
      api.xmltvBody = _feedFrom(spinoffOnlyFeed(now));
      await loadChannels();
      final window = windowAround(now);
      for (final key in ['302', '303', '304', '305']) {
        final programs = await support.fetchEpgForChannel(key, from: window.from, to: window.to);
        expect(programs, isEmpty, reason: 'row $key has no national feed and no affiliate — only spinoffs');
        final detail = await support.channelEpgDetail(key, from: window.from, to: window.to);
        expect(detail.hasGuide, isFalse, reason: 'row $key has no guide');
        expect(detail.matchedXmltvId, isNull, reason: 'row $key guesses nothing');
      }
    });

    test('T11 region guard survives — UK rows never steal the US national feed', timeout: const Timeout(Duration(minutes: 2)), () async {
      api.liveStreams = [
        XtreamLiveStream(streamId: 301, name: 'ABC', epgChannelId: ''),
        XtreamLiveStream(streamId: 308, name: '|UK| ABC', epgChannelId: ''),
      ];
      var now = DateTime.now();
      api.xmltvBody = _feedFrom([
        // (i) A US row with a UK national entry in the feed: the UK
        // entry never enters the national tier ('uk' is not a
        // national word), and the US local wins in the affiliate
        // tier on shape.
        (
          id: 'UK-ABC (UK) - Eastern Feed',
          displayNames: ['UK-ABC (UK) - Eastern Feed'],
          programmes: [
            (title: 'UK ABC Evening', start: now.subtract(const Duration(hours: 1)), end: now.add(const Duration(hours: 5))),
          ],
        ),
        strayLocal('loc.ABC (KFBB) Great Falls, MT', 'ABC (KFBB) Great Falls', now),
      ]);
      await loadChannels();
      var window = windowAround(now);
      var programs = await support.fetchEpgForChannel('301', from: window.from, to: window.to);
      expect(programs.map((p) => p.title), ['ABC (KFBB) Great Falls Late']);
      var detail = await support.channelEpgDetail('301', from: window.from, to: window.to);
      expect(detail.matchMethod, 'name-guess-affiliate');
      expect(detail.matchedXmltvId, 'loc.ABC (KFBB) Great Falls, MT');

      // (ii) A UK row with the US national entry in the feed: the US
      // entry must not serve it. The countries machinery cannot see
      // that 'US-ABC (US) - Eastern Feed' is American (no '.xx'
      // suffix, no leading tag), so the explicit US-word check
      // refuses it — and the US local is foreign for a UK row too.
      // 1.6.45 TEST REPAIR: the old wait polled the source status for
      // `lastSuccess` to advance, but `refreshEpgCache` only busts
      // caches — the download is lazy, so `lastSuccess` never moves
      // without a fetch and the poll deadlocked for 10 s. Land the
      // rotated feed by fetching the US row first instead.
      now = DateTime.now();
      api.xmltvBody = _feedFrom([
        nationalEntry('ABC', now),
        strayLocal('loc.ABC (KFBB) Great Falls, MT', 'ABC (KFBB) Great Falls', now),
      ]);
      await support.refreshEpgCache();
      window = windowAround(now);
      await support.fetchEpgForChannel('301', from: window.from, to: window.to, force: true);
      programs = await support.fetchEpgForChannel('308', from: window.from, to: window.to, force: true);
      expect(programs, isEmpty, reason: 'the UK row steals neither the US national nor the US local');
      detail = await support.channelEpgDetail('308', from: window.from, to: window.to);
      expect(detail.hasGuide, isFalse);
      expect(detail.matchedXmltvId, isNull);
      // 1.6.45 TEST REPAIR: the US fetch above triggers a detached
      // background feed reload whose `_noteGuideCounts` continuation
      // fires after the test body ends; if the test tears down first,
      // the prefs mocks are gone and it throws an uncaught
      // MissingPluginException. Drain 2 s so it lands while the mocks
      // are still live.
      await Future<void>.delayed(const Duration(seconds: 2));
    });

    test('T12 a real tvg-id still beats a national guess', () async {
      api.liveStreams = [
        XtreamLiveStream(streamId: 507, name: 'CNN', epgChannelId: 'cnn.us'),
      ];
      final now = DateTime.now();
      api.xmltvBody = _feedFrom([
        (
          id: 'cnn.us',
          displayNames: ['CNN'],
          programmes: [(title: 'CNN News', start: now, end: now.add(const Duration(hours: 1)))],
        ),
        nationalEntry('CNN', now),
        nationalEntry('ABC', now),
      ]);
      await loadChannels();
      final window = windowAround(now);
      final programs = await support.fetchEpgForChannel('507', from: window.from, to: window.to);
      expect(programs.map((p) => p.title), ['CNN News']);
      final detail = await support.channelEpgDetail('507', from: window.from, to: window.to);
      // Tier 2 (tvg-id exact) runs before the guess tiers, so the
      // method is 'tvg-id' even with a national entry in the feed.
      expect(detail.matchMethod, 'tvg-id');
      expect(detail.matchedXmltvId, 'cnn.us');
    });

    test('T13 the 7 PM gap stays a gap — the fix fills rows, never invents programmes', () async {
      api.liveStreams = [
        XtreamLiveStream(streamId: 301, name: 'ABC', epgChannelId: ''),
      ];
      final now = DateTime.now();
      // The national feed has the 8 PM show but nothing 7–8 PM —
      // the exact gap shape from the 2026-11-29 log. The local airs
      // the same two network shows at the same times, so the guard
      // holds on base (the local serves) and on fix (the national
      // serves): two real programmes, nothing invented in between.
      api.xmltvBody = _feedFrom([
        (
          id: 'US-ABC (US) - Eastern Feed',
          displayNames: ['US-ABC (US) - Eastern Feed'],
          programmes: [
            (title: 'ABC Evening News', start: now.subtract(const Duration(hours: 1)), end: now),
            (title: 'ABC Primetime Drama', start: now.add(const Duration(hours: 1)), end: now.add(const Duration(hours: 5))),
          ],
        ),
        (
          id: 'loc.ABC (KFBB) Great Falls, MT',
          displayNames: ['ABC (KFBB) Great Falls'],
          programmes: [
            (title: 'ABC Evening News', start: now.subtract(const Duration(hours: 1)), end: now),
            (title: 'ABC Primetime Drama', start: now.add(const Duration(hours: 1)), end: now.add(const Duration(hours: 5))),
          ],
        ),
      ]);
      await loadChannels();
      final window = windowAround(now);
      final programs = await support.fetchEpgForChannel('301', from: window.from, to: window.to);
      expect(programs.map((p) => p.title), ['ABC Evening News', 'ABC Primetime Drama']);
      // Nothing covers the now .. now+1h gap: exactly two
      // programmes, no invented filler.
      expect(programs, hasLength(2));
      final detail = await support.channelEpgDetail('301', from: window.from, to: window.to);
      expect(detail.hasGuide, isTrue);
    });
  });
}
