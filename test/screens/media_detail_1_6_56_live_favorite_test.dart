import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plezy/connection/connection.dart';
import 'package:plezy/database/app_database.dart';
import 'package:plezy/i18n/strings.g.dart';
import 'package:plezy/media/iptv_client.dart';
import 'package:plezy/media/iptv_live_tv.dart';
import 'package:plezy/media/live_tv_support.dart';
import 'package:plezy/media/media_backend.dart';
import 'package:plezy/media/media_item.dart';
import 'package:plezy/media/media_kind.dart';
import 'package:plezy/models/livetv_channel.dart';
import 'package:plezy/providers/download_provider.dart';
import 'package:plezy/providers/multi_server_provider.dart';
import 'package:plezy/screens/media_detail_screen.dart';
import 'package:plezy/services/download_manager_service.dart';
import 'package:plezy/services/download_storage_service.dart';
import 'package:plezy/services/iptv/xtream_api.dart';
import 'package:plezy/services/settings_service.dart';
import 'package:plezy/theme/mono_theme.dart';
import 'package:provider/provider.dart';

import '../test_helpers/prefs.dart';
import '../test_helpers/media_items.dart';
import '../test_helpers/multi_server_fixtures.dart';
import '../test_helpers/profile_navigation.dart';

/// PlenTV 1.6.56 — a favorite button on the channel detail screen.
///
/// The detail screen for a live channel (e.g. US| MTV HD) has play /
/// download / checkmark / menu and NO favorite button. The fix adds one
/// that toggles the channel in the SAME Favorites store the guide uses
/// (`IptvLiveTvSupport.fetch/setFavoriteChannels`, per-connection prefs
/// key) and reflects the state (filled star when favorited).
///
/// Failing-first: on base there is no favorite action for a live item,
/// so the "Add to Favorites" tooltip finder finds nothing, and the
/// resolver helper does not exist (compile failure).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    LocaleSettings.setLocaleSync(AppLocale.en);
  });

  setUp(() async {
    resetSharedPreferencesForTest();
    await SettingsService.getInstance();
  });

  group('liveChannelFavoriteTarget', () {
    test('Xtream live item resolves to the stream id', () {
      final target = liveChannelFavoriteTarget(
        _mtvItem(),
      );
      expect(target, isNotNull);
      expect(target!.source, 'server://trex/iptv');
      expect(target.key, '123');
    });

    test('M3U live item resolves to its tvg id, falling back to the stream URL', () {
      final withTvg = liveChannelFavoriteTarget(
        _m3uItem(epgChannelId: 'mtv.us', streamUrl: 'https://example.com/mtv.ts'),
      );
      expect(withTvg, isNotNull);
      expect(withTvg!.key, 'mtv.us');

      final withoutTvg = liveChannelFavoriteTarget(
        _m3uItem(epgChannelId: null, streamUrl: 'https://example.com/mtv.ts'),
      );
      expect(withoutTvg, isNotNull);
      expect(withoutTvg!.key, 'https://example.com/mtv.ts');
    });

    test('a non-live item resolves to null', () {
      expect(
        liveChannelFavoriteTarget(
          testMediaItem(id: 'movie_1', kind: MediaKind.movie, title: 'A Movie', serverId: 'plex-server'),
        ),
        isNull,
      );
      // A live-kind item in a non-live library is not a channel either.
      expect(
        liveChannelFavoriteTarget(
          testMediaItem(
            id: 'live:123',
            kind: MediaKind.unknown,
            title: 'US| MTV HD',
            serverId: 'trex',
            libraryId: 'iptv:trex:movies',
            libraryTitle: 'Trex — Movies',
          ),
        ),
        isNull,
      );
    });

    test('FavoriteChannel built from the target matches the guide store shape', () {
      final target = liveChannelFavoriteTarget(_mtvItem())!;
      final favorite = FavoriteChannel(source: target.source, id: target.key, title: 'US| MTV HD');
      expect(favorite.stableKey, favoriteChannelKey('server://trex/iptv', '123'));
    });
  });

  testWidgets('detail favorite button adds the channel to Favorites and reflects state', (tester) async {
    final client = IptvClient.xtream(xtreamConnection: _trexConnection());
    client.testXtreamApi = _DetailFavoriteFakeApi();
    final support = client.liveTv as IptvLiveTvSupport;
    final provider = testMultiServer(clients: [client]).provider;
    final downloads = await _makeDownloads(tester);
    _setDetailViewport(tester);

    await tester.pumpWidget(
      TranslationProvider(
        child: MultiProvider(
          providers: [
            ChangeNotifierProvider<MultiServerProvider>.value(value: provider),
            ChangeNotifierProvider<DownloadProvider>.value(value: downloads),
          ],
          child: MaterialApp(
            theme: monoTheme(MonoPalette.dark),
            home: withProfileNavigationScope(child: MediaDetailScreen(metadata: _mtvItem())),
          ),
        ),
      ),
    );
    await _settleDetail(tester);

    // Not favorited yet: the outline star offers to add it.
    expect(find.byTooltip('Add to Favorites'), findsOneWidget);
    expect(find.byTooltip('Remove from Favorites'), findsNothing);

    await tester.tap(find.byTooltip('Add to Favorites'));
    await _settleDetail(tester);

    // Favorited: the filled star offers to remove it, and the SAME
    // store the guide reads now holds the channel.
    expect(find.byTooltip('Remove from Favorites'), findsOneWidget);
    expect(find.byTooltip('Add to Favorites'), findsNothing);
    // The store read needs real-async time (its prefs channel answers
    // outside the fake-async zone) — awaiting it directly deadlocks.
    final stored = await tester.runAsync(support.fetchFavoriteChannels) ?? const [];
    expect(stored.map((f) => f.stableKey), contains(favoriteChannelKey('server://trex/iptv', '123')));

    await tester.tap(find.byTooltip('Remove from Favorites'));
    await _settleDetail(tester);

    expect(find.byTooltip('Add to Favorites'), findsOneWidget);
    final storedAfter = await tester.runAsync(support.fetchFavoriteChannels) ?? const [];
    expect(storedAfter.map((f) => f.stableKey), isNot(contains(favoriteChannelKey('server://trex/iptv', '123'))));
  });

  testWidgets('detail favorite button is absent for a non-live item', (tester) async {
    final provider = testMultiServer().provider;
    final downloads = await _makeDownloads(tester);
    _setDetailViewport(tester);
    final movie = testMediaItem(
      id: 'movie_1',
      backend: MediaBackend.plex,
      kind: MediaKind.movie,
      title: 'A Movie',
      serverId: 'plex-server',
    );
    await tester.pumpWidget(
      TranslationProvider(
        child: MultiProvider(
          providers: [
            ChangeNotifierProvider<MultiServerProvider>.value(value: provider),
            ChangeNotifierProvider<DownloadProvider>.value(value: downloads),
          ],
          child: MaterialApp(
            theme: monoTheme(MonoPalette.dark),
            home: withProfileNavigationScope(child: MediaDetailScreen(metadata: movie)),
          ),
        ),
      ),
    );
    await _settleDetail(tester);

    expect(find.byTooltip('Add to Favorites'), findsNothing);
    expect(find.byTooltip('Remove from Favorites'), findsNothing);
  });
}

