// PlenTV 1.6.57 — cable-box guide sweep: F3 phantom starts, F4
// parse-in-flight gate, F5 row timeout vs parse, F12 tab-return
// after drift.
//
// Failing-first: on the 1.6.56 base, F3 fails (a budget-refused
// start is counted — the pass logs started>0 with the budget full),
// F4 fails (the pass grinds instead of logging blockedByFeedLoading
// and consuming no pass), and F5 fails (the row is marked failed at
// 10 s while the feed is still loading — the "No information"
// placeholders are gone). F12 passes on base too by design: it pins
// the drift semantics (budget reset, kept programmes) the F8
// chunking must preserve — a guard test, not a failing-first one.

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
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
import 'package:plezy/services/iptv/iptv_catalog_cache.dart';
import 'package:plezy/services/iptv/iptv_playback_activity.dart';
import 'package:plezy/services/iptv/iptv_refusal_log.dart';
import 'package:plezy/services/iptv/xtream_api.dart';
import 'package:plezy/services/multi_server_manager.dart';
import 'package:plezy/services/settings_service.dart';
import 'package:plezy/theme/mono_theme.dart';
import 'package:plezy/utils/app_logger.dart';
import 'package:provider/provider.dart';

import '../../test_helpers/multi_server_fixtures.dart';
import '../../test_helpers/prefs.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() => initializeDateFormatting('en'));

  late Directory epgTempDir;
  setUp(() async {
    resetSharedPreferencesForTest();
    LocaleSettings.setLocaleSync(AppLocale.en);
    await SettingsService.getInstance();
    MemoryLogOutput.clearLogs();
    IptvRefusalLog.debugResetInstance();
    epgTempDir = await Directory.systemTemp.createTemp('plezy_1657_sweep_');
    IptvLiveTvSupport.debugEpgCacheDirectoryProvider = () async => epgTempDir;
    IptvCatalogDiskCache.debugDisableDisk = true;
    IptvLiveTvSupport.debugDisableIsolateFeedParse = true;
    IptvPlaybackActivity.debugResetInstance();
  });
  tearDown(() async {
    IptvPlaybackActivity.instance.markIdle();
    IptvPlaybackActivity.debugResetInstance();
    IptvCatalogDiskCache.debugDisableDisk = false;
    IptvLiveTvSupport.debugDisableIsolateFeedParse = false;
    IptvLiveTvSupport.debugEpgCacheDirectoryProvider = null;
    IptvRefusalLog.debugResetInstance();
    if (await epgTempDir.exists()) await epgTempDir.delete(recursive: true);
  });

  testWidgets('F3: a budget-refused start is not counted as started', (tester) async {
    // 60 channels, short-EPG that never answers: every real start
    // stays in flight, so the 26-deep budget fills during pass 1–2
    // and later passes can only be refused. The pass log must say
    // started=0 once the budget is full — on base it counts the
    // refusals (started=16) as if they had started.
    final harness = _Sweep1657Harness(channelCount: 60, apiKind: _ApiKind.blockingShortEpg);
    addTearDown(harness.dispose);
    await harness.init();
    await harness.pump(tester);

    await harness.waitForSweepPasses(tester, 3);
    final pass3 = harness.sweepPassStarted(3);
    expect(
      pass3,
      0,
      reason: 'with the 26-deep budget full, pass 3 starts nothing real — refusals are not starts',
    );
    // And the log never claims more starts than the fake API saw.
    expect(
      harness.api.shortEpgCalls,
      lessThanOrEqualTo(26),
      reason: 'only the budget-full of real starts ever ran',
    );
    // Settle the blocking fetches before teardown: a
    // never-completing short-EPG leaves its 15 s first-paint timer
    // pending and the framework fails the test for it. The queue
    // drains 4 at a time (semaphore) and the sweep retries + the
    // feed-land version bump each start fresh fetches, so the test
    // completes blockers round by round until two consecutive rounds
    // start nothing new — then a final drain settles the rest.
    var lastCalls = -1;
    var lastPasses = -1;
    var quietRounds = 0;
    for (var i = 0; i < 20 && quietRounds < 2; i++) {
      await harness.completeAllShortEpg(tester);
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 100));
      });
      await tester.pump(const Duration(seconds: 2));
      final calls = harness.api.shortEpgCalls;
      final passes = harness.guideState.debugEpgSweepPassesDone;
      if (calls == lastCalls && harness.api.pendingBlockers == 0 && passes == lastPasses) {
        quietRounds++;
      } else {
        quietRounds = 0;
      }
      lastCalls = calls;
      lastPasses = passes;
    }
    await harness.drainFetches(tester);
  });

  testWidgets('F4: a feed still loading blocks the sweep pass', (tester) async {
    // Short-EPG answers empty, the feed download hangs: the first
    // sweep pass must log blockedByFeedLoading, consume no pass, and
    // start nothing. On base the pass grinds the next 16 rows.
    final harness = _Sweep1657Harness(channelCount: 24, apiKind: _ApiKind.hangingFeed);
    addTearDown(harness.dispose);
    await harness.init();
    await harness.pump(tester);

    await harness.waitForLogLine(tester, 'blockedByFeedLoading=true');
    expect(
      harness.guideState.debugEpgSweepPassesDone,
      0,
      reason: 'a blocked pass consumes no budget',
    );
    // The sweep started nothing after the gate: no pass line ever
    // claims a start. (Late row builds may still add short-EPG calls
    // — the log showed rows 112/113 building after the gate — so the
    // call count is not the observable; the pass log is.)
    expect(
      MemoryLogOutput.getLogs().any(
        (e) => RegExp(r'EPG-CADENCE sweep pass=\d+ started=[1-9]').hasMatch(e.message),
      ),
      isFalse,
      reason: 'no sweep pass started anything while the feed was loading',
    );
    expect(
      MemoryLogOutput.getLogs().any((e) => e.message.contains('blockedByFeedFailure=false')),
      isTrue,
      reason: 'a normal pass line reports the feed-failure gate evaluation (F11 wiring)',
    );
    await harness.drainFetches(tester);
  });

  testWidgets('F5: a row timing out while the feed loads stays loading', (tester) async {
    // Same hanging feed, but past the 10 s row timeout: the row must
    // still show its "No information" placeholders (loading), not a
    // failure. On base the timeout marks it failed and the
    // placeholders go away.
    final harness = _Sweep1657Harness(channelCount: 4, apiKind: _ApiKind.hangingFeed);
    addTearDown(harness.dispose);
    await harness.init();
    await harness.pump(tester);

    // Let the visible rows fetch (short-EPG empty, feed load starts
    // and hangs) and the 10 s row timeout fire. The wait runs to 12 s
    // of fake time so the timeout has margin past exactly 10 s.
    await harness.waitForLogLine(tester, 'timed out while the feed is still loading', maxRounds: 48);
    expect(
      find.text('No information'),
      findsWidgets,
      reason: 'the timed-out row is still loading — its placeholders stay',
    );

    // The feed lands: the version bump re-fetches the rows, the feed
    // is consulted now (empty), and the row is still not failed.
    await harness.completeFeed(tester);
    await harness.waitForLogLine(tester, '(short-EPG and feed both empty)');
    expect(
      find.text('No information'),
      findsWidgets,
      reason: 'after the feed lands the row is loaded-empty, never failed',
    );
    await harness.drainFetches(tester);
  });

  testWidgets('F10: an empty short-EPG answer says the feed was not consulted yet', (tester) async {
    // Short-EPG answers 3 programmes, all outside the window — the
    // mapped list is empty and below the at-limit threshold, so the
    // merge never consults the feed. The provenance log must say
    // "(short-EPG empty; feed not yet loaded)", not claim both were
    // empty. On base the line always says both were empty.
    final harness = _Sweep1657Harness(channelCount: 4, apiKind: _ApiKind.shortEpgOutsideWindow);
    addTearDown(harness.dispose);
    await harness.init();
    await harness.pump(tester);

    await harness.waitForLogLine(tester, '(short-EPG empty; feed not yet loaded)');
    await harness.drainFetches(tester);
  });

  testWidgets('F12: a tab return after drift resets the budget but keeps programmes', (tester) async {
    // Guard test (passes on base too by design): the drift path
    // keeps its semantics under the chunked reload — the sweep
    // budget resets to 0 and the loaded programmes stay on screen.
    final harness = _Sweep1657Harness(channelCount: 24, apiKind: _ApiKind.answeringShortEpg);
    addTearDown(harness.dispose);
    await harness.init();
    await harness.pump(tester);

    await harness.waitForSweepPasses(tester, 1);
    expect(harness.guideState.debugEpgSweepPassesDone, greaterThanOrEqualTo(1));
    await harness.waitForText(tester, 'Show 100');
    expect(find.text('Show 100'), findsWidgets);

    // Seven hours pass while the tab is away: the return takes the
    // drift path. The catch-up runs in a post-frame callback, so one
    // pump lets it land before the budget is read.
    harness.guideState.debugShiftWindowIntoPastForTesting();
    harness.guideState.pauseEpgSweep();
    harness.guideState.resumeEpgSweep();
    await tester.pump();
    expect(
      harness.guideState.debugEpgSweepPassesDone,
      0,
      reason: 'a return after drift resets the sweep budget',
    );
    await harness.drainFetches(tester);
    expect(
      find.text('Show 100'),
      findsWidgets,
      reason: 'the kept programmes stay on screen across the drift reload',
    );
  });
}

