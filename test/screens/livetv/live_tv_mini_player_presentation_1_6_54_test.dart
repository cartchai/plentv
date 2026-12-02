// Failing-first tests for 1.6.54 (§9 items 2–3) — the #38 presentation failure.
//
// Issue #38 (Streamer, 1.6.52 build 1277) proved the stream and the decoder
// are fine and the picture is made and thrown away: the "first frame" was
// trusted at 08:47:56.896, the video rectangle was re-applied 11 ms later
// (130,26 → 128,24, a 2-px shift) and the surface changed again 44 ms
// after the reveal. Two defects, both in the presentation layer:
//
// 1. The rectangle is re-sent on ANY integer change, so a 2-px layout
//    shift mid-tune destroys and recreates the SurfaceView surface.
// 2. `playback-restart` latches `hasRenderedFrame` unconditionally
//    (player_base.dart), and the 1.6.52 guard only distrusts a restart
//    when a format rejection is outstanding. On the M3 retry tune there
//    is no rejection, so a video-output RECONFIGURATION restart — 78 ms
//    after a surfaceChanged — is trusted as a frame, the hole is
//    revealed, and the open deadline is cancelled, with no frame behind
//    it.
//
// These tests drive the real controller / real [Video] widget with fake
// players. On the 1.6.52 base the #38-shape tests fail (the restart
// reveals; the 2-px shift re-sends) and pass on the fix. The stable-
// surface and frame-count tests pass on both — they are the controls
// proving the fix does not stop genuine frames revealing.
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plezy/connection/connection.dart';
import 'package:plezy/media/iptv_client.dart';
import 'package:plezy/models/livetv_channel.dart';
import 'package:plezy/mpv/models.dart' as mpv_models;
import 'package:plezy/mpv/player/player.dart';
import 'package:plezy/mpv/player/player_state.dart';
import 'package:plezy/mpv/player/player_streams.dart';
import 'package:plezy/mpv/player/video_rect_support.dart';
import 'package:plezy/mpv/video.dart';
import 'package:plezy/providers/multi_server_provider.dart';
import 'package:plezy/screens/livetv/live_tv_mini_player.dart';
import 'package:plezy/services/iptv/iptv_catalog_cache.dart';
import 'package:plezy/services/iptv/xtream_api.dart';
import 'package:plezy/services/multi_server_manager.dart';

import '../../test_helpers/multi_server_fixtures.dart';
import '../../test_helpers/prefs.dart';

class _UnitApi extends XtreamApi {
  _UnitApi() : super(serverUrl: 'https://panel.example.com:8080', username: 'user', password: 'pa' 'ss');

  @override
  Future<List<XtreamLiveStream>> getLiveStreams({String? categoryId, Future<void>? abortTrigger}) async => const [
    XtreamLiveStream(streamId: 100, name: 'Trex News', categoryId: '1', tvArchive: true, tvArchiveDuration: 86400),
    XtreamLiveStream(streamId: 101, name: 'Trex Sports', categoryId: '1'),
  ];

  @override
  Future<XmltvFeedFetch> getXmltvFeed({String? etag, String? lastModified, Duration timeout = const Duration(seconds: 120), Future<void>? abortTrigger}) async {
    throw Exception('xmltv feed unavailable in controller tests');
  }
}

