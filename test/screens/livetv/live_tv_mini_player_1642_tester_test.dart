import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:plezy/connection/connection.dart';
import 'package:plezy/i18n/strings.g.dart';
import 'package:plezy/media/iptv_client.dart';
import 'package:plezy/media/live_tv_support.dart';
import 'package:plezy/media/media_source_info.dart';
import 'package:plezy/models/livetv_capture_buffer.dart';
import 'package:plezy/models/livetv_channel.dart';
import 'package:plezy/mpv/models.dart' as mpv_models;
import 'package:plezy/mpv/player/player.dart';
import 'package:plezy/mpv/player/player_state.dart';
import 'package:plezy/mpv/player/player_streams.dart';
import 'package:plezy/providers/multi_server_provider.dart';
import 'package:plezy/screens/livetv/live_tv_mini_player.dart';
import 'package:plezy/services/decoder_failure_memo.dart';
import 'package:plezy/services/iptv/iptv_catalog_cache.dart';
import 'package:plezy/services/iptv/iptv_refusal_log.dart';
import 'package:plezy/services/iptv/xtream_api.dart';
import 'package:plezy/services/multi_server_manager.dart';
import 'package:plezy/services/settings_service.dart';

import '../../test_helpers/multi_server_fixtures.dart';
import '../../test_helpers/prefs.dart';

/// Independent tester controller tests for 1.6.42 — the controller
/// driven DIRECTLY (no GuideTab, no beta screen), with a 2 s open
/// deadline override so the deadline tests run fast. Fixtures differ
/// from the programmer's (Harbor line, different channels).

XtreamConnection _harborConnection() => XtreamConnection(
  id: 'harbor',
  name: 'Trex',
  serverUrl: 'https://panel.example.com:8080',
  username: 'user',
  password: 'pass',
  createdAt: DateTime.utc(2026, 11, 6),
);

class _HarborApi extends XtreamApi {
  _HarborApi()
    : super(serverUrl: 'https://panel.example.com:8080', username: 'user', password: 'pass');

  @override
  Future<List<XtreamLiveStream>> getLiveStreams({String? categoryId, Future<void>? abortTrigger}) async => const [
    XtreamLiveStream(streamId: 200, name: 'North News', categoryId: '1', tvArchive: true, tvArchiveDuration: 86400),
    XtreamLiveStream(streamId: 201, name: 'Harbor Sports', categoryId: '2'),
  ];

  @override
  Future<XmltvFeedFetch> getXmltvFeed({String? etag, String? lastModified, Duration timeout = const Duration(seconds: 120), Future<void>? abortTrigger}) async {
    return (
      bytes: Stream<List<int>>.value(utf8.encode('<?xml version="1.0" encoding="UTF-8"?><tv></tv>')),
      notModified: false,
      etag: null,
      lastModified: null,
    );
  }
}

/// Minimal session stand-in for a channel the controller never tuned:
/// the fullscreen screen hands one of these back after a zap, when the
/// player it carries is tuned to a different channel than the guide's.
final class _ForeignSession implements LiveTvPlaybackSession {
  @override
  LiveProgramInfo get program => LiveProgramInfo.none;

  @override
  LiveTvBackgroundPolicy get backgroundPolicy => LiveTvBackgroundPolicy.stopAndExit;

  @override
  CaptureBuffer? get captureBuffer => null;

  @override
  List<MediaSubtitleTrack> get subtitleTracks => const [];

  @override
  bool get canTimeShift => false;

  @override
  bool get requiresReleaseBeforeOpen => true;

  @override
  Map<String, String> get streamHeaders => const {'Accept-Language': 'en'};

  @override
  Future<String?> streamUrlAt({int? offsetSeconds, MediaSubtitleTrack? subtitleTrack}) async =>
      'http://example.test/stream';

  @override
  Future<LiveTimelineUpdate?> reportTimeline({required String state, required int positionMs, required int durationMs}) async => null;

  @override
  Future<void> discard() async {}

