import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:plezy/connection/connection.dart';
import 'package:plezy/focus/input_mode_tracker.dart';
import 'package:plezy/i18n/strings.g.dart';
import 'package:plezy/media/iptv_client.dart';
import 'package:plezy/media/iptv_live_tv.dart';
import 'package:plezy/models/livetv_channel.dart';
import 'package:plezy/mpv/models.dart' as mpv_models;
import 'package:plezy/mpv/player/player.dart';
import 'package:plezy/mpv/player/player_state.dart';
import 'package:plezy/mpv/player/player_streams.dart';
import 'package:plezy/providers/multi_server_provider.dart';
import 'package:plezy/screens/livetv/cable_box/cable_box_guide_screen.dart';
import 'package:plezy/screens/livetv/live_tv_mini_player.dart';
import 'package:plezy/screens/settings/settings_screen.dart';
import 'package:plezy/services/iptv/iptv_catalog_cache.dart';
import 'package:plezy/services/iptv/iptv_playback_activity.dart';
import 'package:plezy/services/iptv/iptv_refusal_log.dart';
import 'package:plezy/services/iptv/xtream_api.dart';
import 'package:plezy/services/multi_server_manager.dart';
import 'package:plezy/services/settings_service.dart';
import 'package:plezy/utils/app_logger.dart';
import 'package:plezy/theme/mono_theme.dart';
import 'package:provider/provider.dart';

import '../../test_helpers/multi_server_fixtures.dart';
import '../../test_helpers/prefs.dart';

/// Independent tester harness for 1.6.42 — deliberately different
/// fixtures from the programmer's: a five-channel, four-category
/// 'Harbor' line at a full 1920x1080 surface, different programme
/// titles, and assertions that check behaviour the programmer's tests
/// did not (idle preview border, 18/16px sizes, two fullscreen round
/// trips, post-release menu use, scroll wrap chain, BACK-then-RIGHT).

XtreamConnection _harborConnection() => XtreamConnection(
  id: 'harbor',
  name: 'Harbor',
  serverUrl: 'https://panel.example.com:8080',
  username: 'user',
  password: 'pass',
  createdAt: DateTime.utc(2026, 11, 6),
);

class _HarborApi extends XtreamApi {
  _HarborApi()
    : super(serverUrl: 'https://panel.example.com:8080', username: 'user', password: 'pass');

  final Map<String, Completer<List<XtreamEpgProgram>>> pending = {};
  int epgCalls = 0;

  @override
  Future<List<XtreamLiveStream>> getLiveStreams({String? categoryId, Future<void>? abortTrigger}) async => const [
    XtreamLiveStream(streamId: 200, name: 'North News', categoryId: '1', tvArchive: true, tvArchiveDuration: 86400),
    XtreamLiveStream(streamId: 201, name: 'Harbor Sports', categoryId: '2'),
    XtreamLiveStream(streamId: 202, name: 'Cinema One', categoryId: '3'),
    XtreamLiveStream(streamId: 203, name: 'Docu World', categoryId: '4'),
    XtreamLiveStream(streamId: 204, name: 'Music Vault', categoryId: '2'),
    XtreamLiveStream(streamId: 205, name: 'Group 30 News', categoryId: '30'),
  ];

  @override
  Future<List<XtreamEpgProgram>> getShortEpg(String streamId, {int limit = 4, Duration? timeout, Future<void>? abortTrigger}) {
    epgCalls++;
    // Only the two programme-bearing channels wait for the test to
    // answer; the rest answer empty at once. (The guide's EPG fetcher
    // runs two at a time — pending futures that never complete would
    // hold the slots forever and the 200/201 requests would never
    // even be made.)
    if (streamId != '200' && streamId != '201') {
      return Future.value(const []);
    }
    final completer = Completer<List<XtreamEpgProgram>>();
    pending[streamId] = completer;
    return completer.future;
  }

  @override
  Future<XmltvFeedFetch> getXmltvFeed({String? etag, String? lastModified, Duration timeout = const Duration(seconds: 120), Future<void>? abortTrigger}) async {
    return (
      bytes: Stream<List<int>>.value(utf8.encode('<?xml version="1.0" encoding="UTF-8"?><tv></tv>')),
      notModified: false,
      etag: null,
      lastModified: null,
    );
  }