/// Fake player with the streams the presentation tests drive: the
/// playback-restart event, the surface-lost event, the hwdec-current
/// property (first-video-packet signal), and a scriptable `frame-count`
/// property — mpv's count of frames actually displayed.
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
      playbackRestart: _playbackRestart.stream,
      fileLoadFailed: _fileLoadFailed.stream,
      backendSwitched: const Stream<void>.empty(),
      voFormatRejected: _voFormatRejected.stream,
      hwdecCurrent: _hwdecCurrent.stream,
      surfaceLost: _surfaceLost.stream,
    );
  }

  final _playing = StreamController<bool>.broadcast();
  final _buffering = StreamController<bool>.broadcast();
  final _error = StreamController<mpv_models.PlayerError>.broadcast();
  final _fileLoadFailed = StreamController<void>.broadcast();
  final _playbackRestart = StreamController<void>.broadcast();
  final _voFormatRejected = StreamController<void>.broadcast();
  final _hwdecCurrent = StreamController<String>.broadcast();
  final _surfaceLost = StreamController<void>.broadcast();

  void emitPlaybackRestart() => _playbackRestart.add(null);
  void emitVoFormatRejected() => _voFormatRejected.add(null);
  void emitSurfaceLost() => _surfaceLost.add(null);

  /// mpv `frame-count` for this fake: the count of frames displayed.
  /// Tests set it before the tune (the open baseline) and move it to
  /// prove frames presented after a surface change.
  String? frameCount;

  @override
  late final PlayerStreams streams;

  @override
  PlayerState state = const PlayerState();

  @override
  String get playerType => 'mpv';

  var openCount = 0;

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
    if (play) _playing.add(true);
  }

  @override
  Future<void> play() async => _playing.add(true);

  @override
  Future<void> pause() async => _playing.add(false);

  @override
  Future<void> playOrPause() async {}

  @override
  Future<void> stop() async => _playing.add(false);

  @override
  Future<void> setVolume(double volume) async {}

  @override
  Future<void> setProperty(String name, String value) async {}

  @override
  Future<String?> getProperty(String name) async {
    if (name == 'frame-count') return frameCount;
    return null;
  }

  @override
  Future<void> dispose({bool preserveDisplayMode = false}) async {}

  Future<void> close() async {
    await _playing.close();
    await _buffering.close();
    await _error.close();
    await _fileLoadFailed.close();
    await _playbackRestart.close();
    await _voFormatRejected.close();
    await _hwdecCurrent.close();
    await _surfaceLost.close();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('1.6.54 §9.3 — the latch trusts only a real frame', () {
    late IptvClient client;
    late MultiServerProvider provider;
    late List<LiveTvChannel> channels;
    late List<_FakePlayer> players;
    late LiveTvMiniPlayerController controller;

    setUp(() async {
      resetSharedPreferencesForTest();
      LiveTvMiniPlayerController.lastDiagnostic = null;
      IptvCatalogDiskCache.debugDisableDisk = true;
      addTearDown(() => IptvCatalogDiskCache.debugDisableDisk = false);
      client = IptvClient.xtream(
        xtreamConnection: XtreamConnection(
          id: 'trex',
          name: 'Trex',
          serverUrl: 'https://panel.example.com:8080',
          username: 'user',
          password: 'pass',
          createdAt: DateTime.utc(2026, 11, 6),
        ),
      );
      client.testXtreamApi = _UnitApi();
      channels = await client.iptvChannels();
      final manager = MultiServerManager()..debugRegisterClientForTesting(client);
      provider = testMultiServerProvider(manager)
        ..debugSetLiveTvServersForTesting([LiveTvServerInfo(serverId: 'trex', dvrKey: 'dvr-trex')]);
      players = [];
    });

    tearDown(() async {
      await controller.dispose();
      for (final player in players) {
        await player.close();
      }
      provider.dispose();
    });

    LiveTvMiniPlayerController makeController({Duration? openDeadline, _FakePlayer? presetPlayer}) {
      controller = LiveTvMiniPlayerController(
        playerFactory: () {
          final player = presetPlayer ?? _FakePlayer();
          players.add(player);
          return player;
        },
        openDeadline: openDeadline,
      );
      return controller;
    }

    Future<void> tuneNews() async {
      await controller.tune(channel: channels.firstWhere((c) => c.key == '100'), multiServer: provider);
      expect(controller.status, LiveTvMiniPlayerStatus.active);
    }

    test('a restart right after a surface change does not reveal and does not cancel the deadline', () async {
      // Issue #38 tune 3: restart 78 ms after a surfaceChanged, rect
      // re-applied 11 ms after the trusted restart. The restart is a
      // reconfiguration restart, not a frame — it must neither reveal
      // nor cancel the open deadline, so the tune fails visibly at the
      // deadline instead of sitting black with audio.
      makeController(openDeadline: const Duration(seconds: 1));
      await tuneNews();
      final player = players.single;

      player.emitSurfaceLost();
      await Future<void>.delayed(Duration.zero);
      player.state = const PlayerState(hasRenderedFrame: true);
      player.emitPlaybackRestart();
      await Future<void>.delayed(Duration.zero);

      expect(
        LiveTvMiniPlayerController.lastDiagnostic?.reveal,
        LiveTvMiniPlayerReveal.none,
        reason: 'the restart arrived with the surface still changing',
      );
      expect(controller.hasFirstFrame.value, isFalse);

      // Keep the surface unstable until the deadline: a fresh
      // surface-lost every 200 ms, so the settle re-check keeps
      // deferring and cannot reveal on the latched frame.
      final churn = Timer.periodic(const Duration(milliseconds: 200), (_) => player.emitSurfaceLost());
      addTearDown(churn.cancel);
      await Future<void>.delayed(const Duration(milliseconds: 1500));

      expect(
        controller.status,
        LiveTvMiniPlayerStatus.failed,
        reason: 'the distrusted restart must not satisfy the open deadline',
      );
    });

    test('a genuine restart on a stable surface still reveals', () async {
      makeController();
      await tuneNews();
      final player = players.single;

      // No surface change for 600 ms: the surface has been stable
      // longer than the settle window, so the restart is a frame.
      await Future<void>.delayed(const Duration(milliseconds: 600));
      player.state = const PlayerState(hasRenderedFrame: true);
      player.emitPlaybackRestart();
      await Future<void>.delayed(Duration.zero);

      expect(LiveTvMiniPlayerController.lastDiagnostic?.reveal, LiveTvMiniPlayerReveal.event);
      expect(controller.hasFirstFrame.value, isTrue);
    });

    test('a restart after a surface change reveals once the surface settles', () async {
      // The distrust is "not yet", not "never": the settle re-check
      // re-evaluates the latched frame once the surface has been
      // stable, so a healthy tune whose restart raced a resize still
      // reveals — about 500 ms late, not at the deadline.
      makeController();
      await tuneNews();
      final player = players.single;

      player.emitSurfaceLost();
      await Future<void>.delayed(Duration.zero);
      player.state = const PlayerState(hasRenderedFrame: true);
      player.emitPlaybackRestart();
      await Future<void>.delayed(Duration.zero);
      expect(controller.hasFirstFrame.value, isFalse);

      await Future<void>.delayed(const Duration(milliseconds: 800));

      expect(controller.hasFirstFrame.value, isTrue);
      expect(LiveTvMiniPlayerController.lastDiagnostic?.reveal, LiveTvMiniPlayerReveal.latch);
    });

    test('frame-count advancement trusts a restart despite a recent surface change', () async {
      // The stronger signal: mpv counted frames displayed after the
      // open baseline, so frames ARE presenting — the restart is a
      // frame even though the surface changed moments ago.
      makeController(presetPlayer: _FakePlayer()..frameCount = '0');
      await tuneNews();
      final player = players.single;
      // Let the open's baseline frame-count read land first.
      await Future<void>.delayed(const Duration(milliseconds: 100));

      player.emitSurfaceLost();
      await Future<void>.delayed(Duration.zero);
      player.frameCount = '12';
      player.state = const PlayerState(hasRenderedFrame: true);
      player.emitPlaybackRestart();
      await Future<void>.delayed(const Duration(milliseconds: 300));

      expect(controller.hasFirstFrame.value, isTrue);
      expect(LiveTvMiniPlayerController.lastDiagnostic?.reveal, isNot(LiveTvMiniPlayerReveal.none));
    });
  });

  group('1.6.54 §9.2 — the rectangle freezes until the first frame', () {
    Future<void> pumpVideo(
      WidgetTester tester,
      Player player,
      ValueNotifier<bool> hasFirstFrame, {
      Offset offset = Offset.zero,
      Size hole = const Size(320, 180),
    }) async {
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Padding(
              padding: EdgeInsets.only(left: offset.dx, top: offset.dy),
              child: SizedBox(
                width: hole.width,
                height: hole.height,
                child: Video(player: player, hasFirstFrame: hasFirstFrame),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('a 2-px shift before the first frame does not re-send the rect', (tester) async {
      // Issue #38: 130,26 → 128,24, 11 ms after the trusted restart.
      // A sub-threshold shift must never destroy the surface mid-tune.
      final player = _FakeRectPlayer();
      final hasFirstFrame = ValueNotifier<bool>(false);
      addTearDown(hasFirstFrame.dispose);

      await pumpVideo(tester, player, hasFirstFrame);
      expect(player.rectCalls, hasLength(1));

      await pumpVideo(tester, player, hasFirstFrame, offset: const Offset(2, 2));
      expect(
        player.rectCalls,
        hasLength(1),
        reason: 'a 2-px shift before any frame presented must not re-send the rect',
      );
    });

    testWidgets('a 6-px shift before the first frame still re-sends the rect', (tester) async {
      // The freeze is a threshold, not a lock: a real layout change
      // still moves the surface.
      final player = _FakeRectPlayer();
      final hasFirstFrame = ValueNotifier<bool>(false);
      addTearDown(hasFirstFrame.dispose);

      await pumpVideo(tester, player, hasFirstFrame);
      expect(player.rectCalls, hasLength(1));

      await pumpVideo(tester, player, hasFirstFrame, offset: const Offset(6, 6));
      expect(player.rectCalls, hasLength(2));
      expect(player.rectCalls.last['left'], 6);
      expect(player.rectCalls.last['top'], 6);
    });

    testWidgets('a 2-px shift after the first frame re-sends the rect', (tester) async {
      // Once a frame has presented the freeze lifts: later layout
      // changes track the hole as before.
      final player = _FakeRectPlayer();
      final hasFirstFrame = ValueNotifier<bool>(false);
      addTearDown(hasFirstFrame.dispose);

      await pumpVideo(tester, player, hasFirstFrame);
      expect(player.rectCalls, hasLength(1));

      hasFirstFrame.value = true;
      await tester.pump();
      await pumpVideo(tester, player, hasFirstFrame, offset: const Offset(2, 2));
      expect(player.rectCalls, hasLength(2));
    });

    testWidgets('cumulative drift past the threshold re-sends the rect', (tester) async {
      // Three 2-px steps are each sub-threshold, but together they
      // move the hole 6 px from the sent rect — the surface must
      // follow, or the picture drifts off the hole.
      final player = _FakeRectPlayer();
      final hasFirstFrame = ValueNotifier<bool>(false);
      addTearDown(hasFirstFrame.dispose);

      await pumpVideo(tester, player, hasFirstFrame);
      expect(player.rectCalls, hasLength(1));

      await pumpVideo(tester, player, hasFirstFrame, offset: const Offset(2, 2));
      await pumpVideo(tester, player, hasFirstFrame, offset: const Offset(4, 4));
      expect(player.rectCalls, hasLength(1));

      await pumpVideo(tester, player, hasFirstFrame, offset: const Offset(6, 6));
      expect(player.rectCalls, hasLength(2));
    });
  });
}

/// Rect-capable fake player for the freeze tests. Extends [Fake] so only
/// the members [Video] actually touches need stubs (same shape as the
/// retune fake in test/mpv/video_android_rect_test.dart).
final class _FakeRectPlayer extends Fake implements Player, VideoRectSupport {
  final List<Map<String, Object?>> rectCalls = [];

  @override
  PlayerState get state => const PlayerState();

  @override
  PlayerStreams get streams => const PlayerStreams(
        playing: Stream<bool>.empty(),
        completed: Stream<bool>.empty(),
        buffering: Stream<bool>.empty(),
        position: Stream<Duration>.empty(),
        duration: Stream<Duration>.empty(),
        seekable: Stream<bool>.empty(),
        buffer: Stream<Duration>.empty(),
        volume: Stream<double>.empty(),
        rate: Stream<double>.empty(),
        tracks: Stream<mpv_models.Tracks>.empty(),
        track: Stream<mpv_models.TrackSelection>.empty(),
        log: Stream<mpv_models.PlayerLog>.empty(),
        error: Stream<mpv_models.PlayerError>.empty(),
        audioDevice: Stream<mpv_models.AudioDevice>.empty(),
        audioDevices: Stream<List<mpv_models.AudioDevice>>.empty(),
        bufferRanges: Stream<List<mpv_models.BufferRange>>.empty(),
        playbackRestart: Stream<void>.empty(),
        backendSwitched: Stream<void>.empty(),
      );

  @override
  Future<void> setVideoRect({
    required int left,
    required int top,
    required int right,
    required int bottom,
    required double devicePixelRatio,
  }) async {
    rectCalls.add({
      'left': left,
      'top': top,
      'right': right,
      'bottom': bottom,
      'devicePixelRatio': devicePixelRatio,
    });
  }
}
