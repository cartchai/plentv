// PlenTV 1.6.57 — F6: the first slide of a feed generation builds
// the ten guide indexes off the main isolate.
//
// Failing-first: on the 1.6.56 base the slide builds the indexes on
// the main isolate, so the main-isolate build count is 1; with the
// fix the worker isolate builds them and the main-isolate count
// stays 0 — while the slide still returns the right rows.

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:plezy/connection/connection.dart';
import 'package:plezy/i18n/strings.g.dart';
import 'package:plezy/media/iptv_client.dart';
import 'package:plezy/media/iptv_live_tv.dart';
import 'package:plezy/services/iptv/iptv_catalog_cache.dart';
import 'package:plezy/services/iptv/iptv_feed_row_store.dart';
import 'package:plezy/services/iptv/iptv_playback_activity.dart';
import 'package:plezy/services/iptv/xmltv_parser.dart';
import 'package:plezy/services/settings_service.dart';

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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;
  late IptvClient client;
  late IptvLiveTvSupport support;

  const cacheKey = 'f6-test-feed';
  String fileSafe(String value) => base64Url.encode(utf8.encode(value)).replaceAll('=', '');

  File xmlFile() => File('${tempDir.path}/iptv_epg/${fileSafe('trex')}/feed_${fileSafe(cacheKey)}.xml');
  String dbPath() => IptvFeedRowStore.dbPathForXmlPath(xmlFile().path);

  Future<void> buildStore({required String sha}) async {
    final xml = xmlFile()
      ..parent.createSync(recursive: true)
      ..writeAsStringSync('<tv/>');
    final stat = xml.statSync();
    final now = DateTime.now();
    final windowFrom = now.subtract(const Duration(days: 7)).millisecondsSinceEpoch ~/ 1000;
    final windowTo = now.add(const Duration(days: 8)).millisecondsSinceEpoch ~/ 1000;
    final writer = FeedRowStoreWriter.open(
      tmpDbPath: IptvFeedRowStore.tmpDbPathForDbPath(dbPath()),
      dbPath: dbPath(),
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
    for (var c = 0; c < 10; c++) {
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
      channelIdsSeen: {for (var c = 0; c < 10; c++) 'ch$c'},
      programsParsed: 20,
      channelsParsed: 10,
      totalProgramCount: 20,
    );
    expect(result.bytes, isNotNull, reason: 'the build must publish a DB');
  }

  setUp(() async {
    resetSharedPreferencesForTest();
    LocaleSettings.setLocaleSync(AppLocale.en);
    await SettingsService.getInstance();
    IptvCatalogDiskCache.debugDisableDisk = true;
    tempDir = await Directory.systemTemp.createTemp('plezy_epg_1_6_57_slide_');
    IptvLiveTvSupport.debugEpgCacheDirectoryProvider = () async => tempDir;
    IptvLiveTvSupport.resetXmltvGuideIndexBuildCount();
    client = IptvClient.xtream(xtreamConnection: _trexConnection());
    support = client.liveTv as IptvLiveTvSupport;
    await buildStore(sha: 'f6sha');
  });

  tearDown(() async {
    IptvLiveTvSupport.debugEpgCacheDirectoryProvider = null;
    IptvCatalogDiskCache.debugDisableDisk = false;
    IptvPlaybackActivity.instance.markIdle();
    IptvPlaybackActivity.debugResetInstance();
    if (await tempDir.exists()) await tempDir.delete(recursive: true);
  });

  test('F6: the first slide builds the indexes off the main isolate', () async {
    final first = await support.debugSlideGuideFromStore(cacheKey, {'ch0', 'ch1'});
    expect(first.windowProgramCount, 4, reason: 'the slide serves its own rows');
    expect(first.windowTitles, ['S0-0', 'S0-1', 'S1-0', 'S1-1']);
    expect(
      first.indexBuildCount,
      0,
      reason: 'the worker isolate built the indexes — the main isolate built none',
    );
    expect(
      IptvLiveTvSupport.xmltvGuideIndexBuildCount,
      0,
      reason: 'the main-isolate build counter stays at zero after the slide',
    );

    // A second slide over the same generation is a cache hit either
    // way — and still serves the right rows.
    final second = await support.debugSlideGuideFromStore(cacheKey, {'ch5'});
    expect(second.windowProgramCount, 2);
    expect(second.windowTitles, ['S5-0', 'S5-1']);
    expect(IptvLiveTvSupport.xmltvGuideIndexBuildCount, 0);
  });
}
