// Tests for 1.6.60-TEST1 — the test-only build with EVERY feasible
// mini-player engine behind the picker (libVLC + GSY added to the
// 1.6.60 ship set). The 160 MB cap does not apply here.
//
// What this file proves (all harness-provable, no device needed):
//
// A. Per-device picker visibility: GSY shows on arm64 only (the
//    published binding ships no armeabi/x86_64 IJK libs); every
//    other engine shows everywhere. fvp stays listed on API 36+
//    phones — the resolver falls back visibly at tune time, as in
//    the ship build.
// B. Resolver guards: a stored 'gsy' pref read on a non-arm64
//    device falls back visibly to ExoPlayer (SurfaceView); VLC
//    stands on every ABI including API 28 (the forked minSdk 24).
// C. VLC wiring (pure): the instance options carry the tunnel proxy
//    (IPTV + tunnel on only) and the User-Agent; the UA is read
//    case-insensitively; nothing else is smuggled in.
// D. VLC fork guard: the vendored plugin's build file really says
//    minSdk 24 and still pins libvlc-all 3.7.0 (a re-vendor that
//    restores 29 must fail loudly here, not on the Fire Stick).
// E. GSY wiring (pure): the config carries URL + headers + UA,
//    autoPlay on, HLS cache off, native chrome off, English chrome.
// F. Player latches: VLC latches its first frame on playing +
//    video size and reports displayedPictures as videoRenderedFrames;
//    GSY latches on playing + video size and honestly reports no
//    frame counter (null, not a guess).
//
// NOT harness-provable (device proof owed, stated not faked):
// - A real first frame on a real surface with pixel proof, per engine.
// - The proxied tune returning 200 / fail-closed per engine. VLC's
//   `--http-proxy` option and GSY's unwired proxy are both
//   device-only claims; GSY is EXPECTED to fail with the tunnel on
//   (direct fetch -> provider 403) and tune with the tunnel off.
// - Whether GSY's native chrome honours every off-flag in buildConfig.
// - The kinetic_player compileSdk-37 / AGP-9.4.1 question: only the
//   CI Android build settles it (see the test-build report).
import 'dart:ffi' hide Size;
import 'dart:io';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kinetic_player/kinetic_player.dart';
import 'package:plezy/mpv/models.dart' as mpv_models;
import 'package:plezy/mpv/player/platform/player_gsy.dart';
import 'package:plezy/mpv/player/platform/player_vlc.dart';
import 'package:plezy/screens/livetv/mini_player_engine.dart';
import 'package:plezy/services/iptv/warp_tunnel_service.dart';
import 'package:plezy/services/settings_service.dart';
import 'package:vlc_player/vlc_player.dart';

import '../../test_helpers/mock_player_channels.dart';
import '../../test_helpers/prefs.dart';