XtreamConnection _trexConnection() => XtreamConnection(
      id: 'trex',
      name: 'Trex',
      serverUrl: 'https://panel.example.com:8080',
      username: 'user',
      password: 'pass',
      createdAt: DateTime.utc(2026, 11, 6),
    );

enum _ApiKind { blockingShortEpg, hangingFeed, answeringShortEpg, shortEpgOutsideWindow }

/// Fake provider with three shapes: a short-EPG that never answers
/// (F3 — in-flight budget fills), a feed download that hangs until
/// the test completes it (F4/F5), and a short-EPG that answers
/// in-window programmes (F12).
class _Sweep1657FakeApi extends XtreamApi {
  _Sweep1657FakeApi({required this.kind})
      : super(serverUrl: 'https://panel.example.com:8080', username: 'user', password: 'pass');

  final _ApiKind kind;
  int shortEpgCalls = 0;
  int channelCount = 24;
  // Closed by the harness's dispose() (see _Sweep1657Harness) — the
  // fake itself never owns the lifecycle.
  // ignore: close_sinks
  final feedController = StreamController<List<int>>();

  /// Retained blockers for the never-answering short-EPG (F3): the
  /// test completes them round by round so the fetches settle — a
  /// never-completing request leaves its 15 s first-paint timer
  /// pending and the framework fails the test at teardown.
  final List<Completer<List<XtreamEpgProgram>>> _blockers = [];