/// The detail screen needs the downloads provider (its action bar reads
/// it) — same `forTesting` setup as media_detail_screen_test.dart.
Future<DownloadProvider> _makeDownloads(WidgetTester tester) async {
  final database = AppDatabase.forTesting(NativeDatabase.memory());
  final manager = DownloadManagerService(
    database: database,
    storageService: DownloadStorageService.instance,
    clientResolver: (serverId, {clientScopeId}) => null,
  )..recoveryFuture = Future<void>.value();
  final downloads = DownloadProvider.forTesting(downloadManager: manager, database: database);
  await tester.runAsync(downloads.ensureInitialized);
  addTearDown(() async {
    downloads.dispose();
    manager.dispose();
    await database.close();
  });
  return downloads;
}

/// A TV-size viewport: the detail action row overflows the default
/// 800x600 test surface.
void _setDetailViewport(WidgetTester tester) {
  tester.view.physicalSize = const Size(1280, 720);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

/// The detail screen animates forever (cycling backdrop), so
/// pumpAndSettle never returns. Bounded pumps plus real-time windows
/// for the async prefs read/write behind the favorite toggle — the
/// store read needs ~2 rounds before the button's state lands.
Future<void> _settleDetail(WidgetTester tester) async {
  for (var i = 0; i < 3; i++) {
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 200));
    });
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump();
  }
}

XtreamConnection _trexConnection() => XtreamConnection(
  id: 'trex',
  name: 'Trex',
  serverUrl: 'https://panel.example.com:8080',
  username: 'user',
  password: 'pass',
  createdAt: DateTime.utc(2026, 11, 6),
);

MediaItem _mtvItem() => testMediaItem(
  id: 'live:123',
  backend: MediaBackend.xtream,
  kind: MediaKind.unknown,
  title: 'US| MTV HD',
  serverId: 'trex',
  serverName: 'Trex',
  libraryId: 'iptv:trex:live',
  libraryTitle: 'Trex — Live TV',
  streamUrl: 'https://panel.example.com:8080/live/user/pass/123.ts',
  epgChannelId: 'mtv.us',
);

MediaItem _m3uItem({required String? epgChannelId, required String streamUrl}) => testMediaItem(
  id: 'm3u:${epgChannelId ?? 'US| MTV HD'}',
  backend: MediaBackend.xtream,
  kind: MediaKind.unknown,
  title: 'US| MTV HD',
  serverId: 'trex',
  serverName: 'Trex',
  libraryId: 'iptv:trex:live',
  libraryTitle: 'Trex — Live TV',
  streamUrl: streamUrl,
  epgChannelId: epgChannelId,
);

class _DetailFavoriteFakeApi extends XtreamApi {
  _DetailFavoriteFakeApi()
    : super(serverUrl: 'https://panel.example.com:8080', username: 'user', password: 'pass');

  @override
  Future<List<XtreamLiveStream>> getLiveStreams({String? categoryId, Future<void>? abortTrigger}) async =>
      const [];
}