/// Fake VLC controller: records what the player asked for and lets
/// the test drive the value (playing, video size, stats) by hand.
/// Extends ValueNotifier so addListener/value work for real; the
/// rest of the controller surface falls through noSuchMethod.
final class _FakeVlcController extends ValueNotifier<VlcPlayerValue>
    implements VlcPlayerController {
  _FakeVlcController() : super(const VlcPlayerValue());

  /// The instance options the factory was called with (the test's
  /// factory writes them here — the player passes them in, the fake
  /// just records them).
  @override
  List<String> options = const [];

  @override
  bool get autoPlay => false;

  @override
  bool isAttached = false;

  VlcMediaSource? lastSource;
  bool lastAutoPlay = false;
  var setMediaCount = 0;
  var playCount = 0;
  var pauseCount = 0;
  var stopCount = 0;
  var disposedCount = 0;

  VlcMediaStats statsToReturn = const VlcMediaStats();

  void emit(VlcPlayerValue next) => value = next;

  @override
  Future<void> setMedia(VlcMediaSource source, {bool autoPlay = false}) async {
    lastSource = source;
    lastAutoPlay = autoPlay;
    setMediaCount++;
  }

  @override
  Future<void> play() async {
    playCount++;
  }

  @override
  Future<void> pause() async {
    pauseCount++;
  }

  @override
  Future<void> stop() async {
    stopCount++;
  }

  @override
  Future<void> seekTo(Duration position) async {}

  @override
  Future<void> setVolume(int volume) async {}

  @override
  Future<void> setPlaybackSpeed(double speed) async {}

  @override
  Future<VlcMediaStats> getMediaStats() async => statsToReturn;

  @override
  void dispose() {
    disposedCount++;
    super.dispose();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Fake GSY controller: a scriptable CommonPlayerState + video size.
final class _FakeGsyController implements CommonVideoController {
  @override
  final ValueNotifier<CommonPlayerState> playerState = ValueNotifier(CommonPlayerState.idle);

  @override
  final ValueNotifier<Duration> position = ValueNotifier(Duration.zero);

  @override
  final ValueNotifier<Duration> duration = ValueNotifier(Duration.zero);

  CommonVideoSize? videoSizeResult;
  var disposeCount = 0;
  var playCount = 0;
  var stopCount = 0;

  @override
  Future<void> play() async {
    playCount++;
    playerState.value = CommonPlayerState.playing;
  }

  @override
  Future<void> pause() async {
    playerState.value = CommonPlayerState.paused;
  }

  @override
  Future<void> stop() async {
    stopCount++;
    playerState.value = CommonPlayerState.idle;
  }

  @override
  Future<void> seekTo(Duration position) async {}

  @override
  Future<void> setScaleMode(CommonScaleMode mode) async {}

  @override
  Future<void> setRate(double rate) async {}

  @override
  Future<void> setVolume(double volume) async {}

  @override
  Future<void> setMute(bool muted) async {}

  @override
  Future<void> switchVideoSource(String url, {bool autoPlay = true}) async {}

  @override
  Future<List<CommonAudioTrack>> getAudioTracks() async => const [];

  @override
  Future<void> selectAudioTrack(int index) async {}

  @override
  Future<Duration> getDuration() async => Duration.zero;

  @override
  Future<Duration> getCurrentPosition() async => Duration.zero;

  @override
  Future<CommonVideoSize?> getVideoSize() async => videoSizeResult;

  @override
  Future<void> setLooping(bool looping) async {}

  @override
  Future<void> setLocale(String locale) async {}

  @override
  Future<void> setHttpRequestOptions(KineticHttpRequestOptions? options) async {}

  @override
  Future<Uint8List?> captureFrame({bool highQuality = true, bool includeOverlay = false}) async => null;

  @override
  void Function(Uint8List? bytes)? onScreenshotCaptured;

  @override
  Future<void> dispose() async {
    disposeCount++;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    resetSharedPreferencesForTest();
    await SettingsService.getInstance();
  });

  tearDown(() {
    WarpTunnelService.instance.debugSetTunnelForTest(on: false);
  });

  group('1.6.60-test1 A — per-device picker visibility', () {
    test('arm64 (phone, Quest) lists all six engines', () {
      final ids = MiniPlayerEngine.builtEnginesForDevice(abi: Abi.androidArm64, sdkInt: 37)
          .map((e) => e.id)
          .toList();
      expect(ids, ['exoPlayerSurface', 'exoPlayerTexture', 'exoPlayerTextureView', 'fvp', 'vlc', 'gsy']);
    });

    test('armeabi (Streamer, Chromecast, Fire Stick) lists five — no GSY', () {
      final ids = MiniPlayerEngine.builtEnginesForDevice(abi: Abi.androidArm, sdkInt: 34)
          .map((e) => e.id)
          .toList();
      expect(ids, ['exoPlayerSurface', 'exoPlayerTexture', 'exoPlayerTextureView', 'fvp', 'vlc']);
    });

    test('x86_64 lists five — no GSY', () {
      final ids = MiniPlayerEngine.builtEnginesForDevice(abi: Abi.androidX64, sdkInt: 34)
          .map((e) => e.id)
          .toList();
      expect(ids, ['exoPlayerSurface', 'exoPlayerTexture', 'exoPlayerTextureView', 'fvp', 'vlc']);
    });

    test('fvp stays listed on API 36+ phones (fallback happens at tune, not in the picker)', () {
      final ids = MiniPlayerEngine.builtEnginesForDevice(abi: Abi.androidArm64, sdkInt: 37)
          .map((e) => e.id)
          .toSet();
      expect(ids.contains('fvp'), isTrue);
    });
  });

  group('1.6.60-test1 B — resolver guards', () {
    test('GSY stands on arm64', () {
      final resolved = MiniPlayerEngineResolver.effectiveEngine(
        selected: MiniPlayerEngine.gsy,
        sdkInt: 37,
        abi: Abi.androidArm64,
      );
      expect(resolved.engine, MiniPlayerEngine.gsy);
      expect(resolved.wasSkipped, isFalse);
    });

    test('GSY on armeabi falls back visibly to ExoPlayer SurfaceView', () {
      final resolved = MiniPlayerEngineResolver.effectiveEngine(
        selected: MiniPlayerEngine.gsy,
        sdkInt: 34,
        abi: Abi.androidArm,
      );
      expect(resolved.engine, MiniPlayerEngine.exoPlayerSurface);
      expect(resolved.gsySkippedForAbi, isTrue);
      expect(resolved.skipReason, contains('arm64 only'));
    });

    test('GSY on x86_64 falls back visibly too', () {
      final resolved = MiniPlayerEngineResolver.effectiveEngine(
        selected: MiniPlayerEngine.gsy,
        sdkInt: 34,
        abi: Abi.androidX64,
      );
      expect(resolved.engine, MiniPlayerEngine.exoPlayerSurface);
      expect(resolved.gsySkippedForAbi, isTrue);
    });

    test('VLC stands on every ABI, including the API-28 Fire Stick', () {
      for (final abi in [Abi.androidArm64, Abi.androidArm, Abi.androidX64]) {
        final resolved = MiniPlayerEngineResolver.effectiveEngine(
          selected: MiniPlayerEngine.vlc,
          sdkInt: 28,
          abi: abi,
        );
        expect(resolved.engine, MiniPlayerEngine.vlc, reason: 'abi $abi');
        expect(resolved.wasSkipped, isFalse, reason: 'abi $abi');
      }
    });

    test('the fvp API-36 rule is untouched by the GSY guard', () {
      final resolved = MiniPlayerEngineResolver.effectiveEngine(
        selected: MiniPlayerEngine.fvp,
        sdkInt: 36,
        abi: Abi.androidArm64,
      );
      expect(resolved.engine, MiniPlayerEngine.exoPlayerSurface);
      expect(resolved.fvpSkippedForApi36, isTrue);
      expect(resolved.gsySkippedForAbi, isFalse);
    });
  });

  group('1.6.60-test1 C — VLC instance options (proxy + UA)', () {
    test('proxy + UA both set for an IPTV tune with the tunnel on', () {
      final options = PlayerVlc.buildInstanceOptions(
        proxyUrl: 'http://127.0.0.1:18081',
        userAgent: 'VLC/3.7.0',
      );
      expect(options, ['--http-proxy=http://127.0.0.1:18081', '--http-user-agent=VLC/3.7.0']);
    });

    test('no proxy option when the tunnel is off', () {
      final options = PlayerVlc.buildInstanceOptions(userAgent: 'VLC/3.7.0');
      expect(options, ['--http-user-agent=VLC/3.7.0']);
    });

    test('no UA option when the headers carry none', () {
      final options = PlayerVlc.buildInstanceOptions(proxyUrl: 'http://127.0.0.1:18081');
      expect(options, ['--http-proxy=http://127.0.0.1:18081']);
    });

    test('the User-Agent is read case-insensitively', () {
      expect(PlayerVlc.userAgentFromHeaders({'User-Agent': 'A'}), 'A');
      expect(PlayerVlc.userAgentFromHeaders({'user-agent': 'B'}), 'B');
      expect(PlayerVlc.userAgentFromHeaders({'USER-AGENT': 'C'}), 'C');
      expect(PlayerVlc.userAgentFromHeaders({'Accept': 'x'}), isNull);
      expect(PlayerVlc.userAgentFromHeaders(null), isNull);
      expect(PlayerVlc.userAgentFromHeaders({'User-Agent': ''}), isNull);
    });
  });

  group('1.6.60-test1 D — the VLC fork really is minSdk 24', () {
    test('vendored plugin build file: minSdk 24, libvlc-all 3.7.0, no minSdk 29', () {
      // Sync I/O on purpose: real async disk I/O never completes in a
      // testWidgets fake-async zone.
      final buildFile = File('packages/vlc_player/android/build.gradle.kts').readAsStringSync();
      expect(buildFile, contains('minSdk = 24'));
      expect(buildFile, isNot(contains('minSdk = 29')));
      expect(buildFile, contains('libvlc-all:3.7.0'));
    });
  });

  group('1.6.60-test1 E — GSY config (headers, UA, HLS, chrome)', () {
    test('the config carries URL + headers + UA, autoPlay on', () {
      final config = PlayerGsy.buildConfig(
        url: 'https://example.com/live.m3u8',
        headers: const {'User-Agent': 'VLC/3.7.0', 'Accept': 'x'},
        userAgent: 'VLC/3.7.0',
      );
      final params = config.toCreationParams();
      expect(params['url'], 'https://example.com/live.m3u8');
      expect(params['autoPlay'], isTrue);
      expect(params['userAgent'], 'VLC/3.7.0');
      expect(params['headers'], {'User-Agent': 'VLC/3.7.0', 'Accept': 'x'});
    });

    test('HLS cache is off and native chrome is off, English strings', () {
      final config = PlayerGsy.buildConfig(url: 'https://example.com/live.m3u8', headers: const {});
      final ui = (config.toCreationParams()['ui'] as Map).cast<String, Object?>();
      expect(ui['cacheWithPlay'], isFalse, reason: 'GSY requires cacheWithPlay=false for HLS');
      expect(ui['enableNativeControls'], isFalse);
      expect(ui['showFullscreenButton'], isFalse);
      expect(ui['showLockButton'], isFalse);
      expect(ui['showVolumeToolbar'], isFalse);
      expect(ui['showSettingsButton'], isFalse);
      expect(ui['showPauseCover'], isFalse);
      expect(ui['needShowWifiTip'], isFalse);
      expect(ui['thumbPlay'], isFalse);
      expect(ui['locale'], 'en');
    });

    test('the User-Agent is read case-insensitively, like VLC', () {
      expect(PlayerGsy.userAgentFromHeaders({'user-agent': 'B'}), 'B');
      expect(PlayerGsy.userAgentFromHeaders(null), isNull);
    });
  });

  group('1.6.60-test1 F — PlayerVlc latch + stats (fake controller)', () {
    test('open loads the media with proxy + UA when IPTV + tunnel on', () async {
      await withMockPlayerChannels(
        methodChannelName: 'com.plezy/vlc_player',
        eventChannelName: 'com.plezy/vlc_player/events',
        testBody: () async {
          WarpTunnelService.instance.debugSetTunnelForTest(on: true, proxyPort: 18081);
          final fake = _FakeVlcController();
          final player = PlayerVlc(
            controllerFactory: (options) {
              fake.options = options;
              return fake;
            },
          );
          await player.open(
            const mpv_models.Media(
              'https://example.com/live.m3u8',
              headers: {'User-Agent': 'VLC/3.7.0'},
            ),
            play: true,
            isLive: true,
            isIptv: true,
          );
          expect(fake.setMediaCount, 1);
          expect(fake.lastSource?.uri.toString(), 'https://example.com/live.m3u8');
          expect(fake.lastAutoPlay, isTrue);
          expect(
            fake.options,
            ['--http-proxy=http://127.0.0.1:18081', '--http-user-agent=VLC/3.7.0'],
          );
          expect(player.lastOpenUsedProxy, isTrue);
          expect(player.playerType, 'vlc');
          await player.dispose();
        },
      );
    });

    test('open goes direct (no proxy option) when the tunnel is off', () async {
      await withMockPlayerChannels(
        methodChannelName: 'com.plezy/vlc_player',
        eventChannelName: 'com.plezy/vlc_player/events',
        testBody: () async {
          WarpTunnelService.instance.debugSetTunnelForTest(on: false);
          final fake = _FakeVlcController();
          final player = PlayerVlc(
            controllerFactory: (options) {
              fake.options = options;
              return fake;
            },
          );
          await player.open(
            const mpv_models.Media('https://example.com/live.m3u8'),
            play: true,
            isLive: true,
            isIptv: true,
          );
          expect(fake.options, isEmpty);
          expect(player.lastOpenUsedProxy, isFalse);
          await player.dispose();
        },
      );
    });

    test('open goes direct for non-IPTV even with the tunnel on', () async {
      await withMockPlayerChannels(
        methodChannelName: 'com.plezy/vlc_player',
        eventChannelName: 'com.plezy/vlc_player/events',
        testBody: () async {
          WarpTunnelService.instance.debugSetTunnelForTest(on: true, proxyPort: 18081);
          final fake = _FakeVlcController();
          final player = PlayerVlc(
            controllerFactory: (options) {
              fake.options = options;
              return fake;
            },
          );
          await player.open(
            const mpv_models.Media('https://example.com/movie.mp4'),
            play: true,
            isLive: false,
            isIptv: false,
          );
          expect(fake.options, isEmpty);
          expect(player.lastOpenUsedProxy, isFalse);
          await player.dispose();
        },
      );
    });

    test('playing + video size latches the first frame; audio-only does not', () async {
      await withMockPlayerChannels(
        methodChannelName: 'com.plezy/vlc_player',
        eventChannelName: 'com.plezy/vlc_player/events',
        testBody: () async {
          final fake = _FakeVlcController();
          final player = PlayerVlc(
            controllerFactory: (options) {
              fake.options = options;
              return fake;
            },
          );
          await player.open(const mpv_models.Media('https://example.com/live.m3u8'), isIptv: true);
          fake.isAttached = true;
          // Playing with no video size yet: no latch (audio-only must
          // never uncover a black slot — the #52 shape).
          fake.emit(const VlcPlayerValue(state: VlcPlaybackState.playing));
          expect(player.state.hasRenderedFrame, isFalse);
          expect(await player.hasReadyVideoOutput(), isFalse);
          // The first decoded video size latches it.
          fake.emit(
            const VlcPlayerValue(state: VlcPlaybackState.playing, videoSize: Size(1280, 720)),
          );
          expect(player.state.hasRenderedFrame, isTrue);
          expect(await player.hasReadyVideoOutput(), isTrue);
          await player.dispose();
        },
      );
    });

    test('getStats reports displayedPictures as videoRenderedFrames', () async {
      await withMockPlayerChannels(
        methodChannelName: 'com.plezy/vlc_player',
        eventChannelName: 'com.plezy/vlc_player/events',
        testBody: () async {
          final fake = _FakeVlcController()
            ..statsToReturn = const VlcMediaStats(isAvailable: true, displayedPictures: 7, decodedVideo: 9);
          final player = PlayerVlc(
            controllerFactory: (options) {
              fake.options = options;
              return fake;
            },
          );
          await player.open(const mpv_models.Media('https://example.com/live.m3u8'), isIptv: true);
          fake.isAttached = true;
          final stats = await player.getStats();
          expect(stats['videoRenderedFrames'], 7);
          expect(stats['decodedVideo'], 9);
          await player.dispose();
        },
      );
    });

    test('stop before attach is a no-op (the release gate calls it pre-open)', () async {
      await withMockPlayerChannels(
        methodChannelName: 'com.plezy/vlc_player',
        eventChannelName: 'com.plezy/vlc_player/events',
        testBody: () async {
          final fake = _FakeVlcController();
          final player = PlayerVlc(
            controllerFactory: (options) {
              fake.options = options;
              return fake;
            },
          );
          await player.stop();
          await player.play();
          expect(fake.stopCount, 0);
          expect(fake.playCount, 0);
          await player.dispose();
        },
      );
    });
  });

  group('1.6.60-test1 F — PlayerGsy latch + stats (fake controller)', () {
    test('open stores the source for the view; attach latches on playing + video size', () async {
      await withMockPlayerChannels(
        methodChannelName: 'com.plezy/gsy_player',
        eventChannelName: 'com.plezy/gsy_player/events',
        testBody: () async {
          final fake = _FakeGsyController()
            ..videoSizeResult = const CommonVideoSize(width: 1280, height: 720);
          final player = PlayerGsy(controllerFactory: (_) => fake);
          await player.open(
            const mpv_models.Media(
              'https://example.com/live.m3u8',
              headers: {'User-Agent': 'VLC/3.7.0'},
            ),
            play: true,
            isLive: true,
            isIptv: true,
          );
          final source = player.sourceListenable.value;
          expect(source, isNotNull);
          expect(source!.url, 'https://example.com/live.m3u8');
          expect(source.userAgent, 'VLC/3.7.0');
          expect(player.state.hasRenderedFrame, isFalse);
          expect(player.lastOpenUsedProxy, isFalse, reason: 'the proxy is unwired on GSY');

          player.attachGsyController(1);
          fake.playerState.value = CommonPlayerState.playing;
          await Future<void>.delayed(const Duration(milliseconds: 50));
          expect(player.state.hasRenderedFrame, isTrue);
          expect(await player.hasReadyVideoOutput(), isTrue);
          await player.dispose();
        },
      );
    });

    test('playing with no video size does not latch', () async {
      await withMockPlayerChannels(
        methodChannelName: 'com.plezy/gsy_player',
        eventChannelName: 'com.plezy/gsy_player/events',
        testBody: () async {
          final fake = _FakeGsyController()..videoSizeResult = null;
          final player = PlayerGsy(controllerFactory: (_) => fake);
          await player.open(const mpv_models.Media('https://example.com/live.m3u8'), isIptv: true);
          player.attachGsyController(1);
          fake.playerState.value = CommonPlayerState.playing;
          await Future<void>.delayed(const Duration(milliseconds: 50));
          expect(player.state.hasRenderedFrame, isFalse);
          await player.dispose();
        },
      );
    });

    test('getStats honestly reports no frame counter', () async {
      await withMockPlayerChannels(
        methodChannelName: 'com.plezy/gsy_player',
        eventChannelName: 'com.plezy/gsy_player/events',
        testBody: () async {
          final player = PlayerGsy(controllerFactory: (_) => _FakeGsyController());
          await player.open(const mpv_models.Media('https://example.com/live.m3u8'), isIptv: true);
          final stats = await player.getStats();
          expect(stats['videoRenderedFrames'], isNull);
          expect(stats['playerType'], 'gsy');
          await player.dispose();
        },
      );
    });

    test('dispose releases the attached controller', () async {
      await withMockPlayerChannels(
        methodChannelName: 'com.plezy/gsy_player',
        eventChannelName: 'com.plezy/gsy_player/events',
        testBody: () async {
          final fake = _FakeGsyController();
          final player = PlayerGsy(controllerFactory: (_) => fake);
          await player.open(const mpv_models.Media('https://example.com/live.m3u8'), isIptv: true);
          player.attachGsyController(1);
          await player.dispose();
          expect(fake.disposeCount, 1);
        },
      );
    });
  });
}