  void complete(String streamId, List<XtreamEpgProgram> programs) => pending[streamId]?.complete(programs);
  void completeEmpty(String streamId) => pending[streamId]?.complete(const []);
}

XtreamEpgProgram _program({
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

/// Fake player with controllable vo-rejection / restart streams and a
/// `renderFrame` helper that latches a real first frame.
final class _T1642FakePlayer implements Player {
  _T1642FakePlayer() {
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
      playbackRestart: _playbackRestart.stream,
      voFormatRejected: _voFormatRejected.stream,
      fileLoadFailed: _fileLoadFailed.stream,
      backendSwitched: const Stream<void>.empty(),
    );
  }

  final _playing = StreamController<bool>.broadcast();
  final _buffering = StreamController<bool>.broadcast();
  final _log = StreamController<mpv_models.PlayerLog>.broadcast();
  final _error = StreamController<mpv_models.PlayerError>.broadcast();
  final _fileLoadFailed = StreamController<void>.broadcast();
  final _playbackRestart = StreamController<void>.broadcast();
  final _voFormatRejected = StreamController<void>.broadcast();

  void emitLog(String text, {String prefix = 'http', mpv_models.PlayerLogLevel level = mpv_models.PlayerLogLevel.info}) =>
      _log.add(mpv_models.PlayerLog(level: level, prefix: prefix, text: text));
  void emitError(String message, {String? cause}) => _error.add(mpv_models.PlayerError(message, cause: cause));
  void emitVoFormatRejected() => _voFormatRejected.add(null);
  void emitPlaybackRestart() => _playbackRestart.add(null);

  /// Pretend mpv produced a real video frame.
  void renderFrame() {
    state = state.copyWith(hasRenderedFrame: true, playing: true);
  }

  @override
  late final PlayerStreams streams;

  @override
  PlayerState state = const PlayerState();

  @override
  String get playerType => 'mpv';

  final List<String> events = [];
  final List<String> openedUris = [];
  final List<bool> openStartOnGlVo = [];
  var openCount = 0;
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
    openStartOnGlVo.add(startOnGlVo);
    events.add('open');
    openedUris.add(media.uri);
    if (play) {
      isPlaying = true;
      _playing.add(true);
    }
  }

  @override
  Future<void> play() async {
    isPlaying = true;
    _playing.add(true);
  }

  @override
  Future<void> pause() async {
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
  Future<void> setVolume(double volume) async {}

  @override
  Future<void> setProperty(String name, String value) async {}

  @override
  Future<void> dispose({bool preserveDisplayMode = false}) async => disposeCount++;

  Future<void> close() async {
    await _playing.close();
    await _buffering.close();
    await _log.close();
    await _error.close();
    await _fileLoadFailed.close();
    await _playbackRestart.close();
    await _voFormatRejected.close();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

const _t1642Categories = <({String id, String name})>[
  (id: '1', name: 'News'),
  (id: '2', name: 'Sports'),
  (id: '3', name: 'Movies'),
  (id: '4', name: 'Docs'),
];

String _t1642CategoryName(String? id) =>
    _t1642Categories.firstWhere((c) => c.id == id, orElse: () => (id: id ?? '', name: '')).name;

final class _T1642Harness {
  final _HarborApi api = _HarborApi();
  late final IptvClient client;
  late final MultiServerProvider provider;

  /// Key onto the guide state (1.6.59 F4): the tab-leave stop is a
  /// state method (`stopMiniPlayer`), called from LiveTvScreen.
  final guideKey = GlobalKey<CableBoxGuideScreenState>();

  List<LiveTvChannel> visibleChannels = [];
  final Set<String> favorites = {};
  final List<_T1642FakePlayer> players = [];
  final List<LiveTvChannel> fullscreenRequests = [];
  DetachedMiniPlayer? lastAdopted;
  int navigateUpCalls = 0;
  late StateSetter rebuild;

  Future<void> init() async {
    client = IptvClient.xtream(xtreamConnection: _harborConnection());
    client.testXtreamApi = api;
    visibleChannels = await client.iptvChannels();
    final manager = MultiServerManager()..debugRegisterClientForTesting(client);
    provider = testMultiServerProvider(manager)
      ..debugSetLiveTvServersForTesting([LiveTvServerInfo(serverId: 'harbor', dvrKey: 'dvr-harbor')]);
  }

  Future<void> pump(
    WidgetTester tester, {
    List<({String id, String name})>? categoriesOverride,
    Size size = const Size(1920, 1080),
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
                      key: guideKey,
                      channels: visibleChannels,
                      categoriesByServer: {
                        'harbor': categoriesOverride ?? _t1642Categories,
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
                              name: _t1642CategoryName(c.categoryId),
                              hidden: false,
                            ),
                      onNavigateUp: () => navigateUpCalls++,
                      debugPlayerFactory: () {
                        final player = _T1642FakePlayer();
                        players.add(player);
                        return player;
                      },
                      debugVideoBuilder: (context, player) => const SizedBox(key: Key('t1642-video-surface')),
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

  /// Wait until the guide has requested short EPG for the two
  /// programme-bearing channels (200/201). The fetch order across
  /// visible rows varies under fake async, so waiting for "any 2 calls"
  /// can return before 200/201 are requested and the completes below
  /// would silently no-op.
  Future<void> waitForEpgCalls(WidgetTester tester) async {
    for (var i = 0; i < 30 && !(api.pending.containsKey('200') && api.pending.containsKey('201')); i++) {
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(api.pending.containsKey('200'), isTrue);
    expect(api.pending.containsKey('201'), isTrue);
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });
    await tester.pump();
  }

  Future<void> settle(WidgetTester tester, {int iterations = 6}) async {
    for (var i = 0; i < iterations; i++) {
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 100));
      });
      await tester.pump(const Duration(milliseconds: 250));
    }
  }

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
    // Teardown: mark playback idle BEFORE unmounting the guide, while
    // its element is still alive. A playing preview defers EPG rows;
    // the guide's dispose disposes the mini-player (markIdle -> EPG
    // version bump) before it removes its EPG listeners, so unmounting
    // with a playing preview trips a setState-on-defunct assertion in
    // debug builds. Pre-existing dispose order (identical on base);
    // silent in release. Marking idle first lets the bump land legally.
    IptvPlaybackActivity.instance.markIdle();
    await tester.pump();
    await tester.pumpWidget(const SizedBox.shrink());
    // Dispose re-arms the 2 s EPG sweep idle timer when the mini-player
    // dispose bumps the EPG version while the guide's listeners are
    // still attached (pre-existing dispose order, identical on base).
    // The sweep pass guards `mounted`, so firing it after unmount is
    // safe — but leaving it pending trips the test binding's
    // timers invariant intermittently on short tests (T9/T10). Drain
    // it while the tree is gone.
    await tester.pump(const Duration(seconds: 10));
  }

  /// Two programmes on North News / Harbor Sports; the other three
  /// channels stay no-EPG (titled "No information" blocks).
  void completeProgrammes() {
    final now = DateTime.now();
    api.complete('200', [
      _program(
        id: 'n1',
        title: 'Early Headlines',
        description: 'Overnight news and weather',
        start: now.subtract(const Duration(minutes: 30)),
        end: now.add(const Duration(minutes: 30)),
      ),
      _program(
        id: 'n2',
        title: 'Midday Headlines',
        start: now.add(const Duration(hours: 1)),
        end: now.add(const Duration(hours: 2)),
      ),
    ]);
    api.complete('201', [
      _program(
        id: 's1',
        title: 'Harbor Match',
        start: now.subtract(const Duration(minutes: 30)),
        end: now.add(const Duration(minutes: 30)),
      ),
      _program(
        id: 's2',
        title: 'Harbor Tonight',
        start: now.add(const Duration(hours: 1)),
        end: now.add(const Duration(hours: 2)),
      ),
    ]);
    api.completeEmpty('202');
    api.completeEmpty('203');
    api.completeEmpty('204');
  }

  /// Long-OK with [repeats] auto-repeat events while still held, then
  /// release — the shape a real remote sends.
  Future<void> longPressOkWithRepeats(WidgetTester tester, int repeats) async {
    await tester.sendKeyDownEvent(LogicalKeyboardKey.enter);
    await tester.pump(const Duration(milliseconds: 600));
    for (var i = 0; i < repeats; i++) {
      await tester.sendKeyRepeatEvent(LogicalKeyboardKey.enter);
      await tester.pump();
    }
    await tester.sendKeyUpEvent(LogicalKeyboardKey.enter);
    await tester.pump();
  }

  /// Tune the focused channel (row 0, North News) with one OK.
  Future<void> tuneFocused(WidgetTester tester) async {
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await settle(tester);
    expect(players, hasLength(1));
  }

  void dispose() => provider.dispose();
}

