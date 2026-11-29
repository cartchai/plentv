import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:plezy/connection/connection.dart';
import 'package:plezy/exceptions/media_server_exceptions.dart';
import 'package:plezy/focus/input_mode_tracker.dart';
import 'package:plezy/i18n/strings.g.dart';
import 'package:plezy/media/ids.dart';
import 'package:plezy/media/iptv_client.dart';
import 'package:plezy/media/iptv_live_tv.dart';
import 'package:plezy/media/live_tv_support.dart';
import 'package:plezy/media/media_backend.dart';
import 'package:plezy/media/server_capabilities.dart';
import 'package:plezy/models/livetv_channel.dart';
import 'package:plezy/models/livetv_program.dart';
import 'package:plezy/mpv/models.dart' as mpv_models;
import 'package:plezy/mpv/player/player.dart';
import 'package:plezy/mpv/player/player_state.dart';
import 'package:plezy/mpv/player/player_streams.dart';
import 'package:plezy/providers/multi_server_provider.dart';
import 'package:plezy/screens/livetv/cable_box/cable_box_guide_screen.dart';
import 'package:plezy/screens/livetv/live_tv_screen.dart';
import 'package:plezy/screens/livetv/tabs/guide_tab.dart';
import 'package:plezy/screens/settings/iptv_refusals_screen.dart';
import 'package:plezy/services/iptv/iptv_catalog_cache.dart';
import 'package:plezy/services/iptv/iptv_refusal_log.dart';
import 'package:plezy/services/iptv/xtream_api.dart';
import 'package:plezy/services/multi_server_manager.dart';
import 'package:plezy/services/settings_service.dart';
import 'package:plezy/theme/mono_theme.dart';
import 'package:provider/provider.dart';

import '../../test_helpers/multi_server_fixtures.dart';
import '../../test_helpers/prefs.dart';

/// 1.6.37 cable box guide beta (spec §11): the beta screen pumped
/// directly with a REAL [IptvClient] backed by a Completer-controlled
/// fake Xtream API — the same harness shape as the GuideTab IPTV tests.
/// No network, no streams, no native player (a [_FakePlayer] stands
/// in for the preview, and a stub records fullscreen requests).
///
/// The toggle integration test at the bottom pumps the real
/// [LiveTvScreen] with the fake-support harness from
/// live_tv_screen_test.dart instead, and proves the beta replaces the
/// whole tab when the pref is on and the old guide is untouched when
/// it is off.

XtreamConnection _trexConnection() => XtreamConnection(
  id: 'trex',
  name: 'Trex',
  serverUrl: 'https://panel.example.com:8080',
  username: 'user',
  password: 'pass',
  createdAt: DateTime.utc(2026, 11, 6),
);

/// Fake provider: two live channels (100 has catch-up, 101 does not) in
/// two categories, and a short-EPG that only resolves when the test
/// completes it. Set [channelCount] to 55205 for the Trex-scale test —
/// the channels are then numbered 'Channel 100'..'Channel 552...',
/// alternating categories '1'/'2'.
class _EpgControllableApi extends XtreamApi {
  _EpgControllableApi()
    : super(serverUrl: 'https://panel.example.com:8080', username: 'user', password: 'pass');

  final Map<String, Completer<List<XtreamEpgProgram>>> pending = {};
  int epgCalls = 0;
  int channelCount = 2;

  /// When set, the feed throws THIS error instead of loading empty —
  /// so a test can make the feed fail with a 403 (denial).
  Object? failXmltvError;

  @override
  Future<List<XtreamLiveStream>> getLiveStreams({String? categoryId, Future<void>? abortTrigger}) async {
    if (channelCount != 2) {
      return List.generate(
        channelCount,
        (i) => XtreamLiveStream(
          streamId: 100 + i,
          name: 'Channel ${100 + i}',
          categoryId: i.isEven ? '1' : '2',
        ),
      );
    }
    return const [
      XtreamLiveStream(
        streamId: 100,
        name: 'Trex News',
        categoryId: '1',
        tvArchive: true,
        tvArchiveDuration: 86400,
      ),
      XtreamLiveStream(streamId: 101, name: 'Trex Sports', categoryId: '2'),
    ];
  }

  @override
  Future<List<XtreamEpgProgram>> getShortEpg(String streamId, {int limit = 4, Duration? timeout, Future<void>? abortTrigger}) {
    epgCalls++;
    final completer = Completer<List<XtreamEpgProgram>>();
    pending[streamId] = completer;
    return completer.future;
  }

  @override
  Future<XmltvFeedFetch> getXmltvFeed({String? etag, String? lastModified, Duration timeout = const Duration(seconds: 120), Future<void>? abortTrigger}) async {
    return (
      bytes: Stream<List<int>>.value(utf8.encode(await _cannedXmltvBody(timeout: timeout, abortTrigger: abortTrigger))),
      notModified: false,
      etag: null,
      lastModified: null,
    );
  }

  Future<String> _cannedXmltvBody({Duration timeout = const Duration(seconds: 120), Future<void>? abortTrigger}) async {
    if (failXmltvError != null) throw failXmltvError!;
    return '<?xml version="1.0" encoding="UTF-8"?><tv></tv>';
  }

  void complete(String streamId, List<XtreamEpgProgram> programs) =>
      pending[streamId]?.complete(programs);

  void completeEmpty(String streamId) => pending[streamId]?.complete(const []);

