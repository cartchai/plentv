// Failing-first tests for 1.6.52 (a2) — the false latch.
//
// `playback-restart` latches `hasRenderedFrame` in the shared player base
// unconditionally, and the vo-switch restart after a `vo-format-rejected`
// is such a restart: no frame ever rendered, but the latch says one did.
// The restart handler (1067) and the open deadline (498) already guarded
// on `_voFormatRejectedForTune`; `_checkLatch()` (443) and the
// playing-transition call site (1040) did not, so audio starting
// (playing → true) uncovered a black surface. The fix mirrors the guard
// into `_checkLatch()` — which covers the playing transition too, since
// it calls `_checkLatch()`.
//
// These tests drive the guard through the real controller with a fake
// player: emit a vo-format rejection, then a restart / a latched frame,
// and assert nothing reveals. On the 1.6.51 base the rejection tests
// fail (the latch reveals) and pass on the fix.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:plezy/connection/connection.dart';
import 'package:plezy/media/iptv_client.dart';
import 'package:plezy/models/livetv_channel.dart';
import 'package:plezy/mpv/models.dart' as mpv_models;
import 'package:plezy/mpv/player/player.dart';
import 'package:plezy/mpv/player/player_state.dart';
import 'package:plezy/mpv/player/player_streams.dart';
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

/// Fake player with the two streams the latch test drives: the
/// vo-format-rejected event and the playback-restart event.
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
    );
  }

  final _playing = StreamController<bool>.broadcast();
  final _buffering = StreamController<bool>.broadcast();
  final _error = StreamController<mpv_models.PlayerError>.broadcast();
  final _fileLoadFailed = StreamController<void>.broadcast();
  final _playbackRestart = StreamController<void>.broadcast();
  final _voFormatRejected = StreamController<void>.broadcast();

  void emitPlaybackRestart() => _playbackRestart.add(null);
  void emitVoFormatRejected() => _voFormatRejected.add(null);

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
  Future<void> dispose({bool preserveDisplayMode = false}) async {}

  Future<void> close() async {
    await _playing.close();
    await _buffering.close();
    await _error.close();
    await _fileLoadFailed.close();
    await _playbackRestart.close();
    await _voFormatRejected.close();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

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
    controller = LiveTvMiniPlayerController(playerFactory: () {
      final player = _FakePlayer();
      players.add(player);
      return player;
    });
  });

  tearDown(() async {
    await controller.dispose();
    for (final player in players) {
      await player.close();
    }
    provider.dispose();
  });

  Future<void> tuneNews() async {
    await controller.tune(channel: channels.firstWhere((c) => c.key == '100'), multiServer: provider);
    expect(controller.status, LiveTvMiniPlayerStatus.active);
  }

  /// Drive the tune to the state the false latch needs: a vo-format
  /// rejection whose M3 retry already ran (fresh player), then a SECOND
  /// rejection on the retry tune. The retry sets `_voRetryAttempted-
  /// ForTune`, so the second rejection sets the flag and returns WITHOUT
  /// starting another tune — the flag stays true while the restart /
  /// playing events that follow arrive. (A single rejection cannot be
  /// used: its listener starts the retry tune synchronously, and the
  /// retry's `_resetFirstFrame()` clears the flag before any test code
  /// can run.)
  Future<_FakePlayer> tuneWithRejectedRetry() async {
    await tuneNews();
    players.single.emitVoFormatRejected();
    // The retry tune waits out the 500 ms rect wait, then opens on a
    // fresh player.
    final deadline = DateTime.now().add(const Duration(seconds: 5));
    while (players.length < 2 && DateTime.now().isBefore(deadline)) {
      await Future<void>.delayed(const Duration(milliseconds: 50));
    }
    expect(players, hasLength(2), reason: 'the M3 retry opens a fresh player');
    final retryPlayer = players.last;
    final openDeadline = DateTime.now().add(const Duration(seconds: 5));
    while (retryPlayer.openCount < 1 && DateTime.now().isBefore(openDeadline)) {
      await Future<void>.delayed(const Duration(milliseconds: 50));
    }
    expect(retryPlayer.openCount, 1);
    expect(LiveTvMiniPlayerController.lastDiagnostic?.reveal, LiveTvMiniPlayerReveal.none);
    retryPlayer.emitVoFormatRejected();
    await Future<void>.delayed(Duration.zero);
    expect(controller.hasVoFormatRejectionForTune, isTrue);
    return retryPlayer;
  }

  test('a restart after a vo-format rejection does not reveal (1.6.52 a2)', () async {
    final retryPlayer = await tuneWithRejectedRetry();

    // The vo-switch restart: mpv rebuilds the chain, the base latches
    // hasRenderedFrame, no frame ever rendered.
    retryPlayer.state = const PlayerState(hasRenderedFrame: true);
    retryPlayer.emitPlaybackRestart();
    await Future<void>.delayed(Duration.zero);

    expect(LiveTvMiniPlayerController.lastDiagnostic?.reveal, LiveTvMiniPlayerReveal.none);
    expect(controller.hasFirstFrame.value, isFalse);
  });

  test('a restart without a rejection still reveals (1.6.52 a2)', () async {
    await tuneNews();
    players.single.state = const PlayerState(hasRenderedFrame: true);
    players.single.emitPlaybackRestart();
    await Future<void>.delayed(Duration.zero);

    expect(LiveTvMiniPlayerController.lastDiagnostic?.reveal, LiveTvMiniPlayerReveal.event);
    expect(controller.hasFirstFrame.value, isTrue);
  });

  test('a latched frame after a vo-format rejection does not reveal on the playing transition (1.6.52 a2)', () async {
    final retryPlayer = await tuneWithRejectedRetry();

    // The latch: the vo-switch restart set hasRenderedFrame, and audio
    // starting (playing → true) is the call site that used to trust it.
    retryPlayer.state = const PlayerState(hasRenderedFrame: true);
    await retryPlayer.pause();
    await retryPlayer.play();
    await Future<void>.delayed(Duration.zero);

    expect(LiveTvMiniPlayerController.lastDiagnostic?.reveal, LiveTvMiniPlayerReveal.none);
    expect(controller.hasFirstFrame.value, isFalse);
  });

  test('a latched frame without a rejection reveals on the playing transition (1.6.52 a2)', () async {
    await tuneNews();
    players.single.state = const PlayerState(hasRenderedFrame: true);
    await players.single.pause();
    await players.single.play();
    await Future<void>.delayed(Duration.zero);

    expect(LiveTvMiniPlayerController.lastDiagnostic?.reveal, LiveTvMiniPlayerReveal.latch);
    expect(controller.hasFirstFrame.value, isTrue);
  });
}
