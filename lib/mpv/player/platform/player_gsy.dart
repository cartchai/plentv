import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:kinetic_player/kinetic_player.dart';

import '../../models.dart';
import '../player_base.dart';
import '../video_output_status.dart';

/// One GSY tune: the URL plus the request identity for it. The
/// widget keys on the URL, so a retune mounts a fresh native view
/// (a cold restart per tune — acceptable for a test engine; GSY has
/// no seamless handoff in this binding anyway).
typedef GsySource = ({String url, Map<String, String> headers, String? userAgent});

/// 1.6.60-test1 — GSY mini-player engine, IJK kernel only
/// (TEST BUILD ONLY).
///
/// Wraps `kinetic_player` 3.0.0 in a [PlayerBase]-compatible player,
/// mirroring [PlayerFvp]'s shape. The binding's default core is IJK
/// (`PlayerFactory.setPlayManager(IjkPlayerManager)` in the plugin's
/// `GsyPlayerDefaults`); its ExoPlayer/Media3 kernel is never
/// selected — it would duplicate the existing ExoPlayer picker entry.
///
/// How it works: [open] stores the tune's source in [sourceNotifier].
/// The mini-player widget renders a `CommonVideoPlayerView` for it
/// (keyed by URL); when the native view is created the widget calls
/// [attachGsyController], which builds the [CommonVideoController]
/// for the view id and wires its state notifiers into the base's
/// state machine. Retunes replace the source, which remounts the
/// view and disposes the old controller first.
///
/// Cold handoff: this engine cannot hand its player to fullscreen
/// (the binding removed the seamless handoff), so the controller
/// treats it as cold — fullscreen re-opens from scratch. See
/// [MiniPlayerEngine.coldHandoff].
///
/// Proxy: UNWIRED. The binding exposes no proxy hook anywhere:
/// `setHttpRequestOptions` carries only User-Agent + headers, and
/// the IJK option list the plugin sets globally
/// (`GSYVideoManager.setOptionModelList`) has no `http_proxy` entry
/// and no Dart-side way to add one. FFmpeg's `http_proxy` format
/// option exists in the IJK build, but it is not reachable through
/// the published binding — wiring it would mean forking
/// kinetic_player. So a GSY tune with the tunnel on fetches DIRECT
/// and will hit the provider's 403 for a proxied-only line; GSY is
/// only expected to tune with the tunnel OFF. That is the
/// device-test verdict, stated here instead of hidden.
///
/// Headers: User-Agent + the rest of the panel's stream headers go
/// in through `KineticHttpRequestOptions` (creation params
/// `userAgent` / `headers`), which the native side applies to the
/// IJK source's header map.
///
/// HLS: `cacheWithPlay` is forced OFF in [buildConfig] — GSY's own
/// FAQ requires it for HLS, and live tunes are HLS by default.
///
/// Chrome: the native GSY chrome (bottom bar, fullscreen/lock/
/// settings buttons, pause cover, Wi-Fi tip) is all OFF in
/// [buildConfig] — the preview slot is small and the guide owns its
/// own controls. Whether the native view honours every one of those
/// flags is device-verification, not a harness claim.
///
/// First frame: GSY exposes no rendered-frame event. The latch is
/// `playing + a known video size` (`getVideoSize()`), fired once as
/// the base's `playback-restart`, so the mini-player trusts it
/// exactly like the other backends' first frames. There is no
/// rendered-frame counter to report, so `getStats` leaves
/// `videoRenderedFrames` null (the F-P0 block shows `?`) — honest,
/// not invented. `captureFrame()` exists on the controller as the
/// pixel-proof primitive for the device test.
class PlayerGsy extends PlayerBase {
  /// No-op bridge channels. [PlayerBase] subscribes to the event
  /// channel in its constructor and [dispose] invokes a native
  /// `dispose`; the Kotlin `MiniPlayerBridgePlugin` registers both
  /// channels and answers nothing — the GSY player is driven
  /// entirely through the kinetic_player plugin, so there is no
  /// native player object of ours to talk to.
  static const _methodChannel = MethodChannel('com.plezy/gsy_player');
  static const _eventChannel = EventChannel('com.plezy/gsy_player/events');

  /// Creates the GSY player. [controllerFactory] builds the
  /// [CommonVideoController] for a platform-view id; tests inject a
  /// fake here so no native GSY is ever touched.
  PlayerGsy({
    CommonVideoController Function(int viewId)? controllerFactory,
  }) : _controllerFactory = controllerFactory ?? CommonVideoPlayerFactory.createAuto;

  @override
  MethodChannel get methodChannel => _methodChannel;