  void completeError(String streamId, Object error) => pending[streamId]?.completeError(error);
}

XtreamEpgProgram _epg({
  String id = 'p1',
  String title = 'Show',
  required DateTime start,
  required DateTime end,
}) => XtreamEpgProgram(
  id: id,
  title: title,
  description: '',
  startTimestamp: start.millisecondsSinceEpoch ~/ 1000,
  stopTimestamp: end.millisecondsSinceEpoch ~/ 1000,
);

/// A fake [Player] that records every open/stop/dispose — copied from
/// live_tv_mini_player_test.dart so the beta preview tests can prove
/// the guide drives exactly one player and the second OK hands the
/// channel to fullscreen.
final class _FakePlayer implements Player {
  _FakePlayer() {
    streams = PlayerStreams(
      playing: _playing.stream,
      completed: const Stream<bool>.empty(),
      buffering: _buffering.stream,
      position: const Stream<Duration>.empty(),
      duration: const Stream<Duration>.empty(),
      seekable: const Stream<bool>.empty(),
      buffer: const Stream<Duration>.empty(),
      volume: const Stream<double>.empty(),
      rate: const Stream<double>.empty(),
      tracks: const Stream<mpv_models.Tracks>.empty(),
      track: const Stream<mpv_models.TrackSelection>.empty(),
      log: const Stream<mpv_models.PlayerLog>.empty(),
      error: _error.stream,
      audioDevice: const Stream<mpv_models.AudioDevice>.empty(),
      audioDevices: const Stream<List<mpv_models.AudioDevice>>.empty(),
      bufferRanges: const Stream<List<mpv_models.BufferRange>>.empty(),
      playbackRestart: const Stream<void>.empty(),
      fileLoadFailed: _fileLoadFailed.stream,
      backendSwitched: const Stream<void>.empty(),
    );
  }

  final _playing = StreamController<bool>.broadcast();
  final _buffering = StreamController<bool>.broadcast();
  final _error = StreamController<mpv_models.PlayerError>.broadcast();
  final _fileLoadFailed = StreamController<void>.broadcast();

  @override
  late final PlayerStreams streams;

  @override
  PlayerState state = const PlayerState();

  @override
  String get playerType => 'mpv';

  final List<String> openedUris = [];
  final List<String> setProperties = [];
  final List<double> volumes = [];
  var openCount = 0;
  var playCount = 0;
  var pauseCount = 0;
  var stopCount = 0;
  var disposeCount = 0;
  var isPlaying = false;

  @override
  Future<void> open(
    mpv_models.Media media, {
    bool play = true,
    bool isLive = false,
    bool isIptv = false,
    List<mpv_models.SubtitleTrack>? externalSubtitles,
    Duration? timelineDuration,
    Duration timelineOffset = Duration.zero,
    bool startOnGlVo = false,
  }) async {
    openCount++;
    openedUris.add(media.uri);
    if (play) {
      isPlaying = true;
      _playing.add(true);
    }
  }

  @override
  Future<void> play() async {
    playCount++;
    isPlaying = true;
    _playing.add(true);
  }

  @override
  Future<void> pause() async {
    pauseCount++;
    isPlaying = false;
    _playing.add(false);
  }

  @override
  Future<void> playOrPause() async {
    if (isPlaying) {
      await pause();
    } else {
      await play();
    }
  }

  @override
  Future<void> stop() async {
    stopCount++;
    isPlaying = false;
    _playing.add(false);
  }

  @override
  Future<void> setVolume(double volume) async => volumes.add(volume);

  @override
  Future<void> setProperty(String name, String value) async => setProperties.add('$name=$value');

  @override
  Future<void> dispose({bool preserveDisplayMode = false}) async => disposeCount++;

