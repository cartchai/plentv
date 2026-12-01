// Failing-first tests for 1.6.49 (e) — GitHub issue #30, Google TV Streamer.
//
// The real preview path, driven end to end through
// [LiveTvMiniPlayerController.tune()]: the first tune hits the plane's
// format rejection (the Streamer software-decodes this H.264 stream — it
// reports no H.264 hardware decoder — and the plane takes decoder buffers
// only), the 1.6.46 M3 retry opens a fresh player on the GL vo, and the
// picture must follow.
//
// The native core's verdict is modelled by the fake player, from the
// issue-30 log plus the core's own comments (`MpvPlayerCore`:
// "Software sessions run gpu,gpu-next: gpu is the battle-tested GLES
// renderer"; the per-file policy holds hwdec at `no` for codecs without
// hardware support):
// - plane attempt (`startOnGlVo: false`) -> `voFormatRejected`, no frame.
// - GL-vo open with hardware decode still on (the 1.6.48 retry) -> no
//   frame ever (no `playback-restart`, as in the log: the retry's demuxer
//   and decoder initialise, then silence until the deadline).
// - GL-vo open with software decode (`forceSoftwareDecode: true`) -> a
//   real first frame (`playback-restart` during open).
//
// The discriminator is the reveal method: a real frame reveals by event;
// a tune that never presents reveals by watchdog (the cover lifts, the
// picture stays black — exactly the user's "black with sound"). On the
// 1.6.48 base the retry never carries the flag, so the test fails with a
// watchdog reveal; on the fix it reveals by event.
import 'dart:async';
import 'dart:convert';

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
  _UnitApi() : super(serverUrl: 'https://panel.example.com:8080', username: 'user', password: 'pass');

  @override
  Future<List<XtreamLiveStream>> getLiveStreams({String? categoryId, Future<void>? abortTrigger}) async => const [
    XtreamLiveStream(streamId: 100, name: 'Trex News', categoryId: '1', tvArchive: true, tvArchiveDuration: 86400),
    XtreamLiveStream(streamId: 101, name: 'Trex Sports', categoryId: '1'),
  ];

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
    throw Exception('xmltv feed unavailable in issue-30 tests');
  }
}

/// A fake [Player] that answers each open the way the Streamer's native
/// core answered it in the issue-30 log: the plane rejects a
/// software-decoded stream, the GL vo without software decode never
/// presents, and the GL vo with software decode presents a frame.
final class _Issue30FakePlayer implements Player {
  _Issue30FakePlayer();

  final _playing = StreamController<bool>.broadcast();
  final _buffering = StreamController<bool>.broadcast();
  final _error = StreamController<mpv_models.PlayerError>.broadcast();
  final _fileLoadFailed = StreamController<void>.broadcast();
  final _playbackRestart = StreamController<void>.broadcast();
  final _voFormatRejected = StreamController<void>.broadcast();

  @override
  PlayerStreams get streams => PlayerStreams(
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

  @override
  PlayerState state = const PlayerState();

  @override
  String get playerType => 'mpv';

  /// The (startOnGlVo, forceSoftwareDecode) of every open, in order.
  final openedOptions = <(bool, bool)>[];

  var openCount = 0;
  var disposeCount = 0;

  void emitRestart() {
    state = state.copyWith(hasRenderedFrame: true);
    _playbackRestart.add(null);
  }

  void emitVoFormatRejected() => _voFormatRejected.add(null);

  @override
  Future<int?> open(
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
    openedOptions.add((startOnGlVo, forceSoftwareDecode));
    // A new file resets the latch (start-file), like the real backend.
    state = state.copyWith(hasRenderedFrame: false);
    if (!startOnGlVo) {
      // The plane attempt: format rejected, no frame ever follows.
      emitVoFormatRejected();
    } else if (forceSoftwareDecode) {
      // The software session presents: a real first frame, during open.
      emitRestart();
    }
    // GL vo with hardware decode still on: silence, exactly as the
    // issue-30 log's retry — decoder initialises, no frame follows.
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
  Future<void> dispose({bool preserveDisplayMode = false}) async => disposeCount++;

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
  late List<_Issue30FakePlayer> players;
  late LiveTvMiniPlayerController controller;

  Future<void> flushEvents() async {
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);
  }

  setUp(() async {
    resetSharedPreferencesForTest();
    IptvCatalogDiskCache.debugDisableDisk = true;
    addTearDown(() => IptvCatalogDiskCache.debugDisableDisk = false);
    LiveTvMiniPlayerController.lastDiagnostic = null;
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
    controller = LiveTvMiniPlayerController(
      playerFactory: () {
        final player = _Issue30FakePlayer();
        players.add(player);
        return player;
      },
      // Short grace so the watchdog verdict lands in real time.
      firstFrameWatchdogGrace: const Duration(milliseconds: 100),
    );
  });

  tearDown(() async {
    await controller.dispose();
    for (final player in players) {
      await player.close();
    }
    provider.dispose();
  });

  LiveTvChannel news() => channels.firstWhere((c) => c.key == '100');

  test('issue #30: plane rejection retries on the GL vo with software decode and shows a picture', () async {
    await controller.tune(channel: news(), multiServer: provider);
    await flushEvents();

    // The M3 retry is unawaited and waits up to 500 ms for a video rect
    // that never comes (no Video widget in this test), then opens the
    // fresh player. 3 s covers the rect wait, the release gate and the
    // open, and stays well inside the 10 s live open deadline.
    await Future<void>.delayed(const Duration(seconds: 3));
    await flushEvents();

    // The retry ran on a fresh player.
    expect(players.length, 2);
    // First tune: the plane attempt.
    expect(players[0].openedOptions, [(false, false)]);
    // Retry: GL vo AND software decode — the fix. On the 1.6.48 base
    // this is (true, false) and no frame ever follows.
    expect(players[1].openedOptions, [(true, true)]);

    // A real first frame: revealed by the restart event, not the
    // watchdog (which is what a black-with-sound tune degrades to).
    expect(controller.hasFirstFrame.value, isTrue);
    expect(controller.firstFrameReveal, LiveTvMiniPlayerReveal.event);
    expect(controller.firstFrameRestartObserved, isTrue);
    expect(controller.status, LiveTvMiniPlayerStatus.active);
  });
}