  /// Blockers not yet completed.
  int get pendingBlockers => _blockers.where((b) => !b.isCompleted).length;

  Future<void> completeAllShortEpg() async {
    for (final blocker in _blockers) {
      if (!blocker.isCompleted) blocker.complete(const []);
    }
    _blockers.clear();
  }

  @override
  Future<List<XtreamLiveStream>> getLiveStreams({String? categoryId, Future<void>? abortTrigger}) async {
    return List.generate(
      channelCount,
      (i) => XtreamLiveStream(streamId: 100 + i, name: 'Channel ${100 + i}', epgChannelId: ''),
    );
  }

  @override
  Future<List<XtreamEpgProgram>> getShortEpg(
    String streamId, {
    int limit = 4,
    Duration? timeout,
    Future<void>? abortTrigger,
  }) async {
    shortEpgCalls++;
    if (kind == _ApiKind.blockingShortEpg) {
      final blocker = Completer<List<XtreamEpgProgram>>();
      _blockers.add(blocker);
      return blocker.future;
    }
    if (kind == _ApiKind.shortEpgOutsideWindow) {
      // Three answers, all 10 h out — the mapped list is empty and
      // below the 4-at-limit threshold, so the merge never consults
      // the feed.
      final far = DateTime.now().add(const Duration(hours: 10));
      return List.generate(3, (i) {
        final start = far.add(Duration(hours: i));
        return XtreamEpgProgram(
          id: 'far-$streamId-$i',
          title: 'Far $i',
          description: '',
          startTimestamp: start.millisecondsSinceEpoch ~/ 1000,
          stopTimestamp: start.add(const Duration(hours: 1)).millisecondsSinceEpoch ~/ 1000,
          channelId: streamId,
        );
      });
    }
    if (kind == _ApiKind.answeringShortEpg) {
      final now = DateTime.now();
      return [
        XtreamEpgProgram(
          id: 'p-$streamId',
          title: 'Show $streamId',
          description: '',
          startTimestamp: now.millisecondsSinceEpoch ~/ 1000,
          stopTimestamp: now.add(const Duration(hours: 1)).millisecondsSinceEpoch ~/ 1000,
          channelId: streamId,
        ),
      ];
    }
    return const [];
  }