/// The preview pane's idle/tuning box: black with the 1px edge.
Finder get _t1642PreviewBoxFinder => find.byWidgetPredicate(
  (w) =>
      w is Container &&
      w.decoration is BoxDecoration &&
      (w.decoration as BoxDecoration).color == Colors.black &&
      (w.decoration as BoxDecoration).border is Border,
);

/// Whether the Text with [text] is rendered as the focused row
/// (black on the white pill) or not (white).
bool _t1642IsFocused(WidgetTester tester, String text) {
  final widgets = tester.widgetList<Text>(find.text(text));
  if (widgets.isEmpty) return false;
  return widgets.any((w) => w.style?.color == Colors.black);
}

/// Whether [finder]'s rect lies fully inside the test surface.
/// (hitTestable() is not used for the last list row: the row is
/// rendered through a second paragraph in the slide layer, so the
/// finder resolves a different RenderParagraph than find.text does.
/// Focus + geometry is what the user experiences on a TV anyway.)
bool _t1642RectOnScreen(WidgetTester tester, Finder finder) {
  final rect = tester.getRect(finder);
  final size = tester.view.physicalSize / tester.view.devicePixelRatio;
  return rect.top >= 0 && rect.left >= 0 && rect.bottom <= size.height && rect.right <= size.width;
}

