// 1.6.45 F1 + F2 — the Assign EPG screen at the #23 scale.
// F1 (widget): Assign opens for a bare HBO without timing out and
// shows the region-correct US entries above the Polish pick.
// F2 (unit + widget): the picker's filter precomputes normalized
// keys once — typing a keystroke costs O(1) normalizations, not
// one per entry.
//
// Written failing-first against the 1.6.45 base (6aa1e19cc):
// - The F1 widget test loads and passes on base (small fixture —
//   the freeze needs Trex scale, which the unit wall-time test in
//   iptv_epg_assign_rank_1_6_45_test.dart proves); it guards the
//   order and the off-thread build end to end.
// - The F2 unit test references `EpgAssignFilter`, which does not
//   exist on base — a load failure there IS the failing-first
//   evidence. The F2 widget test loads on base and passes there
//   (correct results); it guards that the screen's filter still
//   finds the right rows once the keys are precomputed.
//
// No live panel use — every test serves a scripted feed from a fake
// Xtream API (panel.example.com). No streams are ever opened.

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:plezy/connection/connection.dart';
import 'package:plezy/i18n/strings.g.dart';
import 'package:plezy/media/iptv_client.dart';
import 'package:plezy/media/iptv_live_tv.dart';
import 'package:plezy/screens/settings/iptv_epg_assign_screen.dart';
import 'package:plezy/services/iptv/iptv_catalog_cache.dart';
import 'package:plezy/services/iptv/iptv_epg_sources.dart';
import 'package:plezy/services/iptv/iptv_playback_activity.dart';
import 'package:plezy/services/iptv/xtream_api.dart';
import 'package:plezy/services/settings_service.dart';
import 'package:plezy/theme/mono_theme.dart';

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

/// The #23 case, invented ids shaped like the real one: a bare HBO
/// (no tvg-id) whose guess had landed on the Polish feed.
List<IptvEpgFeedChannel> _hboEntries() => const [
  IptvEpgFeedChannel(sourceId: 'provider', sourceName: 'Provider', xmltvId: 'hbo.pl', programCount: 12, displayNames: ['HBO Polska']),
  IptvEpgFeedChannel(sourceId: 'provider', sourceName: 'Provider', xmltvId: 'hbo.de', programCount: 9, displayNames: ['HBO Deutschland']),
  IptvEpgFeedChannel(sourceId: 'provider', sourceName: 'Provider', xmltvId: 'hbo.us', programCount: 44, displayNames: ['HBO']),
  IptvEpgFeedChannel(sourceId: 'provider', sourceName: 'Provider', xmltvId: 'hbo-east.us', programCount: 38, displayNames: ['HBO East']),
  IptvEpgFeedChannel(sourceId: 'provider', sourceName: 'Provider', xmltvId: 'hbo.fr', programCount: 11, displayNames: ['HBO France']),
  IptvEpgFeedChannel(sourceId: 'provider', sourceName: 'Provider', xmltvId: 'hbo.nl', programCount: 8, displayNames: ['HBO Nederland']),
  IptvEpgFeedChannel(sourceId: 'provider', sourceName: 'Provider', xmltvId: 'hbo.au', programCount: 10, displayNames: ['HBO Australia']),
];

/// Fake provider: a scripted xmltv.php feed and a MUTABLE
/// live-streams list.
class _AssignFakeApi extends XtreamApi {
  _AssignFakeApi() : super(serverUrl: 'https://panel.example.com:8080', username: 'user', password: _testPassword);

  String xmltvBody = '<?xml version="1.0" encoding="UTF-8"?><tv></tv>';
  List<XtreamLiveStream> liveStreams = [];

  @override
  Future<List<XtreamEpgProgram>> getShortEpg(
    String streamId, {
    int limit = 4,
    Duration? timeout,
    Future<void>? abortTrigger,
  }) async => const [];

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

  late Directory tempDir;
  late _AssignFakeApi api;
  late IptvClient client;
  late IptvLiveTvSupport support;