  @override
  Future<XmltvFeedFetch> getXmltvFeed({
    String? etag,
    String? lastModified,
    Duration timeout = const Duration(seconds: 120),
    Future<void>? abortTrigger,
  }) async {
    if (kind == _ApiKind.hangingFeed) {
      return (bytes: feedController.stream, notModified: false, etag: null, lastModified: null);
    }
    return (
      bytes: Stream<List<int>>.value(utf8.encode('<?xml version="1.0" encoding="UTF-8"?><tv></tv>')),
      notModified: false,
      etag: null,
      lastModified: null,
    );
  }
}

/// Minimal fake player for the guide's mini-player (copied shape from
/// cable_box_guide_sweep_1_6_56_fail_fast_test.dart — the guide only
/// needs a player object; no playback happens in these tests).
final class _FakePlayer implements Player {
  _FakePlayer() {
    streams = PlayerStreams(
      playing: _playing.stream,
      completed: const Stream<bool>.empty(),
      buffering: const Stream<bool>.empty(),
      position: const Stream<Duration>.empty(),
      duration: const Stream<Duration>.empty(),
      seekable: const Stream<bool>.empty(),
      buffer: const Stream<Duration>.empty(),
      volume: const Stream<double>.empty(),
      rate: const Stream<double>.empty(),
      tracks: const Stream<mpv_models.Tracks>.empty(),
      track: const Stream<mpv_models.TrackSelection>.empty(),
      log: const Stream<mpv_models.PlayerLog>.empty(),
      error: const Stream<mpv_models.PlayerError>.empty(),
      audioDevice: const Stream<mpv_models.AudioDevice>.empty(),
      audioDevices: const Stream<List<mpv_models.AudioDevice>>.empty(),
      bufferRanges: const Stream<List<mpv_models.BufferRange>>.empty(),
      playbackRestart: const Stream<void>.empty(),
      fileLoadFailed: const Stream<void>.empty(),
      backendSwitched: const Stream<void>.empty(),
    );
  }

  final _playing = StreamController<bool>.broadcast();

  @override
  late final PlayerStreams streams;

  @override
  PlayerState state = const PlayerState();

