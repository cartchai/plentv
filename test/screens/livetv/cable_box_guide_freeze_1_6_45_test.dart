// 1.6.45 freeze fixes — F4 (overlay gate) + F5 (completion burst,
// widget half) — issue #18 / #21 / #23.
//
// F4 (paper §9, S5): `_handleKeyEvent` must return without touching
// grid focus when any overlay is open (except BACK). Left/Right/Down/Up
// pressed while the search overlay or the context menu is open must
// leave `_focusedRow` / `_focusedCell` alone.
//
// The grid focus is read through the info pane, which mirrors the
// focused programme: after RIGHT the info pane shows 'Morning News'
// (grid cell + info pane = 2 copies) and 'Sports Live' stays on its
// own row (1 copy). Any grid move changes those counts. The search
// overlay with an empty query shows no programme results
// (`_matchedChannels` / `_matchedPrograms` return [] for an empty
// query), so the overlay adds no copies of its own. The groups
// column is read through its Favorites row label — the header shows
// the current group name ('All channels'), so that string is NOT a
// column-open detector; the Favorites row only exists when the
// column is open.
//
// F5 (paper §9, S3): 26 simultaneous fetch completions must not fire
// 26 setState + `_programs.where()` scan + data-bump cycles. The
// cycle count is proven by the batcher unit test
// (`epg_completion_batcher_1_6_45_test.dart` — 1 flush for 26 adds).
// This widget test is the behavioral half: a burst of fetch
// completions settles the grid with the right rows. The harness's
// short-EPG pacer releases ~2 calls per ~7 fake-time rounds and each
// call gives up at first paint after 15 s fake, so the burst is
// completed wave by wave as the pacer releases it (see
// `completeBurstInWaves`); the 26-count is the unit test's job.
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
import 'package:plezy/screens/livetv/cable_box/cable_box_guide_menus.dart';
import 'package:plezy/screens/livetv/cable_box/cable_box_guide_screen.dart';
import 'package:plezy/services/iptv/iptv_catalog_cache.dart';
import 'package:plezy/services/iptv/xtream_api.dart';
import 'package:plezy/services/multi_server_manager.dart';
import 'package:plezy/services/main_thread_watchdog.dart';
import 'package:plezy/services/settings_service.dart';
import 'package:plezy/theme/mono_theme.dart';
import 'package:plezy/utils/app_logger.dart';
import 'package:provider/provider.dart';

import '../../test_helpers/multi_server_fixtures.dart';
import '../../test_helpers/prefs.dart';

XtreamConnection _trexConnection() => XtreamConnection(
  id: 'trex',
  name: 'Trex',
  serverUrl: 'https://panel.example.com:8080',
  username: 'user',
  password: 'pa' 'ss',
  createdAt: DateTime.utc(2026, 11, 6),
);

class _FakeXtreamApi extends XtreamApi {
  _FakeXtreamApi()
    : super(
        serverUrl: 'https://panel.example.com:8080',
        username: 'user',
        password: 'pass',
      );

  final Map<String, Completer<List<XtreamEpgProgram>>> pending = {};
  int epgCalls = 0;
  int channelCount = 2;

  void complete(String streamId, List<XtreamEpgProgram> programs) {
    final completer = pending[streamId];
    if (completer != null && !completer.isCompleted) completer.complete(programs);
  }

  @override
  Future<List<XtreamLiveStream>> getLiveStreams({String? categoryId, Future<void>? abortTrigger}) async {
    return List.generate(
      channelCount,
      (i) => XtreamLiveStream(
        streamId: 100 + i,
        name: 'Channel ${100 + i}',
        categoryId: i.isEven ? '1' : '2',
      ),
    );
  }

  @override
  Future<List<XtreamEpgProgram>> getShortEpg(
    String streamId, {
    int limit = 4,
    Duration? timeout,
    Future<void>? abortTrigger,
  }) {
    epgCalls++;
    final completer = Completer<List<XtreamEpgProgram>>();
    pending[streamId] = completer;
    return completer.future;
  }

  @override
  Future<XmltvFeedFetch> getXmltvFeed({
    String? etag,
    String? lastModified,
    Duration timeout = const Duration(seconds: 120),
    Future<void>? abortTrigger,
  }) async {
    return (
      bytes: Stream<List<int>>.value(utf8.encode('<?xml version="1.0" encoding="UTF-8"?><tv></tv>')),
      notModified: false,
      etag: null,
      lastModified: null,
    );
  }
}

