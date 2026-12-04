import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plezy/focus/dpad_navigator.dart';
import 'package:plezy/focus/key_event_utils.dart';
import 'package:plezy/i18n/strings.g.dart';
import 'package:plezy/media/ids.dart';
import 'package:plezy/media/media_backend.dart';
import 'package:plezy/media/media_item.dart';
import 'package:plezy/media/media_kind.dart';
import 'package:plezy/media/media_library.dart';
import 'package:plezy/media/media_person.dart';
import 'package:plezy/media/media_server_client.dart';
import 'package:plezy/media/server_capabilities.dart';
import 'package:plezy/mixins/refreshable.dart';
import 'package:plezy/utils/media_server_http_client.dart';
import 'package:plezy/providers/hidden_libraries_provider.dart';
import 'package:plezy/providers/libraries_provider.dart';
import 'package:plezy/providers/multi_server_provider.dart';
import 'package:plezy/screens/search_screen.dart';
import 'package:plezy/services/multi_server_manager.dart';
import 'package:plezy/services/settings_service.dart';
import 'package:plezy/services/storage_service.dart';
import 'package:plezy/theme/mono_theme.dart';
import 'package:plezy/utils/platform_detector.dart';
import 'package:plezy/widgets/focusable_tab_chip.dart';
import 'package:provider/provider.dart';

import '../test_helpers/prefs.dart';
import '../test_helpers/media_items.dart';
import '../test_helpers/multi_server_fixtures.dart';

/// PlenTV 1.6.56 — the search screen gets a Live TV category chip.
///
/// The owner can search live TV channels and they show in results, but
/// he cannot set Live TV as a category: the scope strip only lists
/// "All libraries" + one chip per visible library, and the IPTV client
/// exposes no live MediaLibrary (only Movies and Series), so Live TV
/// never gets a chip. The fix adds a Live TV scope chip right after
/// "All libraries" that filters results to live TV channels
/// (libraryId ending in `:live`).
///
/// Failing-first: on base there is no "Live TV" chip at all, so the tap
/// finder finds nothing.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    LocaleSettings.setLocaleSync(AppLocale.en);
  });

  setUp(() async {
    _resetGlobalTestState();
    resetSharedPreferencesForTest();
    await SettingsService.getInstance();
    await StorageService.getInstance();
  });

  tearDown(_resetGlobalTestState);

  testWidgets('Live TV scope chip filters results to live channels only', (tester) async {
    final (key, _, _) = await _pumpLiveTvScopeSearchScreen(
      tester,
      plexItems: [_sherlockMovie()],
      trexItems: [_mtvChannel(), _trexGameOfThrones()],
      libraries: [_trexMoviesLibrary(), _trexSeriesLibrary(), _plexMoviesLibrary(), _plexTvShowsLibrary()],
    );
    await tester.pumpAndSettle();

    // The chip is in the strip before any search runs.
    expect(find.widgetWithText(FocusableTabChip, 'Live TV'), findsOneWidget);

    (key.currentState! as SearchInputFocusable).submitSearchQuery('mtv');
    await tester.pumpAndSettle();
    expect(find.text('US| MTV HD'), findsOneWidget);

    await tester.tap(find.widgetWithText(FocusableTabChip, 'Live TV'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<FocusableTabChip>(find.widgetWithText(FocusableTabChip, 'Live TV')).isSelected,
      isTrue,
    );

    // Only the live channel survives the scope — the Plex movie and the
    // Trex series row are gone.
    expect(find.text('US| MTV HD'), findsOneWidget);
    expect(find.text('Sherlock Holmes: A Game of Shadows'), findsNothing);
    expect(find.text('EN - Game Of Thrones (2011)'), findsNothing);
  });

  testWidgets('tapping All libraries again restores the unscoped results', (tester) async {
    final (key, _, _) = await _pumpLiveTvScopeSearchScreen(
      tester,
      plexItems: [_sherlockMovie()],
      trexItems: [_mtvChannel(), _trexGameOfThrones()],
      libraries: [_trexMoviesLibrary(), _trexSeriesLibrary(), _plexMoviesLibrary(), _plexTvShowsLibrary()],
    );
    await tester.pumpAndSettle();

    (key.currentState! as SearchInputFocusable).submitSearchQuery('mtv');
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FocusableTabChip, 'Live TV'));
    await tester.pumpAndSettle();
    expect(find.text('US| MTV HD'), findsOneWidget);

    await tester.tap(find.widgetWithText(FocusableTabChip, 'All libraries'));
    await tester.pumpAndSettle();
    expect(find.text('US| MTV HD'), findsOneWidget);
    expect(find.text('Sherlock Holmes: A Game of Shadows'), findsOneWidget);
    expect(find.text('EN - Game Of Thrones (2011)'), findsOneWidget);
  });
}

/// The live channel: an Xtream live row — MediaKind.unknown in the
/// synthetic `:live` library, exactly as the IPTV client builds it
/// (`id: 'live:<streamId>'`, libraryId `iptv:<id>:live`).
MediaItem _mtvChannel() => testMediaItem(
  id: 'live:123',
  backend: MediaBackend.xtream,
  kind: MediaKind.unknown,
  title: 'US| MTV HD',
  serverId: 'conn-xt-1',
  serverName: 'Trex',
  libraryId: 'iptv:conn-xt-1:live',
  libraryTitle: 'Trex — Live TV',
);

MediaItem _sherlockMovie() => testMediaItem(
  id: 'sherlock',
  backend: MediaBackend.plex,
  kind: MediaKind.movie,
  title: 'Sherlock Holmes: A Game of Shadows',
  serverId: 'plex-server',
  serverName: 'HOME PC',
  libraryId: '1',
  libraryTitle: 'Movies',
);