  @override
  String get playerType => 'mpv';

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
  }) async {}

  @override
  Future<void> play() async {}

  @override
  Future<void> pause() async {}

  @override
  Future<void> playOrPause() async {}

  @override
  Future<void> stop() async {}

  @override
  Future<void> setVolume(double volume) async {}

  @override
  Future<void> setProperty(String name, String value) async {}

  @override
  Future<void> dispose({bool preserveDisplayMode = false}) async {
    await _playing.close();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Sweep1657Harness {
  _Sweep1657Harness({required this.channelCount, required _ApiKind apiKind}) : api = _Sweep1657FakeApi(kind: apiKind);

  final int channelCount;
  final _Sweep1657FakeApi api;
  late final IptvClient client;
  late final MultiServerProvider provider;
  late final List<LiveTvChannel> visibleChannels;
  final guideKey = GlobalKey<CableBoxGuideScreenState>();

  CableBoxGuideScreenState get guideState => guideKey.currentState!;

  void dispose() {
    provider.dispose();
    if (!api.feedController.isClosed) unawaited(api.feedController.close());
  }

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
                  key: guideKey,
                  channels: visibleChannels,
                  categoriesByServer: const {
                    'trex': [
                      (id: '1', name: 'General'),
                    ],
                  },
                  isFavoriteChannel: (_) => false,
                  onToggleFavorite: (_) {},
                  onHideChannel: (_) {},
                  channelCategory: (c) async => null,
                  onNavigateUp: () {},
                  debugPlayerFactory: _FakePlayer.new,
                  debugVideoBuilder: (context, player) => const SizedBox(),
                  debugFullscreenHandler: (channel, adoptedPlayer) async {},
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

  /// The `started=` count of the sweep pass [pass], parsed from the
  /// cadence log line (null when the pass never logged).
  int? sweepPassStarted(int pass) {
    final pattern = RegExp('EPG-CADENCE sweep pass=$pass started=(\\d+)');
    for (final entry in MemoryLogOutput.getLogs()) {
      final match = pattern.firstMatch(entry.message);
      if (match != null) return int.parse(match.group(1)!);
    }
    return null;
  }

  Future<void> waitForSweepPasses(WidgetTester tester, int target) async {
    for (var i = 0; i < 40 && guideState.debugEpgSweepPassesDone < target; i++) {
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pump(const Duration(milliseconds: 250));
    }
    expect(guideState.debugEpgSweepPassesDone, greaterThanOrEqualTo(target));
  }

  /// Poll until a log line contains [needle] (the sweep gate, the
  /// F5 timeout guard, the F10 verdict). Fake time advances 250 ms
  /// per round — callers needing the 10 s row timeout budget must
  /// keep the round count small.
  Future<void> waitForLogLine(WidgetTester tester, String needle, {int maxRounds = 40}) async {
    for (var i = 0; i < maxRounds && !MemoryLogOutput.getLogs().any((e) => e.message.contains(needle)); i++) {
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pump(const Duration(milliseconds: 250));
    }
    expect(
      MemoryLogOutput.getLogs().any((e) => e.message.contains(needle)),
      isTrue,
      reason: 'log must contain "$needle"',
    );
  }

  /// Poll until the widget tree contains [text] (a programme title
  /// landing in a row).
  Future<void> waitForText(WidgetTester tester, String text) async {
    for (var i = 0; i < 40 && find.text(text).evaluate().isEmpty; i++) {
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pump(const Duration(milliseconds: 250));
    }
    expect(find.text(text), findsWidgets, reason: 'expected "$text" to appear');
  }

  /// Complete the retained blocking short-EPG calls (F3 teardown):
  /// the completions queue in the fake zone and the pump runs them,
  /// so the fetches settle and their 15 s timers cancel.
  Future<void> completeAllShortEpg(WidgetTester tester) async {
    await api.completeAllShortEpg();
    await tester.pump();
  }

  /// Complete the hanging feed (F5 second half): the bytes + close
  /// are stream events for the drain, which listens in the fake-async
  /// zone — so they are added here and delivered by the pump below.
  /// Awaiting the close inside runAsync DEADLOCKS (the close only
  /// completes once the fake zone pumps the done event, and runAsync
  /// blocks that pump), so the close is fire-and-forget.
  Future<void> completeFeed(WidgetTester tester) async {
    api.feedController.add(utf8.encode('<?xml version="1.0" encoding="UTF-8"?><tv></tv>'));
    unawaited(api.feedController.close());
    await tester.pump();
  }

  Future<void> drainFetches(WidgetTester tester) async {
    for (var i = 0; i < 20; i++) {
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 100));
      });
      await tester.pump(const Duration(milliseconds: 500));
    }
  }
}
