import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:vlc_player/vlc_player.dart';

import '../../../services/iptv/warp_tunnel_service.dart';
import '../../models.dart';
import '../player_base.dart';
import '../video_output_status.dart';

/// 1.6.60-test1 — libVLC mini-player engine (TEST BUILD ONLY).
///
/// Wraps the vendored `vlc_player` 2.1.2 fork
/// (`packages/vlc_player/FORK.md`: minSdk 29 -> 24) in a
/// [PlayerBase]-compatible player, mirroring [PlayerFvp]'s shape so
/// the mini-player controller needs no VLC special-casing beyond the
/// widget branch in `buildPreviewVideo`.
///
/// How it works: [open] builds a [VlcPlayerController] with the
/// LibVLC instance options for this tune and loads the media on it.
/// The controller is created before any widget exists — the plugin
/// remembers a `setMedia` call and applies it when the native player
/// is created — and the `VlcPlayer` widget (built from
/// [controllerNotifier] by the mini-player) attaches the native view.
/// Retunes reuse the controller; a tunnel on/off flip between tunes
/// recreates it, because instance options are fixed at creation.
///
/// Cold handoff: this engine cannot hand its player to fullscreen
/// (the VLC view belongs to the mini-player), so the controller
/// treats it as cold — fullscreen re-opens from scratch. See
/// [MiniPlayerEngine.coldHandoff].
///
/// Proxy (fail-closed): when the tune is IPTV and the tunnel is on,
/// the LibVLC instance option `--http-proxy` points at the tunnel's
/// loopback proxy, exactly as mpv's `http-proxy` does. libVLC aborts
/// the open when the proxy refuses — it never falls through to a
/// direct fetch — which is the fail-closed claim. That claim is
/// DEVICE-ONLY: no harness can prove a native libVLC open refuses a
/// dead proxy, so the proxy path is verified on device (tunnel on +
/// proxy down must fail visibly, never play direct). When the tunnel
/// is off, no proxy option is set and the open goes direct, as the
/// ExoPlayer path does. libVLC also falls back to the `http_proxy`
/// environment variable when the option is empty — the app process
/// never sets one.
///
/// Headers are UA-only: libVLC has no per-source arbitrary-header
/// option. The plugin maps `httpHeaders` to `:http-header=` media
/// options, but `http-header` is not a libVLC option — it is silently
/// dropped (verified against the option tables of shipped VLC 3.x
/// builds; only `http-user-agent`, `http-referrer` and
/// `http-forward-cookies` exist). So the User-Agent goes in as the
/// real LibVLC instance option `--http-user-agent=`, and every other
/// header is passed through knowing it is dropped — Super Spoof
/// users lose the Accept/Connection piece on this engine. As shipped
/// (UA-only default) it passes.
///
/// First frame: VLC exposes no rendered-frame event. The latch is
/// `playing + a decoded video size` — the plugin reports the size as
/// soon as VLC decodes the first video frame — fired once as the
/// base's `playback-restart`, so the mini-player trusts it exactly
/// like mpv's and ExoPlayer's first frames, with no controller
/// special-casing. `getStats` reports `displayedPictures` (pictures
/// actually displayed) as `videoRenderedFrames` for the F-P0
/// presentation block, so a stuck counter is visible there too.
class PlayerVlc extends PlayerBase {
  /// No-op bridge channels. [PlayerBase] subscribes to the event
  /// channel in its constructor and [dispose] invokes a native
  /// `dispose`; the Kotlin `MiniPlayerBridgePlugin` registers both
  /// channels and answers nothing — the VLC player is driven
  /// entirely through the vlc_player plugin, so there is no native
  /// player object of ours to talk to.
  static const _methodChannel = MethodChannel('com.plezy/vlc_player');
  static const _eventChannel = EventChannel('com.plezy/vlc_player/events');

  /// Creates the VLC player. [controllerFactory] builds the
  /// [VlcPlayerController] for a tune's instance options; tests inject
  /// a fake here so no native VLC is ever touched.
  PlayerVlc({
    VlcPlayerController Function(List<String> options)? controllerFactory,
  }) : _controllerFactory =
           controllerFactory ?? ((options) => VlcPlayerController(options: options));