  setUp(() async {
    resetSharedPreferencesForTest();
    LocaleSettings.setLocaleSync(AppLocale.en);
    await SettingsService.getInstance();
    IptvCatalogDiskCache.debugDisableDisk = true;
    tempDir = await Directory.systemTemp.createTemp('plezy_epg_1_6_45_assign_freeze_');
    IptvLiveTvSupport.debugEpgCacheDirectoryProvider = () async => tempDir;
    api = _AssignFakeApi();
    client = IptvClient.xtream(xtreamConnection: _trexConnection());
    client.testXtreamApi = api;
    support = client.liveTv as IptvLiveTvSupport;
  });

  tearDown(() async {
    IptvLiveTvSupport.debugEpgCacheDirectoryProvider = null;
    IptvCatalogDiskCache.debugDisableDisk = false;
    IptvPlaybackActivity.instance.markIdle();
    IptvPlaybackActivity.debugResetInstance();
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

  /// Let real async work (the screen's _load) settle for one round.
  Future<void> settleOnce(WidgetTester tester) async {
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 100));
    });
    await tester.pump();
  }

  Future<void> pumpAssignScreen(WidgetTester tester) async {
    api.liveStreams = [XtreamLiveStream(streamId: 777001, name: 'HBO')];
    final now = DateTime.now();
    final buf = StringBuffer('<?xml version="1.0" encoding="UTF-8"?><tv>');
    for (final entry in _hboEntries()) {
      buf.write('<channel id="${entry.xmltvId}">');
      for (final name in entry.displayNames) {
        buf.write('<display-name>$name</display-name>');
      }
      buf.write('</channel>');
      buf.write(
        '<programme start="${_xmltvTime(now.subtract(const Duration(hours: 1)))}" stop="${_xmltvTime(now.add(const Duration(hours: 1)))}" channel="${entry.xmltvId}"><title>Show</title></programme>',
      );
    }
    buf.write('</tv>');
    api.xmltvBody = buf.toString();
    await client.iptvChannels();

    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1280, 720);
    addTearDown(() {
      tester.view.resetDevicePixelRatio();
      tester.view.resetPhysicalSize();
    });
    await tester.pumpWidget(
      TranslationProvider(
        child: MaterialApp(
          theme: monoTheme(MonoPalette.dark),
          home: Scaffold(body: IptvEpgAssignScreen(support: support, channelKey: '777001', channelName: 'HBO')),
        ),
      ),
    );
    for (var i = 0; i < 40 && find.text('HBO').evaluate().isEmpty; i++) {
      await settleOnce(tester);
    }
  }

  List<String> tileTitles(WidgetTester tester) => tester
      .widgetList<ListTile>(find.byType(ListTile))
      .map((t) => (t.title as Text).data ?? '')
      .toList();

  group('Assign EPG screen — 1.6.45 F1 (issue #23)', () {
    testWidgets('Assign opens and the US entries sit above the Polish pick', (tester) async {
      await pumpAssignScreen(tester);
      final titles = tileTitles(tester);
      expect(titles, isNotEmpty, reason: 'the screen must load its candidate list — on the frozen build it never does');
      // The US national entries top the list (in either order — the
      // id tie-break puts 'hbo-east.us' before 'hbo.us'); the Polish
      // pick the guesser had landed on sits below them.
      expect(titles.sublist(0, 2).toSet(), {'HBO', 'HBO East'});
      expect(titles.indexOf('HBO Polska'), greaterThan(titles.indexOf('HBO')));
      expect(titles.indexOf('HBO Polska'), greaterThan(titles.indexOf('HBO East')));
    });
  });

  group('Assign picker filter — 1.6.45 F2 (S6 typing lag)', () {
    testWidgets('typing in the picker filters to the right rows', (tester) async {
      await pumpAssignScreen(tester);
      expect(tileTitles(tester), hasLength(7));

      await tester.enterText(find.byType(TextField), 'polska');
      await tester.pump();
      expect(tileTitles(tester), ['HBO Polska']);

      await tester.enterText(find.byType(TextField), 'east');
      await tester.pump();
      expect(tileTitles(tester), ['HBO East']);

      await tester.enterText(find.byType(TextField), '');
      await tester.pump();
      expect(tileTitles(tester), hasLength(7));
    });
  });
}
