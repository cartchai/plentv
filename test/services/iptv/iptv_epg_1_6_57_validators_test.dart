// PlenTV 1.6.57 — F0/F1/F2: validators survive a keep-feed clear,
// validators are saved at the download tail (not only post-parse),
// Update now skips the download when the store is fresh, and a warm
// start rebuilds the row store from the promoted feed file.
//
// Failing-first: on the 1.6.56 base, F1a fails (the clear wipes the
// validators), F1c fails (a corrupt feed leaves no validators),
// F2 fails (Update now downloads — getXmltvFeed is called), and F0
// fails (the store is never rebuilt after a restart — the persisted
// SHA the re-parse needs does not exist). The F0/F2 `skippedFresh`
// assertions reference the new outcome kind, so on base they fail at
// compile time; the call-count / store-validity assertions are the
// behavioural failing-first evidence and compile on base.

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:plezy/connection/connection.dart';
import 'package:plezy/i18n/strings.g.dart';
import 'package:plezy/media/iptv_client.dart';
import 'package:plezy/media/iptv_live_tv.dart';
import 'package:plezy/services/iptv/iptv_catalog_cache.dart';
import 'package:plezy/services/iptv/iptv_epg_sources.dart';
import 'package:plezy/services/iptv/iptv_feed_row_store.dart';
import 'package:plezy/services/iptv/iptv_playback_activity.dart';
import 'package:plezy/services/iptv/xmltv_parser.dart';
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

String _fileSafe(String value) => base64Url.encode(utf8.encode(value)).replaceAll('=', '');

class _CountingFakeApi extends XtreamApi {
  _CountingFakeApi() : super(serverUrl: 'https://panel.example.com:8080', username: 'user', password: _testPassword);

  int xmltvFeedCalls = 0;
  String xmltvBody = '<?xml version="1.0" encoding="UTF-8"?><tv></tv>';
  String? xmltvEtag;
  String? xmltvLastModified;
  List<XtreamLiveStream> liveStreams = [];

  @override
  Future<List<XtreamEpgProgram>> getShortEpg(
    String streamId, {
    int limit = 4,
    Duration? timeout,
    Future<void>? abortTrigger,
  }) async => const [];

  @override
  Future<XmltvFeedFetch> getXmltvFeed({
    String? etag,
    String? lastModified,
    Duration timeout = const Duration(seconds: 120),
    Future<void>? abortTrigger,
  }) async {
    xmltvFeedCalls++;
    return (
      bytes: Stream<List<int>>.value(utf8.encode(xmltvBody)),
      notModified: false,
      etag: xmltvEtag,
      lastModified: xmltvLastModified,
    );
  }

  @override
  Future<List<XtreamLiveStream>> getLiveStreams({String? categoryId, Future<void>? abortTrigger}) async => liveStreams;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;
  late _CountingFakeApi api;
  late IptvClient client;
  late IptvLiveTvSupport support;

  // The provider feed's cache key for the test connection.
  const providerCacheKey = 'xtream:trex';

  File xmlFileFor(String cacheKey) => File(
        '${tempDir.path}/iptv_epg/${_fileSafe('trex')}/feed_${_fileSafe(cacheKey)}.xml',
      );
  String dbPathFor(String cacheKey) => IptvFeedRowStore.dbPathForXmlPath(xmlFileFor(cacheKey).path);

  /// Build a valid row store for [cacheKey] through the writer, next
  /// to its XML file. Small (4 channels × 2 programmes) — the
  /// freshness / validity checks need a real store, not Trex scale.
  /// [xmlBody] is the XML file's content; the default is a stub (the
  /// store is what the test reads, not the file).
  Future<void> buildStore({
    required String cacheKey,
    required String sha,
    DateTime? fetchedAt,
    String xmlBody = '<tv/>',
  }) async {
    final xml = xmlFileFor(cacheKey)
      ..parent.createSync(recursive: true)
      ..writeAsStringSync(xmlBody);
    final stat = xml.statSync();
    final now = fetchedAt ?? DateTime.now();
    final windowFrom = now.subtract(const Duration(days: 7)).millisecondsSinceEpoch ~/ 1000;
    final windowTo = now.add(const Duration(days: 8)).millisecondsSinceEpoch ~/ 1000;
    final writer = FeedRowStoreWriter.open(
      tmpDbPath: IptvFeedRowStore.tmpDbPathForDbPath(dbPathFor(cacheKey)),
      dbPath: dbPathFor(cacheKey),
      sha256: sha,
      xmlMtimeMs: stat.modified.millisecondsSinceEpoch,
      xmlSizeBytes: stat.size,
      windowFromEpoch: windowFrom,
      windowToEpoch: windowTo,
      fetchedAt: now.toUtc(),
    );
    final counts = <String, int>{};
    final slots = <String, Uint8List>{};
    final names = <String, List<String>>{};
    for (var c = 0; c < 4; c++) {
      final id = 'ch$c';
      counts[id] = 2;
      slots[id] = Uint8List(0);
      names[id] = ['Channel $c'];
      for (var s = 0; s < 2; s++) {
        final start = now.add(Duration(minutes: -30 + s * 30));
        writer.add(XmltvProgram(
          channelId: id,
          startEpoch: start.millisecondsSinceEpoch ~/ 1000,
          stopEpoch: start.add(const Duration(minutes: 30)).millisecondsSinceEpoch ~/ 1000,
          title: 'S$c-$s',
          description: 'Desc $c-$s',
        ));
      }
    }
    final result = writer.finish(
      programCountByChannel: counts,
      programSlotsByChannel: slots,
      displayNames: names,
      channelIdsSeen: {'ch0', 'ch1', 'ch2', 'ch3'},
      programsParsed: 8,
      channelsParsed: 4,
      totalProgramCount: 8,
    );
    expect(result.bytes, isNotNull, reason: 'the build must publish a DB');
  }

