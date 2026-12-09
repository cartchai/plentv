// Failing-first tests for 1.6.59 (issues #51/#52/#53) — the mini-player
// fix round: F2b ExoPlayer proxy spike + F3 ExoPlayer for the preview
// only, F4 tab-leave stop, F5 hold-Back fullscreen shortcut, F7
// fail-to-start diagnostics.
//
// F0/F1 are DEAD (method decision 2026-12-09 12:08 EST): both repaired
// the mpv latch (frame-count property name, native-clock stability
// re-check). On ExoPlayer the latch trusts a counted rendered frame,
// so neither was built and their groups were removed from this file.
//
// F2/E4 probe: superseded — no probe mechanism exists, and no E4 user
// steps apply. F2a is informational only, explicitly NOT gated on.
//
// F6 (Plex/VOD `force-seekable=yes`): NO runnable harness test in this
// file. No VOD screen pump exists in the repo — every VideoPlayerScreen
// harness pumps live TV with an adopted player, and a cold VOD open
// needs the full Plex resolve chain (PlaybackSourceResolver →
// PlaybackInitializationService.getPlaybackData). Building one for a
// one-line property write was out of proportion; the F6 line is
// verified by the confirmed single call site plus the existing live
// control (live_tv_mini_player_test.dart asserts live opens set
// `force-seekable=no` — still passing, so live is untouched). Device
// proof is owed: a Plex resume advancing past 171.902s with no
// `Cannot seek` line.
//
// Addendum §13 coverage in this file (Dart-testable items):
// (3) latch trusts only a real frame — audio with no rendered frame
//     must NOT reveal, must NOT cancel the deadline, must fail visibly
//     at the deadline with the card.
// (4) handoff without re-tune — detach → readopt with no new open.
// (7) no fallback black, Dart side — an ExoPlayer error fails visibly
//     with the card + F7 line (the native fallback gate itself is
//     Kotlin, verified by code inspection — see the report).
// (1) proxy 403 without / 200 with, asserted on the HTTP code, and (2)
// a REAL first frame on a real SurfaceView with pixel proof, CANNOT run
// in this harness (Kotlin factory + real MediaCodec/SurfaceView + live
// proxy) — device proof is owed, not faked here.
// (5) one connection throughout tune → detach → fullscreen → readopt,
//     and the F4 tab-leave proof, need the guide screen + panel — the
//     F4/F5 widget tests live in the guide harness file, not here.
// (6) catch-up offset lands at the requested offset — the offset rides
//     the stream URL the session builds, not a player flag the
//     controller sets; no Dart assertion can distinguish it from the
//     live edge without the panel — device proof is owed.
//
// These tests drive the real controller with fake players. On the
// 1.6.58 base the F3-shape tests fail (the mpv latch trusts the
// audio-only restart) and pass on the fix. The control tests pass on
// both.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:plezy/connection/connection.dart';
import 'package:plezy/media/iptv_client.dart';
import 'package:plezy/models/livetv_channel.dart';
import 'package:plezy/mpv/models.dart' as mpv_models;
import 'package:plezy/mpv/player/player.dart';
import 'package:plezy/mpv/player/player_native.dart';
import 'package:plezy/mpv/player/player_state.dart';
import 'package:plezy/mpv/player/player_streams.dart';
import 'package:plezy/mpv/player/video_output_status.dart';
import 'package:plezy/providers/multi_server_provider.dart';
import 'package:plezy/screens/livetv/live_tv_mini_player.dart';
import 'package:plezy/services/iptv/iptv_catalog_cache.dart';
import 'package:plezy/services/iptv/xtream_api.dart';
import 'package:plezy/services/multi_server_manager.dart';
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

VideoOutputStatus _status({required bool ready, int msSinceSurfaceChange = -1}) => VideoOutputStatus(
  ready: ready,
  hasAttachedRealSurface: ready,
  attachedSurfaceGeneration: ready ? 1 : -1,
  currentSurfaceGeneration: 1,
  videoOutputRestoring: false,
  formatRejected: false,
  msSinceSurfaceChange: msSinceSurfaceChange,
  osdVisible: false,
);