  @override
  MethodChannel get methodChannel => _methodChannel;

  @override
  EventChannel get eventChannel => _eventChannel;

  @override
  String get logPrefix => 'VLC';

  @override
  String get playerType => 'vlc';

  final VlcPlayerController Function(List<String> options) _controllerFactory;

  VlcPlayerController? _controller;
  bool _controllerUsedProxy = false;

  /// The controller the preview `VlcPlayer` widget renders, or null
  /// until the first [open] creates one. Mirrored off [open] into a
  /// stable notifier this instance owns: the widget captures this
  /// notifier, so a retune that recreates the controller (tunnel flip)
  /// re-renders with the new one.
  final ValueNotifier<VlcPlayerController?> _controllerNotifier = ValueNotifier<VlcPlayerController?>(null);

  /// The controller driving the preview `VlcPlayer` widget.
  ValueListenable<VlcPlayerController?> get controllerListenable => _controllerNotifier;

  bool _hasFirstFrame = false;
  DateTime? _firstFrameAt;
  int _displayedPictures = 0;
  bool _lastOpenUsedProxy = false;

  @override
  bool get lastOpenUsedProxy => _lastOpenUsedProxy;

  @override
  Duration get currentPosition {
    final controller = _controller;
    if (controller == null) return Duration.zero;
    return controller.value.position;
  }

  @override
  Future<bool> hasReadyVideoOutput() async => _hasFirstFrame;

  @override
  Future<VideoOutputStatus> videoOutputStatus() async {
    final controller = _controller;
    final hasVideoSize = controller != null && controller.isAttached && controller.value.videoSize != null;
    final generation = hasVideoSize ? 1 : -1;
    final msSince = _firstFrameAt == null ? -1 : DateTime.now().difference(_firstFrameAt!).inMilliseconds;
    return VideoOutputStatus(
      ready: _hasFirstFrame,
      hasAttachedRealSurface: hasVideoSize,
      attachedSurfaceGeneration: generation,
      currentSurfaceGeneration: generation,
      videoOutputRestoring: false,
      formatRejected: false,
      msSinceSurfaceChange: msSince,
      osdVisible: null,
    );
  }

  @override
  Future<Map<String, dynamic>> getStats() async {
    final controller = _controller;
    if (controller != null && controller.isAttached) {
      try {
        final stats = await controller.getMediaStats();
        _displayedPictures = stats.displayedPictures;
        return {
          'playerType': 'vlc',
          'videoRenderedFrames': _displayedPictures,
          'decodedVideo': stats.decodedVideo,
          'hasFirstFrame': _hasFirstFrame,
          'lastOpenUsedProxy': _lastOpenUsedProxy,
        };
      } catch (_) {
        // A stats call that cannot reach the native player keeps the
        // last count — the presentation block still names the engine.
      }
    }
    return {
      'playerType': 'vlc',
      'videoRenderedFrames': _displayedPictures,
      'hasFirstFrame': _hasFirstFrame,
      'lastOpenUsedProxy': _lastOpenUsedProxy,
    };
  }

  /// The User-Agent from a headers map, looked up case-insensitively
  /// (the panel's stream headers use `User-Agent`; nothing here may
  /// assume the casing). Null when the map carries none.
  static String? userAgentFromHeaders(Map<String, String>? headers) {
    if (headers == null) return null;
    for (final entry in headers.entries) {
      if (entry.key.toLowerCase() == 'user-agent' && entry.value.isNotEmpty) {
        return entry.value;
      }
    }
    return null;
  }