  @override
  EventChannel get eventChannel => _eventChannel;

  @override
  String get logPrefix => 'GSY';

  @override
  String get playerType => 'gsy';

  final CommonVideoController Function(int viewId) _controllerFactory;

  CommonVideoController? _controller;
  VoidCallback? _stateListener;
  VoidCallback? _positionListener;

  /// The source the preview view renders, or null until the first
  /// [open] stores one. Mirrored off [open] into a stable notifier
  /// this instance owns: the widget captures this notifier, so a
  /// retune remounts the view with the new URL.
  final ValueNotifier<GsySource?> _sourceNotifier = ValueNotifier<GsySource?>(null);

  /// The source driving the preview `CommonVideoPlayerView`.
  ValueListenable<GsySource?> get sourceListenable => _sourceNotifier;

  bool _hasFirstFrame = false;
  DateTime? _firstFrameAt;

  /// The proxy is UNWIRED on this engine (see class doc) — every
  /// open goes direct as far as this player knows. Always false.
  @override
  bool get lastOpenUsedProxy => false;

  @override
  Duration get currentPosition {
    final controller = _controller;
    if (controller == null) return Duration.zero;
    return controller.position.value;
  }

  @override
  Future<bool> hasReadyVideoOutput() async => _hasFirstFrame;

  @override
  Future<VideoOutputStatus> videoOutputStatus() async {
    final hasVideo = _hasFirstFrame;
    final generation = hasVideo ? 1 : -1;
    final msSince = _firstFrameAt == null ? -1 : DateTime.now().difference(_firstFrameAt!).inMilliseconds;
    return VideoOutputStatus(
      ready: _hasFirstFrame,
      hasAttachedRealSurface: hasVideo,
      attachedSurfaceGeneration: generation,
      currentSurfaceGeneration: generation,
      videoOutputRestoring: false,
      formatRejected: false,
      msSinceSurfaceChange: msSince,
      osdVisible: null,
    );
  }

  @override
  Future<Map<String, dynamic>> getStats() async => {
    'playerType': 'gsy',
    // No rendered-frame counter exists on this backend — null, not
    // a guess (the F-P0 block prints `?`).
    'videoRenderedFrames': null,
    'hasFirstFrame': _hasFirstFrame,
    'lastOpenUsedProxy': false,
  };

  /// The User-Agent from a headers map, looked up case-insensitively.
  /// Null when the map carries none. Shared shape with [PlayerVlc].
  static String? userAgentFromHeaders(Map<String, String>? headers) {
    if (headers == null) return null;
    for (final entry in headers.entries) {
      if (entry.key.toLowerCase() == 'user-agent' && entry.value.isNotEmpty) {
        return entry.value;
      }
    }
    return null;
  }

  /// The kinetic_player config for one tune. Pure, so the
  /// headers/UA/chrome wiring is unit-testable without any native GSY.
  ///
  /// - `autoPlay: true` — the view starts on load, like every other
  ///   mini-player engine.
  /// - `cacheWithPlay: false` — GSY requires it for HLS.
  /// - Native chrome all off — the preview slot is small and the
  ///   guide owns its controls.
  /// - `locale: 'en'` — the default chrome strings are Chinese.
  static KineticPlayerConfig buildConfig({
    required String url,
    required Map<String, String> headers,
    String? userAgent,
  }) {
    return KineticPlayerConfig(
      url: url,
      autoPlay: true,
      http: KineticHttpRequestOptions(
        userAgent: userAgent,
        headers: headers.isEmpty ? null : Map<String, String>.of(headers),
      ),
      ui: const KineticUiConfig(
        enableNativeControls: false,
        enableNativeControlsFullscreen: false,
        showFullscreenButton: false,
        showLockButton: false,
        showVolumeToolbar: false,
        showSettingsButton: false,
        pictureInPictureEnabled: false,
        rotateViewAuto: false,
        rotateWithSystem: false,
        needOrientationUtils: false,
        thumbPlay: false,
        showPauseCover: false,
        needShowWifiTip: false,
        cacheWithPlay: false,
        locale: 'en',
      ),
    );
  }

  @override
  Future<void> open(
    Media media, {
    bool play = true,
    bool isLive = false,
    bool isIptv = false,
    List<SubtitleTrack>? externalSubtitles,
    Duration? timelineDuration,
    Duration timelineOffset = Duration.zero,
    bool startOnGlVo = false,
    bool forceSoftwareDecode = false,
  }) async {
    if (disposed) return;
    configureTimeline(duration: timelineDuration, offset: timelineOffset);
    clearTracks();
    setSeekable(false);
    _hasFirstFrame = false;
    _firstFrameAt = null;

    // A new tune is a fresh native view: drop the old controller
    // first (its view is being torn down with the source change).
    // The proxy is unwired on this engine — nothing to record.
    await _disposeController();
    _sourceNotifier.value = (
      url: media.uri,
      headers: Map<String, String>.of(media.headers ?? const {}),
      userAgent: userAgentFromHeaders(media.headers),
    );
  }

