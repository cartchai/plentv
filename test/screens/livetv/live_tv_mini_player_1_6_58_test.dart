// Failing-first tests for 1.6.58 (issues #49/#50, Track C) — the mini
// player gate, the restart trust rule, the frame-count baseline, and
// the open-decode probe line.
//
// #50 proved the gate fails deterministically by one poll interval on
// every tune (missed by 59 ms on TRUTV, 93 ms on Comedy Central — the
// surface changed 47/62 ms into the wait and the 500 ms bound expired
// mid-settle), the native `surfaceChanged` never reaches Dart (so a
// restart 47/62 ms after a native surface change was trusted), and
// `frame-count=?` on both tunes (read ~50–90 ms after open, before the
// first packet ~3–6 s — too early to see a counter).
//
// These tests drive the real controller with fake native players. On
// the 1.6.57 base the F1/F6/F7-shape tests fail and pass on the fix.
// The control tests pass on both — they prove the fix does not stop
// genuine frames revealing or trust a restart on silence.
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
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

/// Fake NATIVE player with a scriptable `videoOutputStatus()` — the
/// 1.6.54 fake implements plain [Player], whose default status reads as
/// ready, so the gate never polls it. The status script is time-based:
/// the gate's first call starts the clock, so a slow poll loop still
/// exercises the bound instead of a call count.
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

  /// mpv `frame-count` for this fake: null until a test sets it.
  String? frameCount;

  /// When set, the gate's readiness flips at this delay after the
  /// gate's first status call. Null keeps the default (ready at once).
  Duration? readyAfter;

  /// The native msSinceSurfaceChange the status reports once ready
  /// (or always, when [readyAfter] is null). -1 means "no signal".
  int nativeMsSinceSurfaceChange = -1;

  DateTime? _gateStartedAt;
  var videoOutputStatusCalls = 0;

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
    if (name == 'frame-count') return frameCount;
    return null;
  }

  @override
  Future<VideoOutputStatus> videoOutputStatus() async {
    videoOutputStatusCalls++;
    _gateStartedAt ??= DateTime.now();
    final readyAt = readyAfter;
    if (readyAt != null) {
      final elapsed = DateTime.now().difference(_gateStartedAt!);
      if (elapsed < readyAt) return _status(ready: false, msSinceSurfaceChange: nativeMsSinceSurfaceChange);
    }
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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('1.6.58 F1 — the gate waits for quiet, bounded by 1500 ms', () {
    late IptvClient client;
    late MultiServerProvider provider;
    late List<LiveTvChannel> channels;
    late List<_FakeNativePlayer> players;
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

    LiveTvMiniPlayerController makeController({_FakeNativePlayer? presetPlayer}) {
      controller = LiveTvMiniPlayerController(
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

    test('a surface that settles 600 ms into the wait opens ready, not timed out', () async {
      // #50: the surface changed 47/62 ms into the wait and the 500 ms
      // bound expired mid-settle — the gate missed by one poll
      // interval on both Streamer tunes. A surface ready at 600 ms
      // must now pass the gate: the 1500 ms total budget covers it.
      final player = _FakeNativePlayer()..readyAfter = const Duration(milliseconds: 600);
      makeController(presetPlayer: player);
      await tuneNews();

      expect(
        LiveTvMiniPlayerController.lastDiagnostic?.surfaceReadyAtOpen,
        isTrue,
        reason: 'the gate must wait out a surface change that settles inside the 1500 ms budget',
      );
      expect(player.videoOutputStatusCalls, greaterThan(1));
    });

    test('a surface that never settles still fails the gate within the budget', () async {
      // The bound is a budget, not a hang: a genuinely dead output
      // still opens anyway (logged) instead of stalling the tune.
      final player = _FakeNativePlayer()..readyAfter = const Duration(seconds: 30);
      makeController(presetPlayer: player);
      final started = DateTime.now();
      await tuneNews();
      final elapsed = DateTime.now().difference(started);

      expect(
        LiveTvMiniPlayerController.lastDiagnostic?.surfaceReadyAtOpen,
        isFalse,
        reason: 'a surface that never becomes ready must still fail the gate',
      );
      expect(elapsed, lessThan(const Duration(seconds: 10)));
    });
  });

  group('1.6.58 F6 — the restart handler reads the native settle state', () {
    late IptvClient client;
    late MultiServerProvider provider;
    late List<LiveTvChannel> channels;
    late List<_FakeNativePlayer> players;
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

    LiveTvMiniPlayerController makeController({_FakeNativePlayer? presetPlayer}) {
      controller = LiveTvMiniPlayerController(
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

    test('a restart is distrusted on the native clock alone — Dart never heard the surface change', () async {
      // #50: the native `surfaceChanged` never reached Dart, so
      // `_lastSurfaceChangeAt` was null while the native surface had
      // changed 47/62 ms earlier, and both tunes trusted a restart
      // that was really a reconfiguration. No surface-lost event is
      // emitted here — the ONLY signal is the native clock.
      final player = _FakeNativePlayer()..nativeMsSinceSurfaceChange = 60;
      makeController(presetPlayer: player);
      await tuneNews();

      player.state = const PlayerState(hasRenderedFrame: true);
      player.emitPlaybackRestart();
      await Future<void>.delayed(const Duration(milliseconds: 600));

      expect(
        LiveTvMiniPlayerController.lastDiagnostic?.reveal,
        LiveTvMiniPlayerReveal.none,
        reason: 'the native clock says the surface changed 60 ms ago — the restart must not reveal',
      );
      expect(controller.hasFirstFrame.value, isFalse);
    });

    test('a restart is trusted when the native clock reports no recent change', () async {
      // Control: no surface change on either clock — the restart is a
      // frame, and the fix must not stop it revealing. -1 is "no
      // signal for that clause", not a recent change.
      final player = _FakeNativePlayer()..nativeMsSinceSurfaceChange = -1;
      makeController(presetPlayer: player);
      await tuneNews();

      player.state = const PlayerState(hasRenderedFrame: true);
      player.emitPlaybackRestart();
      await Future<void>.delayed(const Duration(milliseconds: 600));

      expect(LiveTvMiniPlayerController.lastDiagnostic?.reveal, LiveTvMiniPlayerReveal.event);
      expect(controller.hasFirstFrame.value, isTrue);
    });
  });

  group('1.6.58 F7 — the frame counter is re-read at the first video packet', () {
    late IptvClient client;
    late MultiServerProvider provider;
    late List<LiveTvChannel> channels;
    late List<_FakeNativePlayer> players;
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

    LiveTvMiniPlayerController makeController({_FakeNativePlayer? presetPlayer}) {
      controller = LiveTvMiniPlayerController(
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

    test('a null counter at open is re-baselined at the first packet, then advancement trusts a restart', () async {
      // #50: both tunes read `frame-count=?` ~50–90 ms after open,
      // before the first packet (~3–6 s) — too early to see a counter,
      // so no frame proof ever existed. The counter is readable at
      // the first packet: baseline there, and advancement past it
      // trusts a restart even across a surface change.
      final player = _FakeNativePlayer();
      makeController(presetPlayer: player);
      await tuneNews();
      // Let the open-time frame-count read land (null) first.
      await Future<void>.delayed(const Duration(milliseconds: 100));
      expect(player.frameCount, isNull);

      player.frameCount = '7';
      player.emitHwdecCurrent('mediacodec');
      // The re-baseline is unawaited from the packet handler — give
      // it time to read '7' as the baseline before moving the counter.
      await Future<void>.delayed(const Duration(milliseconds: 300));

      player.frameCount = '20';
      player.emitSurfaceLost();
      await Future<void>.delayed(Duration.zero);
      player.state = const PlayerState(hasRenderedFrame: true);
      player.emitPlaybackRestart();
      await Future<void>.delayed(const Duration(milliseconds: 600));

      expect(controller.hasFirstFrame.value, isTrue);
      expect(LiveTvMiniPlayerController.lastDiagnostic?.reveal, isNot(LiveTvMiniPlayerReveal.none));
    });

    test('the open-time counter still baselines when it is readable at open', () async {
      // Control: the 1.6.54 shape — a counter readable at open is the
      // baseline, and the first-packet re-baseline must not move it.
      final player = _FakeNativePlayer()..frameCount = '0';
      makeController(presetPlayer: player);
      await tuneNews();
      await Future<void>.delayed(const Duration(milliseconds: 100));

      player.frameCount = '12';
      player.emitSurfaceLost();
      await Future<void>.delayed(Duration.zero);
      player.state = const PlayerState(hasRenderedFrame: true);
      player.emitPlaybackRestart();
      await Future<void>.delayed(const Duration(milliseconds: 600));

      expect(controller.hasFirstFrame.value, isTrue);
      expect(LiveTvMiniPlayerController.lastDiagnostic?.reveal, isNot(LiveTvMiniPlayerReveal.none));
    });
  });

  group('1.6.58 F13 — the open-decode line names the requested vo', () {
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

    LiveTvMiniPlayerController makeController({_FakeNativePlayer? presetPlayer}) {
      controller = LiveTvMiniPlayerController(
        playerFactory: () {
          final player = presetPlayer ?? _FakeNativePlayer();
          players.add(player);
          return player;
        },
      );
      return controller;
    }

    test('a plain tune logs the open decode with no vo override and a null frame count', () async {
      // #50's abandonment shape: the open-decode line must carry the
      // requested vo beside the sticky read AND the frame count as
      // read — so a tune that never reaches a first packet can be told
      // from one that asked for a different vo. A first tune of a
      // non-memo'd channel passes no override.
      final player = _FakeNativePlayer();
      makeController(presetPlayer: player);
      await controller.tune(channel: channels.firstWhere((c) => c.key == '100'), multiServer: provider);
      expect(controller.status, LiveTvMiniPlayerStatus.active);
      // The open-decode read is unawaited from the tune — let it land.
      await Future<void>.delayed(const Duration(milliseconds: 300));

      final lines = MemoryLogOutput.getLogs().map((e) => e.message).toList();
      final openDecode = lines.where((line) => line.contains('open decode for')).toList();
      expect(openDecode, isNotEmpty, reason: 'the open-decode line must be logged for every tune');
      expect(
        openDecode.last,
        contains('requested-vo=no override'),
        reason: 'a plain tune must say it passed no vo override instead of looking like it asked for the sticky value',
      );
      expect(openDecode.last, contains('frame-count=?'), reason: 'a counter unread at open must read as ?');
    });
  });
}
