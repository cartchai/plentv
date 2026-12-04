import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_symbols_icons/material_symbols_icons.dart';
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
import 'package:plezy/mixins/tab_visibility_aware.dart';
import 'package:plezy/mixins/refreshable.dart';
import 'package:plezy/models/livetv_channel.dart';
import 'package:plezy/models/livetv_program.dart';
import 'package:plezy/mpv/models.dart' as mpv_models;
import 'package:plezy/mpv/player/player.dart';
import 'package:plezy/mpv/player/player_state.dart';
import 'package:plezy/mpv/player/player_streams.dart';
import 'package:plezy/providers/multi_server_provider.dart';
import 'package:plezy/screens/livetv/cable_box/cable_box_guide_menus.dart';
import 'package:plezy/screens/livetv/cable_box/cable_box_guide_screen.dart';
import 'package:plezy/screens/livetv/live_tv_mini_player.dart';
import 'package:plezy/screens/livetv/live_tv_screen.dart';
import 'package:plezy/screens/settings/settings_screen.dart';
import 'package:plezy/screens/livetv/tabs/guide_tab.dart';
import 'package:plezy/screens/settings/iptv_refusals_screen.dart';
import 'package:plezy/services/iptv/iptv_catalog_cache.dart';
import 'package:plezy/services/iptv/iptv_heavy_work_gate.dart';
import 'package:plezy/services/iptv/iptv_refusal_log.dart';
import 'package:plezy/services/iptv/xtream_api.dart';
import 'package:plezy/services/multi_server_manager.dart';
import 'package:plezy/services/settings_service.dart';
import 'package:plezy/theme/mono_theme.dart';
import 'package:plezy/utils/app_logger.dart';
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
  String description = '',
  required DateTime start,
  required DateTime end,
}) => XtreamEpgProgram(
  id: id,
  title: title,
  description: description,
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
      log: _log.stream,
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
  final _log = StreamController<mpv_models.PlayerLog>.broadcast();
  final _error = StreamController<mpv_models.PlayerError>.broadcast();
  final _fileLoadFailed = StreamController<void>.broadcast();

  /// Open/stop events in order — the release gate (1.6.40 item 4b)
  /// proves the old stream stops before the next one opens.
  final List<String> events = [];

  /// Feed the mini-player a log line, e.g. `http: HTTP error 403`
  /// (the status the failed card latches).
  void emitLog(String text, {String prefix = 'http', mpv_models.PlayerLogLevel level = mpv_models.PlayerLogLevel.info}) =>
      _log.add(mpv_models.PlayerLog(level: level, prefix: prefix, text: text));

  /// Feed the mini-player an error (the failed card appears only
  /// once the player reports the failure).
  void emitError(String message, {String? cause}) => _error.add(mpv_models.PlayerError(message, cause: cause));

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
    bool forceSoftwareDecode = false,
  }) async {
    openCount++;
    events.add('open');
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
    events.add('stop');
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
    await _log.close();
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

  /// The handoff record the fullscreen stub last received (1.6.42):
  /// the detached player + session, or null on the cold path.
  DetachedMiniPlayer? lastAdopted;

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
    // 1.6.56: the guide cache builds in 2000-row chunks that yield to
    // the event loop between chunks (delayed-zero, the codebase idiom).
    // In fake-async a delayed-zero timer only fires when the clock
    // advances, so a direct await here would hang at Trex scale — pump
    // the binding until the load lands. (runAsync would also unstick
    // it, but it starves the frame scheduling the guide's completion
    // batcher relies on: with a runAsync init the refused-strip test
    // fails on base too, with zero scheduleFrame calls after the
    // failures. Pumping keeps the frames flowing.)
    List<LiveTvChannel>? loaded;
    Object? loadError;
    StackTrace? loadStack;
    unawaited(
      client.iptvChannels().then(
        (v) => loaded = v,
        onError: (Object e, StackTrace s) {
          loadError = e;
          loadStack = s;
        },
      ),
    );
    final binding = TestWidgetsFlutterBinding.instance;
    for (var i = 0; i < 500 && loaded == null && loadError == null; i++) {
      await binding.pump(const Duration(milliseconds: 50));
    }
    if (loadError != null) Error.throwWithStackTrace(loadError!, loadStack ?? StackTrace.empty);
    if (loaded == null) throw StateError('guide channels did not load');
    visibleChannels = loaded!;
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
    List<({String id, String name})>? categoriesOverride,
    Size size = const Size(1280, 720),
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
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
                      categoriesByServer: {
                        'trex':
                            categoriesOverride ??
                            const [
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
                      debugFullscreenHandler: (channel, adopted) async {
                        fullscreenRequests.add(channel);
                        lastAdopted = adopted;
                      },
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
  Future<void> settle(WidgetTester tester, {int iterations = 6}) async {
    for (var i = 0; i < iterations; i++) {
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
  ///
  /// 1.6.49 (g)-E: the drain also waits out a feed parse the drained
  /// fetch triggered. Completing a pending short-EPG call with [] falls
  /// back to the xmltv feed, whose parse holds the process-global
  /// heavy-work gate — and the drain's early break fires the moment the
  /// last Completer is answered, before the parse has had a runAsync
  /// window. Ending the test there leaves the gate wedged for the rest
  /// of the process, so the next test's parse queues behind a job that
  /// never runs (1.6.40 item 6 failed exactly this way). The gate is
  /// idle in every other drain, so this costs nothing elsewhere.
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
      bool gateBusy() => IptvHeavyWorkGate.instance.isBusy;
      if (!hasUnanswered() && !gateBusy()) {
        await tester.pump(const Duration(milliseconds: 250));
        if (!hasUnanswered() && !gateBusy()) break;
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
        description: 'Morning headlines and weather',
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
    MemoryLogOutput.clearLogs();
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

  testWidgets('1.6.52 (b) info-pane description is couch-readable at 28 px', (tester) async {
    final harness = _CableBoxHarness();
    addTearDown(harness.dispose);
    await harness.init();
    await harness.pump(tester);
    await harness.waitForEpgCalls(tester, 2);
    harness.completeProgrammes();
    await harness.settle(tester);

    // RIGHT from the channel cell lands on the airing programme; the
    // info pane (top-right) shows its description.
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();
    // The description appears only in the info pane now (cells show no
    // descriptions) — at 1280x720 the scale is 2/3, so 28 px reads
    // 28 * 2/3. The old 15 px read 10 at this size.
    final description = tester.widget<Text>(find.text('Morning headlines and weather'));
    expect(description.style?.fontSize, closeTo(28 * 2 / 3, 0.01));

    await harness.drainPendingEpg(tester);
  });

  testWidgets('1.6.52 (c) programme cells show no description and no second line by default', (tester) async {
    final harness = _CableBoxHarness();
    addTearDown(harness.dispose);
    await harness.init();
    await harness.pump(tester);
    await harness.waitForEpgCalls(tester, 2);
    harness.completeProgrammes();
    await harness.settle(tester);

    // The description appears exactly once — in the info pane, which
    // takes the focused programme (row 0) at mount. The old cell showed
    // it a second time under 'Morning News' at 15 px; the single
    // occurrence must be the info pane's 28 px text.
    expect(find.text('Morning headlines and weather'), findsOneWidget);
    final description = tester.widget<Text>(find.text('Morning headlines and weather'));
    expect(description.style?.fontSize, closeTo(28 * 2 / 3, 0.01));
    expect(find.text('Morning News'), findsNWidgets(2));

    await harness.drainPendingEpg(tester);
  });

  testWidgets('1.6.52 (c) episode line on, Xtream programme still shows no second line', (tester) async {
    // Xtream / XMLTV programmes have no episode name/number, so the
    // opt-in line has nothing to show for them — even with the setting
    // on, the cell stays one line.
    await SettingsService.getInstance();
    await SettingsService.instance.write(SettingsService.liveTvGuideShowEpisodeLine, true);
    final harness = _CableBoxHarness();
    addTearDown(harness.dispose);
    await harness.init();
    await harness.pump(tester);
    await harness.waitForEpgCalls(tester, 2);
    harness.completeProgrammes();
    await harness.settle(tester);

    expect(find.text('Morning headlines and weather'), findsOneWidget);
    final description = tester.widget<Text>(find.text('Morning headlines and weather'));
    expect(description.style?.fontSize, closeTo(28 * 2 / 3, 0.01));
    expect(find.text('Morning News'), findsNWidgets(2));

    await harness.drainPendingEpg(tester);
  });

  testWidgets('1.6.52 (e) selecting Live TV in beta mode moves focus into the guide', (tester) async {
    // The beta gate needs a TV/tablet-sized surface (same as the
    // toggle test): at the default 800x600 the old guide shows.
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1280, 720);
    addTearDown(() {
      tester.view.resetDevicePixelRatio();
      tester.view.resetPhysicalSize();
    });

    final toggle = await _pumpLiveTvScreen(tester, betaOn: true);
    addTearDown(toggle.dispose);
    expect(find.byType(CableBoxGuideScreen), findsOneWidget);

    // The post-frame focus after channels load already lands on the
    // guide with the fix (the old code left it on the action bar — the
    // beta branch was a no-op through the never-built old-guide key).
    // Move focus away, then take the tab-select path: it must hand
    // focus back to the guide.
    expect(FocusManager.instance.primaryFocus?.debugLabel, 'cable_box_guide');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump();
    expect(FocusManager.instance.primaryFocus?.debugLabel, isNot('cable_box_guide'));
    final screen = tester.state(find.byType(LiveTvScreen)) as FocusableTab;
    screen.focusActiveTabIfReady();
    await tester.pump();
    expect(FocusManager.instance.primaryFocus?.debugLabel, 'cable_box_guide');

    await tester.pumpWidget(const SizedBox.shrink());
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
    // The slide's ticker starts on the next frame: pump once with no
    // time advance first, or the 300 ms pump starts it at the end of
    // the jump and the column is still off-screen when tapped.
    await tester.pump();
    // The column slides in over 225 ms — let it land before tapping
    // a row, or the tap lands where the row was mid-slide.
    await tester.pump(const Duration(milliseconds: 300));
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
    // The column slides in over 225 ms — let it land before tapping.
    await tester.pump(const Duration(milliseconds: 300));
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

  testWidgets('1.6.49 (g)-D dropdown for a future programme has no Watch from start', (tester) async {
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

    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    // A future programme has nothing to catch up on yet.
    expect(find.text(t.liveTv.cableBox.programDescription), findsOneWidget);
    expect(find.text(t.liveTv.cableBox.watchFromStart), findsNothing);

    await harness.drainPendingEpg(tester);
  });

  testWidgets('1.6.49 (g)-D dropdown shows Watch from start first when offered', (tester) async {
    var called = false;
    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    final channel = LiveTvChannel(key: '100', title: 'Trex News', serverId: 'trex');
    final program = LiveTvProgram(
      title: 'Morning News',
      beginsAt: now - 1800,
      endsAt: now + 1800,
    );
    await tester.pumpWidget(
      TranslationProvider(
        child: MaterialApp(
          home: Scaffold(
            body: CableBoxProgramDropdown(
              target: (channel: channel, program: program),
              dvrApplies: false,
              onWatchFromStart: () => called = true,
              onRecord: () async {},
              onDescription: () {},
              onClose: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    // Watch from start leads the programme actions.
    expect(find.text(t.liveTv.cableBox.watchFromStart), findsOneWidget);
    expect(
      tester.getTopLeft(find.text(t.liveTv.cableBox.watchFromStart)).dy,
      lessThan(tester.getTopLeft(find.text(t.liveTv.cableBox.programDescription)).dy),
    );
    await tester.tap(find.text(t.liveTv.cableBox.watchFromStart));
    await tester.pump();
    expect(called, isTrue);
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
    // The slide's ticker starts on the next frame: pump once with no
    // time advance first, or the 300 ms pump starts it at the end of
    // the jump and the column is still off-screen when tapped.
    await tester.pump();
    // The column slides in over 225 ms — let it land before tapping.
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text(t.liveTv.cableBox.favorites));
    await tester.pump();
    expect(find.text('Trex News'), findsWidgets);
    expect(find.text('Trex Sports'), findsNothing);

    await harness.drainPendingEpg(tester);
  });

  testWidgets('1.6.49 (g)-D long-OK menu offers Watch from start first and tunes from start', (tester) async {
    final harness = _CableBoxHarness();
    addTearDown(harness.dispose);
    await harness.init();
    await harness.pump(tester);
    await harness.waitForEpgCalls(tester, 2);
    harness.completeProgrammes();
    await harness.settle(tester);

    // Long-OK on the focused airing programme (Trex News, catch-up):
    // RIGHT first — initial focus is the channel cell (no programme).
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();
    await harness.longPressOk(tester);
    expect(find.text(t.liveTv.cableBox.watchFromStart), findsOneWidget);
    // First in the Programme section: above Program description.
    expect(
      tester.getTopLeft(find.text(t.liveTv.cableBox.watchFromStart)).dy,
      lessThan(tester.getTopLeft(find.text(t.liveTv.cableBox.programDescription)).dy),
    );

    await tester.tap(find.text(t.liveTv.cableBox.watchFromStart));
    await harness.settle(tester);
    // Menu closed, preview tuned from the programme start.
    expect(find.text(t.liveTv.cableBox.watchFromStart), findsNothing);
    expect(harness.players.single.openCount, 1);
    expect(harness.players.single.openedUris.single, contains('timeshift'));

    await harness.drainPendingEpg(tester);
  });

  testWidgets('1.6.49 (g)-D long-OK menu hides Watch from start without catch-up', (tester) async {
    final harness = _CableBoxHarness();
    addTearDown(harness.dispose);
    await harness.init();
    await harness.pump(tester);
    await harness.waitForEpgCalls(tester, 2);
    harness.completeProgrammes();
    await harness.settle(tester);

    // RIGHT to the airing programme, DOWN to Trex Sports: airing,
    // but the channel has no catch-up.
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pump();
    await harness.longPressOk(tester);
    expect(find.text(t.liveTv.cableBox.watchFromStart), findsNothing);
    expect(find.text(t.liveTv.cableBox.programDescription), findsOneWidget);

    await harness.drainPendingEpg(tester);
  });

  testWidgets('1.6.49 (g)-E long-OK menu opens the channel programme-list view', (tester) async {
    final harness = _CableBoxHarness();
    addTearDown(harness.dispose);
    await harness.init();
    await harness.pump(tester);
    await harness.waitForEpgCalls(tester, 2);
    harness.completeProgrammes();
    await harness.settle(tester);

    await harness.longPressOk(tester);
    expect(find.text(t.liveTv.cableBox.channelProgrammes), findsOneWidget);
    await tester.tap(find.text(t.liveTv.cableBox.channelProgrammes));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    // The full view: channel name on top, the airing programme listed.
    expect(find.text('Trex News'), findsWidgets);
    expect(find.text('Morning News'), findsWidgets);

    // BACK returns to the guide.
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    expect(find.text(t.liveTv.cableBox.channelProgrammes), findsNothing);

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
    // The slide's ticker starts on the next frame: pump once with no
    // time advance first, or the 300 ms pump starts it at the end of
    // the jump and the column is still off-screen when tapped.
    await tester.pump();
    // The column slides in over 225 ms — let it land before tapping.
    await tester.pump(const Duration(milliseconds: 300));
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
    // The slide's ticker starts on the next frame: pump once with no
    // time advance first, or the 300 ms pump starts it at the end of
    // the jump and the column is still off-screen when tapped.
    await tester.pump();
    // The column slides in over 225 ms — let it land before tapping.
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Sports'));
    await tester.pump();
    expect(find.text('Channel 100'), findsNothing);
    expect(find.text('Channel 101'), findsWidgets);
    expect(harness.api.epgCalls - epgCallsBefore, lessThanOrEqualTo(16));

    await harness.drainPendingEpg(tester, iterations: 30);
    // 1.6.45 repair: the diagnostics' 10 s per-row and 30 s schedule
    // timeouts (I11) outlive the 15 s short-EPG timers — a fetch started
    // by a late sweep pass during the drain leaves its timer pending at
    // dispose ("A Timer is still pending"). Soak past 30 s from the last
    // fetch start, completing anything the soak itself starts.
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(seconds: 10));
      for (final entry in harness.api.pending.entries.toList()) {
        if (!entry.value.isCompleted) entry.value.complete(const []);
      }
    }
  });

  // --- 1.6.40 beta polish (§B7) ---

  testWidgets('1.6.40 item 1: groups column slides in with the grid shifting right; close is instant', (tester) async {
    final harness = _CableBoxHarness();
    addTearDown(harness.dispose);
    await harness.init();
    await harness.pump(tester);
    await harness.waitForEpgCalls(tester, 2);
    harness.completeProgrammes();
    await harness.settle(tester);

    // Column closed: the grid sits at the left edge.
    final before = tester.getTopLeft(find.text('Trex News').first).dx;

    // LEFT opens the column: at ~100 ms the grid is mid-slide —
    // strictly between closed and the full shift (groups width 350 at
    // 1080, i.e. ~233 px at this 720p viewport). (The bare pump first
    // lets the slide's ticker start at the current time; a timed pump
    // straight after the key event would start it at the end of the
    // jump, with 0 elapsed.)
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    final mid = tester.getTopLeft(find.text('Trex News').first).dx;
    expect(mid, greaterThan(before));
    expect(mid, lessThan(before + 350 * 2 / 3));

    // Settled by ~250 ms: the full shift.
    await tester.pump(const Duration(milliseconds: 150));
    final after = tester.getTopLeft(find.text('Trex News').first).dx;
    expect(after, closeTo(before + 350 * 2 / 3, 2));

    // Close is instant: one pump and the column is out of the tree.
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();
    expect(find.text(t.liveTv.cableBox.groups), findsNothing);
    expect(tester.getTopLeft(find.text('Trex News').first).dx, closeTo(before, 2));

    await harness.drainPendingEpg(tester);
  });

  testWidgets('1.6.40 item 2: info pane has a 34px title, dash-progress pill, and the star above the group label', (tester) async {
    final harness = _CableBoxHarness();
    addTearDown(harness.dispose);
    await harness.init();
    await harness.pump(tester, size: const Size(1920, 1080));
    await harness.waitForEpgCalls(tester, 2);
    harness.completeProgrammes();
    await harness.settle(tester);

    // The info pane title (first 'Morning News' in the tree: the
    // top band builds before the grid) is 34 px semibold.
    final title = tester.widget<Text>(find.text('Morning News').first);
    expect(title.style?.fontSize, 34);
    expect(title.style?.fontWeight, FontWeight.w600);
    // The dash-progress pill rides next to the remaining minutes.
    expect(find.byKey(const Key('cable-box-dash-pill')), findsOneWidget);
    // The star sits above the group label, top-right of the pane.
    expect(find.text('All channels'), findsOneWidget);
    final star = tester.getTopLeft(find.byIcon(Symbols.star_outline_rounded));
    final label = tester.getTopLeft(find.text('All channels'));
    expect(star.dy, lessThan(label.dy));

    // After tuning, the channel name appears exactly once — the
    // preview no longer carries its own label over the video.
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await harness.settle(tester);
    expect(find.text('Trex News'), findsOneWidget);

    await harness.drainPendingEpg(tester);
  });

  testWidgets('1.6.40 item 3: rows are 76px with 84x56 logo tiles (1.6.49 sizing)', (tester) async {
    final harness = _CableBoxHarness();
    addTearDown(harness.dispose);
    await harness.init();
    await harness.pump(tester, size: const Size(1920, 1080));
    await harness.waitForEpgCalls(tester, 2);
    harness.completeProgrammes();
    await harness.settle(tester);

    // Row pitch: adjacent channel cells sit 76 px apart (1.6.49
    // sizing, was 64).
    final y0 = tester.getTopLeft(find.text('Trex News')).dy;
    final y1 = tester.getTopLeft(find.text('Trex Sports')).dy;
    expect(y1 - y0, closeTo(76, 1));
    // Logo tile: 84x56 with a 6 px radius (initials fallback — no
    // thumbs in the harness).
    final tile = find.ancestor(of: find.text('TR'), matching: find.byType(Container));
    expect(tester.getSize(tile.first), const Size(84, 56));
    final decoration = tester.widget<Container>(tile.first).decoration as BoxDecoration?;
    expect(decoration?.borderRadius, BorderRadius.circular(6));

    await harness.drainPendingEpg(tester);
  });

  testWidgets('1.6.40 item 4: failed preview offers fullscreen instead of trapping the user', (tester) async {
    final harness = _CableBoxHarness();
    addTearDown(harness.dispose);
    await harness.init();
    await harness.pump(tester);
    await harness.waitForEpgCalls(tester, 2);
    harness.completeProgrammes();
    await harness.settle(tester);

    // Tune the focused channel, then force a 403 on the player.
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await harness.settle(tester);
    final player = harness.players.single;
    player.emitLog('HTTP error 403');
    player.emitError('Failed to open stream', cause: 'HTTP 403');
    await harness.settle(tester);

    // The failure card names the status and offers a way forward.
    expect(find.text(t.liveTv.cableBox.failedHttpStatus(status: 403)), findsOneWidget);
    expect(find.text(t.common.retry), findsOneWidget);
    expect(find.text(t.liveTv.cableBox.watchFullscreen), findsOneWidget);

    // OK on the failed preview reaches fullscreen within 2 presses.
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await harness.settle(tester);
    expect(harness.fullscreenRequests, isNotEmpty);

    await harness.drainPendingEpg(tester);
  });

  testWidgets('1.6.40 item 4b: tuning a second channel stops the first player before opening the next', (tester) async {
    final harness = _CableBoxHarness();
    addTearDown(harness.dispose);
    await harness.init();
    await harness.pump(tester);
    await harness.waitForEpgCalls(tester, 2);
    harness.completeProgrammes();
    await harness.settle(tester);

    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await harness.settle(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await harness.settle(tester);

    expect(harness.players.single.events, ['open', 'stop', 'open']);

    await harness.drainPendingEpg(tester);
  });

  testWidgets('1.6.40 item 5: preview sits at (32,24) and is 638x360 at 1920x1080', (tester) async {
    final harness = _CableBoxHarness();
    addTearDown(harness.dispose);
    await harness.init();
    await harness.pump(tester, size: const Size(1920, 1080));
    await harness.waitForEpgCalls(tester, 2);
    harness.completeProgrammes();
    await harness.settle(tester);

    // 1.6.42: the pane carries its black fill as a BoxDecoration now
    // (it also needs a border while not playing, and transparency
    // once the first frame lands) — same geometry, same black rect.
    final preview = find.byWidgetPredicate(
      (w) => w is Container && w.decoration is BoxDecoration && (w.decoration as BoxDecoration).color == Colors.black,
    );
    expect(preview, findsOneWidget);
    expect(tester.getTopLeft(preview), const Offset(32, 24));
    expect(tester.getSize(preview), const Size(638, 360));

    await harness.drainPendingEpg(tester);
  });

  testWidgets('1.6.40 item 6: no-EPG channels show titled one-hour No information blocks', (tester) async {
    final harness = _CableBoxHarness();
    addTearDown(harness.dispose);
    await harness.init();
    await harness.pump(tester);
    await harness.waitForEpgCalls(tester, 2);
    harness.api.completeEmpty('100');
    harness.api.completeEmpty('101');
    // The feed path needs real time (isolate parse + persisted-EPG
    // write) before the diagnostic fires and the blocks render.
    await harness.settle(tester, iterations: 12);

    // The diagnostic names the provenance for the empty rows.
    expect(
      MemoryLogOutput.getLogs().any((e) => e.message.contains('CableBox EPG')),
      isTrue,
      reason: 'the EPG provenance diagnostic must be logged',
    );
    // Titled blocks, with the exact TiviMate string — never the
    // old "No information available" wording.
    expect(find.text('No information'), findsWidgets);
    expect(find.text('No information available'), findsNothing);
    // The second block of the first row is always a full clock hour:
    // 426.67 px per hour at 720p minus the 2.67 px cell gap.
    // (The first block may be a partial hour clipped to the window
    // edge, and the info pane title is match 0.)
    final block = find.ancestor(
      of: find.text('No information').at(2),
      matching: find.byType(Container),
    );
    expect(tester.getSize(block.first).width, closeTo(424, 5));

    await harness.drainPendingEpg(tester);
  });

  testWidgets('1.6.40 item 7a: Assign EPG is a top-level row of the context menu', (tester) async {
    final harness = _CableBoxHarness();
    addTearDown(harness.dispose);
    await harness.init();
    await harness.pump(tester);
    await harness.waitForEpgCalls(tester, 2);
    harness.completeProgrammes();
    await harness.settle(tester);

    await harness.longPressOk(tester);
    expect(find.text(t.liveTv.cableBox.assignEpg), findsOneWidget);

    await harness.drainPendingEpg(tester);
  });

  testWidgets('1.6.40 item 7b: a failed row notice offers Assign EPG', (tester) async {
    final harness = _CableBoxHarness();
    addTearDown(harness.dispose);
    await harness.init();
    await harness.pump(tester);
    await harness.waitForEpgCalls(tester, 2);

    // Both short-EPG calls fail with a 500; the feed fails too, so
    // both fetches throw — the rows are failed, not refused.
    final failed = MediaServerHttpException(
      type: MediaServerHttpErrorType.unknown,
      message: 'Xtream server error',
      statusCode: 500,
    );
    harness.api.failXmltvError = failed;
    harness.api.completeError('100', failed);
    harness.api.completeError('101', failed);
    // 1.6.45 repair: on fix the failure rides the post-frame batcher
    // (F5) after an async 403-cooldown read, so the notice lands ~2
    // settle rounds later than the direct setState path on base (probe:
    // still pending after one settle, shown after two more). Wait for
    // it instead of asserting after a single settle — the test's intent
    // is that a failed row offers Assign EPG, not the exact frame.
    for (var i = 0; i < 5; i++) {
      await harness.settle(tester);
      if (find.text(t.liveTv.guideLoadFailed).evaluate().isNotEmpty) break;
    }

    expect(find.text(t.liveTv.guideLoadFailed), findsWidgets);
    expect(find.text(t.liveTv.cableBox.assignEpg), findsWidgets);

    await harness.drainPendingEpg(tester);
  });

  testWidgets('1.6.40 item 8: context menu has Open in external player and Settings, with 56px rows', (tester) async {
    final harness = _CableBoxHarness();
    addTearDown(harness.dispose);
    await harness.init();
    await harness.pump(tester);
    await harness.waitForEpgCalls(tester, 2);
    harness.completeProgrammes();
    await harness.settle(tester);

    // Focus the airing programme, then long-OK for its menu.
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();
    await harness.longPressOk(tester);

    expect(find.text(t.externalPlayer.playInExternalPlayer), findsOneWidget);
    expect(find.text(t.common.settings), findsOneWidget);
    // A menu row is 56 px at 1080p — 37.33 px at 720p.
    final row = find.ancestor(
      of: find.text(t.externalPlayer.playInExternalPlayer),
      matching: find.byType(Container),
    );
    expect(tester.getSize(row.first).height, closeTo(56 * 720 / 1080, 1));

    await harness.drainPendingEpg(tester);
  });

  testWidgets('1.6.40 item 9: holding Left repeats left like Right; no jump-to-now mid-timeline', (tester) async {
    final harness = _CableBoxHarness();
    addTearDown(harness.dispose);
    await harness.init();
    await harness.pump(tester);
    await harness.waitForEpgCalls(tester, 2);
    harness.completeProgrammes();
    await harness.settle(tester);

    // Focus the future programme (cell 1).
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();
    expect(find.text('Midday News'), findsNWidgets(2));

    // Part A — repeats step left: the down steps to the airing
    // programme, one repeat (inside 500 ms, before any hold timer
    // could fire) steps to the channel cell, and the KeyUp ends the
    // hold. The next RIGHT lands back on the airing programme.
    await tester.sendKeyDownEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.sendKeyRepeatEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pump();
    await tester.sendKeyUpEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();
    expect(find.text('Morning News'), findsNWidgets(2));

    // Part B — no jump-to-now mid-timeline: back on the future
    // programme, hold Left for ~2 s with no repeats. The down steps
    // to the airing programme and nothing jumps: no window shift, no
    // new EPG calls, and focus stays on the airing programme — so
    // the next RIGHT lands on the future programme.
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();
    expect(find.text('Midday News'), findsNWidgets(2));
    final epgCallsBefore = harness.api.epgCalls;
    await tester.sendKeyDownEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 900));
    await tester.sendKeyUpEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pump();
    expect(harness.api.epgCalls, epgCallsBefore);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();
    expect(find.text('Midday News'), findsNWidgets(2));

    await harness.drainPendingEpg(tester);
  });

  testWidgets('1.6.40 item 10: Menu key opens Guide options, not the channel context menu', (tester) async {
    final harness = _CableBoxHarness();
    addTearDown(harness.dispose);
    await harness.init();
    await harness.pump(tester);
    await harness.waitForEpgCalls(tester, 2);
    harness.completeProgrammes();
    await harness.settle(tester);

    await tester.sendKeyEvent(LogicalKeyboardKey.contextMenu);
    await tester.pump();

    expect(find.text(t.liveTv.cableBox.guideOptions), findsOneWidget);
    expect(find.text(t.liveTv.cableBox.manageGroups), findsOneWidget);
    // No channel context-menu rows in this panel.
    expect(find.text(t.liveTv.cableBox.addToFavorites), findsNothing);

    await harness.drainPendingEpg(tester);
  });

  testWidgets('1.6.40 item 12: first-run hint documents the F key for favourite', (tester) async {
    final harness = _CableBoxHarness();
    addTearDown(harness.dispose);
    await harness.init();
    await harness.pump(tester);
    await harness.waitForEpgCalls(tester, 2);
    harness.completeProgrammes();
    await harness.settle(tester);

    expect(find.textContaining('F: favourite'), findsOneWidget);

    await harness.drainPendingEpg(tester);
  });

  testWidgets('1.6.42 preview mounts during tuning and stays black until the first frame', (tester) async {
    final harness = _CableBoxHarness();
    addTearDown(harness.dispose);
    await harness.init();
    await harness.pump(tester);
    await harness.waitForEpgCalls(tester, 2);
    harness.completeProgrammes();
    await harness.settle(tester);

    // No preview before any channel is tuned.
    expect(find.byKey(const Key('cable-box-video-surface')), findsNothing);

    // RIGHT lands on the airing programme; first OK tunes the preview.
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    // One pump: the tune has created the player and is parked on the
    // rect wait — still tuning, no frame rendered yet.
    await tester.pump();
    expect(harness.players, hasLength(1));
    // The surface is mounted already, so the rect is sent during the
    // tune instead of after it.
    expect(find.byKey(const Key('cable-box-video-surface')), findsOneWidget);
    // And the pane is black, not a transparent void over the guide.
    final blackPane = find.ancestor(
      of: find.byKey(const Key('cable-box-video-surface')),
      matching: find.byWidgetPredicate(
        (w) =>
            w is Container &&
            w.decoration is BoxDecoration &&
            (w.decoration as BoxDecoration).color == Colors.black,
      ),
    );
    expect(blackPane, findsOneWidget);

    // The tune settles with no frame (the fake never renders one) —
    // the pane stays black, never transparent.
    await harness.settle(tester);
    expect(find.byKey(const Key('cable-box-video-surface')), findsOneWidget);
    expect(blackPane, findsOneWidget);

    await harness.drainPendingEpg(tester);
  });

  testWidgets('1.6.49 programme title is 28px; info-pane summary is 28px and cells show no summary (1.6.52 b+c)', (tester) async {
    final harness = _CableBoxHarness();
    addTearDown(harness.dispose);
    await harness.init();
    await harness.pump(tester);
    await harness.waitForEpgCalls(tester, 2);
    harness.completeProgrammes();
    await harness.settle(tester);

    // The grid cell title is 28 px at 1080p (1.6.49 F3, was 20 px);
    // the info pane title (34 px) is the other 'Morning News' in
    // the tree. (Sizes are compared with a tolerance: 28 * 720 / 1080
    // and 28 * (720 / 1080) differ in the last bit.)
    final titleSizes = tester
        .widgetList<Text>(find.text('Morning News'))
        .map((t) => t.style?.fontSize ?? 0)
        .toList();
    expect(titleSizes.any((s) => (s - 28 * 720 / 1080).abs() < 0.01), isTrue);
    expect(titleSizes.any((s) => (s - 34 * 720 / 1080).abs() < 0.01), isTrue);
    // 1.6.52 (b+c): the summary shows ONLY in the info pane, at
    // 28 px (was 15 px in the cell and in the pane) — programme
    // cells no longer show a description line.
    final summarySizes = tester
        .widgetList<Text>(find.text('Morning headlines and weather'))
        .map((t) => t.style?.fontSize ?? 0)
        .toList();
    expect(summarySizes, hasLength(1));
    expect(summarySizes.every((s) => (s - 28 * 720 / 1080).abs() < 0.01), isTrue);

    await harness.drainPendingEpg(tester);
  });

  testWidgets('1.6.49 (g)-F now-airing cell title is not semibold', (tester) async {
    final harness = _CableBoxHarness();
    addTearDown(harness.dispose);
    await harness.init();
    await harness.pump(tester);
    await harness.waitForEpgCalls(tester, 2);
    harness.completeProgrammes();
    await harness.settle(tester);

    // The grid cell title for the now-airing programme ('Morning
    // News', 28 px at 1080, ~18.67 px at this 720p viewport) has the
    // same weight as every other programme (w400): TiviMate marks
    // "now" only with the now-line. The info pane title (34 px at
    // 1080) stays semibold — it is not the grid cell.
    final cellTitles = tester
        .widgetList<Text>(find.text('Morning News'))
        .where((t) => ((t.style?.fontSize ?? 0) - 28 * 720 / 1080).abs() < 0.01)
        .toList();
    expect(cellTitles, isNotEmpty);
    expect(cellTitles.every((t) => t.style?.fontWeight == FontWeight.w400), isTrue);

    await harness.drainPendingEpg(tester);
  });

  testWidgets('1.6.49 (g)-B cold EPG: first frame shows No information, never a blank row', (tester) async {
    final harness = _CableBoxHarness();
    addTearDown(harness.dispose);
    await harness.init();
    await harness.pump(tester);
    await tester.pump();
    // No EPG completed (cold start, sweep still idle): every visible
    // row shows "No information" blocks from the first frame instead
    // of sitting blank until its fetch lands.
    expect(find.text(t.liveTv.cableBox.noInformation), findsWidgets);
    expect(find.text('Trex News'), findsWidgets);
    expect(find.text('Trex Sports'), findsWidgets);

    // Let the sweep run out before teardown: wait until its fetches
    // are in flight, complete them (cancelling their 15 s first-paint
    // timers), then settle + drain like every other test here.
    await harness.waitForEpgCalls(tester, 2);
    harness.completeProgrammes();
    await harness.settle(tester);
    await harness.drainPendingEpg(tester);
  });

  testWidgets('1.6.49 (g)-A guide slides in from the right on open (~125 ms)', (tester) async {
    final harness = _CableBoxHarness();
    addTearDown(harness.dispose);
    await harness.init();
    await harness.pump(tester);
    // Right after pump the enter slide has started (0 ms elapsed):
    // the whole guide sits one viewport-width to the right.
    final enteringDx = tester.getTopLeft(find.text('Trex News').first).dx;
    expect(enteringDx, greaterThan(1000));
    // Past the ~125 ms enter: settled at its natural position.
    await tester.pump(const Duration(milliseconds: 200));
    final settledDx = tester.getTopLeft(find.text('Trex News').first).dx;
    expect(settledDx, lessThan(200));
    expect(settledDx, lessThan(enteringDx - 1000));

    await harness.waitForEpgCalls(tester, 2);
    harness.completeProgrammes();
    await harness.settle(tester);
    await harness.drainPendingEpg(tester);
  });

  testWidgets('1.6.49 (g)-A exit slide moves the guide left and settles off-screen', (tester) async {
    final harness = _CableBoxHarness();
    addTearDown(harness.dispose);
    await harness.init();
    await harness.pump(tester);
    await harness.waitForEpgCalls(tester, 2);
    harness.completeProgrammes();
    await harness.settle(tester);
    final settledDx = tester.getTopLeft(find.text('Trex News').first).dx;
    expect(settledDx, lessThan(200));

    final state = tester.state(find.byType(CableBoxGuideScreen));
    (state as dynamic).playExitSlide();
    await tester.pump();
    // Mid-exit (~150 ms of 250 ms): moving left, past the start.
    await tester.pump(const Duration(milliseconds: 150));
    final midDx = tester.getTopLeft(find.text('Trex News').first).dx;
    expect(midDx, lessThan(settledDx));
    // Settled: one viewport-width to the left.
    await tester.pump(const Duration(milliseconds: 200));
    final exitDx = tester.getTopLeft(find.text('Trex News').first).dx;
    expect(exitDx, closeTo(settledDx - 1280, 30));

    await harness.drainPendingEpg(tester);
  });

  testWidgets('1.6.49 (g)-A fullscreen round trip replays the enter slide', (tester) async {
    final harness = _CableBoxHarness();
    addTearDown(harness.dispose);
    await harness.init();
    await harness.pump(tester);
    await harness.waitForEpgCalls(tester, 2);
    harness.completeProgrammes();
    await harness.settle(tester);

    // Tune the focused channel (RIGHT to the airing programme, first
    // OK retunes the preview), then second OK goes fullscreen (the
    // seam stands in for the fullscreen screen and hands the player
    // back, as if the screen had popped).
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await harness.settle(tester);
    expect(harness.players.single.openCount, 1);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump(const Duration(milliseconds: 60));
    // The round trip replayed the enter slide: mid-flight from the
    // right (offset still clearly positive). Without the replay the
    // guide would sit at the exit offset (negative) or at zero.
    final midDx = tester.getTopLeft(find.text('Trex News').first).dx;
    expect(midDx, greaterThan(100));
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.getTopLeft(find.text('Trex News').first).dx, lessThan(200));
    expect(harness.fullscreenRequests.map((c) => c.displayName), ['Trex News']);

    await harness.drainPendingEpg(tester);
  });

  testWidgets('1.6.42 second OK hands the rendering preview to fullscreen and back', (tester) async {
    final harness = _CableBoxHarness();
    addTearDown(harness.dispose);
    await harness.init();
    await harness.pump(tester);
    await harness.waitForEpgCalls(tester, 2);
    harness.completeProgrammes();
    await harness.settle(tester);

    // RIGHT lands on the airing programme; first OK tunes the preview.
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await harness.settle(tester);
    expect(harness.players, hasLength(1));

    // The fake renders a frame (the controller's handoff gate reads
    // the player's latched state).
    harness.players.single.state = harness.players.single.state.copyWith(
      hasRenderedFrame: true,
      playing: true,
    );

    // Second OK on the same playing channel goes fullscreen — with
    // the SAME player, not a fresh tune.
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    await tester.pump();
    expect(harness.fullscreenRequests.map((c) => c.displayName), ['Trex News']);
    expect(harness.lastAdopted, isNotNull);
    expect(identical(harness.lastAdopted!.player, harness.players.single), isTrue);
    expect(harness.lastAdopted!.session, isNotNull);
    // Nothing was stopped, disposed, or re-opened: the preview
    // resumes on the same player once the stub returns.
    expect(harness.players.single.openCount, 1);
    expect(harness.players.single.stopCount, 0);
    expect(harness.players.single.disposeCount, 0);
    expect(find.byKey(const Key('cable-box-preview-resume')), findsNothing);

    await harness.drainPendingEpg(tester);
  });

  testWidgets('1.6.42 a preview with no frame takes the cold fullscreen path', (tester) async {
    final harness = _CableBoxHarness();
    addTearDown(harness.dispose);
    await harness.init();
    await harness.pump(tester);
    await harness.waitForEpgCalls(tester, 2);
    harness.completeProgrammes();
    await harness.settle(tester);

    // Tune, but the fake never renders a frame — the handoff gate
    // refuses it, so the cold path runs as before.
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await harness.settle(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    await tester.pump();
    expect(harness.fullscreenRequests.map((c) => c.displayName), ['Trex News']);
    expect(harness.lastAdopted, isNull);
    // The cold path releases the preview player (dispose, not stop)
    // and leaves the stopped card behind for the return.
    expect(harness.players.single.disposeCount, 1);
    expect(harness.players.single.stopCount, 0);
    expect(find.byKey(const Key('cable-box-preview-resume')), findsOneWidget);

    await harness.drainPendingEpg(tester);
  });

  testWidgets('1.6.42 long-OK held past the menu open never confirms Settings', (tester) async {
    final harness = _CableBoxHarness();
    addTearDown(harness.dispose);
    await harness.init();
    await harness.pump(tester);
    await harness.waitForEpgCalls(tester, 2);
    harness.completeProgrammes();
    await harness.settle(tester);

    // KeyDown, hold 600 ms (the menu opens on the timer), one
    // auto-repeat while still held, then release — the held key must
    // not confirm the menu's focused row.
    await tester.sendKeyDownEvent(LogicalKeyboardKey.enter);
    await tester.pump(const Duration(milliseconds: 600));
    await tester.sendKeyRepeatEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    await tester.sendKeyUpEvent(LogicalKeyboardKey.enter);
    await tester.pump();

    // The menu is still open on its first row (Search) — and no
    // Settings screen was pushed behind it.
    expect(find.text(t.liveTv.cableBox.search), findsOneWidget);
    expect(find.text(t.liveTv.cableBox.addToFavorites), findsOneWidget);
    expect(find.byType(SettingsScreen), findsNothing);

    await harness.drainPendingEpg(tester);
  });

  testWidgets('1.6.42 BACK and Left from the groups column call onNavigateUp, column stays open', (tester) async {
    final harness = _CableBoxHarness();
    addTearDown(harness.dispose);
    await harness.init();
    await harness.pump(tester);
    await harness.waitForEpgCalls(tester, 2);
    harness.completeProgrammes();
    await harness.settle(tester);

    // LEFT at the leftmost cell opens the groups column.
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text(t.liveTv.cableBox.groups), findsOneWidget);
    expect(harness.navigateUpCalls, 0);

    // BACK (second press) moves focus to the side rail — the column
    // stays open, so RIGHT gets back to the grid.
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    expect(harness.navigateUpCalls, 1);
    expect(find.text(t.liveTv.cableBox.groups), findsOneWidget);

    // LEFT from the column goes to the rail too.
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pump();
    expect(harness.navigateUpCalls, 2);
    expect(find.text(t.liveTv.cableBox.groups), findsOneWidget);

    await harness.drainPendingEpg(tester);
  });

  testWidgets('1.6.42 the groups list scrolls so the focused pill stays in view', (tester) async {
    final harness = _CableBoxHarness();
    addTearDown(harness.dispose);
    await harness.init();
    // 20 categories: the fixture list is taller than the column, so
    // the last rows are off-screen until the list scrolls.
    await harness.pump(
      tester,
      categoriesOverride: List.generate(20, (i) => (id: '${i + 1}', name: 'Group ${i + 1}')),
    );
    await harness.waitForEpgCalls(tester, 2);
    harness.completeProgrammes();
    await harness.settle(tester);

    // The last group is not built while the list is unscrolled.
    expect(find.text('Group 20'), findsNothing);

    // LEFT opens the groups column; Down walks the focus to the
    // last row — the list must scroll with it. Rows: Favorites,
    // All channels, the server header, the server's All channels,
    // then Group 1..20 — so Group 20 is index 23, reached from the
    // opening focus (All channels, index 1) with 22 Downs.
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    for (var i = 0; i < 22; i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pump();
    }
    await tester.pump();
    expect(find.text('Group 20'), findsOneWidget);

    await harness.drainPendingEpg(tester);
  });

  testWidgets('1.6.42 context menu order is Search first, Settings second', (tester) async {
    final harness = _CableBoxHarness();
    addTearDown(harness.dispose);
    await harness.init();
    await harness.pump(tester);
    await harness.waitForEpgCalls(tester, 2);
    harness.completeProgrammes();
    await harness.settle(tester);

    // Long-OK on the airing programme opens the channel context menu.
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();
    await harness.longPressOk(tester);

    // Search is the first row, Settings the second — TiviMate order.
    final searchRow = tester.getTopLeft(find.text(t.liveTv.cableBox.search));
    final settingsRow = tester.getTopLeft(find.text(t.common.settings));
    expect(searchRow.dy, lessThan(settingsRow.dy));

    await harness.drainPendingEpg(tester);
  });

  testWidgets('1.6.42 Open in external player shows on a programme-less channel cell', (tester) async {
    final harness = _CableBoxHarness();
    addTearDown(harness.dispose);
    await harness.init();
    await harness.pump(tester);
    await harness.waitForEpgCalls(tester, 2);
    harness.completeProgrammes();
    await harness.settle(tester);

    // Long-OK on the channel cell itself — no RIGHT first, so there
    // is no programme under the focus.
    await harness.longPressOk(tester);

    expect(find.text(t.externalPlayer.playInExternalPlayer), findsOneWidget);

    await harness.drainPendingEpg(tester);
  });

  testWidgets('1.6.42 Search channels button sits above Groups and opens search', (tester) async {
    final harness = _CableBoxHarness();
    addTearDown(harness.dispose);
    await harness.init();
    await harness.pump(tester);
    await harness.waitForEpgCalls(tester, 2);
    harness.completeProgrammes();
    await harness.settle(tester);

    // LEFT opens the groups column.
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // The button is above the Groups heading.
    final buttonTop = tester.getTopLeft(find.text(t.liveTv.cableBox.searchChannels));
    final groupsTop = tester.getTopLeft(find.text(t.liveTv.cableBox.groups));
    expect(buttonTop.dy, lessThan(groupsTop.dy));

    // Up from row 0 focuses the button (white pill on it). The
    // column opens with focus on All channels (row 1), so two Ups:
    // 1 -> 0, then 0 -> the button.
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await tester.pump();
    final pill = find.ancestor(
      of: find.text(t.liveTv.cableBox.searchChannels),
      matching: find.byWidgetPredicate((w) => w is Container && w.color == Colors.white),
    );
    expect(pill, findsOneWidget);

    // Enter opens the channel search overlay.
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    expect(find.text(t.liveTv.cableBox.speakToSearch), findsOneWidget);

    await harness.drainPendingEpg(tester);
  });

  testWidgets('search overlay takes focus on open via keys only (1.6.43)', (tester) async {
    final harness = _CableBoxHarness();
    addTearDown(harness.dispose);
    await harness.init();
    await harness.pump(tester);
    await harness.waitForEpgCalls(tester, 2);
    harness.completeProgrammes();
    await harness.settle(tester);

    await _openSearchViaButtonKeys(tester);

    // The field node — not the guide node — holds primary focus, with
    // no tap and no enterText anywhere before this assertion. The
    // primary node itself is the field's owned input node
    // (FocusableTextField binds one under the field node), so the
    // check is that primary focus sits under the field node — not on
    // the guide node.
    final fieldNode = _searchFieldNode(tester);
    expect(fieldNode.hasFocus, isTrue);
    final primary = FocusManager.instance.primaryFocus;
    expect(primary, isNotNull);
    expect(primary!.debugLabel, isNot('cable_box_guide'));
    expect(primary.ancestors, contains(fieldNode));

    await harness.drainPendingEpg(tester);
  });

  testWidgets('typing a query filters channels (1.6.43)', (tester) async {
    final harness = _CableBoxHarness();
    addTearDown(harness.dispose);
    await harness.init();
    await harness.pump(tester);
    await harness.waitForEpgCalls(tester, 2);
    harness.completeProgrammes();
    await harness.settle(tester);

    await _openSearchViaButtonKeys(tester);
    await _typeQuery(tester, 'sports');

    // The typed characters landed in the field (text-input channel
    // only — tester.enterText would focus the field itself and mask
    // the defect).
    final field = tester.widget<TextField>(find.byType(TextField).first);
    expect(field.controller?.text, 'sports');

    // Results are filtered, scoped to the overlay — the grid behind
    // still shows both channels.
    final overlay = find.byType(CableBoxSearchOverlay);
    expect(find.descendant(of: overlay, matching: find.text('Trex Sports')), findsOneWidget);
    expect(find.descendant(of: overlay, matching: find.text('Trex News')), findsNothing);

    await harness.drainPendingEpg(tester);
  });

  testWidgets('Down moves into results, not the grid (1.6.43)', (tester) async {
    final harness = _CableBoxHarness();
    addTearDown(harness.dispose);
    await harness.init();
    await harness.pump(tester);
    await harness.waitForEpgCalls(tester, 2);
    harness.completeProgrammes();
    await harness.settle(tester);

    // Open the overlay from the grid (long-OK menu → Search row), so
    // the grid keeps the focus zone and row 0 stays the white cell.
    await harness.longPressOk(tester);
    expect(find.text(t.liveTv.cableBox.addToFavorites), findsOneWidget);
    await tester.tap(find.text(t.liveTv.cableBox.search));
    await tester.pump();
    await tester.pump();
    expect(find.text(t.liveTv.cableBox.speakToSearch), findsOneWidget);

    await _typeQuery(tester, 'sports');
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pump();

    // The first result row is focused: its label renders black on the
    // white pill, scoped to the overlay.
    final focusedRowLabel = find.descendant(
      of: find.byType(CableBoxSearchOverlay),
      matching: find.byWidgetPredicate(
        (w) => w is Text && w.data == 'Trex Sports' && w.style?.color == Colors.black,
      ),
    );
    expect(focusedRowLabel, findsOneWidget);

    // The guide grid did not move: row 0 (Trex News) still holds the
    // white focus cell.
    final gridFocusedNews = find.ancestor(
      of: find.text('Trex News'),
      matching: find.byWidgetPredicate((w) => w is Material && w.color == Colors.white),
    );
    expect(gridFocusedNews, findsOneWidget);

    await harness.drainPendingEpg(tester);
  });

  testWidgets('BACK closes the overlay instantly without opening groups (1.6.43)', (tester) async {
    final harness = _CableBoxHarness();
    addTearDown(harness.dispose);
    await harness.init();
    await harness.pump(tester);
    await harness.waitForEpgCalls(tester, 2);
    harness.completeProgrammes();
    await harness.settle(tester);

    // Open the overlay from the grid (long-OK menu → Search row), so
    // the groups column is closed to begin with — BACK must close the
    // overlay, not open the column.
    await harness.longPressOk(tester);
    expect(find.text(t.liveTv.cableBox.addToFavorites), findsOneWidget);
    await tester.tap(find.text(t.liveTv.cableBox.search));
    await tester.pump();
    await tester.pump();
    expect(find.text(t.liveTv.cableBox.speakToSearch), findsOneWidget);

    // BACK at once, straight from the just-opened overlay.
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();

    expect(find.text(t.liveTv.cableBox.speakToSearch), findsNothing);
    expect(find.text(t.liveTv.cableBox.groups), findsNothing);
    expect(FocusManager.instance.primaryFocus?.debugLabel, 'cable_box_guide');

    await harness.drainPendingEpg(tester);
  });

  testWidgets('leaving the Live TV tab dismisses an open overlay (1.6.43)', (tester) async {
    // The beta gate needs a TV/tablet-sized surface (same as the
    // toggle test): at the default 800x600 the old guide shows.
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1280, 720);
    addTearDown(() {
      tester.view.resetDevicePixelRatio();
      tester.view.resetPhysicalSize();
    });

    final toggle = await _pumpLiveTvScreen(tester, betaOn: true);
    addTearDown(toggle.dispose);

    // The standalone screen starts with focus on its action bar, not
    // the guide (on the real TV, MainScreen hands focus to the tab).
    // Put focus on the guide the way the tab switch does, so the
    // remote keys below reach it.
    final guideFocus = tester.widget<Focus>(
      find.byWidgetPredicate((w) => w is Focus && w.focusNode?.debugLabel == 'cable_box_guide'),
    ).focusNode!;
    guideFocus.requestFocus();
    await tester.pump();
    expect(FocusManager.instance.primaryFocus?.debugLabel, 'cable_box_guide');

    // Open the search overlay via keys, as the remote does.
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    expect(find.text(t.liveTv.cableBox.speakToSearch), findsOneWidget);

    // MainScreen calls this on every tab change; Live TV must
    // implement it, and the call must dismiss the open overlay.
    final liveTvState = tester.state(find.byType(LiveTvScreen));
    expect(liveTvState, isA<TabVisibilityAware>());
    (liveTvState as TabVisibilityAware).onTabHidden();
    await tester.pump();

    expect(find.text(t.liveTv.cableBox.speakToSearch), findsNothing);
  });

  testWidgets('search returns matching channels and OK jumps to the chosen channel (1.6.43)', (tester) async {
    final harness = _CableBoxHarness();
    addTearDown(harness.dispose);
    await harness.init();
    await harness.pump(tester);
    await harness.waitForEpgCalls(tester, 2);
    harness.completeProgrammes();
    await harness.settle(tester);

    await _openSearchViaButtonKeys(tester);
    await _typeQuery(tester, 'sports');

    // Query in, matching channels out: 'Trex Sports' is a result,
    // 'Trex News' is not — scoped to the overlay, the grid behind
    // still shows both channels.
    final overlay = find.byType(CableBoxSearchOverlay);
    expect(find.descendant(of: overlay, matching: find.text('Trex Sports')), findsOneWidget);
    expect(find.descendant(of: overlay, matching: find.text('Trex News')), findsNothing);

    // Down moves to the first result; Enter acts on it.
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    await tester.pump();

    // The overlay closed and the guide landed on Trex Sports. The
    // jump leaves the focus zone on the groups column, where the info
    // pane shows no target — RIGHT returns to the grid, keeping the
    // landed row, and the info pane then titles its current
    // programme, 'Sports Live'. The title is 34*_hScale while the
    // grid's programme cells are 20*_hScale, so the size separates
    // them at the harness size.
    expect(find.text(t.liveTv.cableBox.speakToSearch), findsNothing);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();
    final infoTitle = find.byWidgetPredicate(
      (w) => w is Text && w.data == 'Sports Live' && (w.style?.fontSize ?? 0) > 20,
    );
    expect(infoTitle, findsOneWidget);
    final oldInfoTitle = find.byWidgetPredicate(
      (w) => w is Text && w.data == 'Morning News' && (w.style?.fontSize ?? 0) > 20,
    );
    expect(oldInfoTitle, findsNothing);

    await harness.drainPendingEpg(tester);
  });

  // --- 1.6.44 search overlay fixes (user device report, 2026-11-29) ---

  testWidgets('search overlay background is opaque beta dark, not 60% black (1.6.44)', (tester) async {
    final harness = _CableBoxHarness();
    addTearDown(harness.dispose);
    await harness.init();
    await harness.pump(tester);
    await harness.waitForEpgCalls(tester, 2);
    harness.completeProgrammes();
    await harness.settle(tester);

    await _openSearchViaButtonKeys(tester);

    // The overlay's root Container is the first Container under the
    // overlay: on 1.6.43 it was black at 60% opacity, so the guide
    // showed through while searching. 1.6.44 makes it the solid beta
    // background (#131619).
    final overlay = find.byType(CableBoxSearchOverlay);
    final rootContainer = find.descendant(of: overlay, matching: find.byType(Container)).first;
    final color = tester.widget<Container>(rootContainer).color;
    // Exact match proves full opacity too: 0xFF alpha, no see-through.
    expect(color, const Color(0xFF131619));

    await harness.drainPendingEpg(tester);
  });

  testWidgets('Down through search results scrolls the list so the focused row stays visible (1.6.44)', (tester) async {
    // 30 matching channels: at the 1280x720 harness size only ~9
    // rows fit, so a focused row past the fold proves the scroll.
    final harness = _CableBoxHarness();
    harness.api.channelCount = 30;
    addTearDown(harness.dispose);
    await harness.init();
    expect(harness.visibleChannels, hasLength(30));
    await harness.pump(tester);

    await _openSearchViaButtonKeys(tester);
    await _typeQuery(tester, 'channel');

    // 30 channel results, capped at 30. First Down lands on row 0
    // from the field; 16 Downs put focus on row 15, 'Channel 115'.
    for (var i = 0; i < 16; i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pump();
    }

    // The focused row is the black label on the white pill, scoped
    // to the overlay — on 1.6.43 the highlight moved while the list
    // stayed still, so this row was built but off-screen.
    final focusedRowLabel = find.descendant(
      of: find.byType(CableBoxSearchOverlay),
      matching: find.byWidgetPredicate(
        (w) => w is Text && w.data == 'Channel 115' && w.style?.color == Colors.black,
      ),
    );
    expect(focusedRowLabel, findsOneWidget);

    // …and it is inside the results viewport, not walked off below it.
    final scrollView = find.descendant(
      of: find.byType(CableBoxSearchOverlay),
      matching: find.byType(SingleChildScrollView),
    );
    final viewport = tester.getRect(scrollView);
    final rowRect = tester.getRect(focusedRowLabel);
    expect(rowRect.top, greaterThanOrEqualTo(viewport.top));
    expect(rowRect.bottom, lessThanOrEqualTo(viewport.bottom));

    // The scroll itself advanced: the list has a controller now and
    // it moved off zero (on 1.6.43 there was no controller at all).
    final controller = tester.widget<SingleChildScrollView>(scrollView).controller;
    expect(controller, isNotNull);
    expect(controller!.offset, greaterThan(0));

    // 1.6.45 repair: drain past the 15 s short-EPG timeout timers —
    // the default 12 iterations (~9 s of fake time) leave two of them
    // pending at dispose ("A Timer is still pending"). 30 iterations
    // (~22 s) lets them fire, as the Trex-scale test already does.
    await harness.drainPendingEpg(tester, iterations: 30);
    // 1.6.45 repair #2: soak past the diagnostics' 30 s schedule
    // timeout (I11) too — see the Trex-scale test above.
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(seconds: 10));
      for (final entry in harness.api.pending.entries.toList()) {
        if (!entry.value.isCompleted) entry.value.complete(const []);
      }
    }
  });

  // --- Guide sizing (1.6.49, DIAGNOSIS_GUIDE_SIZING F1–F8) ----------------
  // Pumped at 1920×1080, so _wScale and _hScale are both 1.0 and the
  // @1080 reference constants read off the tree exactly. Standard is
  // the default size (live_tv_guide_size unset → 'standard').

  testWidgets('1.6.49 guide sizing: header, channel name and number are 28/28/24px at Standard', (tester) async {
    final harness = _CableBoxHarness();
    addTearDown(harness.dispose);
    await harness.init();
    await harness.pump(tester, size: const Size(1920, 1080));
    await harness.waitForEpgCalls(tester, 2);
    harness.completeProgrammes();
    await harness.settle(tester);

    // F2: the header date/clock and the 30-min timeline labels are
    // 28 px — on the base they are 16 px.
    expect(tester.widget<Text>(find.textContaining('•')).style?.fontSize, 28.0);
    final timelineLabels = tester
        .widgetList<Text>(
          find.byWidgetPredicate(
            (w) => w is Text && RegExp(r'^\d{1,2}:\d{2} [AP]M$').hasMatch(w.data ?? ''),
          ),
        )
        .toList();
    expect(timelineLabels, isNotEmpty);
    expect(timelineLabels.map((t) => t.style?.fontSize).toSet(), {28.0});

    // F5/F6: the channel name is 28 px and the row number 24 px — on
    // the base they are 18 px and 16 px.
    expect(tester.widget<Text>(find.text('Trex News')).style?.fontSize, 28.0);
    expect(tester.widget<Text>(find.text('Trex Sports')).style?.fontSize, 28.0);
    expect(tester.widget<Text>(find.text('1')).style?.fontSize, 24.0);
    expect(tester.widget<Text>(find.text('2')).style?.fontSize, 24.0);

    // F3: the programme cell title is 28 px (the info pane shows the
    // same title at 34 px — the cell is the 28 px one).
    final titleSizes = tester
        .widgetList<Text>(find.text('Morning News'))
        .map((t) => t.style?.fontSize ?? 0)
        .toList();
    expect(titleSizes.any((s) => (s - 28).abs() < 0.01), isTrue);

    await harness.drainPendingEpg(tester);
  });

  testWidgets('1.6.49 guide sizing: 76px row pitch, 500px channel column, 350px groups column', (tester) async {
    final harness = _CableBoxHarness();
    addTearDown(harness.dispose);
    await harness.init();
    await harness.pump(tester, size: const Size(1920, 1080));
    await harness.waitForEpgCalls(tester, 2);
    harness.completeProgrammes();
    await harness.settle(tester);

    // F1: row pitch — the two channel names sit exactly one pitch
    // apart (base: 64 px).
    final newsY = tester.getCenter(find.text('Trex News')).dy;
    final sportsY = tester.getCenter(find.text('Trex Sports')).dy;
    expect((sportsY - newsY).abs(), closeTo(76.0, 0.5));

    // F4: the header's date box is the channel column width (base:
    // 360 px).
    final dateBox = tester
        .widgetList<SizedBox>(
          find.ancestor(of: find.textContaining('•'), matching: find.byType(SizedBox)),
        )
        .first;
    expect(tester.getSize(find.byWidget(dateBox)).width, closeTo(500.0, 0.5));

    // F7: the groups column is 350 px wide (base: 480 px). The
    // column is only built while open, so LEFT opens it first (the
    // remote path) and the slide settles before measuring.
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    final groupsColumn = tester
        .widgetList<Positioned>(
          find.ancestor(of: find.text('Groups'), matching: find.byType(Positioned)),
        )
        .first;
    expect(tester.getSize(find.byWidget(groupsColumn)).width, closeTo(350.0, 0.5));

    await harness.drainPendingEpg(tester);
  });

  testWidgets('1.6.49 guide sizing: Large scales the header, channel name and column (F8)', (tester) async {
    final harness = _CableBoxHarness();
    addTearDown(harness.dispose);
    await harness.init();
    await SettingsService.instance.write(SettingsService.liveTvGuideSize, 'large');
    await harness.pump(tester, size: const Size(1920, 1080));
    await harness.waitForEpgCalls(tester, 2);
    harness.completeProgrammes();
    await harness.settle(tester);

    // F8: the factor reaches the header, the channel name/number and
    // the column — on the base it reached none of these (16/18/360
    // at every size).
    expect(
      tester.widget<Text>(find.textContaining('•')).style?.fontSize,
      closeTo(28 * 1.125, 0.01),
    );
    expect(
      tester.widget<Text>(find.text('Trex News')).style?.fontSize,
      closeTo(28 * 1.125, 0.01),
    );
    expect(
      tester.widget<Text>(find.text('1')).style?.fontSize,
      closeTo(24 * 1.125, 0.01),
    );
    final dateBox = tester
        .widgetList<SizedBox>(
          find.ancestor(of: find.textContaining('•'), matching: find.byType(SizedBox)),
        )
        .first;
    expect(tester.getSize(find.byWidget(dateBox)).width, closeTo(500 * 1.125, 0.5));

    await harness.drainPendingEpg(tester);
  });

  // --- BACK first returns to now (1.6.49 (d)) -----------------------------
  // At 1280×720 the channel column is 500 × 1280/1920 ≈ 333 px and the
  // guide opens with now at a third of the screen, so the now-line
  // sits at ≈ 333 + 427 = 760 px from the left. Scrolled away, it
  // slides under the channel column (dx < 333).

  testWidgets('1.6.49 BACK in the guide first returns to now when scrolled away', (tester) async {
    final harness = _CableBoxHarness();
    addTearDown(harness.dispose);
    await harness.init();
    await harness.pump(tester);
    await harness.waitForEpgCalls(tester, 2);
    harness.completeProgrammes();
    await harness.settle(tester);

    double nowLineDx() => tester.getTopLeft(_nowLineFinder).dx;

    // Sanity: the guide opens at now.
    expect(_nowLineFinder, findsOneWidget);
    expect(nowLineDx(), closeTo(760, 30));

    // RIGHT across the programmes until now has scrolled away (the
    // remote path — no test-only scrolling). Right past the last
    // programme shifts the window +2 h, so now eventually leaves the
    // 6 h window entirely and the now-line unmounts; before that it
    // slides under the channel column. Either state is "off now".
    var scrolledAway = false;
    for (var i = 0; i < 10 && !scrolledAway; i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      final found = _nowLineFinder.evaluate();
      scrolledAway = found.isEmpty || tester.getTopLeft(_nowLineFinder).dx < 333;
    }
    expect(scrolledAway, isTrue, reason: 'RIGHT must scroll now off-screen first');

    // BACK #1: back to now — still in the guide, groups still closed.
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(harness.navigateUpCalls, 0, reason: 'the first BACK stays in the guide');
    expect(find.text('Groups'), findsNothing, reason: 'the first BACK does not open the groups column');
    expect(_nowLineFinder, findsOneWidget);
    expect(nowLineDx(), closeTo(760, 30), reason: 'the first BACK jumps the guide back to now');

    // BACK #2: the existing chain resumes — groups opens.
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Groups'), findsOneWidget, reason: 'the second BACK opens the groups column');
    expect(harness.navigateUpCalls, 0);

    // BACK #3: rail.
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    expect(harness.navigateUpCalls, 1, reason: 'the third BACK moves focus to the rail');

    await harness.drainPendingEpg(tester);
  });

  testWidgets('1.6.49 BACK at now backs out immediately', (tester) async {
    final harness = _CableBoxHarness();
    addTearDown(harness.dispose);
    await harness.init();
    await harness.pump(tester);
    await harness.waitForEpgCalls(tester, 2);
    harness.completeProgrammes();
    await harness.settle(tester);

    // Already at now: the first BACK opens the groups column, exactly
    // as today — no go-to-now stage fires.
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Groups'), findsOneWidget, reason: 'at now, the first BACK opens the groups column');
    expect(harness.navigateUpCalls, 0);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    expect(harness.navigateUpCalls, 1, reason: 'the second BACK moves focus to the rail');

    await harness.drainPendingEpg(tester);
  });
}

/// Opens the search overlay via the Groups "Search channels" button,
/// keys only — the way the remote does it. Mirrors the 1.6.42 button
/// test: LEFT opens the groups column, two Ups land on the button
/// (white pill), Enter opens the overlay.
Future<void> _openSearchViaButtonKeys(WidgetTester tester) async {
  await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
  await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
  await tester.pump();
  await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
  await tester.pump();
  final pill = find.ancestor(
    of: find.text(t.liveTv.cableBox.searchChannels),
    matching: find.byWidgetPredicate((w) => w is Container && w.color == Colors.white),
  );
  expect(pill, findsOneWidget);
  await tester.sendKeyEvent(LogicalKeyboardKey.enter);
  await tester.pump();
  await tester.pump();
  expect(find.text(t.liveTv.cableBox.speakToSearch), findsOneWidget);
}

/// The search field's FocusNode: the Focus the TextField builds around
/// its EditableText carries it.
FocusNode _searchFieldNode(WidgetTester tester) {
  final editable = find.descendant(
    of: find.byType(CableBoxSearchOverlay),
    matching: find.byType(EditableText),
  );
  return Focus.of(tester.element(editable.first));
}

/// Types [query] the way the TV's on-screen keyboard delivers it: over
/// the text-input channel to the already-open connection. This does NOT
/// tap or focus anything (unlike tester.enterText, which shows the
/// keyboard and focuses the field itself and would mask the defect) —
/// the field must already hold focus, so on base (no focus, no
/// connection) the preconditions fail first.
///
/// Physical key events were tried first and do NOT insert text into a
/// FocusableTextField even when focused: the host replaces the field
/// node's key handler and the TV-keyboard architecture routes typing
/// through the input connection (exactly how the real TV keyboard
/// delivers it), so sendKeyEvent characters never reach EditableText.
Future<void> _typeQuery(WidgetTester tester, String query) async {
  // Precondition: the field already holds focus (T1 proves the open
  // grabs it). Without focus there is no input connection to type on.
  expect(_searchFieldNode(tester).hasFocus, isTrue);
  expect(tester.testTextInput.isRegistered, isTrue);
  tester.testTextInput.enterText(query);
  await tester.pump();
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