  /// Called by the preview widget when the native GSY view is
  /// created: builds the controller for [viewId] and wires its
  /// state into the base's state machine.
  void attachGsyController(int viewId) {
    if (disposed) return;
    final controller = _controllerFactory(viewId);
    _controller = controller;
    _stateListener = () => _onGsyState(controller);
    _positionListener = () {
      final position = controller.position.value;
      if (position != Duration.zero) {
        handlePropertyChange('time-pos', position.inSeconds.toDouble());
      }
    };
    controller.playerState.addListener(_stateListener!);
    controller.position.addListener(_positionListener!);
    // The view may already be playing by the time the controller
    // exists — evaluate the state once now, not only on change.
    _onGsyState(controller);
  }

  void _onGsyState(CommonVideoController controller) {
    if (disposed || !identical(_controller, controller)) return;
    switch (controller.playerState.value) {
      case CommonPlayerState.playing:
        handlePropertyChange('pause', false);
        handlePropertyChange('paused-for-cache', false);
        unawaited(_maybeLatchFirstFrame(controller));
      case CommonPlayerState.paused:
      case CommonPlayerState.ready:
        handlePropertyChange('pause', true);
      case CommonPlayerState.buffering:
        handlePropertyChange('paused-for-cache', true);
      case CommonPlayerState.completed:
        handlePropertyChange('pause', true);
      case CommonPlayerState.error:
        errorController.add(const PlayerError('GSY playback error'));
      case CommonPlayerState.idle:
        break;
    }
  }

  /// First frame: playing with a known video size. Fired once as the
  /// base's `playback-restart` so the mini-player trusts it like any
  /// other backend's first frame.
  Future<void> _maybeLatchFirstFrame(CommonVideoController controller) async {
    if (_hasFirstFrame || disposed || !identical(_controller, controller)) return;
    if (controller.playerState.value != CommonPlayerState.playing) return;
    try {
      final size = await controller.getVideoSize();
      if (_hasFirstFrame || disposed || !identical(_controller, controller)) return;
      if (size == null) return;
      _hasFirstFrame = true;
      _firstFrameAt = DateTime.now();
      handlePlayerEvent('playback-restart', null);
    } catch (_) {
      // A size read that cannot reach the native player latches
      // nothing — the open deadline bounds the tune instead.
    }
  }

  @override
  Future<void> play() async {
    await _controller?.play();
  }

  @override
  Future<void> pause() async {
    await _controller?.pause();
  }

  @override
  Future<void> stop() async {
    await _controller?.stop();
  }

  @override
  Future<void> seek(Duration position) async {
    await _controller?.seekTo(position);
  }

  @override
  Future<void> setVolume(double volume) async {
    // PlayerState volume is 0..100; the bridge takes 0..1.
    await _controller?.setVolume((volume / 100.0).clamp(0.0, 1.0));
  }

  @override
  Future<void> setRate(double rate) async {
    await _controller?.setRate(rate);
  }

  @override
  Future<void> setProperty(String name, String value) async {
    // No GSY equivalent: live streams are unseekable by nature, and
    // the mini-player's 'force-seekable' has nothing to set here.
  }

  @override
  Future<String?> getProperty(String name) async => null;

  @override
  Future<void> selectAudioTrack(AudioTrack track) async {}

  @override
  Future<void> selectSubtitleTrack(SubtitleTrack track) async {}

  @override
  Future<void> selectSecondarySubtitleTrack(SubtitleTrack track) async {}

  @override
  Future<void> command(List<String> args) async {}

  Future<void> _disposeController() async {
    final controller = _controller;
    _controller = null;
    if (_stateListener != null && controller != null) {
      controller.playerState.removeListener(_stateListener!);
    }
    if (_positionListener != null && controller != null) {
      controller.position.removeListener(_positionListener!);
    }
    _stateListener = null;
    _positionListener = null;
    if (controller != null) {
      await controller.dispose();
    }
  }

  @override
  Future<void> dispose({bool preserveDisplayMode = false}) async {
    await _disposeController();
    _sourceNotifier.dispose();
    await super.dispose(preserveDisplayMode: preserveDisplayMode);
  }
}