  @override
  Future<LiveTvPlaybackSession?> recover({required bool directStream, required bool directStreamAudio}) async => null;
}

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
      log: const Stream<mpv_models.PlayerLog>.empty(),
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
  final _error = StreamController<mpv_models.PlayerError>.broadcast();
  final _fileLoadFailed = StreamController<void>.broadcast();
  final _playbackRestart = StreamController<void>.broadcast();
  final _voFormatRejected = StreamController<void>.broadcast();

  void emitVoFormatRejected() => _voFormatRejected.add(null);
  void emitPlaybackRestart() => _playbackRestart.add(null);

  void renderFrame() {
    state = state.copyWith(hasRenderedFrame: true, playing: true);
  }

  @override
  late final PlayerStreams streams;

  @override
  PlayerState state = const PlayerState();

  @override
  String get playerType => 'mpv';

  final List<bool> openStartOnGlVo = [];
  var openCount = 0;
  var stopCount = 0;
  var disposeCount = 0;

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
    if (play) _playing.add(true);
  }

  @override
  Future<void> play() async => _playing.add(true);

  @override
  Future<void> pause() async => _playing.add(false);

  @override
  Future<void> playOrPause() async {}

  @override
  Future<void> stop() async {
    stopCount++;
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
    await _error.close();
    await _fileLoadFailed.close();
    await _playbackRestart.close();
    await _voFormatRejected.close();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class _T1642ControllerHarness {
  final _HarborApi api = _HarborApi();
  late final IptvClient client;
  late final MultiServerProvider provider;
  late final List<LiveTvChannel> channels;
  final List<_T1642FakePlayer> players = [];

  Future<void> init() async {
    client = IptvClient.xtream(xtreamConnection: _harborConnection());
    client.testXtreamApi = api;
    channels = await client.iptvChannels();
    final manager = MultiServerManager()..debugRegisterClientForTesting(client);
    provider = testMultiServerProvider(manager)
      ..debugSetLiveTvServersForTesting([LiveTvServerInfo(serverId: 'harbor', dvrKey: 'dvr-harbor')]);
  }

  LiveTvMiniPlayerController controller({Duration openDeadline = const Duration(seconds: 2)}) {
    final c = LiveTvMiniPlayerController(
      playerFactory: () {
        final player = _T1642FakePlayer();
        players.add(player);
        return player;
      },
      openDeadline: openDeadline,
    );
    addTearDown(c.dispose);
    return c;
  }

  Future<void> settle(WidgetTester tester, {int iterations = 6}) async {
    for (var i = 0; i < iterations; i++) {
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 100));
      });
      await tester.pump(const Duration(milliseconds: 250));
    }
  }

  /// Drive one tune of [channel] to active status.
  Future<void> tune(WidgetTester tester, LiveTvMiniPlayerController c, LiveTvChannel channel) async {
    unawaited(c.tune(channel: channel, multiServer: provider));
    await settle(tester);
    expect(c.status, LiveTvMiniPlayerStatus.active);
  }

  void dispose() {
    for (final player in players) {
      unawaited(player.close());
    }
    provider.dispose();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() => initializeDateFormatting('en'));

  setUp(() async {
    resetSharedPreferencesForTest();
    IptvRefusalLog.debugResetInstance();
    LocaleSettings.setLocaleSync(AppLocale.en);
    await SettingsService.getInstance();
    IptvCatalogDiskCache.debugDisableDisk = true;
  });

  tearDown(() async {
    IptvRefusalLog.debugResetInstance();
    IptvCatalogDiskCache.debugDisableDisk = false;
    DecoderFailureMemo.debugResetForTesting();
  });

  testWidgets('C1 memo-d channel tunes on GL vo and the memo key is set; unmemo-d tunes on hardware', (tester) async {
    final harness = _T1642ControllerHarness();
    addTearDown(harness.dispose);
    await harness.init();
    final news = harness.channels.firstWhere((c) => c.displayName == 'North News');
    final sports = harness.channels.firstWhere((c) => c.displayName == 'Harbor Sports');

    // Seed the memo for North News only (two rejections = threshold).
    await tester.runAsync(() async {
      final memo = await DecoderFailureMemo.getInstance();
      await memo.recordRejection(news.key);
      await memo.recordRejection(news.key);
      expect(memo.shouldStartOnGlVo(news.key), isTrue);
      expect(memo.shouldStartOnGlVo(sports.key), isFalse);
    });

    final c = harness.controller();
    await harness.tune(tester, c, news);
    // The tune attributes rejections to the channel (the fullscreen
    // does the same at open) — previously the mini-player never set it.
    expect(DecoderFailureMemo.currentChannelKey, news.key);
    expect(harness.players.single.openStartOnGlVo, [true]);

    // Retune to the unmemo'd channel on the same player: hardware.
    await harness.tune(tester, c, sports);
    expect(DecoderFailureMemo.currentChannelKey, sports.key);
    expect(harness.players.single.openStartOnGlVo, [true, false]);
    // Drain the tune's deadline + watchdog timers before the test ends.
    await tester.pump(const Duration(seconds: 6));
  });

  testWidgets('C2 two preview rejections memo the channel and the third tune starts on GL vo', (tester) async {
    final harness = _T1642ControllerHarness();
    addTearDown(harness.dispose);
    await harness.init();
    final news = harness.channels.firstWhere((c) => c.displayName == 'North News');
    final c = harness.controller();

    // A failed tune releases its player, so each Retry opens a fresh one:
    // track the live player and the opens across all of them.
    _T1642FakePlayer livePlayer() => harness.players.last;
    List<bool> allOpens() => harness.players.expand((p) => p.openStartOnGlVo).toList();
    Future<void> recordRejection() async {
      await tester.runAsync(() async {
        final memo = await DecoderFailureMemo.getInstance();
        await memo.recordRejection(news.key);
      });
    }

    // Tune 1: plane rejects, restart follows, deadline fails it.
    await harness.tune(tester, c, news);
    livePlayer().emitVoFormatRejected();
    await tester.pump();
    livePlayer().emitPlaybackRestart();
    await tester.pump();
    await tester.pump(const Duration(seconds: 3));
    expect(c.status, LiveTvMiniPlayerStatus.failed);
    expect(allOpens(), [false]);
    // PlayerBase records the rejection against the key the tune set.
    await recordRejection();
    await tester.runAsync(() async {
      expect((await DecoderFailureMemo.getInstance()).shouldStartOnGlVo(news.key), isFalse);
    });

    // Tune 2 (Retry): same shape, second rejection reaches threshold.
    unawaited(c.retry(multiServer: harness.provider));
    await harness.settle(tester);
    expect(c.status, LiveTvMiniPlayerStatus.active);
    livePlayer().emitVoFormatRejected();
    await tester.pump();
    livePlayer().emitPlaybackRestart();
    await tester.pump();
    await tester.pump(const Duration(seconds: 3));
    expect(c.status, LiveTvMiniPlayerStatus.failed);
    await recordRejection();
    await tester.runAsync(() async {
      expect((await DecoderFailureMemo.getInstance()).shouldStartOnGlVo(news.key), isTrue);
    });

    // Tune 3 (Retry): memo'd — starts on the GL vo, picture path.
    unawaited(c.retry(multiServer: harness.provider));
    await harness.settle(tester);
    expect(c.status, LiveTvMiniPlayerStatus.active);
    expect(allOpens(), [false, false, true]);
    // Drain the tune's deadline + watchdog timers before the test ends.
    await tester.pump(const Duration(seconds: 6));
  });

  testWidgets('C3 readopting a player with a foreign session must not resume the preview', (tester) async {
    final harness = _T1642ControllerHarness();
    addTearDown(harness.dispose);
    await harness.init();
    final news = harness.channels.firstWhere((c) => c.displayName == 'North News');
    final c = harness.controller();

    await harness.tune(tester, c, news);
    harness.players.single.renderFrame();
    expect(c.canHandOff, isTrue);

    final detached = c.detachForFullscreen();
    expect(detached, isNotNull);
    expect(c.status, LiveTvMiniPlayerStatus.stopped);

    // The fullscreen screen zapped to another channel: the player it
    // hands back carries a session the controller never detached.
    // Resuming it would show the wrong channel's video under this
    // channel's name — the safe answer is to stay stopped and drop it.
    c.readoptPlayer(detached!.player, _ForeignSession());
    expect(c.status, LiveTvMiniPlayerStatus.stopped);
    expect(harness.players.single.disposeCount, 1);
  });

  testWidgets('C4 readopting the detached session resumes the same player', (tester) async {
    final harness = _T1642ControllerHarness();
    addTearDown(harness.dispose);
    await harness.init();
    final news = harness.channels.firstWhere((c) => c.displayName == 'North News');
    final c = harness.controller();

    await harness.tune(tester, c, news);
    harness.players.single.renderFrame();
    final detached = c.detachForFullscreen();
    expect(detached, isNotNull);

    // The normal return: same player, same session — resumes in place.
    c.readoptPlayer(detached!.player, detached.session);
    expect(c.status, LiveTvMiniPlayerStatus.active);
    expect(identical(c.player, harness.players.single), isTrue);
    expect(harness.players.single.disposeCount, 0);
    expect(harness.players.single.openCount, 1);
  });
}
