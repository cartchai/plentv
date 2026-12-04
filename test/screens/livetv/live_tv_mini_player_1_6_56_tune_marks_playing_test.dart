import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:plezy/connection/connection.dart';
import 'package:plezy/i18n/strings.g.dart';
import 'package:plezy/media/iptv_client.dart';
import 'package:plezy/media/iptv_live_tv.dart';
import 'package:plezy/mpv/models.dart' as mpv_models;
import 'package:plezy/mpv/player/player.dart';
import 'package:plezy/mpv/player/player_state.dart';
import 'package:plezy/mpv/player/player_streams.dart';
import 'package:plezy/providers/multi_server_provider.dart';
import 'package:plezy/screens/livetv/live_tv_mini_player.dart';
import 'package:plezy/services/iptv/iptv_catalog_cache.dart';
import 'package:plezy/services/iptv/iptv_playback_activity.dart';
import 'package:plezy/services/iptv/iptv_refusal_log.dart';
import 'package:plezy/services/iptv/xtream_api.dart';
import 'package:plezy/services/multi_server_manager.dart';
import 'package:plezy/services/settings_service.dart';

import '../../test_helpers/multi_server_fixtures.dart';
import '../../test_helpers/prefs.dart';

/// PlenTV 1.6.56 — preview-tune slowness (#46).
///
/// #46: preview-tune hit the 10 s threshold 3 times. The tune's
/// pre-open awaits (rect wait 500 ms, surface-ready wait 500 ms,
/// session build, decoder-memo read) all ran while `isPlaying` was
/// still false — `markPlaying()` only happened after `player.open`
/// returned — so the sweep kept firing full network passes
/// concurrently with the tune and the feed download was not deferred.
/// The fix: the tune marks playing at tune start, synchronously,
/// before any await.
///
/// A plain `test`, not `testWidgets`: the mark is synchronous in
/// `tune()`, and the tune's waits are real time (500 ms rect/surface
/// timeouts) — no fake-async zone involved.
///
/// Failing-first: on base the first expectation fails (`isPlaying`
/// stays false until the open returns — which throws in the fake, so
/// it never becomes true at all).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory epgTempDir;

  setUp(() async {
    resetSharedPreferencesForTest();
    LocaleSettings.setLocaleSync(AppLocale.en);
    await SettingsService.getInstance();
    IptvRefusalLog.debugResetInstance();
    IptvPlaybackActivity.debugResetInstance();
    epgTempDir = await Directory.systemTemp.createTemp('plezy_1656_tune_');
    IptvLiveTvSupport.debugEpgCacheDirectoryProvider = () async => epgTempDir;
    IptvCatalogDiskCache.debugDisableDisk = true;
  });

  tearDown(() async {
    IptvPlaybackActivity.instance.markIdle();
    IptvPlaybackActivity.debugResetInstance();
    IptvCatalogDiskCache.debugDisableDisk = false;
    IptvLiveTvSupport.debugEpgCacheDirectoryProvider = null;
    IptvRefusalLog.debugResetInstance();
    if (await epgTempDir.exists()) await epgTempDir.delete(recursive: true);
  });

  test('tune marks playing at tune start, before open completes', () async {
    final client = IptvClient.xtream(xtreamConnection: _trexConnection());
    client.testXtreamApi = _TuneFakeApi();
    final channels = await client.iptvChannels();
    final manager = MultiServerManager()..debugRegisterClientForTesting(client);
    final provider = testMultiServerProvider(manager)
      ..debugSetLiveTvServersForTesting([LiveTvServerInfo(serverId: 'trex', dvrKey: 'dvr-trex')]);
    final controller = LiveTvMiniPlayerController(playerFactory: _FailingFakePlayer.new);
    addTearDown(controller.dispose);

    expect(IptvPlaybackActivity.instance.isPlaying, isFalse);

    final tuneFuture = controller.tune(channel: channels.first, multiServer: provider);
    // The mark happens synchronously in tune(), before the first
    // await — the open (which throws in the fake) has not run yet.
    expect(
      IptvPlaybackActivity.instance.isPlaying,
      isTrue,
      reason: 'the tune must count as playing from its start, not from the open',
    );

    await tuneFuture;
    // The failed tune clears it again (via _fail -> markIdle).
    expect(IptvPlaybackActivity.instance.isPlaying, isFalse);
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

class _TuneFakeApi extends XtreamApi {
  _TuneFakeApi() : super(serverUrl: 'https://panel.example.com:8080', username: 'user', password: 'pass');

  @override
  Future<List<XtreamLiveStream>> getLiveStreams({String? categoryId, Future<void>? abortTrigger}) async => const [
    XtreamLiveStream(streamId: 100, name: 'Trex News', categoryId: '1'),
    XtreamLiveStream(streamId: 101, name: 'Trex Sports', categoryId: '1'),
  ];
}

/// Fake player whose open always throws — the tune fails at the open,
/// so `isPlaying` can only be true at the assert if the tune marked it
/// at its start. Shape copied from the sweep fail-fast test's fake.
final class _FailingFakePlayer implements Player {
  _FailingFakePlayer() {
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
  }) async {
    throw Exception('open failed in test');
  }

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