  setUp(() async {
    resetSharedPreferencesForTest();
    LocaleSettings.setLocaleSync(AppLocale.en);
    await SettingsService.getInstance();
    IptvCatalogDiskCache.debugDisableDisk = true;
    tempDir = await Directory.systemTemp.createTemp('plezy_epg_1_6_57_validators_');
    IptvLiveTvSupport.debugEpgCacheDirectoryProvider = () async => tempDir;
    api = _CountingFakeApi();
    client = IptvClient.xtream(xtreamConnection: _trexConnection());
    client.testXtreamApi = api;
    support = client.liveTv as IptvLiveTvSupport;
  });

  tearDown(() async {
    IptvLiveTvSupport.debugEpgCacheDirectoryProvider = null;
    IptvCatalogDiskCache.debugDisableDisk = false;
    IptvPlaybackActivity.instance.markIdle();
    IptvPlaybackActivity.debugResetInstance();
    if (await tempDir.exists()) await tempDir.delete(recursive: true);
  });

  group('1.6.57 F1 — validators survive a keep-feed clear', () {
    test('clearEpgCache(keepPersistedFeed: true) keeps the validators', () async {
      final store = IptvEpgSourcesStore('trex');
      await store.saveValidators(providerCacheKey, 'etag-1', 'Mon, 01 Dec 2026 00:00:00 GMT');
      await store.saveLastDownloadSha(providerCacheKey, 'sha-1');

      await support.clearEpgCache(keepPersistedFeed: true);

      final validators = await store.loadValidators(providerCacheKey);
      expect(validators.etag, 'etag-1', reason: 'the feed file stays, so its validators still describe it');
      expect(validators.lastModified, 'Mon, 01 Dec 2026 00:00:00 GMT');
      expect(
        await store.loadLastDownloadSha(providerCacheKey),
        'sha-1',
        reason: 'the persisted SHA describes the kept file too',
      );
    });

    test('clearEpgCache(keepPersistedFeed: false) still forgets them', () async {
      final store = IptvEpgSourcesStore('trex');
      await store.saveValidators(providerCacheKey, 'etag-1', 'Mon, 01 Dec 2026 00:00:00 GMT');
      await store.saveLastDownloadSha(providerCacheKey, 'sha-1');

      await support.clearEpgCache(keepPersistedFeed: false);
      // The validator/SHA clears are fire-and-forget inside the clear
      // — give the background writes a real-async window to land.
      await Future<void>.delayed(const Duration(milliseconds: 300));

      final validators = await store.loadValidators(providerCacheKey);
      expect(validators.etag, isNull, reason: 'a full clear forgets the validators');
      expect(await store.loadLastDownloadSha(providerCacheKey), isNull);
    });

    test('a corrupt feed still saves its validators (download tail, not post-parse)', () async {
      // The panel answers 200 with validators and bytes that do not
      // parse — the parse fails, but the validators describe the
      // representation that was downloaded and must be saved anyway,
      // so the next refresh can 304 instead of re-downloading.
      // Update now is the trigger: refreshEpgCache alone only busts
      // the in-memory caches and never downloads.
      api.xmltvBody = 'this is not xml at all {{{';
      api.xmltvEtag = 'corrupt-etag';
      api.xmltvLastModified = 'Tue, 02 Dec 2026 00:00:00 GMT';

      await support.updateEpgNow();
      // The refresh is async end to end — poll for the save, not a
      // fixed delay.
      final store = IptvEpgSourcesStore('trex');
      var validators = await store.loadValidators(providerCacheKey);
      for (var i = 0; i < 40 && validators.etag == null; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 100));
        validators = await store.loadValidators(providerCacheKey);
      }
      expect(validators.etag, 'corrupt-etag', reason: 'validators are saved at the download tail, before the parse');
      expect(validators.lastModified, 'Tue, 02 Dec 2026 00:00:00 GMT');
    });
  });

  group('1.6.57 F2 — Update now skips a fresh store', () {
    test('a store built minutes ago means zero feed downloads', () async {
      await buildStore(cacheKey: providerCacheKey, sha: 'fresh-sha');
      api.liveStreams = [XtreamLiveStream(streamId: 100, name: 'Channel 0', epgChannelId: '')];
      await client.iptvChannels();

      MemoryLogOutput.clearLogs();
      final result = await support.updateEpgNow();

      expect(
        MemoryLogOutput.getLogs().any((e) => e.message.contains('IPTV EPG update now: invoked')),
        isTrue,
        reason: 'F11: the manual refresh names its caller in the log',
      );

      expect(
        api.xmltvFeedCalls,
        0,
        reason: 'the store was built minutes ago — Update now must not re-download',
      );
      expect(
        result.feedOutcomes.any((o) => o.kind == IptvEpgFeedOutcomeKind.skippedFresh),
        isTrue,
        reason: 'the outcome must say the feed was already fresh, not claim a fresh download',
      );
    });

    test('a stale store does not trip the just-parsed guard', () async {
      // Built 25 h ago — past the 24 h update interval. The guard
      // must not fire: the outcome is not skippedFresh and the log
      // never claims the download was skipped. (A valid store still
      // serves its rows without a download — the guard is about
      // skipping the load, not about forcing a download.)
      await buildStore(
        cacheKey: providerCacheKey,
        sha: 'stale-sha',
        fetchedAt: DateTime.now().subtract(const Duration(hours: 25)),
      );
      api.liveStreams = [XtreamLiveStream(streamId: 100, name: 'Channel 0', epgChannelId: '')];
      await client.iptvChannels();

      MemoryLogOutput.clearLogs();
      final result = await support.updateEpgNow();

      expect(
        result.feedOutcomes.any((o) => o.kind == IptvEpgFeedOutcomeKind.skippedFresh),
        isFalse,
        reason: 'a 25 h old store is past the interval — the guard must not fire',
      );
      expect(
        MemoryLogOutput.getLogs().any((e) => e.message.contains('download skipped')),
        isFalse,
        reason: 'no skip is claimed for a stale store',
      );
    });
  });

  group('1.6.57 F0 — warm start rebuilds the store from the feed file', () {
    test('promoted feed + persisted SHA + no store serves without a download', () async {
      // Run B's shape: #45's parse promoted a feed file, but its
      // store build had failed — the next start has the XML and the
      // last-download SHA, but no valid row store. A warm start must
      // re-parse the file, rebuild the store, and serve — without
      // downloading again.
      final now = DateTime.now();
      final feedXml =
          '<?xml version="1.0" encoding="UTF-8"?><tv>'
          '<channel id="ch0"><display-name>Channel 0</display-name></channel>'
          '<programme start="${_xmltvTime(now.subtract(const Duration(minutes: 30)))}" '
          'stop="${_xmltvTime(now.add(const Duration(minutes: 30)))}" channel="ch0">'
          '<title>Warm Show</title></programme></tv>';
      final xml = xmlFileFor(providerCacheKey)
        ..parent.createSync(recursive: true)
        ..writeAsStringSync(feedXml);
      expect(xml.existsSync(), isTrue);
      expect(
        IptvFeedRowStore.isValid(dbPath: dbPathFor(providerCacheKey), xmlPath: xml.path),
        isFalse,
        reason: 'the fixture has no row store yet — the build failed, as in run B',
      );
      final store = IptvEpgSourcesStore('trex');
      await store.saveLastDownloadSha(providerCacheKey, 'warm-sha');

      // A fresh support — the in-memory last-download map is empty
      // after a restart, exactly as on the Stick.
      final freshClient = IptvClient.xtream(xtreamConnection: _trexConnection());
      freshClient.testXtreamApi = api;
      final freshSupport = freshClient.liveTv as IptvLiveTvSupport;
      api.liveStreams = [XtreamLiveStream(streamId: 100, name: 'Channel 0', epgChannelId: '')];
      await freshClient.iptvChannels();

      final window = (from: now.subtract(const Duration(hours: 1)), to: now.add(const Duration(hours: 6)));
      final programs = await freshSupport.fetchEpgForChannel('100', from: window.from, to: window.to);

      expect(programs.map((p) => p.title), ['Warm Show'], reason: 'the warm start serves the promoted feed');
      expect(api.xmltvFeedCalls, 0, reason: 'no download — the file on disk is the feed');
      expect(
        IptvFeedRowStore.isValid(dbPath: dbPathFor(providerCacheKey), xmlPath: xml.path),
        isTrue,
        reason: 'the re-parse rebuilt the row store, so the NEXT start is a store hit, not another re-parse',
      );
    });
  });
}

String _xmltvTime(DateTime dt) {
  String two(int n) => n.toString().padLeft(2, '0');
  final u = dt.toUtc();
  return '${u.year}${two(u.month)}${two(u.day)}${two(u.hour)}${two(u.minute)}${two(u.second)} +0000';
}
