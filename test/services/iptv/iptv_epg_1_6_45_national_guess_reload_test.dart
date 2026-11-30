// 1.6.45 — NATIONAL-FEED GUESS, RELOAD TALLY (T9).
//
// The bulk Reload path must count national guesses in their own
// bucket ('nationalGuess'), not in the tvg-id bucket: before this
// fix, 'name-guess-national' fell into the tally switch's default
// and was counted as a tvg-id match, and the Reload dialog's
// breakdown line omitted national guesses entirely while
// `tiers.matched` included them.
//
// No live panel use — every test serves a scripted feed from a fake
// Xtream API (panel.example.com). No streams are ever opened.
//
// Failing-first on the 1.6.45 Fire Stick base (91a042d85): this file
// FAILS TO LOAD — `matchTiers.nationalGuess` does not exist there
// (the same form as the 1.3.29 reload test on the 1.3.28 base). The
// per-row behaviour (T1–T8, T10–T13) is proved by assertion in
// iptv_epg_1_6_45_national_guess_test.dart, which compiles on base.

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
class _NationalReloadFakeApi extends XtreamApi {
  _NationalReloadFakeApi() : super(serverUrl: 'https://panel.example.com:8080', username: 'user', password: _testPassword);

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

  group('national-feed guess Reload tally (1.6.45 T9)', () {
    late Directory tempDir;
    late _NationalReloadFakeApi api;
    late IptvClient client;
    late IptvLiveTvSupport support;

    setUp(() async {
      resetSharedPreferencesForTest();
      LocaleSettings.setLocaleSync(AppLocale.en);
      await SettingsService.getInstance();
      MemoryLogOutput.clearLogs();
      IptvCatalogDiskCache.debugDisableDisk = true;
      tempDir = await Directory.systemTemp.createTemp('plezy_epg_1_6_45_national_reload_');
      IptvLiveTvSupport.debugEpgCacheDirectoryProvider = () async => tempDir;
      api = _NationalReloadFakeApi();
      client = IptvClient.xtream(xtreamConnection: _trexConnection());
      client.testXtreamApi = api;
      support = client.liveTv as IptvLiveTvSupport;
    });

    tearDown(() async {
      IptvLiveTvSupport.debugEpgCacheDirectoryProvider = null;
      IptvCatalogDiskCache.debugDisableDisk = false;
      IptvPlaybackActivity.instance.markIdle();
      IptvPlaybackActivity.debugResetInstance();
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

    /// A national feed entry with a full primetime lineup across the
    /// fetch window (now-1h .. now+5h): one six-hour programme, twelve
    /// 30-minute slots covered.
    _FeedChannel nationalEntry(String network, DateTime now) => (
      id: 'US-$network (US) - Eastern Feed',
      displayNames: ['US-$network (US) - Eastern Feed'],
      programmes: [
        (title: '$network National Evening', start: now.subtract(const Duration(hours: 1)), end: now.add(const Duration(hours: 5))),
      ],
    );

    /// A local affiliate with exactly one stray late programme (one
    /// 30-minute slot at now+5h).
    _FeedChannel strayLocal(String id, String displayName, DateTime now) => (
      id: id,
      displayNames: [displayName],
      programmes: [
        (title: '$displayName Late', start: now.add(const Duration(hours: 5)), end: now.add(const Duration(hours: 5, minutes: 30))),
      ],
    );

    test('T9 Reload counts the seven national guesses in their own bucket', () async {
      api.liveStreams = const [
        XtreamLiveStream(streamId: 301, name: 'ABC', epgChannelId: ''),
        XtreamLiveStream(streamId: 302, name: 'FOX', epgChannelId: ''),
        XtreamLiveStream(streamId: 303, name: 'NBC', epgChannelId: ''),
        XtreamLiveStream(streamId: 304, name: 'CBS', epgChannelId: ''),
        XtreamLiveStream(streamId: 305, name: 'PBS', epgChannelId: ''),
        XtreamLiveStream(streamId: 306, name: 'A&E', epgChannelId: ''),
        XtreamLiveStream(streamId: 307, name: 'adult swim', epgChannelId: ''),
      ];
      final now = DateTime.now();
      api.xmltvBody = _feedFrom([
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
      ]);
      await client.iptvChannels();
      final result = await support.reloadTvDetails();
      expect(result.channelsLoaded, 7);
      expect(result.withGuide, 7);
      expect(result.withoutGuide, 0);
      // All seven rows are national guesses — none of them may read
      // as a tvg-id match (the old switch default) or an affiliate
      // guess, and the matched total must include them.
      expect(result.matchTiers.nationalGuess, 7);
      expect(result.matchTiers.affiliateGuess, 0);
      expect(result.matchTiers.tvgId, 0);
      expect(result.matchTiers.manual, 0);
      expect(result.matchTiers.matched, 7);
      // The Reload log line names the bucket too.
      final messages = MemoryLogOutput.getLogs().map((e) => e.message).toList();
      expect(messages.any((m) => m.contains('national-guess 7')), isTrue);
    });
  });
}