  Future<void> close() async {
    await _playing.close();
    await _buffering.close();
    await _error.close();
    await _fileLoadFailed.close();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class _CableBoxHarness {
  final _EpgControllableApi api = _EpgControllableApi();
  late final IptvClient client;
  late final MultiServerProvider provider;

  /// The channel list handed to the screen. Hide replaces it with a
  /// NEW list (the screen's filter cache keys on list identity, so an
  /// in-place mutation would be invisible to it).
  List<LiveTvChannel> visibleChannels = [];

  /// Favourites are test-local state; the screen reads them through
  /// [isFavoriteChannel] and the test rebuilds after a toggle.
  final Set<String> favorites = {};

  /// Every player the preview controller creates, in creation order.
  final List<_FakePlayer> players = [];

  /// Channels the test's fullscreen stub was asked to open.
  final List<LiveTvChannel> fullscreenRequests = [];

  /// Times the screen asked to move focus up to the side rail
  /// (BACK with the groups column open, or LEFT in the column).
  int navigateUpCalls = 0;

  /// Rebuilds the pumped subtree (captured from the StatefulBuilder).
  /// The favourite row flips in place because the menu rebuilds with
  /// the new state — without this the tap would look like a no-op.
  late StateSetter rebuild;

  Future<void> init() async {
    client = IptvClient.xtream(xtreamConnection: _trexConnection());
    client.testXtreamApi = api;
    visibleChannels = await client.iptvChannels();
    final manager = MultiServerManager()..debugRegisterClientForTesting(client);
    provider = testMultiServerProvider(manager)
      ..debugSetLiveTvServersForTesting([
        LiveTvServerInfo(serverId: 'trex', dvrKey: 'dvr-trex'),
      ]);
  }

  Future<void> pump(
    WidgetTester tester, {
    bool initialFavorites = false,
    bool allChannelsHidden = false,
    List<LiveTvChannel>? channelsOverride,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1280, 720);
    addTearDown(() {
      tester.view.resetDevicePixelRatio();
      tester.view.resetPhysicalSize();
    });

    await tester.pumpWidget(
      TranslationProvider(
        child: InputModeTracker(
          child: ChangeNotifierProvider<MultiServerProvider>.value(
            value: provider,
            child: MaterialApp(
              theme: monoTheme(MonoPalette.dark),
              home: Scaffold(
                body: StatefulBuilder(
                  builder: (context, setState) {
                    rebuild = setState;
                    return CableBoxGuideScreen(
                      channels: channelsOverride ?? visibleChannels,
                      categoriesByServer: const {
                        'trex': [
                          (id: '1', name: 'General'),
                          (id: '2', name: 'Sports'),
                        ],
                      },
                      isFavoriteChannel: (c) => favorites.contains(c.key),
                      onToggleFavorite: (c) {
                        if (favorites.contains(c.key)) {
                          favorites.remove(c.key);
                        } else {
                          favorites.add(c.key);
                        }
                        rebuild(() {});
                      },
                      onHideChannel: (c) {
                        visibleChannels = visibleChannels.where((x) => x.key != c.key).toList();
                        rebuild(() {});
                      },
                      channelCategory: (c) async => c.categoryId == null
                          ? null
                          : (
                              id: c.categoryId!,
                              name: c.categoryId == '1' ? 'General' : 'Sports',
                              hidden: false,
                            ),
                      onNavigateUp: () => navigateUpCalls++,
                      initialFavorites: initialFavorites,
                      allChannelsHidden: allChannelsHidden,
                      debugPlayerFactory: () {
                        final player = _FakePlayer();
                        players.add(player);
                        return player;
                      },
                      debugVideoBuilder: (context, player) =>
                          const SizedBox(key: Key('cable-box-video-surface')),
                      debugFullscreenHandler: (channel) async => fullscreenRequests.add(channel),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
  }

  /// Pump until the guide has asked for the EPG of [count] channels
  /// (same real-event-loop yield as the guide EPG tests: the persisted
  /// cache read is real dart:io and never completes in fake async).
  Future<void> waitForEpgCalls(WidgetTester tester, int count) async {
    for (var i = 0; i < 10 && api.epgCalls < count; i++) {
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(api.epgCalls, count);
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });
    await tester.pump();
  }

  /// Bounded settle (same shape as the guide harness): pumpAndSettle
  /// never returns here — the idle sweep's async pass keeps a frame
  /// scheduled past its budget.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 100));
      });
      await tester.pump(const Duration(milliseconds: 250));
    }
  }

  /// Drain a short-EPG fetch the idle sweep started after the test's
  /// own completes — its Completer is never completed by the test, so
  /// its 15 s first-paint timer is still pending at disposal
  /// ("A Timer is still pending"). Call AFTER the final expects.
  /// [iterations] is 12 for the two-channel tests; the Trex-scale
  /// test needs 30 (15 s of fake time) so all five 2 s-apart sweep
  /// passes fire and settle. Ends by pumping the screen away, which
  /// cancels its periodic now-ticker and sweep timer in dispose.
  Future<void> drainPendingEpg(WidgetTester tester, {int iterations = 12}) async {
    for (var i = 0; i < iterations; i++) {
      await tester.pump(const Duration(milliseconds: 250));
      for (final entry in api.pending.entries.toList()) {
        if (!entry.value.isCompleted) entry.value.complete(const []);
      }
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 100));
      });
      await tester.pump(const Duration(milliseconds: 250));
      bool hasUnanswered() => api.pending.values.any((c) => !c.isCompleted);
      if (!hasUnanswered()) {
        await tester.pump(const Duration(milliseconds: 250));
        if (!hasUnanswered()) break;
      }
    }
    await tester.pumpWidget(const SizedBox.shrink());
  }

  /// Two programmes per channel: one airing now, one starting in an
  /// hour. 'Morning News'/'Sports Live' air now; 'Midday News'/
  /// 'Sports Tonight' are the future programmes the dropdown test
  /// lands on.
  void completeProgrammes() {
    final now = DateTime.now();
    api.complete('100', [
      _epg(
        id: 'n1',
        title: 'Morning News',
        start: now.subtract(const Duration(minutes: 30)),
        end: now.add(const Duration(minutes: 30)),
      ),
      _epg(
        id: 'n2',
        title: 'Midday News',
        start: now.add(const Duration(hours: 1)),
        end: now.add(const Duration(hours: 2)),
      ),
    ]);
    api.complete('101', [
      _epg(
        id: 's1',
        title: 'Sports Live',
        start: now.subtract(const Duration(minutes: 30)),
        end: now.add(const Duration(minutes: 30)),
      ),
      _epg(
        id: 's2',
        title: 'Sports Tonight',
        start: now.add(const Duration(hours: 1)),
        end: now.add(const Duration(hours: 2)),
      ),
    ]);
  }

  /// Long-OK: hold the select key past the 500 ms long-press line,
  /// then release. The context menu opens on the timer, not on the
  /// release — so a plain sendKeyEvent (down+up with no time between)
  /// would be a short press instead.
  Future<void> longPressOk(WidgetTester tester) async {
    await tester.sendKeyDownEvent(LogicalKeyboardKey.enter);
    await tester.pump(const Duration(milliseconds: 600));
    await tester.sendKeyUpEvent(LogicalKeyboardKey.enter);
    await tester.pump();
  }

  void dispose() => provider.dispose();
}

/// The 2 px now-line: the only widget in the tree painted with the
/// now-line colour (0xFF384C5C).
Finder get _nowLineFinder => find.byWidgetPredicate(
  (widget) => widget is Container && widget.color == const Color(0xFF384C5C),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() => initializeDateFormatting('en'));

  late Directory epgTempDir;

  setUp(() async {
    resetSharedPreferencesForTest();
    IptvRefusalLog.debugResetInstance();
    LocaleSettings.setLocaleSync(AppLocale.en);
    await SettingsService.getInstance();
    epgTempDir = await Directory.systemTemp.createTemp('plezy_epg_cable_box_');
    IptvLiveTvSupport.debugEpgCacheDirectoryProvider = () async => epgTempDir;
    IptvCatalogDiskCache.debugDisableDisk = true;
  });

  tearDown(() async {
    IptvRefusalLog.debugResetInstance();
    IptvCatalogDiskCache.debugDisableDisk = false;
    IptvLiveTvSupport.debugEpgCacheDirectoryProvider = null;
    if (await epgTempDir.exists()) await epgTempDir.delete(recursive: true);
  });

  testWidgets('beta guide renders the grid with channels, programmes, and the now-line', (tester) async {
    final harness = _CableBoxHarness();
    addTearDown(harness.dispose);
    await harness.init();
    await harness.pump(tester);
    await harness.waitForEpgCalls(tester, 2);
    harness.completeProgrammes();
    await harness.settle(tester);

    // Both channels and both airing programmes are on the grid; the
    // old guide's hour placeholders never appear in the beta.
    expect(find.text('Trex News'), findsWidgets);
    expect(find.text('Trex Sports'), findsWidgets);
    expect(find.text('Morning News'), findsWidgets);
    expect(find.text('Sports Live'), findsWidgets);
    expect(find.text('No information available'), findsNothing);
    // The 2 px now-line is drawn (now is inside the 6 h window).
    expect(_nowLineFinder, findsOneWidget);
    // No status strip while nothing is refused or stale.
    expect(find.text(t.iptv.epgGuideDenied), findsNothing);

    await harness.drainPendingEpg(tester);
  });

  testWidgets('info pane follows the focused programme', (tester) async {
    final harness = _CableBoxHarness();
    addTearDown(harness.dispose);
    await harness.init();
    await harness.pump(tester);
    await harness.waitForEpgCalls(tester, 2);
    harness.completeProgrammes();
    await harness.settle(tester);

    // RIGHT from the channel cell lands on the airing programme; the
    // info pane (top-right) shows its title as well as the grid cell.
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();
    expect(find.text('Morning News'), findsNWidgets(2));

    // DOWN keeps the time anchor: row 1's airing programme takes
    // over the info pane and the old title drops back to the grid
    // cell alone.
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pump();
    expect(find.text('Sports Live'), findsNWidgets(2));
    expect(find.text('Morning News'), findsOneWidget);

    await harness.drainPendingEpg(tester);
  });

  testWidgets('groups column opens from the left, filters by category, and closes', (tester) async {
    final harness = _CableBoxHarness();
    addTearDown(harness.dispose);
    await harness.init();
    await harness.pump(tester);
    await harness.waitForEpgCalls(tester, 2);
    harness.completeProgrammes();
    await harness.settle(tester);

    // Closed at first: no groups header, both channels on the grid.
    expect(find.text(t.liveTv.cableBox.groups), findsNothing);
    expect(find.text('Trex News'), findsWidgets);
    expect(find.text('Trex Sports'), findsWidgets);

    // LEFT at the leftmost cell slides the groups column in —
    // Favorites first, then All channels, then the server's
    // categories in provider order. "All channels" reads three
    // times while the column is open: the top-band group label, the
    // global row, and the per-server row under the server header.
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pump();
    expect(find.text(t.liveTv.cableBox.groups), findsOneWidget);
    expect(find.text(t.liveTv.cableBox.favorites), findsOneWidget);
    expect(find.text(t.liveTv.cableBox.allChannels), findsNWidgets(3));
    expect(find.text('General'), findsOneWidget);
    expect(find.text('Sports'), findsOneWidget);

    // Picking Sports filters the guide to that category's channel
    // only (an in-memory filter — no re-fetch) and closes the column.
    final epgCallsBefore = harness.api.epgCalls;
    await tester.tap(find.text('Sports'));
    await tester.pump();
    expect(find.text(t.liveTv.cableBox.groups), findsNothing);
    expect(find.text('Trex News'), findsNothing);
    expect(find.text('Trex Sports'), findsWidgets);
    // Only the newly visible rows may fetch EPG — never the whole
    // category (27k+ channels at Trex scale would be an eager load).
    expect(harness.api.epgCalls - epgCallsBefore, lessThanOrEqualTo(16));

    // Back to All channels restores the full grid. The global row
    // is the second "All channels" in tree order (the first is the
    // top-band label, the third the per-server row).
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pump();
    await tester.tap(find.text(t.liveTv.cableBox.allChannels).at(1));
    await tester.pump();
    expect(find.text('Trex News'), findsWidgets);
    expect(find.text('Trex Sports'), findsWidgets);

    await harness.drainPendingEpg(tester);
  });

  testWidgets('first OK tunes the preview, second OK goes fullscreen', (tester) async {
    final harness = _CableBoxHarness();
    addTearDown(harness.dispose);
    await harness.init();
    await harness.pump(tester);
    await harness.waitForEpgCalls(tester, 2);
    harness.completeProgrammes();
    await harness.settle(tester);

    // No preview before any channel is tuned.
    expect(find.byKey(const Key('cable-box-video-surface')), findsNothing);

    // RIGHT lands on the airing programme; first OK retunes the
    // preview on the one player.
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await harness.settle(tester);
    expect(harness.players, hasLength(1));
    expect(harness.players.single.openCount, 1);
    expect(harness.players.single.openedUris.single, contains('live'));
    expect(find.byKey(const Key('cable-box-video-surface')), findsOneWidget);

    // Second OK on the same playing channel goes fullscreen instead
    // of retuning.
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    await tester.pump();
    expect(harness.fullscreenRequests.map((c) => c.displayName), ['Trex News']);
    expect(harness.players.single.openCount, 1);

    await harness.drainPendingEpg(tester);
  });

  testWidgets('OK on a future programme opens the anchored dropdown', (tester) async {
    final harness = _CableBoxHarness();
    addTearDown(harness.dispose);
    await harness.init();
    await harness.pump(tester);
    await harness.waitForEpgCalls(tester, 2);
    harness.completeProgrammes();
    await harness.settle(tester);

    // RIGHT twice: airing programme, then the future one.
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();
    expect(find.text('Midday News'), findsNWidgets(2));

    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    // The dropdown offers the program description (no Record row:
    // this server has no DVR, so recording does not apply).
    expect(find.text(t.liveTv.cableBox.programDescription), findsOneWidget);
    expect(find.text(t.liveTv.cableBox.record), findsNothing);

    // BACK closes the dropdown and leaves the guide in place.
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    expect(find.text(t.liveTv.cableBox.programDescription), findsNothing);
    expect(find.text('Midday News'), findsWidgets);

    await harness.drainPendingEpg(tester);
  });

  testWidgets('long OK opens the context menu; favourite flips in place and filters Favorites', (tester) async {
    final harness = _CableBoxHarness();
    addTearDown(harness.dispose);
    await harness.init();
    await harness.pump(tester);
    await harness.waitForEpgCalls(tester, 2);
    harness.completeProgrammes();
    await harness.settle(tester);

    // Long-OK on the focused channel cell opens the context menu.
    await harness.longPressOk(tester);
    expect(find.text(t.liveTv.cableBox.addToFavorites), findsOneWidget);
    expect(find.text(t.liveTv.cableBox.hideChannel), findsOneWidget);

    // Tapping Add to Favorites keeps the menu open and the row flips
    // to Remove — the change is visible without leaving the menu.
    await tester.tap(find.text(t.liveTv.cableBox.addToFavorites));
    await tester.pump();
    expect(find.text(t.liveTv.cableBox.removeFromFavorites), findsOneWidget);
    expect(find.text(t.liveTv.cableBox.addToFavorites), findsNothing);
    expect(harness.favorites, contains('100'));

    // BACK closes the menu; the Favorites group now holds only the
    // channel just favourited.
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    expect(find.text(t.liveTv.cableBox.removeFromFavorites), findsNothing);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pump();
    await tester.tap(find.text(t.liveTv.cableBox.favorites));
    await tester.pump();
    expect(find.text('Trex News'), findsWidgets);
    expect(find.text('Trex Sports'), findsNothing);

    await harness.drainPendingEpg(tester);
  });

  testWidgets('BACK from the grid opens the groups column (1.6.38)', (tester) async {
    final harness = _CableBoxHarness();
    addTearDown(harness.dispose);
    await harness.init();
    await harness.pump(tester);
    await harness.waitForEpgCalls(tester, 2);
    harness.completeProgrammes();
    await harness.settle(tester);

    // Closed at first: the grid is showing All channels.
    expect(find.text(t.liveTv.cableBox.groups), findsNothing);
    expect(find.text('Trex News'), findsWidgets);
    expect(find.text('Trex Sports'), findsWidgets);

    // BACK opens the column instead of leaving the tab — the focused
    // group is All channels, the group the grid is showing.
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    expect(find.text(t.liveTv.cableBox.groups), findsOneWidget);
    expect(find.text(t.liveTv.cableBox.favorites), findsOneWidget);
    expect(find.text('General'), findsOneWidget);
    expect(find.text('Sports'), findsOneWidget);

    // ENTER selects the focused row — All channels — and the grid is
    // still the full lineup.
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    expect(find.text(t.liveTv.cableBox.groups), findsNothing);
    expect(find.text('Trex News'), findsWidgets);
    expect(find.text('Trex Sports'), findsWidgets);

    await harness.drainPendingEpg(tester);
  });

  testWidgets('BACK from the grid opens the groups column in Favorites (1.6.38)', (tester) async {
    final harness = _CableBoxHarness();
    addTearDown(harness.dispose);
    await harness.init();
    harness.favorites.add('100');
    await harness.pump(tester, initialFavorites: true);
    // Only the one favourite channel is visible, so only one short-EPG
    // call is made.
    await harness.waitForEpgCalls(tester, 1);
    harness.completeProgrammes();
    await harness.settle(tester);

    // The grid is showing Favourites only.
    expect(find.text('Trex News'), findsWidgets);
    expect(find.text('Trex Sports'), findsNothing);
    expect(find.text(t.liveTv.cableBox.groups), findsNothing);

    // BACK opens the column with Favorites focused.
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    expect(find.text(t.liveTv.cableBox.groups), findsOneWidget);

    // ENTER selects the focused row — Favorites — and the grid stays
    // on Favourites only.
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    expect(find.text(t.liveTv.cableBox.groups), findsNothing);
    expect(find.text('Trex News'), findsWidgets);
    expect(find.text('Trex Sports'), findsNothing);

    await harness.drainPendingEpg(tester);
  });

  testWidgets('BACK from the grid opens the groups column in a named group (1.6.38)', (tester) async {
    final harness = _CableBoxHarness();
    addTearDown(harness.dispose);
    await harness.init();
    await harness.pump(tester);
    await harness.waitForEpgCalls(tester, 2);
    harness.completeProgrammes();
    await harness.settle(tester);

    // Pick Sports via the column first.
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pump();
    await tester.tap(find.text('Sports'));
    await tester.pump();
    expect(find.text('Trex News'), findsNothing);
    expect(find.text('Trex Sports'), findsWidgets);

    // BACK reopens the column with Sports focused.
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    expect(find.text(t.liveTv.cableBox.groups), findsOneWidget);

    // ENTER selects the focused row — Sports — and the grid stays on it.
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    expect(find.text(t.liveTv.cableBox.groups), findsNothing);
    expect(find.text('Trex News'), findsNothing);
    expect(find.text('Trex Sports'), findsWidgets);

    await harness.drainPendingEpg(tester);
  });

  testWidgets('BACK with the groups column open focuses the rail and keeps the column open (1.6.38)', (tester) async {
    final harness = _CableBoxHarness();
    addTearDown(harness.dispose);
    await harness.init();
    await harness.pump(tester);
    await harness.waitForEpgCalls(tester, 2);
    harness.completeProgrammes();
    await harness.settle(tester);

    expect(harness.navigateUpCalls, 0);

    // First BACK opens the column; the rail is not asked for yet.
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    expect(find.text(t.liveTv.cableBox.groups), findsOneWidget);
    expect(harness.navigateUpCalls, 0);

    // Second BACK moves focus to the side rail — the column stays
    // open, it does not close back to the grid.
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    expect(harness.navigateUpCalls, 1);
    expect(find.text(t.liveTv.cableBox.groups), findsOneWidget);
    expect(find.text(t.liveTv.cableBox.favorites), findsOneWidget);

    await harness.drainPendingEpg(tester);
  });

  testWidgets('BACK from the search overlay closes it and leaves the groups column closed (1.6.38)', (tester) async {
    final harness = _CableBoxHarness();
    addTearDown(harness.dispose);
    await harness.init();
    await harness.pump(tester);
    await harness.waitForEpgCalls(tester, 2);
    harness.completeProgrammes();
    await harness.settle(tester);

    // Long OK opens the context menu; Search opens the overlay.
    await harness.longPressOk(tester);
    expect(find.text(t.liveTv.cableBox.addToFavorites), findsOneWidget);
    await tester.tap(find.text(t.liveTv.cableBox.search));
    await tester.pump();
    expect(find.text(t.liveTv.cableBox.speakToSearch), findsOneWidget);

    // Type a query — the search field holds the focus while searching.
    await tester.enterText(find.byType(TextField).first, 'trex');
    await tester.pump();

    // BACK closes the overlay; the groups column never opened.
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    expect(find.text(t.liveTv.cableBox.speakToSearch), findsNothing);
    expect(find.text(t.liveTv.cableBox.groups), findsNothing);

    await harness.drainPendingEpg(tester);
  });

  testWidgets('BACK from the context menu closes it and leaves the groups column closed (1.6.38)', (tester) async {
    final harness = _CableBoxHarness();
    addTearDown(harness.dispose);
    await harness.init();
    await harness.pump(tester);
    await harness.waitForEpgCalls(tester, 2);
    harness.completeProgrammes();
    await harness.settle(tester);

    // Long OK opens the context menu.
    await harness.longPressOk(tester);
    expect(find.text(t.liveTv.cableBox.addToFavorites), findsOneWidget);

    // BACK closes the menu; the groups column never opened.
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    expect(find.text(t.liveTv.cableBox.addToFavorites), findsNothing);
    expect(find.text(t.liveTv.cableBox.groups), findsNothing);

    await harness.drainPendingEpg(tester);
  });

  testWidgets('context menu Hide channel removes the channel from the guide', (tester) async {
    final harness = _CableBoxHarness();
    addTearDown(harness.dispose);
    await harness.init();
    await harness.pump(tester);
    await harness.waitForEpgCalls(tester, 2);
    harness.completeProgrammes();
    await harness.settle(tester);

    await harness.longPressOk(tester);
    expect(find.text(t.liveTv.cableBox.hideChannel), findsOneWidget);

    // Hide closes the menu and the channel leaves the grid; the other
    // channel stays.
    await tester.tap(find.text(t.liveTv.cableBox.hideChannel));
    await tester.pump();
    expect(find.text(t.liveTv.cableBox.hideChannel), findsNothing);
    expect(find.text('Trex News'), findsNothing);
    expect(find.text('Trex Sports'), findsWidgets);

    await harness.drainPendingEpg(tester);
  });

  testWidgets('empty states: no favourites, all channels hidden, no channels', (tester) async {
    // Favorites group with nothing favourited yet.
    final favHarness = _CableBoxHarness();
    addTearDown(favHarness.dispose);
    await favHarness.init();
    await favHarness.pump(tester, initialFavorites: true);
    await tester.pump();
    expect(find.text(t.liveTv.cableBox.noFavoriteChannels), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());

    // Every channel hidden.
    final hiddenHarness = _CableBoxHarness();
    addTearDown(hiddenHarness.dispose);
    await hiddenHarness.init();
    await hiddenHarness.pump(tester, allChannelsHidden: true);
    await tester.pump();
    expect(find.text(t.liveTv.cableBox.allChannelsHidden), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());

    // No channels at all: the whole-lineup empty state, not the
    // per-group one (that one is for a group whose filter is empty).
    final emptyHarness = _CableBoxHarness();
    addTearDown(emptyHarness.dispose);
    await emptyHarness.init();
    await emptyHarness.pump(tester, channelsOverride: const []);
    await tester.pump();
    expect(find.text(t.liveTv.noChannels), findsNWidgets(2));
    // The empty line reads twice: the centred message, and the top
    // band echoing it while no channel is focused.
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('a refused feed shows the status strip and opens the refusals screen', (tester) async {
    final harness = _CableBoxHarness();
    addTearDown(harness.dispose);
    await harness.init();
    await harness.pump(tester);
    await harness.waitForEpgCalls(tester, 2);

    // Both short-EPG calls fail with a 403; the feed fails with a 403
    // too, so both fetches throw (D1a) instead of loading empty.
    final denied = MediaServerHttpException(
      type: MediaServerHttpErrorType.unknown,
      message: 'Xtream access denied',
      statusCode: 403,
    );
    harness.api.failXmltvError = denied;
    harness.api.completeError('100', denied);
    harness.api.completeError('101', denied);
    await harness.settle(tester);

    // The slim strip under the header names the denial — and nothing
    // else shows it (no banner, no full-screen error).
    expect(find.text(t.iptv.epgGuideDenied), findsOneWidget);

    // Tapping the strip opens the refusals screen.
    await tester.tap(find.text(t.iptv.epgGuideDenied));
    await tester.pump();
    await tester.pump();
    expect(find.byType(IptvRefusalsScreen), findsOneWidget);

    await harness.drainPendingEpg(tester);
  });

  testWidgets('beta off shows the old guide, beta on shows the cable box guide', (tester) async {
    // The toggle is the whole switch: OFF is exactly today's Live TV
    // tab, ON is fully the beta — no old guide surface left visible.
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1280, 720);
    addTearDown(() {
      tester.view.resetDevicePixelRatio();
      tester.view.resetPhysicalSize();
    });

    // OFF (the default): the usual guide.
    final offHarness = await _pumpLiveTvScreen(tester, betaOn: false);
    expect(find.byType(GuideTab), findsOneWidget);
    expect(find.byType(CableBoxGuideScreen), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
    offHarness.dispose();

    // ON: the beta guide takes the whole tab; the old guide is gone.
    final onHarness = await _pumpLiveTvScreen(tester, betaOn: true);
    addTearDown(onHarness.dispose);
    expect(find.byType(CableBoxGuideScreen), findsOneWidget);
    expect(find.byType(GuideTab), findsNothing);
    expect(find.text('Unique Channel A'), findsWidgets);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Trex scale: opening the guide with 55,205 channels does not stall the UI thread', (tester) async {
    final harness = _CableBoxHarness();
    harness.api.channelCount = 55205;
    addTearDown(harness.dispose);
    await harness.init();
    expect(harness.visibleChannels, hasLength(55205));

    // The 1.6.36 timer-during-load technique: a real 100 ms timer
    // scheduled while the guide opens must fire on time — if the open
    // blocked the event loop for seconds (the old guide's whole-guide
    // rebuild took 3–7 s at this scale), it fires late.
    final scheduledAt = DateTime.now();
    DateTime? timerFiredAt;
    await tester.runAsync(() async {
      Timer(const Duration(milliseconds: 100), () {
        timerFiredAt = DateTime.now();
      });
    });
    final openSw = Stopwatch()..start();
    await harness.pump(tester);
    openSw.stop();
    // Let a timer that was due during the open run before reading it.
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    });
    final timerDelayMs = timerFiredAt!.difference(scheduledAt).inMilliseconds;
    expect(
      timerDelayMs,
      lessThan(1000),
      reason: 'the event loop must stay responsive while the guide opens at Trex scale',
    );
    expect(
      openSw.elapsedMilliseconds,
      lessThan(5000),
      reason: 'the guide must open inside the 5 s ANR line at Trex scale',
    );

    // The first rows are on screen straight away.
    expect(find.text('Channel 100'), findsWidgets);

    // Group switching is an in-memory filter: the grid changes on one
    // pump, and only the newly visible rows may fetch EPG — never the
    // whole category.
    final epgCallsBefore = harness.api.epgCalls;
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pump();
    await tester.tap(find.text('Sports'));
    await tester.pump();
    expect(find.text('Channel 100'), findsNothing);
    expect(find.text('Channel 101'), findsWidgets);
    expect(harness.api.epgCalls - epgCallsBefore, lessThanOrEqualTo(16));

    await harness.drainPendingEpg(tester, iterations: 30);
  });
}

/// --- Toggle integration harness (copied from live_tv_screen_test.dart) ---

Future<_LiveTvToggleHarness> _pumpLiveTvScreen(WidgetTester tester, {required bool betaOn}) async {
  final settings = await SettingsService.getInstance();
  await settings.write(SettingsService.cableBoxGuideBeta, betaOn);
  final liveTv = _FakeLiveTvSupport(channelKeys: const ['channel-a']);
  final client = _FakeIptvClient(liveTv, categories: const [(id: '1', name: 'General')]);
  final manager = MultiServerManager()..debugRegisterClientForTesting(client);
  final provider = testMultiServerProvider(manager);
  provider.debugSetLiveTvServersForTesting([
    LiveTvServerInfo(serverId: client.serverId.value, dvrKey: 'dvr-a', lineup: 'provider-a'),
  ]);
  final harness = _LiveTvToggleHarness(manager: manager, provider: provider, liveTv: liveTv);

  await tester.pumpWidget(
    TranslationProvider(
      child: InputModeTracker(
        child: ChangeNotifierProvider<MultiServerProvider>.value(
          value: provider,
          child: MaterialApp(theme: monoTheme(MonoPalette.dark), home: const LiveTvScreen()),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  // Complete the favorites load the screen started, so no Completer
  // is left pending.
  if (!liveTv.favorites.isCompleted) liveTv.favorites.complete(const []);
  await tester.pumpAndSettle();
  return harness;
}

class _LiveTvToggleHarness {
  const _LiveTvToggleHarness({required this.manager, required this.provider, required this.liveTv});

  final MultiServerManager manager;
  final MultiServerProvider provider;
  final _FakeLiveTvSupport liveTv;

  void dispose() {
    provider.dispose();
    manager.dispose();
  }
}

class _FakeLiveTvSupport implements LiveTvSupport {
  _FakeLiveTvSupport({this.serverId = 'server-a', List<String>? channelKeys})
    : channelKeys = channelKeys ?? ['channel-$serverId'];

  final String serverId;
  final String storeKey = 'test-store';
  final List<String> channelKeys;
  final Map<String, String> channelCategoryIds = const {};
  Object? channelsFailure;
  final List<Completer<List<FavoriteChannel>>> _favoriteRequests = [];
  int _servedFavoriteRequests = 0;

  Completer<List<FavoriteChannel>> get favorites {
    if (_favoriteRequests.length > _servedFavoriteRequests) {
      return _favoriteRequests[_servedFavoriteRequests];
    }
    if (_servedFavoriteRequests > 0 && !_favoriteRequests[_servedFavoriteRequests - 1].isCompleted) {
      return _favoriteRequests[_servedFavoriteRequests - 1];
    }
    final request = Completer<List<FavoriteChannel>>();
    _favoriteRequests.add(request);
    return request;
  }

  @override
  LiveTvDvrSupport? get dvr => null;

  @override
  String get favoriteStoreKey => storeKey;

  @override
  FavoriteChannelPersistenceMode get favoritePersistenceMode => FavoriteChannelPersistenceMode.serverSlice;

  @override
  Future<String> buildFavoriteChannelSource({String? lineup}) async => 'server://$serverId/${lineup ?? 'default'}';

  @override
  Future<List<LiveTvChannel>> fetchChannels({String? lineup}) async {
    if (channelsFailure case final failure?) throw failure;
    return [
      for (final key in channelKeys)
        LiveTvChannel(
          key: key,
          title: key == 'channel-a' ? 'Unique Channel A' : 'Unique Channel $key',
          serverId: serverId,
          categoryId: channelCategoryIds[key],
        ),
    ];
  }

  @override
  Future<List<LiveTvProgram>> fetchSchedule({DateTime? from, DateTime? to}) async => const [];

  @override
  Future<List<FavoriteChannel>> fetchFavoriteChannels({bool migrate = true, void Function()? checkCurrent}) {
    if (_favoriteRequests.length == _servedFavoriteRequests) {
      _favoriteRequests.add(Completer<List<FavoriteChannel>>());
    }
    return _favoriteRequests[_servedFavoriteRequests++].future;
  }

  final List<List<FavoriteChannel>> writes = [];

  @override
  Future<void> setFavoriteChannels(List<FavoriteChannel> channels, {void Function()? checkCurrent}) async {
    checkCurrent?.call();
    writes.add(List.of(channels));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeIptvClient implements IptvClient {
  _FakeIptvClient(this.liveTv, {this.categories = const [], ServerId? serverId})
    : serverId = serverId ?? ServerId('server-a');

  @override
  final LiveTvSupport liveTv;

  final List<({String id, String name})> categories;

  @override
  final ServerId serverId;

  @override
  String? get serverName => 'Server ${serverId.value}';

  @override
  MediaBackend get backend => MediaBackend.xtream;

  @override
  ServerCapabilities get capabilities => ServerCapabilities(liveTv: true, liveTvDvr: liveTv.dvr != null);

  @override
  Future<List<({String id, String name})>> visibleLiveCategories() async => categories;

  @override
  void close() {}

  @override
  int get filterGeneration => 0;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