XtreamEpgProgram _epg({
  required String id,
  required String title,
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

class _FreezeHarness {
  _FreezeHarness({this.channelCount = 2});

  final int channelCount;
  final api = _FakeXtreamApi();
  late final IptvClient client;
  late final MultiServerProvider provider;
  late final Directory epgTempDir;
  int navigateUpCalls = 0;
  List<LiveTvChannel> visibleChannels = const [];
  final List<LiveTvChannel> adopted = [];

  Future<void> init() async {
    api.channelCount = channelCount;
    client = IptvClient.xtream(xtreamConnection: _trexConnection());
    client.testXtreamApi = api;
    visibleChannels = await client.iptvChannels();
    final manager = MultiServerManager()..debugRegisterClientForTesting(client);
    provider = testMultiServerProvider(manager)
      ..debugSetLiveTvServersForTesting([LiveTvServerInfo(serverId: 'trex', dvrKey: 'dvr-trex')]);
  }

  Future<void> pump(WidgetTester tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1280, 720);
    addTearDown(() {
      tester.view.resetDevicePixelRatio();
      tester.view.resetPhysicalSize();
    });
    MemoryLogOutput.clearLogs();
    await tester.pumpWidget(
      TranslationProvider(
        child: InputModeTracker(
          child: ChangeNotifierProvider<MultiServerProvider>.value(
            value: provider,
            child: MaterialApp(
              theme: monoTheme(MonoPalette.dark),
              home: Scaffold(
                body: CableBoxGuideScreen(
                  channels: visibleChannels,
                  categoriesByServer: const {
                    'trex': [
                      (id: '1', name: 'General'),
                      (id: '2', name: 'Sports'),
                    ],
                  },
                  isFavoriteChannel: (_) => false,
                  onToggleFavorite: (_) {},
                  onHideChannel: (_) {},
                  channelCategory: (c) async => null,
                  onNavigateUp: () => navigateUpCalls++,
                  debugPlayerFactory: _FakePlayer.new,
                  debugVideoBuilder: (context, player) => const SizedBox(),
                  debugFullscreenHandler: (channel, adoptedPlayer) async {
                    adopted.add(channel);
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

  /// Bounded wait for the visible rows' fetches to start (the beta
  /// harness's `waitForEpgCalls`, which only ever needs 2).
  Future<void> waitForEpgCalls(WidgetTester tester, int count) async {
    for (var i = 0; i < 10 && api.epgCalls < count; i++) {
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(
      api.epgCalls,
      count,
      reason: 'the guide should start $count EPG fetches for the visible rows',
    );
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });
    await tester.pump();
  }

  /// Complete the burst in waves (F5). The short-EPG pacer releases
  /// ~2 calls per ~7 fake-time rounds and each call gives up at first
  /// paint after 15 s fake, so a wait that accumulates all 10 fetches
  /// before completing any would let the earliest time out (their
  /// late answers would heal through a second fetch cycle, not the
  /// burst). Completing whatever is pending each round keeps every
  /// fetch inside its 15 s window; the loop ends once the two titled
  /// rows have landed. The simultaneous-26 coalescing itself is the
  /// batcher unit test's job — this widget test proves the grid
  /// settles after the burst of completions.
  Future<void> completeBurstInWaves(WidgetTester tester) async {
    for (var i = 0; i < 50; i++) {
      await tester.pump(const Duration(seconds: 2));
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 100));
      });
      await tester.pump();
      completeAllPending();
      await tester.pump(const Duration(milliseconds: 250));
      if (find.text('Morning News').evaluate().isNotEmpty &&
          find.text('Sports Live').evaluate().isNotEmpty) {
        return;
      }
    }
    expect(find.text('Morning News'), findsWidgets, reason: 'the burst should land the Morning News row');
  }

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

  /// Complete every pending fetch at once (the F5 burst): the two
  /// titled channels with their programmes, the rest with no
  /// programmes. Each completion is one guide completion event.
  void completeAllPending() {
    completeProgrammes();
    for (final entry in api.pending.entries) {
      if (!entry.value.isCompleted) entry.value.complete(const []);
    }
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

  /// Drain a short-EPG fetch the idle sweep started after the test's
  /// own completes — its Completer is never completed by the test, so
  /// its 15 s first-paint timer is still pending at disposal
  /// ("A Timer is still pending"). Call AFTER the final expects.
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
    // Final pass: the sweep re-arms on every completion, so a
    // many-channel guide can still have fetches starting after the
    // loop above. Complete whatever is left, so no 15 s first-paint
    // timer is still pending when the tree is disposed.
    for (final entry in api.pending.entries.toList()) {
      if (!entry.value.isCompleted) entry.value.complete(const []);
    }
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpWidget(const SizedBox.shrink());
  }

  void dispose() => provider.dispose();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() => initializeDateFormatting('en'));
  late Directory epgTempDir;
  setUp(() async {
    resetSharedPreferencesForTest();
    LocaleSettings.setLocaleSync(AppLocale.en);
    await SettingsService.getInstance();
    epgTempDir = await Directory.systemTemp.createTemp('plezy_1645_freeze_');
    IptvLiveTvSupport.debugEpgCacheDirectoryProvider = () async => epgTempDir;
    IptvCatalogDiskCache.debugDisableDisk = true;
  });
  tearDown(() async {
    IptvCatalogDiskCache.debugDisableDisk = false;
    IptvLiveTvSupport.debugEpgCacheDirectoryProvider = null;
    if (await epgTempDir.exists()) await epgTempDir.delete(recursive: true);
  });

  group('overlay gate — 1.6.45 F4 (S5)', () {
    testWidgets('arrows in search leave the grid focus alone', (tester) async {
      final harness = _FreezeHarness();
      addTearDown(harness.dispose);
      await harness.init();
      await harness.pump(tester);
      await harness.waitForEpgCalls(tester, 2);
      harness.completeProgrammes();
      await harness.settle(tester);

      // RIGHT focuses the airing programme: the info pane shows it
      // too, so 'Morning News' is on the grid cell AND the info pane.
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pump();
      expect(find.text('Morning News'), findsNWidgets(2));
      expect(find.text('Sports Live'), findsOneWidget);

      // Long-OK opens the context menu (Search is the first row, so
      // it holds focus); Enter activates it and the search overlay
      // opens. The grid focus does not move on the way in.
      await harness.longPressOk(tester);
      expect(find.text(t.liveTv.cableBox.search), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      expect(find.byType(CableBoxSearchOverlay), findsOneWidget);
      expect(find.text('Morning News'), findsNWidgets(2));
      expect(find.text('Sports Live'), findsOneWidget);

      // The arrows while the search overlay is open: the grid focus
      // must not move — the info-pane counts stay exactly as they
      // were, no players are adopted, and no rail-back fires.
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      await tester.pump();
      expect(find.text('Morning News'), findsNWidgets(2));
      expect(find.text('Sports Live'), findsOneWidget);
      expect(find.byType(CableBoxSearchOverlay), findsOneWidget);
      expect(find.text(t.liveTv.cableBox.favorites), findsNothing);
      expect(harness.navigateUpCalls, 0);
      expect(harness.adopted, isEmpty);

      await harness.drainPendingEpg(tester);
    });

    testWidgets('arrows in the context menu leave the grid focus alone', (tester) async {
      final harness = _FreezeHarness();
      addTearDown(harness.dispose);
      await harness.init();
      await harness.pump(tester);
      await harness.waitForEpgCalls(tester, 2);
      harness.completeProgrammes();
      await harness.settle(tester);

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pump();
      expect(find.text('Morning News'), findsNWidgets(2));
      expect(find.text('Sports Live'), findsOneWidget);

      // Long-OK opens the context menu for the focused programme.
      await harness.longPressOk(tester);
      expect(find.text(t.liveTv.cableBox.search), findsOneWidget);

      // The arrows while the menu is open move the MENU focus, never
      // the grid: the info-pane counts stay, the groups column stays
      // shut (Left must not open it from the menu), and no rail-back
      // fires.
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      await tester.pump();
      expect(find.text('Morning News'), findsNWidgets(2));
      expect(find.text('Sports Live'), findsOneWidget);
      expect(find.text(t.liveTv.cableBox.search), findsOneWidget);
      expect(find.text(t.liveTv.cableBox.favorites), findsNothing);
      expect(harness.navigateUpCalls, 0);
      expect(harness.adopted, isEmpty);

      await harness.drainPendingEpg(tester);
    });
  });

  group('completion burst — 1.6.45 F5 (S3, #18)', () {
    testWidgets('simultaneous fetch completions settle the grid', (tester) async {
      final harness = _FreezeHarness(channelCount: 30);
      addTearDown(harness.dispose);
      await harness.init();
      await harness.pump(tester);

      // Wait for the visible rows' fetches to start, then complete
      // them ALL at once — one burst of completion events, the way
      // the #18 guide-open burst arrives on a real device.
      // The burst arrives as the pacer releases the fetches: complete
      // each wave as it matures, then the grid settles with the
      // titled rows on it.
      await harness.completeBurstInWaves(tester);
      await harness.settle(tester, iterations: 15);

      // The burst settles: the two titled rows show their programmes
      // on the grid (and the info pane follows the focused row).
      expect(find.text('Morning News'), findsWidgets);
      expect(find.text('Sports Live'), findsWidgets);
      expect(find.text('Channel 100'), findsWidgets);
      expect(find.text('Channel 101'), findsWidgets);

      await harness.drainPendingEpg(tester);
    });
  });

  // Diagnostics T1 — 1.6.45 I4 (paper §8): the harness-level test the
  // diagnostics build deferred to the tester pass. Drive the real
  // guide — open it, open search, type, Down — and assert the
  // watchdog ring holds the notes, so the next freeze names the step
  // it died in. It lives HERE, not in the diagnostics file, because
  // this file owns the only guide harness that can be reused: the
  // beta file's `_CableBoxHarness` is private to that file.
  group('diagnostics T1 — 1.6.45 I4 (paper §8)', () {
    testWidgets('guide + search + Down leaves the notes in the watchdog ring', (tester) async {
      // Real async disk I/O never completes in the testWidgets fake
      // zone — create the watchdog dir in a runAsync window.
      final watchdogDir = (await tester.runAsync(
        () => Directory.systemTemp.createTemp('plezy_1645_t1_watchdog_'),
      ))!;
      addTearDown(() async {
        MainThreadWatchdog.instance.debugResetForTesting();
        if (await watchdogDir.exists()) await watchdogDir.delete(recursive: true);
      });
      // note() drops everything while the watchdog is not started —
      // start it before pumping the guide, so the guide's notes land.
      MainThreadWatchdog.instance.debugResetForTesting();
      MainThreadWatchdog.debugDirectoryOverride = watchdogDir;
      MainThreadWatchdog.instance.start();
      addTearDown(() => MainThreadWatchdog.instance.stop());

      final harness = _FreezeHarness();
      addTearDown(harness.dispose);
      await harness.init();
      await harness.pump(tester);
      await harness.waitForEpgCalls(tester, 2);
      harness.completeProgrammes();
      await harness.settle(tester);

      // Open search from the context menu (same drive as the F4 test):
      // long-OK opens the menu, Enter activates Search.
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pump();
      await harness.longPressOk(tester);
      expect(find.text(t.liveTv.cableBox.search), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      expect(find.byType(CableBoxSearchOverlay), findsOneWidget);

      // Type a query (search-filter) so the result shelves are
      // non-empty, then Down TWICE: the first Down runs the field's
      // onNavigateDown and only focuses the first result (no note);
      // the second Down navigates within the focused shelf and notes
      // search-navigate. A single Down after typing notes nothing —
      // the handler returns before the note when no shelf is focused.
      await tester.enterText(find.byType(TextField), 'mor');
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pump();

      // Force a beat so the debounced ring file is flushed, then read
      // the snapshot: the drive must have left its notes.
      MainThreadWatchdog.instance.debugBeatForTesting();
      final snapshot = await MainThreadWatchdog.readSnapshot();
      final labels = snapshot.ring.map((e) => e.label).toList();
      expect(labels, contains('guide-open'), reason: 'opening the guide must note guide-open, got $labels');
      expect(labels, contains('search-open'), reason: 'opening search must note search-open, got $labels');
      expect(labels, contains('search-filter'), reason: 'typing must note search-filter, got $labels');
      expect(labels, contains('search-navigate'), reason: 'Down in search must note search-navigate, got $labels');
      expect(snapshot.lastOp, isNotNull, reason: 'the ring must carry a last operation');

      // Stop the watchdog's 2 s periodic timer HERE, not in tearDown:
      // the framework verifies no timers are pending when the body
      // ends, before tearDown callbacks run.
      MainThreadWatchdog.instance.stop();

      await harness.drainPendingEpg(tester);
    });
  });
}