/// Fake NATIVE player for the controller tests: a scriptable
/// `videoOutputStatus()`, a scriptable `estimated-frame-number` (null
/// for the old `frame-count` name, like real mpv), and a throwing open
/// for the F7 open-throw path.
final class _FakeNativePlayer implements Player, PlayerNative {
  _FakeNativePlayer() {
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
  void emitHwdecCurrent(String value) => _hwdecCurrent.add(value);

  /// mpv `estimated-frame-number` for this fake: null until a test sets
  /// it. The old `frame-count` name always answers null, like real mpv.
  String? frameCount;

  /// The native msSinceSurfaceChange the status reports. -1 means "no
  /// signal for that clause".
  int nativeMsSinceSurfaceChange = -1;

  /// When true, open() throws — the F7 open-throw path.
  bool throwOnOpen = false;

  @override
  late final PlayerStreams streams;

  @override
  PlayerState state = const PlayerState();

  @override
  String get playerType => 'mpv';

  var openCount = 0;

  @override
  Future<int?> open(
    mpv_models.Media media, {
    bool play = true,
    bool isLive = false,
    bool isIptv = false,
    List<mpv_models.SubtitleTrack>? externalSubtitles,
    Duration? timelineDuration,
    Duration timelineOffset = Duration.zero,
    bool startLivePlaylistFromBeginning = false,
    bool startOnGlVo = false,
    bool forceSoftwareDecode = false,
  }) async {
    openCount++;
    if (throwOnOpen) throw StateError('fake open failure');
    if (play) _playing.add(true);
    return null;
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
    if (name == 'estimated-frame-number') return frameCount;
    // The old name is not an mpv property: null, like real mpv.
    return null;
  }

  @override
  Future<VideoOutputStatus> videoOutputStatus() async {
    return _status(ready: true, msSinceSurfaceChange: nativeMsSinceSurfaceChange);
  }

  @override
  Future<bool> hasReadyVideoOutput() async => true;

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

/// Fake EXOPLAYER for the F3 controller tests: `playerType` is
/// 'exoplayer' (so the controller takes its ExoPlayer latch branch),
/// `getStats()` reports a scriptable `videoRenderedFrames` count, and
/// the error stream can emit a player error. It deliberately does NOT
/// implement PlayerNative — the real PlayerAndroid does not either, so
/// the readiness gate reads as ready and the mpv-only subscriptions
/// never fire.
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
      log: _log.stream,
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
  final _log = StreamController<mpv_models.PlayerLog>.broadcast();
  final _fileLoadFailed = StreamController<void>.broadcast();
  final _playbackRestart = StreamController<void>.broadcast();
  final _voFormatRejected = StreamController<void>.broadcast();
  final _hwdecCurrent = StreamController<String>.broadcast();
  final _surfaceLost = StreamController<void>.broadcast();

  void emitPlaybackRestart() => _playbackRestart.add(null);
  void emitError(mpv_models.PlayerError error) => _error.add(error);

  /// Native `videoRenderedFrames` for this fake: 0 until a test sets
  /// it — the audio-only tune that never renders a frame.
  int renderedFrames = 0;

  /// When true, open() throws — the F7 open-throw path on ExoPlayer.
  bool throwOnOpen = false;

  @override
  late final PlayerStreams streams;

  @override
  PlayerState state = const PlayerState();

  @override
  String get playerType => 'exoplayer';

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
    if (throwOnOpen) throw StateError('fake open failure');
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
  Future<void> dispose({bool preserveDisplayMode = false}) async {}

  Future<void> close() async {
    await _playing.close();
    await _buffering.close();
    await _error.close();
    await _log.close();
    await _fileLoadFailed.close();
    await _playbackRestart.close();
    await _voFormatRejected.close();
    await _hwdecCurrent.close();
    await _surfaceLost.close();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

List<String> _logLines() => MemoryLogOutput.getLogs().map((e) => e.message).toList();

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('1.6.59 F7 — every _fail names itself in the submitted log', () {
    late IptvClient client;
    late MultiServerProvider provider;
    late List<LiveTvChannel> channels;
    late List<_FakeNativePlayer> players;
    late LiveTvMiniPlayerController controller;

    setUp(() async {
      resetSharedPreferencesForTest();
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

    LiveTvMiniPlayerController makeController({_FakeNativePlayer? presetPlayer, Duration? openDeadline}) {
      controller = LiveTvMiniPlayerController(
        openDeadline: openDeadline,
        playerFactory: () {
          final player = presetPlayer ?? _FakeNativePlayer();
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

    test('a deadline failure logs the fail line as well as the deadline line', () async {
      // The deadline path already logged; the point is the NEW `_fail`
      // line beside it — reason, kind, channel, tune duration and the
      // presentation state. Before F7 only the deadline path logged
      // anything at the fail site.
      final player = _FakeNativePlayer();
      makeController(presetPlayer: player, openDeadline: const Duration(seconds: 1));
      await tuneNews();
      await Future<void>.delayed(const Duration(milliseconds: 2000));

      expect(controller.status, LiveTvMiniPlayerStatus.failed);
      final lines = _logLines();
      expect(
        lines.any((line) => line.contains('open deadline fired — no first frame in 1s')),
        isTrue,
        reason: 'the existing deadline line must still fire',
      );
      final failLines = lines.where((line) => line.contains('tune failed — no first frame in 1s')).toList();
      expect(failLines, isNotEmpty, reason: 'the _fail line must name the deadline failure');
      expect(failLines.last, contains('(kind=LiveTvMiniPlayerFailureKind.generic) for Trex News'));
      expect(failLines.last, contains('generation 0'), reason: 'the surface generation starts at 0 — it only bumps on surface-lost');
      expect(failLines.last, contains('restartObserved=false'));
    });

    test('an open-throw failure logs the fail line naming the throw type', () async {
      // Before F7 this path was silent in the log: the card appeared
      // with no fail line (only the deadline path logs). The `_fail`
      // line must name the throw.
      final player = _FakeNativePlayer()..throwOnOpen = true;
      makeController(presetPlayer: player);
      await controller.tune(channel: channels.firstWhere((c) => c.key == '100'), multiServer: provider);

      expect(controller.status, LiveTvMiniPlayerStatus.failed);
      final failLines = _logLines().where((line) => line.contains('tune failed — open failed (StateError)')).toList();
      expect(failLines, isNotEmpty, reason: 'the _fail line must name the open-throw failure');
      expect(failLines.last, contains('for Trex News'));
    });
  });

  group('1.6.59 F3 — the ExoPlayer preview trusts only a real frame', () {
    late IptvClient client;
    late MultiServerProvider provider;
    late List<LiveTvChannel> channels;
    late List<_FakeExoPlayer> players;
    late LiveTvMiniPlayerController controller;

    setUp(() async {
      resetSharedPreferencesForTest();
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

    LiveTvMiniPlayerController makeController({_FakeExoPlayer? presetPlayer, Duration? openDeadline}) {
      controller = LiveTvMiniPlayerController(
        openDeadline: openDeadline,
        playerFactory: () {
          final player = presetPlayer ?? _FakeExoPlayer();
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

    test('§13(3) audio with no rendered frame must NOT reveal — it fails visibly at the deadline', () async {
      // The #52 shape on the new engine: audio plays, the core emits
      // `playback-restart` for audio-only readiness, but no video
      // frame ever renders (videoRenderedFrames stays 0). Before F3
      // the mpv latch trusted the restart (the base latches it as a
      // frame) and uncovered a black slot with audio. Now the restart
      // distrusts, nothing reveals, and the open deadline fails the
      // tune with the card.
      final player = _FakeExoPlayer();
      makeController(presetPlayer: player, openDeadline: const Duration(seconds: 1));
      await tuneNews();

      player.emitPlaybackRestart();
      await Future<void>.delayed(const Duration(milliseconds: 300));

      expect(controller.hasFirstFrame.value, isFalse, reason: 'a restart with no rendered frame must not reveal');
      expect(
        LiveTvMiniPlayerController.lastDiagnostic?.reveal,
        LiveTvMiniPlayerReveal.none,
        reason: 'no reveal method may be recorded without a frame',
      );
      expect(
        _logLines().any((line) => line.contains('playback-restart distrusted (no rendered video frame yet')),
        isTrue,
        reason: 'the distrusted restart must be visible in the log',
      );
      expect(controller.status, LiveTvMiniPlayerStatus.active, reason: 'the deadline, not the restart, ends the tune');

      await Future<void>.delayed(const Duration(milliseconds: 1500));

      expect(controller.status, LiveTvMiniPlayerStatus.failed, reason: 'the deadline must fail a frameless tune');
      expect(controller.hasFirstFrame.value, isFalse);
    });

    test('§13(3) a restart WITH rendered frames reveals by event', () async {
      // The healthy shape: the same `playback-restart`, but the
      // native counter proves frames are presenting — reveal by event
      // and cancel the deadline.
      final player = _FakeExoPlayer();
      makeController(presetPlayer: player, openDeadline: const Duration(seconds: 1));
      await tuneNews();

      player.renderedFrames = 7;
      player.emitPlaybackRestart();
      await Future<void>.delayed(const Duration(milliseconds: 300));

      expect(controller.hasFirstFrame.value, isTrue);
      expect(LiveTvMiniPlayerController.lastDiagnostic?.reveal, LiveTvMiniPlayerReveal.event);
      expect(LiveTvMiniPlayerController.lastDiagnostic?.trustedFrame, isTrue);
      expect(
        _logLines().any((line) => line.contains('playback-restart trusted as first frame (exoplayer')),
        isTrue,
      );

      await Future<void>.delayed(const Duration(milliseconds: 1500));
      expect(controller.status, LiveTvMiniPlayerStatus.active, reason: 'a trusted frame cancels the deadline');
    });

    test('§13(3) a late first frame trusts once frames appear', () async {
      // The distrust is not terminal: a restart at 0 frames distrusts,
      // the re-check re-reads, and a later restart with frames
      // presenting reveals. A tune that starts rendering late must not
      // be condemned by its first frameless restart.
      final player = _FakeExoPlayer();
      makeController(presetPlayer: player, openDeadline: const Duration(seconds: 5));
      await tuneNews();

      player.emitPlaybackRestart();
      await Future<void>.delayed(const Duration(milliseconds: 300));
      expect(controller.hasFirstFrame.value, isFalse);

      player.renderedFrames = 12;
      player.emitPlaybackRestart();
      await Future<void>.delayed(const Duration(milliseconds: 300));

      expect(controller.hasFirstFrame.value, isTrue);
      expect(LiveTvMiniPlayerController.lastDiagnostic?.reveal, LiveTvMiniPlayerReveal.event);
    });

    test('§13(4) detach → readopt hands the same player back with no new open', () async {
      // The handoff must not re-tune: one open for tune → detach →
      // fullscreen → readopt, same session, still active.
      final player = _FakeExoPlayer();
      makeController(presetPlayer: player);
      await tuneNews();
      player.renderedFrames = 9;
      player.emitPlaybackRestart();
      await Future<void>.delayed(const Duration(milliseconds: 300));
      expect(controller.hasFirstFrame.value, isTrue);
      expect(controller.canHandOff, isTrue);
      expect(player.openCount, 1);

      final detached = controller.detachForFullscreen();
      expect(detached, isNotNull);
      expect(player.openCount, 1, reason: 'detaching must not open anything');
      // Mirror reality: the base latch is set by the real frame the
      // fullscreen player rendered, so readopt re-covers the slot.
      player.state = const PlayerState(hasRenderedFrame: true);
      controller.readoptPlayer(detached!.player, detached.session);

      expect(player.openCount, 1, reason: 'readopting must not re-tune');
      expect(controller.status, LiveTvMiniPlayerStatus.active);
    });

    test('§13(7) an ExoPlayer error fails visibly with the card + F7 line naming the engine', () async {
      // The Dart side of "no fallback black": the error reaches
      // `_fail`, the slot shows the failed card, and the F7 line names
      // the engine (vo=exoplayer) and the HTTP field. The native gate
      // that keeps this error off the mpv fallback is Kotlin — verified
      // by code inspection, not by this test (see the report).
      final player = _FakeExoPlayer();
      makeController(presetPlayer: player);
      await tuneNews();
      // The open-decode read is unawaited from the tune — let it land
      // so the F7 line names the engine.
      await Future<void>.delayed(const Duration(milliseconds: 300));

      player.emitError(const mpv_models.PlayerError('Response code: 403'));
      await Future<void>.delayed(const Duration(milliseconds: 300));

      expect(controller.status, LiveTvMiniPlayerStatus.failed);
      final failLines = _logLines().where((line) => line.contains('tune failed — Response code: 403')).toList();
      expect(failLines, isNotEmpty, reason: 'the _fail line must name the player error');
      expect(failLines.last, contains('vo=exoplayer'), reason: 'the F7 line must name the ExoPlayer backend');
      expect(failLines.last, contains('http=?'), reason: 'the F7 line carries the HTTP field even with no status latched');
    });
  });
}