MediaItem _trexGameOfThrones() => testMediaItem(
  id: 'got',
  backend: MediaBackend.plex,
  kind: MediaKind.show,
  title: 'EN - Game Of Thrones (2011)',
  serverId: 'conn-xt-1',
  serverName: 'Trex',
  libraryId: 'iptv:conn-xt-1:series',
  libraryTitle: 'Trex — Series',
);

MediaLibrary _trexMoviesLibrary() => const MediaLibrary(
  id: 'iptv:conn-xt-1:movies',
  backend: MediaBackend.xtream,
  title: 'Trex — Movies',
  kind: MediaKind.movie,
  serverId: 'conn-xt-1',
  serverName: 'Trex',
);

MediaLibrary _trexSeriesLibrary() => const MediaLibrary(
  id: 'iptv:conn-xt-1:series',
  backend: MediaBackend.xtream,
  title: 'Trex — Series',
  kind: MediaKind.show,
  serverId: 'conn-xt-1',
  serverName: 'Trex',
);

MediaLibrary _plexMoviesLibrary() => const MediaLibrary(
  id: '1',
  backend: MediaBackend.plex,
  title: 'Movies',
  kind: MediaKind.movie,
  serverId: 'plex-server',
  serverName: 'HOME PC',
);

MediaLibrary _plexTvShowsLibrary() => const MediaLibrary(
  id: '2',
  backend: MediaBackend.plex,
  title: 'TV Shows',
  kind: MediaKind.show,
  serverId: 'plex-server',
  serverName: 'HOME PC',
);

/// Pumps the real SearchScreen with a Plex fake + a Trex fake registered
/// in the MultiServerManager and [libraries] in the LibrariesProvider.
/// Copied from the build #19 scope harness
/// (search_screen_build19_scope_widget_test.dart).
Future<(GlobalKey<State<SearchScreen>>, _LiveTvScopeFakeClient, _LiveTvScopeFakeClient)>
_pumpLiveTvScopeSearchScreen(
  WidgetTester tester, {
  required List<MediaItem> plexItems,
  required List<MediaItem> trexItems,
  required List<MediaLibrary> libraries,
}) async {
  TvDetectionService.debugSetAppleTVOverride(true);
  tester.view.devicePixelRatio = 1.0;
  tester.view.physicalSize = const Size(1280, 720);
  addTearDown(() {
    tester.view.resetDevicePixelRatio();
    tester.view.resetPhysicalSize();
  });

  final plexClient = _LiveTvScopeFakeClient(
    serverIdValue: 'plex-server',
    serverNameValue: 'HOME PC',
    backendValue: MediaBackend.plex,
    items: plexItems,
  );
  final trexClient = _LiveTvScopeFakeClient(
    serverIdValue: 'conn-xt-1',
    serverNameValue: 'Trex',
    backendValue: MediaBackend.xtream,
    items: trexItems,
  );
  final manager = MultiServerManager();
  manager.debugRegisterClientForTesting(plexClient);
  manager.debugRegisterClientForTesting(trexClient);
  final provider = testMultiServerProvider(manager);
  addTearDown(provider.dispose);

  final hiddenLibraries = HiddenLibrariesProvider();
  addTearDown(hiddenLibraries.dispose);

  final librariesProvider = LibrariesProvider();
  addTearDown(librariesProvider.dispose);
  await librariesProvider.updateLibraryOrder(libraries);

  final key = GlobalKey<State<SearchScreen>>();
  await tester.pumpWidget(
    TranslationProvider(
      child: MultiProvider(
        providers: [
          ChangeNotifierProvider<MultiServerProvider>.value(value: provider),
          ChangeNotifierProvider<HiddenLibrariesProvider>.value(value: hiddenLibraries),
          ChangeNotifierProvider<LibrariesProvider>.value(value: librariesProvider),
        ],
        child: MaterialApp(
          theme: monoTheme(MonoPalette.dark),
          home: SearchScreen(key: key),
        ),
      ),
    ),
  );
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });
  return (key, plexClient, trexClient);
}

/// Minimal fake server client: returns its rows for every query.
/// Copied from the build #19 scope harness.
class _LiveTvScopeFakeClient implements MediaServerClient {
  final String serverIdValue;
  final String serverNameValue;
  final MediaBackend backendValue;
  final List<MediaItem> items;

  _LiveTvScopeFakeClient({
    required this.serverIdValue,
    required this.serverNameValue,
    required this.backendValue,
    required this.items,
  });

  @override
  ServerId get serverId => ServerId(serverIdValue);

  @override
  String? get serverName => serverNameValue;

  @override
  MediaBackend get backend => backendValue;

  @override
  ServerCapabilities get capabilities => ServerCapabilities.plex;

  @override
  Future<List<MediaItem>> searchItems(
    String query, {
    int limit = 100,
    AbortController? abort,
    Set<String> excludedLibraryIds = const {},
    bool onlineAllowed = false,
  }) async {
    abort?.throwIfAborted();
    return items;
  }

  @override
  Future<List<MediaPerson>> searchPeople(
    String query, {
    int limit = defaultPeopleSearchLimit,
    AbortController? abort,
    Set<String> excludedLibraryIds = const {},
  }) async => const [];

  @override
  Future<List<MediaLibrary>> fetchLibraries() async => const [];

  @override
  void close() {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void _resetGlobalTestState() {
  FocusManager.instance.primaryFocus?.unfocus();
  HardwareKeyboard.instance.clearState();
  SelectKeyUpSuppressor.clearSuppression();
  BackKeyUpSuppressor.clearSuppression();
  BackKeyCoordinator.clear();
  TvDetectionService.debugSetAppleTVOverride(null);
  TvDetectionService.setForceTVSync(false);
  SettingsService.resetForTesting();
}
