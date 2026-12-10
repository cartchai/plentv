// Failing-first tests for 1.6.60 — the multi-engine mini-player picker
// round (issues #51/#52/#53/#56 follow-up).
//
// What this file proves, and what it honestly cannot:
//
// A. Picker model (pure Dart): the picker lists EXACTLY the engines
//    actually built — ExoPlayer SurfaceView (default, 1.6.59 behaviour),
//    ExoPlayer Flutter Texture, ExoPlayer TextureView, fvp — and no
//    entry for a method that was dropped or never built (libVLC, GSY,
//    mpv TextureView). On the 1.6.59 base this group fails to compile:
//    there is no MiniPlayerEngine at all.
// B. Engine switching: switching the setting changes the engine on the
//    NEXT tune; switching alone never re-tunes the current stream and
//    never re-tunes on fullscreen (the fullscreen handoff is a surface
//    swap, not a new open).
// C. F-P0 presentation instrumentation: after a reveal the controller
//    logs a PRESENTATION block naming engine + rendering path with
//    renderedFrames at trust time AND at +5 s / +10 s after reveal.
//    On base there is no such block at all.
// D. ExoPlayer videoOutputStatus: PlayerAndroid now answers the
//    status over the method channel instead of the unknown() sentinel.
//    On base the override does not exist and the call returns
//    unknown() (ready=true, attachedGen=-1, msSince=-1).
// E. fvp API-36 skip: on API 36+ the resolver falls back visibly to
//    ExoPlayer (SurfaceView) and records why; below 36 fvp stands.
//    The phone is API 36+ (Android 16/17), so this is the live rule
//    for the user's own phone, not a hypothetical.
//
// NOT harness-provable (device proof owed, stated not faked):
// - A real first frame on a real surface with pixel proof, per engine
//   (same admission as 1.6.59 §13(2)).
// - The proxied tune returning 200 / fail-closed per engine (1.6.59
//   §13(1)): the Kotlin factory choice is not visible to Dart.
// - The mpv TextureView probe (F7): needs a local file + screenshot
//   on device; no picker slot exists until the probe passes.
// - libVLC / GSY: not built in this round (see the ship report for
//   the measured size math) — so no tests assert them, and the picker
//   test in group A asserts their ABSENCE.
import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plezy/connection/connection.dart';
import 'package:plezy/media/iptv_client.dart';
import 'package:plezy/models/livetv_channel.dart';
import 'package:plezy/mpv/models.dart' as mpv_models;
import 'package:plezy/mpv/player/player.dart';
import 'package:plezy/mpv/player/platform/player_android.dart';
import 'package:plezy/mpv/player/player_state.dart';
import 'package:plezy/mpv/player/player_streams.dart';
import 'package:plezy/mpv/player/video_output_status.dart';
import 'package:plezy/providers/multi_server_provider.dart';
import 'package:plezy/screens/livetv/live_tv_mini_player.dart';
import 'package:plezy/screens/livetv/mini_player_engine.dart';
import 'package:plezy/services/iptv/iptv_catalog_cache.dart';
import 'package:plezy/services/iptv/xtream_api.dart';
import 'package:plezy/services/multi_server_manager.dart';
import 'package:plezy/services/settings_service.dart';
import 'package:plezy/utils/app_logger.dart';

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