/// The groups-column list row for [text]: 16px, black when focused,
/// white otherwise. (The info pane also shows the current group as a
/// 14px grey label — plain find.text would match that too.)
Finder _t1642ListRow(String text) => find.byWidgetPredicate(
  (w) => w is Text && w.data == text && w.style?.fontSize == 16,
);

List<String> _t1642LogLines() => MemoryLogOutput.getLogs().map((e) => e.message).toList();

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();  setUpAll(() => initializeDateFormatting('en'));

  late Directory epgTempDir;

  setUp(() async {
    resetSharedPreferencesForTest();
    MemoryLogOutput.clearLogs();
    IptvRefusalLog.debugResetInstance();
    LocaleSettings.setLocaleSync(AppLocale.en);
    await SettingsService.getInstance();
    epgTempDir = await Directory.systemTemp.createTemp('plezy_epg_t1642_');
    IptvLiveTvSupport.debugEpgCacheDirectoryProvider = () async => epgTempDir;
    IptvCatalogDiskCache.debugDisableDisk = true;
  });

  tearDown(() async {
    IptvRefusalLog.debugResetInstance();
    IptvCatalogDiskCache.debugDisableDisk = false;
    IptvLiveTvSupport.debugEpgCacheDirectoryProvider = null;
    if (await epgTempDir.exists()) await epgTempDir.delete(recursive: true);
  });

  testWidgets('T1 preview pane is an opaque black box with a border before any tune', (tester) async {
    final harness = _T1642Harness();
    addTearDown(harness.dispose);
    await harness.init();
    await harness.pump(tester);
    await harness.waitForEpgCalls(tester);
    harness.completeProgrammes();
    await harness.settle(tester);

    // Idle: no surface yet, but the box is there — black, bordered,
    // never a transparent void over the guide.
    expect(find.byKey(const Key('t1642-video-surface')), findsNothing);
    expect(_t1642PreviewBoxFinder, findsOneWidget);

    await harness.drainPendingEpg(tester);
  });

  testWidgets('T2 channel names are 28px and time labels 28px at 1080p (1.6.49 sizing)', (tester) async {
    final harness = _T1642Harness();
    addTearDown(harness.dispose);
    await harness.init();
    await harness.pump(tester);
    await harness.waitForEpgCalls(tester);
    harness.completeProgrammes();
    await harness.settle(tester);

    // At 1920x1080 both scales are exactly 1, so sizes are exact.
    // 1.6.49 sizing: channel names 28px (was 18), time labels 28px
    // (was 16), programme titles 28px (was 20).
    final channelSizes = tester.widgetList<Text>(find.text('North News')).map((w) => w.style?.fontSize).toList();
    expect(channelSizes, contains(28));

    final timeLabels = tester
        .widgetList<Text>(
          find.byWidgetPredicate((w) => w is Text && RegExp(r'^\d{1,2}:\d{2} [AP]M$').hasMatch(w.data ?? '')),
        )
        .map((w) => w.style?.fontSize)
        .toList();
    expect(timeLabels, isNotEmpty);
    expect(timeLabels.every((s) => s == 28), isTrue);

    // Programme title: 28px in the grid cell (34px in the info pane).
    final titleSizes = tester.widgetList<Text>(find.text('Early Headlines')).map((w) => w.style?.fontSize).toList();
    expect(titleSizes, contains(28));
    expect(titleSizes, contains(34));

    await harness.drainPendingEpg(tester);
  });

  testWidgets('T3 the same player survives two fullscreen round trips with no re-open', (tester) async {
    final harness = _T1642Harness();
    addTearDown(harness.dispose);
    await harness.init();
    await harness.pump(tester);
    await harness.waitForEpgCalls(tester);
    harness.completeProgrammes();
    await harness.settle(tester);

    await harness.tuneFocused(tester);
    harness.players.single.renderFrame();

    // First fullscreen: same player AND same session handed over.
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    await tester.pump();
    expect(harness.fullscreenRequests.map((c) => c.displayName), ['North News']);
    expect(harness.lastAdopted, isNotNull);
    final firstPlayer = harness.players.single;
    expect(identical(harness.lastAdopted!.player, firstPlayer), isTrue);
    final firstSession = harness.lastAdopted!.session;
    expect(firstSession, isNotNull);
    expect(firstPlayer.openCount, 1);
    expect(firstPlayer.stopCount, 0);
    expect(firstPlayer.disposeCount, 0);
    // The stub returned immediately (as if BACK was pressed): the
    // preview is playing again on the same player, no stopped card.
    expect(find.byKey(const Key('cable-box-preview-resume')), findsNothing);
    expect(find.byKey(const Key('t1642-video-surface')), findsOneWidget);

    // Second fullscreen on the same playing preview: the SAME player
    // and the SAME session again — still no re-open, no dispose.
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    await tester.pump();
    expect(harness.fullscreenRequests.map((c) => c.displayName), ['North News', 'North News']);
    expect(identical(harness.lastAdopted!.player, firstPlayer), isTrue);
    expect(identical(harness.lastAdopted!.session, firstSession), isTrue);
    expect(firstPlayer.openCount, 1);
    expect(firstPlayer.stopCount, 0);
    expect(firstPlayer.disposeCount, 0);
    expect(find.byKey(const Key('cable-box-preview-resume')), findsNothing);

    await harness.drainPendingEpg(tester);
  });

  testWidgets('T4 a failed preview takes the cold path and leaves the stopped card', (tester) async {
    final harness = _T1642Harness();
    addTearDown(harness.dispose);
    await harness.init();
    await harness.pump(tester);
    await harness.waitForEpgCalls(tester);
    harness.completeProgrammes();
    await harness.settle(tester);

    await harness.tuneFocused(tester);
    harness.players.single.emitLog('HTTP error 403');
    harness.players.single.emitError('Failed to open stream', cause: 'HTTP 403');
    await harness.settle(tester);
    expect(find.text(t.liveTv.cableBox.failedHttpStatus(status: 403)), findsOneWidget);

    // OK on the failed preview: cold path — no adopted player, the
    // preview player is released, stopped card behind for the return.
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    await tester.pump();
    expect(harness.fullscreenRequests.map((c) => c.displayName), ['North News']);
    expect(harness.lastAdopted, isNull);
    expect(harness.players.single.disposeCount, 1);
    expect(find.byKey(const Key('cable-box-preview-resume')), findsOneWidget);

    await harness.drainPendingEpg(tester);
  });

  testWidgets('T5 three held repeats never confirm the menu, and a fresh press still works', (tester) async {
    final harness = _T1642Harness();
    addTearDown(harness.dispose);
    await harness.init();
    await harness.pump(tester);
    await harness.waitForEpgCalls(tester);
    harness.completeProgrammes();
    await harness.settle(tester);

    // Hold OK through the menu open with three repeats, then release.
    await tester.sendKeyDownEvent(LogicalKeyboardKey.enter);
    await tester.pump(const Duration(milliseconds: 600));
    for (var i = 0; i < 3; i++) {
      await tester.sendKeyRepeatEvent(LogicalKeyboardKey.enter);
      await tester.pump();
    }
    await tester.sendKeyUpEvent(LogicalKeyboardKey.enter);
    await tester.pump();

    // The menu is still open on Search — Settings was never pushed.
    expect(find.text(t.liveTv.cableBox.search), findsOneWidget);
    expect(find.text(t.liveTv.cableBox.addToFavorites), findsOneWidget);
    expect(find.byType(SettingsScreen), findsNothing);

    // A fresh short OK now activates the focused row (Search) — the
    // menu is usable after release, not just unconfirmed.
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    expect(find.text(t.liveTv.cableBox.speakToSearch), findsOneWidget);

    await harness.drainPendingEpg(tester);
  });

  testWidgets('T6 Down from Search lands on Settings in the context menu', (tester) async {
    final harness = _T1642Harness();
    addTearDown(harness.dispose);
    await harness.init();
    await harness.pump(tester);
    await harness.waitForEpgCalls(tester);
    harness.completeProgrammes();
    await harness.settle(tester);

    await harness.longPressOkWithRepeats(tester, 1);
    expect(find.text(t.liveTv.cableBox.search), findsOneWidget);

    // Navigation, not geometry: one Down moves focus Search -> Settings.
    expect(_t1642IsFocused(tester, t.liveTv.cableBox.search), isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pump();
    expect(_t1642IsFocused(tester, t.liveTv.cableBox.search), isFalse);
    expect(_t1642IsFocused(tester, t.common.settings), isTrue);

    await harness.drainPendingEpg(tester);
  });

  testWidgets('T7 Open in external player appears exactly once on programme cells too', (tester) async {
    final harness = _T1642Harness();
    addTearDown(harness.dispose);
    await harness.init();
    await harness.pump(tester);
    await harness.waitForEpgCalls(tester);
    harness.completeProgrammes();
    await harness.settle(tester);

    // RIGHT lands on the airing programme; long-OK opens its menu.
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();
    await harness.longPressOkWithRepeats(tester, 0);
    // The row moved from the programme section to the channel section:
    // it must exist once on a programme cell, not twice.
    expect(find.text(t.externalPlayer.playInExternalPlayer), findsOneWidget);

    await harness.drainPendingEpg(tester);
  });

  testWidgets('T8 groups list scrolls to the bottom on wrap and back to the top', (tester) async {
    final harness = _T1642Harness();
    addTearDown(harness.dispose);
    await harness.init();
    // 30 categories: 34 rows, far taller than the column viewport.
    await harness.pump(
      tester,
      categoriesOverride: List.generate(30, (i) => (id: '${i + 1}', name: 'Group ${i + 1}')),
    );
    await harness.waitForEpgCalls(tester);
    harness.completeProgrammes();
    await harness.settle(tester);

    expect(_t1642ListRow('Group 30'), findsNothing);

    // LEFT opens the groups column on All channels (row 1); 32 Downs
    // reach Group 30 (row 33: Favorites, All channels, server header,
    // server All channels, Group 1..30).
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    for (var i = 0; i < 32; i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pump();
    }
    expect(_t1642ListRow('Group 30'), findsOneWidget);
    expect(_t1642IsFocused(tester, 'Group 30'), isTrue);
    // The focused row is geometrically on screen (the list scrolled
    // with it) and the first row has scrolled away entirely.
    expect(_t1642RectOnScreen(tester, _t1642ListRow('Group 30')), isTrue);
    expect(_t1642ListRow(t.liveTv.cableBox.favorites), findsNothing);

    // OK selects Group 30: the grid filters to that group's one
    // channel, so North News leaves the grid.
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    expect(find.text('North News'), findsNothing);
    // The group's channel shows in the grid and as the info title.
    expect(find.text('Group 30 News'), findsWidgets);

    // LEFT reopens the column, focused on the current group (Group 30).
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(_t1642IsFocused(tester, 'Group 30'), isTrue);

    // One more Down wraps to row 0 (Favorites), list back at the top.
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pump();
    expect(_t1642IsFocused(tester, t.liveTv.cableBox.favorites), isTrue);
    expect(_t1642RectOnScreen(tester, _t1642ListRow(t.liveTv.cableBox.favorites)), isTrue);
    expect(_t1642ListRow('Group 30'), findsNothing);

    // Up from row 0 focuses the search button above the heading.
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await tester.pump();
    expect(_t1642IsFocused(tester, t.liveTv.cableBox.searchChannels), isTrue);
    expect(_t1642IsFocused(tester, t.liveTv.cableBox.favorites), isFalse);

    // Up from the button wraps to the last row, list jumped to bottom.
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await tester.pump();
    expect(_t1642IsFocused(tester, 'Group 30'), isTrue);
    expect(_t1642RectOnScreen(tester, _t1642ListRow('Group 30')), isTrue);
    expect(_t1642ListRow(t.liveTv.cableBox.favorites), findsNothing);

    // Down from the last row wraps to row 0, list back at the top.
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pump();
    expect(_t1642IsFocused(tester, t.liveTv.cableBox.favorites), isTrue);
    expect(_t1642RectOnScreen(tester, _t1642ListRow(t.liveTv.cableBox.favorites)), isTrue);

    await harness.drainPendingEpg(tester);
  });

  testWidgets('T9 Down from the search button returns to row 0 and OK opens search', (tester) async {
    final harness = _T1642Harness();
    addTearDown(harness.dispose);
    await harness.init();
    await harness.pump(tester);
    await harness.waitForEpgCalls(tester);
    harness.completeProgrammes();
    await harness.settle(tester);

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // Button sits above the Groups heading.
    final buttonTop = tester.getTopLeft(find.text(t.liveTv.cableBox.searchChannels));
    final groupsTop = tester.getTopLeft(find.text(t.liveTv.cableBox.groups));
    expect(buttonTop.dy, lessThan(groupsTop.dy));

    // Up twice from All channels (row 1): row 0, then the button.
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await tester.pump();
    expect(_t1642IsFocused(tester, t.liveTv.cableBox.searchChannels), isTrue);

    // Down from the button returns to row 0 (Favorites).
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pump();
    expect(_t1642IsFocused(tester, t.liveTv.cableBox.searchChannels), isFalse);
    expect(_t1642IsFocused(tester, t.liveTv.cableBox.favorites), isTrue);

    // Back up to the button; OK opens the channel search overlay.
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    expect(find.text(t.liveTv.cableBox.speakToSearch), findsOneWidget);

    await harness.drainPendingEpg(tester);
  });

  testWidgets('T10 BACK from groups calls onNavigateUp and RIGHT returns to the grid', (tester) async {
    final harness = _T1642Harness();
    addTearDown(harness.dispose);
    await harness.init();
    await harness.pump(tester);
    await harness.waitForEpgCalls(tester);
    harness.completeProgrammes();
    await harness.settle(tester);

    // LEFT at the leftmost cell opens the groups column.
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text(t.liveTv.cableBox.groups), findsOneWidget);
    expect(harness.navigateUpCalls, 0);

    // BACK: rail asked for, column stays open.
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    expect(harness.navigateUpCalls, 1);
    expect(find.text(t.liveTv.cableBox.groups), findsOneWidget);

    // LEFT in the column: rail again.
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pump();
    expect(harness.navigateUpCalls, 2);
    expect(find.text(t.liveTv.cableBox.groups), findsOneWidget);

    // RIGHT from the column returns to the grid and closes it.
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text(t.liveTv.cableBox.groups), findsNothing);

    await harness.drainPendingEpg(tester);
  });

  testWidgets('T11 F4 tab-leave stop closes the stream and hides the slot', (tester) async {
    final harness = _T1642Harness();
    addTearDown(harness.dispose);
    await harness.init();
    await harness.pump(tester);
    await harness.waitForEpgCalls(tester);
    harness.completeProgrammes();
    await harness.settle(tester);

    await harness.tuneFocused(tester);
    harness.players.single.renderFrame();
    expect(harness.players.single.openCount, 1);
    expect(find.byKey(const Key('t1642-video-surface')), findsOneWidget);

    // The tab-leave call LiveTvScreen.onTabHidden makes: full close,
    // not stopForFullscreen — the player is released and the slot
    // hides, so no stream keeps playing in the background.
    await harness.guideKey.currentState!.stopMiniPlayer();
    await tester.pump();

    expect(harness.players.single.disposeCount, 1, reason: 'stop() releases the player (dispose), it does not pause it');
    expect(harness.players.single.stopCount, 0);
    expect(find.byKey(const Key('t1642-video-surface')), findsNothing);
    expect(
      _t1642LogLines().any((line) => line.contains('stopped on tab leave (North News)')),
      isTrue,
      reason: 'the tab-leave stop must be visible in the log',
    );

    await harness.drainPendingEpg(tester);
  });

  testWidgets('T12 F5 hold-Back opens fullscreen for the tuned channel', (tester) async {
    final harness = _T1642Harness();
    addTearDown(harness.dispose);
    await harness.init();
    await harness.pump(tester);
    await harness.waitForEpgCalls(tester);
    harness.completeProgrammes();
    await harness.settle(tester);

    await harness.tuneFocused(tester);
    harness.players.single.renderFrame();

    // Hold BACK past the 500 ms threshold, then release. `escape` is
    // used because flutter_test cannot simulate `goBack` (no physical
    // key mapping) — both are in the same `isBackKey` set the handler
    // checks, and the physical remote key is verified on device.
    await tester.sendKeyDownEvent(LogicalKeyboardKey.escape);
    await tester.pump(const Duration(milliseconds: 600));
    await tester.sendKeyUpEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    await tester.pump();

    expect(harness.fullscreenRequests.map((c) => c.displayName), ['North News']);
    // The tuned preview hands over alive: same player, no re-open.
    expect(harness.lastAdopted, isNotNull);
    expect(identical(harness.lastAdopted!.player, harness.players.single), isTrue);
    expect(harness.players.single.openCount, 1);
    expect(harness.players.single.stopCount, 0);
    // The KeyUp that ends the hold must not ALSO run the short-press
    // chain — the groups column stays closed.
    expect(find.text(t.liveTv.cableBox.groups), findsNothing);

    await harness.drainPendingEpg(tester);
  });

  testWidgets('T13 F5 hold-Back with nothing tuned opens fullscreen for the focused channel', (tester) async {
    final harness = _T1642Harness();
    addTearDown(harness.dispose);
    await harness.init();
    await harness.pump(tester);
    await harness.waitForEpgCalls(tester);
    harness.completeProgrammes();
    await harness.settle(tester);

    // Nothing tuned — focus sits on row 0, North News.
    await tester.sendKeyDownEvent(LogicalKeyboardKey.escape);
    await tester.pump(const Duration(milliseconds: 600));
    await tester.sendKeyUpEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    await tester.pump();

    expect(harness.fullscreenRequests.map((c) => c.displayName), ['North News']);
    // No preview to hand over: the cold path, no adopted player.
    expect(harness.lastAdopted, isNull);
    expect(harness.players, isEmpty);

    await harness.drainPendingEpg(tester);
  });

  testWidgets('T14 F5 short Back keeps its exact current behavior (control)', (tester) async {
    final harness = _T1642Harness();
    addTearDown(harness.dispose);
    await harness.init();
    await harness.pump(tester);
    await harness.waitForEpgCalls(tester);
    harness.completeProgrammes();
    await harness.settle(tester);

    // A short BACK (down + up inside the 500 ms threshold) must NOT
    // open fullscreen — it opens the groups column, exactly as before.
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();

    expect(harness.fullscreenRequests, isEmpty);
    expect(find.text(t.liveTv.cableBox.groups), findsOneWidget);

    await harness.drainPendingEpg(tester);
  });

  testWidgets('T15 F5 hold-Back prefers the tuned channel over the focused one', (tester) async {
    final harness = _T1642Harness();
    addTearDown(harness.dispose);
    await harness.init();
    await harness.pump(tester);
    await harness.waitForEpgCalls(tester);
    harness.completeProgrammes();
    await harness.settle(tester);

    // Tune row 0 (North News), then move focus to row 1 (Harbor
    // Sports) — the hold must open the TUNED channel, not the focused
    // one. T12 cannot discriminate the two priorities (tuned ==
    // focused there); this test can.
    await harness.tuneFocused(tester);
    harness.players.single.renderFrame();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    await tester.sendKeyDownEvent(LogicalKeyboardKey.escape);
    await tester.pump(const Duration(milliseconds: 600));
    await tester.sendKeyUpEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    await tester.pump();

    expect(harness.fullscreenRequests.map((c) => c.displayName), ['North News']);
    expect(harness.lastAdopted, isNotNull);
    expect(identical(harness.lastAdopted!.player, harness.players.single), isTrue);

    await harness.drainPendingEpg(tester);
  });

}