  /// The LibVLC instance options for a tune: the tunnel proxy (IPTV
  /// + tunnel on only) and the User-Agent. Pure, so the proxy/UA
  /// wiring is unit-testable without any native VLC.
  static List<String> buildInstanceOptions({String? proxyUrl, String? userAgent}) {
    final options = <String>[];
    if (proxyUrl != null && proxyUrl.isNotEmpty) {
      options.add('--http-proxy=$proxyUrl');
    }
    if (userAgent != null && userAgent.isNotEmpty) {
      options.add('--http-user-agent=$userAgent');
    }
    return options;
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
    _displayedPictures = 0;
    _lastOpenUsedProxy = false;

    // Proxy first, before any network touches the media: IPTV + tunnel
    // on -> loopback proxy, fail-closed (see class doc). Tunnel off or
    // non-IPTV -> no option, direct open.
    final tunnel = WarpTunnelService.instance;
    final proxyPort = tunnel.isOn ? tunnel.proxyPort : -1;
    final proxyUrl = (isIptv && proxyPort > 0) ? 'http://127.0.0.1:$proxyPort' : null;
    final wantProxy = proxyUrl != null;
    _lastOpenUsedProxy = wantProxy;

    var controller = _controller;
    // Instance options are fixed at controller creation: a tunnel
    // flip between tunes recreates the controller so the new tune
    // gets the right proxy decision. The widget re-renders off the
    // notifier with the new controller.
    if (controller != null && _controllerUsedProxy != wantProxy) {
      await _disposeController();
      controller = null;
    }
    if (controller == null) {
      controller = _controllerFactory(
        buildInstanceOptions(proxyUrl: proxyUrl, userAgent: userAgentFromHeaders(media.headers)),
      );
      _controller = controller;
      _controllerUsedProxy = wantProxy;
      controller.addListener(_onVlcValue);
      _controllerNotifier.value = controller;
    }

    // Headers go through knowing all but the User-Agent are dropped
    // by libVLC (see class doc) — the UA is already an instance
    // option above, so this is a no-regret pass-through.
    await controller.setMedia(
      VlcMediaSource(uri: Uri.parse(media.uri), httpHeaders: media.headers ?? const {}),
      autoPlay: play,
    );
  }

  void _onVlcValue() {
    if (disposed) return;
    final controller = _controller;
    if (controller == null) return;
    final value = controller.value;
    // Playing / buffering into the base's state machine, exactly as
    // the mpv property flow does.
    handlePropertyChange('pause', !value.isPlaying);
    handlePropertyChange('paused-for-cache', value.isBuffering);
    if (value.position != Duration.zero) {
      handlePropertyChange('time-pos', value.position.inSeconds.toDouble());
    }
    if (value.hasError) {
      errorController.add(
        PlayerError(value.errorDescription ?? 'VLC playback error'),
      );
    }
    // First frame: playing with a decoded video size. Fired once as
    // the base's `playback-restart` so the mini-player trusts it like
    // any other backend's first frame.
    if (!_hasFirstFrame && value.isPlaying && value.videoSize != null) {
      _hasFirstFrame = true;
      _firstFrameAt = DateTime.now();
      _displayedPictures = 1;
      handlePlayerEvent('playback-restart', null);
    }
  }

  @override
  Future<void> play() async {
    final controller = _controller;
    if (controller == null || !controller.isAttached) return;
    await controller.play();
  }

  @override
  Future<void> pause() async {
    final controller = _controller;
    if (controller == null || !controller.isAttached) return;
    await controller.pause();
  }

  @override
  Future<void> stop() async {
    final controller = _controller;
    if (controller == null || !controller.isAttached) return;
    await controller.stop();
  }

  @override
  Future<void> seek(Duration position) async {
    final controller = _controller;
    if (controller == null || !controller.isAttached) return;
    await controller.seekTo(position);
  }

  @override
  Future<void> setVolume(double volume) async {
    final controller = _controller;
    if (controller == null || !controller.isAttached) return;
    // PlayerState volume is 0..100; VLC volume is 0..200, 100 normal.
    await controller.setVolume(volume.round().clamp(0, 100));
  }

  @override
  Future<void> setRate(double rate) async {
    final controller = _controller;
    if (controller == null || !controller.isAttached) return;
    await controller.setPlaybackSpeed(rate);
  }

  @override
  Future<void> setProperty(String name, String value) async {
    // No VLC equivalent: live streams are unseekable by nature, and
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
    _controllerNotifier.value = null;
    if (controller != null) {
      controller.removeListener(_onVlcValue);
      controller.dispose();
    }
  }

  @override
  Future<void> dispose({bool preserveDisplayMode = false}) async {
    await _disposeController();
    _controllerNotifier.dispose();
    await super.dispose(preserveDisplayMode: preserveDisplayMode);
  }
}