/// Fake ExoPlayer for the controller tests: a scriptable
/// `videoRenderedFrames` and an open counter, so "no re-tune on
/// switch" is a number, not a feeling.
final class _FakeExoPlayer implements Player {
  _FakeExoPlayer() {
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
      voFormatRejected: const Stream<void>.empty(),
      hwdecCurrent: const Stream<String>.empty(),
      surfaceLost: const Stream<void>.empty(),
    );
  }

  final _playing = StreamController<bool>.broadcast();
  final _buffering = StreamController<bool>.broadcast();
  final _error = StreamController<mpv_models.PlayerError>.broadcast();
  final _fileLoadFailed = StreamController<void>.broadcast();
  final _playbackRestart = StreamController<void>.broadcast();

  void emitPlaybackRestart() => _playbackRestart.add(null);

  /// Native `videoRenderedFrames` for this fake: 0 until a test sets it.
  int renderedFrames = 0;

  @override
  late final PlayerStreams streams;

  @override
  PlayerState state = const PlayerState();

  @override
  String get playerType => 'exoplayer';

  var openCount = 0;
  @override
  var disposed = false;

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
  Future<String?> getProperty(String name) async => null;

  @override
  Future<Map<String, dynamic>> getStats() async => {'videoRenderedFrames': renderedFrames};

  @override
  Future<void> dispose({bool preserveDisplayMode = false}) async {
    disposed = true;
  }

  Future<void> close() async {
    await _playing.close();
    await _buffering.close();
    await _error.close();
    await _fileLoadFailed.close();
    await _playbackRestart.close();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

List<String> _logLines() => MemoryLogOutput.getLogs().map((e) => e.message).toList();

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('1.6.60 F1 — the picker lists exactly the built engines', () {
    test('built engines are ExoPlayer SurfaceView, Texture, TextureView, fvp — nothing else', () {
      final ids = MiniPlayerEngine.builtEngines.map((e) => e.id).toList();
      expect(ids, ['exoPlayerSurface', 'exoPlayerTexture', 'exoPlayerTextureView', 'fvp']);
    });

    test('the default is ExoPlayer SurfaceView (current 1.6.59 behaviour)', () {
      expect(MiniPlayerEngine.defaultEngine, MiniPlayerEngine.exoPlayerSurface);
      expect(MiniPlayerEngine.fromId(''), MiniPlayerEngine.exoPlayerSurface);
      expect(MiniPlayerEngine.fromId('not-a-real-engine'), MiniPlayerEngine.exoPlayerSurface);
    });

    test('every built engine round-trips through its id', () {
      for (final engine in MiniPlayerEngine.builtEngines) {
        expect(MiniPlayerEngine.fromId(engine.id), engine);
      }
    });

    test('dropped / probe-gated methods have no picker entry', () {
      final ids = MiniPlayerEngine.builtEngines.map((e) => e.id).toSet();
      expect(ids.contains('vlc'), isFalse, reason: 'libVLC was not built in this round');
      expect(ids.contains('gsy'), isFalse, reason: 'GSY was not built in this round');
      expect(ids.contains('mpvTexture'), isFalse, reason: 'mpv TextureView is probe-gated and the probe did not run in-harness');
    });

    test('fvp is cold-handoff, the ExoPlayer paths are seamless surface swaps', () {
      expect(MiniPlayerEngine.fvp.coldHandoff, isTrue);
      expect(MiniPlayerEngine.exoPlayerTexture.coldHandoff, isFalse);
      expect(MiniPlayerEngine.exoPlayerTextureView.coldHandoff, isFalse);
      expect(MiniPlayerEngine.exoPlayerSurface.coldHandoff, isFalse);
    });

    test('the pref default is the ExoPlayer SurfaceView id', () async {
      resetSharedPreferencesForTest();
      final settings = await SettingsService.getInstance();
      expect(settings.read(SettingsService.miniPlayerEngine), 'exoPlayerSurface');
    });
  });

  group('1.6.60 F4 — fvp is skipped on API 36+ (mdk-sdk #365 still open)', () {
    test('API 36 falls back visibly to ExoPlayer SurfaceView', () {
      final resolved = MiniPlayerEngineResolver.effectiveEngine(
        selected: MiniPlayerEngine.fvp,
        sdkInt: 36,
      );
      expect(resolved.engine, MiniPlayerEngine.exoPlayerSurface);
      expect(resolved.fvpSkippedForApi36, isTrue);
      expect(resolved.skipReason, contains('API 36'));
    });

    test('API 37 (the phone, Android 17) also falls back', () {
      final resolved = MiniPlayerEngineResolver.effectiveEngine(
        selected: MiniPlayerEngine.fvp,
        sdkInt: 37,
      );
      expect(resolved.engine, MiniPlayerEngine.exoPlayerSurface);
      expect(resolved.fvpSkippedForApi36, isTrue);
    });

    test('API 34 (Streamer) and API 28 (Fire Stick) keep fvp', () {
      expect(
        MiniPlayerEngineResolver.effectiveEngine(selected: MiniPlayerEngine.fvp, sdkInt: 34).engine,
        MiniPlayerEngine.fvp,
      );
      expect(
        MiniPlayerEngineResolver.effectiveEngine(selected: MiniPlayerEngine.fvp, sdkInt: 28).engine,
        MiniPlayerEngine.fvp,
      );
    });

    test('non-fvp engines are never touched by the API-36 rule', () {
      for (final engine in [MiniPlayerEngine.exoPlayerSurface, MiniPlayerEngine.exoPlayerTexture, MiniPlayerEngine.exoPlayerTextureView]) {
        final resolved = MiniPlayerEngineResolver.effectiveEngine(selected: engine, sdkInt: 36);
        expect(resolved.engine, engine);
        expect(resolved.fvpSkippedForApi36, isFalse);
      }
    });
  });

  group('1.6.60 F1/F-P0 — switching engines + presentation sampling on the controller', () {
    late IptvClient client;
    late MultiServerProvider provider;
    late List<LiveTvChannel> channels;
    late List<_FakeExoPlayer> players;
    late LiveTvMiniPlayerController controller;

    setUp(() async {
      resetSharedPreferencesForTest();
      // The 1.6.60 controller reads the engine pref on every tune, so
      // settings must be initialised — the 1.6.59 controller never
      // touched SettingsService and got away without this.
      await SettingsService.getInstance();
      LiveTvMiniPlayerController.lastDiagnostic = null;
      MemoryLogOutput.clearLogs();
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

    LiveTvMiniPlayerController makeController({Duration? openDeadline}) {
      controller = LiveTvMiniPlayerController(
        openDeadline: openDeadline,
        // Short presentation samples so the test does not wait 10 s.
        presentationSampleDelays: const [Duration(milliseconds: 150), Duration(milliseconds: 300)],
        playerFactory: () {
          final player = _FakeExoPlayer();
          players.add(player);
          return player;
        },
      );
      return controller;
    }

    Future<void> tuneNews() async {
      await controller.tune(channel: channels.firstWhere((c) => c.key == '100'), multiServer: provider);
      expect(controller.status, LiveTvMiniPlayerStatus.active);
    }

    test('switching the setting changes the engine on the NEXT tune only', () async {
      makeController();
      await tuneNews();
      expect(controller.currentEngine, MiniPlayerEngine.exoPlayerSurface);
      expect(players.single.openCount, 1);

      // Switch mid-tune: nothing re-tunes, nothing re-opens.
      await SettingsService.instance.write(SettingsService.miniPlayerEngine, 'exoPlayerTexture');
      await Future<void>.delayed(const Duration(milliseconds: 100));
      expect(players.single.openCount, 1, reason: 'a switch must never re-tune the current stream');
      expect(controller.status, LiveTvMiniPlayerStatus.active);

      // The next tune uses the new engine.
      await controller.tune(channel: channels.firstWhere((c) => c.key == '101'), multiServer: provider);
      expect(controller.currentEngine, MiniPlayerEngine.exoPlayerTexture);
      expect(players.length, 2, reason: 'a new tune builds a fresh player for the new engine');
      expect(players.last.openCount, 1);
    });

    test('the presentation block logs engine + path + frames at trust and at +5s/+10s', () async {
      makeController();
      players.clear();
      // Tune with a frame already rendered so the reveal trusts by event.
      final tuneFuture = controller.tune(
        channel: channels.firstWhere((c) => c.key == '100'),
        multiServer: provider,
      );
      // The fake is created synchronously inside tune(); render a frame
      // before the open returns so the restart trusts it.
      await Future<void>.delayed(const Duration(milliseconds: 50));
      if (players.isNotEmpty) players.single.renderedFrames = 4;
      await tuneFuture;
      expect(controller.status, LiveTvMiniPlayerStatus.active);
      players.single.emitPlaybackRestart();
      await Future<void>.delayed(const Duration(milliseconds: 600));

      final presentation = _logLines().where((line) => line.contains('PRESENTATION')).toList();
      expect(presentation, isNotEmpty, reason: 'F-P0 must log one block per tune');
      // MemoryLogOutput.getLogs() is newest-first: the trust-time
      // sample (no `@+` suffix) is the OLDEST presentation line.
      final trust = presentation.last;
      expect(trust, contains('engine=exoplayer'));
      expect(trust, contains('path=surface-view'));
      expect(trust, contains('renderedFrames=4'));
      // The delayed samples re-read the counter after the reveal.
      expect(
        presentation.any((line) => line.contains('renderedFrames@+')),
        isTrue,
        reason: '#56 read the counter once and never again — F-P0 re-reads it',
      );
    });

    test('tab-leave stop still closes the stream (1.6.59 F4 intact)', () async {
      makeController();
      await tuneNews();
      final player = players.single;
      await controller.stop();
      expect(player.disposed, isTrue);
      expect(controller.status, LiveTvMiniPlayerStatus.idle);
    });
  });

  group('1.6.60 F-P0 — PlayerAndroid answers videoOutputStatus for real', () {
    test('the status is a measurement, not the unknown() sentinel', () async {
      const channel = MethodChannel('com.plezy/exo_player');
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'videoOutputStatus') {
          return {
            'ready': true,
            'hasAttachedRealSurface': true,
            'attachedSurfaceGeneration': 2,
            'currentSurfaceGeneration': 2,
            'videoOutputRestoring': false,
            'formatRejected': false,
            'msSinceSurfaceChange': 120,
            'osdVisible': null,
          };
        }
        return null;
      });
      addTearDown(() {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, null);
      });

      final player = PlayerAndroid(miniPlayer: true);
      addTearDown(() async => player.dispose());
      final status = await player.videoOutputStatus();
      expect(status, isNot(const VideoOutputStatus.unknown()));
      expect(status.ready, isTrue);
      expect(status.attachedSurfaceGeneration, 2);
      expect(status.currentSurfaceGeneration, 2);
      expect(status.msSinceSurfaceChange, 120);
      expect(status.describe(), contains('attachedGen=2'));
    });
  });
}
