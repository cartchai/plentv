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

/// PlenTV 1.6.56 — EPG sweep fail-fast + tab-back sweep budget.
///
/// #44: every channel hit "Bad state: XMLTV feed … failed recently"
/// 50x — the feed had already failed, but the sweep kept grinding
/// channel-by-channel through all of them (a short-EPG call + two
/// warnings per channel, 10 passes). The fix: a sweep pass that finds
/// the feed already known-failed starts NOTHING and re-arms after the
/// negative-cache window instead.
///
/// #44 also showed four WATCHDOG long-task gaps, ALL lastOp=tab-back:
/// every tab return reset the sweep budget to 0 and re-armed a full
/// 10-pass sweep. The fix: a tab return preserves the remaining
/// budget — the sweep resumes where it left off.
///
/// Failing-first: on base the sweep starts 16 more channels after the
/// feed fails (shortEpgCalls grows), and a tab return resets the pass
/// count to 0.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() => initializeDateFormatting('en'));

  // Same harness ground rules as the 1.6.45 freeze test: the disk
  // catalog cache is off and the EPG cache dir is a temp dir — without
  // them `iptvChannels()` does real async disk I/O that never
  // completes in the fake-async zone (the test hangs before the first
  // row paints).
  late Directory epgTempDir;
  setUp(() async {
    resetSharedPreferencesForTest();
    LocaleSettings.setLocaleSync(AppLocale.en);
    await SettingsService.getInstance();
    MemoryLogOutput.clearLogs();
    // 1.4.3 C2: the sweep awaits the refusal-log load, and the log
    // singleton caches its load Future — a load orphaned when the
    // previous test's zone tore down would hang the next test's sweep
    // pass forever. Fresh log per test.
    IptvRefusalLog.debugResetInstance();
    epgTempDir = await Directory.systemTemp.createTemp('plezy_1656_sweep_');
    IptvLiveTvSupport.debugEpgCacheDirectoryProvider = () async => epgTempDir;
    IptvCatalogDiskCache.debugDisableDisk = true;
    // 1.4.3 C1: parse the feed on the main isolate in this harness —
    // the worker isolate's result never lands in a combined run.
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

  testWidgets('sweep starts nothing once the feed is known-failed', (tester) async {
    final harness = _SweepFailFastHarness(channelCount: 24, feedThrows: true);
    addTearDown(harness.dispose);
    await harness.init();
    await harness.pump(tester);

    // The visible rows fetch first: short-EPG answers empty, the feed
    // download throws, the failure is recorded. Wait for the
    // recording, not just the short-EPG calls — the sweep timer (2 s)
    // fires during the wait, and a pass that starts before the failure
    // lands would grind the next 16 rows (the #44 shape). The
    // snapshot below therefore includes any pass that ran early; the
    // assertion is that NOTHING more starts once the failure is known.
    await harness.waitForFeedFailure(tester);
    final callsAfterVisibleRows = harness.api.shortEpgCalls;
    expect(callsAfterVisibleRows, greaterThanOrEqualTo(2));

    // Past the 2 s sweep idle delay: the sweep pass runs. With the feed
    // known-failed it must start NOTHING — the below-the-fold channel
    // 123 (index 23, reached by an ungated pass 2) must never get a
    // short-EPG call — and the pass must log the block instead of
    // grinding the next 16 rows.
    await harness.advanceSweep(tester);
    expect(
      harness.api.shortEpgStreamIds.contains('123'),
      isFalse,
      reason: 'the gated sweep must never start the below-the-fold channel 123',
    );
    expect(
      MemoryLogOutput.getLogs().any((e) => e.message.contains('blockedByFeedFailure=true')),
      isTrue,
      reason: 'the blocked pass must be distinguishable in the log',
    );

    // Let in-flight fetches settle (see [drainFetches]).
    await harness.drainFetches(tester);
  });

  testWidgets('tab return preserves the remaining sweep budget', (tester) async {
    final harness = _SweepFailFastHarness(channelCount: 24, feedThrows: false);
    addTearDown(harness.dispose);
    await harness.init();
    await harness.pump(tester);

    // Let the first sweep pass run (2 s idle delay + the 403 check's
    // real-async load, which only completes in runAsync windows).
    // Poll for it — a fixed pump count is timing-dependent.
    await harness.waitForSweepPasses(tester, 1);
    final done = harness.guideState.debugEpgSweepPassesDone;
    expect(done, greaterThanOrEqualTo(1));

    // Tab away and back: the show hook must NOT reset the budget.
    harness.guideState.pauseEpgSweep();
    harness.guideState.resumeEpgSweep();
    expect(harness.guideState.debugEpgSweepPassesDone, done);

    // The preserved budget continues: the next pass is #(done + 1),
    // not #1 again.
    await harness.waitForSweepPasses(tester, done + 1);
    expect(harness.guideState.debugEpgSweepPassesDone, done + 1);

    // Let in-flight fetches settle: a fetch completing after the
    // widget is disposed re-arms the sweep timer on a dead state, and
    // a fetch still in flight leaves its timeout Timer pending — the
    // framework fails the test for either at teardown.
    await harness.drainFetches(tester);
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

/// Fake provider: short-EPG answers empty for every row (so the fetch
/// falls through to the feed), and the feed either throws (the #44
/// failure the sweep must back off from) or serves an empty document.
class _SweepFailFastFakeApi extends XtreamApi {
  _SweepFailFastFakeApi({required this.feedThrows})
    : super(serverUrl: 'https://panel.example.com:8080', username: 'user', password: 'pass');

  final bool feedThrows;
  int shortEpgCalls = 0;

  /// Which stream ids got a short-EPG call — the sweep gate is proven
  /// per channel (a below-the-fold channel must never be started),
  /// not by the total: visible rows legitimately keep fetching after
  /// the failure is recorded (their own short-EPG call precedes the
  /// feed fail-fast).
  final Set<String> shortEpgStreamIds = {};
  int channelCount = 24;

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
    shortEpgStreamIds.add(streamId);
    return const [];
  }

  @override
  Future<XmltvFeedFetch> getXmltvFeed({
    String? etag,
    String? lastModified,
    Duration timeout = const Duration(seconds: 120),
    Future<void>? abortTrigger,
  }) async {
    if (feedThrows) throw Exception('feed down');
    return (
      bytes: Stream<List<int>>.value(utf8.encode('<?xml version="1.0" encoding="UTF-8"?><tv></tv>')),
      notModified: false,
      etag: null,
      lastModified: null,
    );
  }
}

/// Minimal fake player for the guide's mini-player (copied shape from
/// cable_box_guide_freeze_1_6_45_test.dart — the guide only needs a
/// player object; no playback happens in these tests).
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

class _SweepFailFastHarness {
  _SweepFailFastHarness({required this.channelCount, required bool feedThrows})
    : api = _SweepFailFastFakeApi(feedThrows: feedThrows);

  final int channelCount;
  final _SweepFailFastFakeApi api;
  late final IptvClient client;
  late final MultiServerProvider provider;
  late final List<LiveTvChannel> visibleChannels;
  final guideKey = GlobalKey<CableBoxGuideScreenState>();

  CableBoxGuideScreenState get guideState => guideKey.currentState!;

  void dispose() => provider.dispose();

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

  /// Poll until at least [count] short-EPG calls have landed (the
  /// pacer spaces starts ~200 ms apart; real async settles between
  /// rounds).
  Future<void> waitForShortEpgCalls(WidgetTester tester, int count) async {
    for (var i = 0; i < 40 && api.shortEpgCalls < count; i++) {
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 100));
      });
      await tester.pump(const Duration(milliseconds: 250));
    }
    expect(api.shortEpgCalls, greaterThanOrEqualTo(count));
  }

  /// Poll until the feed failure is recorded on the support (the
  /// visible rows' feed download threw). The short-EPG call lands
  /// first; the recording follows after the download attempt.
  Future<void> waitForFeedFailure(WidgetTester tester) async {
    for (var i = 0; i < 40 && !(client.liveTv as IptvLiveTvSupport).isFeedFailedRecently; i++) {
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 100));
      });
      await tester.pump(const Duration(milliseconds: 250));
    }
    expect((client.liveTv as IptvLiveTvSupport).isFeedFailedRecently, isTrue);
  }

  /// Poll until at least [target] sweep passes have completed (the
  /// 2 s idle delay + the 403 check's real-async load, which only
  /// completes in runAsync windows, make a fixed pump count racy).
  Future<void> waitForSweepPasses(WidgetTester tester, int target) async {
    for (var i = 0; i < 40 && guideState.debugEpgSweepPassesDone < target; i++) {
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pump(const Duration(milliseconds: 250));
    }
    expect(guideState.debugEpgSweepPassesDone, greaterThanOrEqualTo(target));
  }

  /// Let in-flight fetches settle so no fetch-timeout Timer is
  /// pending at test end (the framework fails the test for a pending
  /// Timer) and no late completion re-arms the sweep after dispose.
  /// The runAsync windows let the feed download's real async file I/O
  /// complete; the pumps let the completions land. All 24 channels are
  /// started within the first two passes, so no new fetch can start
  /// late in the drain.
  Future<void> drainFetches(WidgetTester tester) async {
    for (var i = 0; i < 20; i++) {
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 100));
      });
      await tester.pump(const Duration(milliseconds: 500));
    }
  }

  /// Advance fake time past the 2 s sweep idle delay and let the pass
  /// run to its log line.
  Future<void> advanceSweep(WidgetTester tester) async {
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 500));
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pump();
    }
  }
}
