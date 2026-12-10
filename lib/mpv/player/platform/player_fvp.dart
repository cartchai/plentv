import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:fvp/mdk.dart' as mdk;

import '../../../services/device_performance.dart';
import '../../../services/iptv/warp_tunnel_service.dart';
import '../../models.dart';
import '../player_base.dart';
import '../video_output_status.dart';

/// 1.6.60 F4 — fvp (libmdk) mini-player engine.
///
/// Uses the raw MDK [mdk.Player] from `package:fvp/mdk.dart`, NOT the
/// `video_player` backend: the video_player platform hides the MDK player,
/// so neither the `render.video` / `1st_frame` first-frame latch nor a
/// per-player proxy property is reachable through it. On the raw player
/// both are one call away (`onEvent`, `setProperty`).
///
/// Cold handoff: this engine cannot hand its player to fullscreen (the
/// MDK texture belongs to the mini-player's surface), so the controller
/// treats it as cold — fullscreen re-opens from scratch. The resolver
/// ([MiniPlayerEngineResolver]) never creates this player on API 36+:
/// mdk-sdk issue #365 (native crash at player init on Android 16) is
/// still open (re-checked 2026-12-10), so API 36+ falls back to ExoPlayer
/// visibly. [open] re-checks anyway — defense in depth, because a
/// constructor-time crash is the one failure this engine must never
/// produce. The MDK player is created lazily in [open], never in the
/// constructor, for the same reason.
///
/// Proxy (fail-closed): when the tune is IPTV and the tunnel is on, the
/// per-player property `avformat.http_proxy` points at the tunnel's
/// loopback proxy, exactly as mpv's `http-proxy` does. FFmpeg aborts the
/// open when the proxy refuses — it never falls through to a direct
/// fetch — which is the fail-closed claim. That claim is DEVICE-ONLY:
/// no harness can prove a native FFmpeg open refuses a dead proxy, so
/// the proxy path is verified on device (tunnel on + proxy down must
/// fail visibly, never play direct). When the tunnel is off, no proxy
/// property is set and the open goes direct, as the ExoPlayer path does.
class PlayerFvp extends PlayerBase {
  /// No-op bridge channels. [PlayerBase] subscribes to the event channel
  /// in its constructor and [dispose] invokes a native `dispose`; the
  /// Kotlin `FvpPlayerBridgePlugin` registers both channels and answers
  /// nothing — the MDK player is driven entirely from Dart over FFI, so
  /// there is no native player object to talk to.
  static const _methodChannel = MethodChannel('com.plezy/fvp_player');
  static const _eventChannel = EventChannel('com.plezy/fvp_player/events');

  PlayerFvp();

  @override
  MethodChannel get methodChannel => _methodChannel;

  @override
  EventChannel get eventChannel => _eventChannel;

  @override
  String get logPrefix => 'FVP';

  @override
  String get playerType => 'fvp';

  mdk.Player? _mdkPlayer;
  StreamSubscription<mdk.MediaEvent>? _eventSubscription;
  StreamSubscription<({mdk.PlaybackState oldValue, mdk.PlaybackState newValue})>?
  _stateSubscription;
  Timer? _positionTimer;

  /// The texture id the preview [Texture] widget renders, mirrored off
  /// the MDK player's own notifier into a stable object this instance
  /// owns: the MDK player (and its notifier) does not exist until
  /// [open], so a widget that captured the MDK notifier before the open
  /// would never see the texture. Null until the player creates one.
  final ValueNotifier<int?> _textureIdNotifier = ValueNotifier<int?>(null);

  /// MDK `render.video` events seen since the current open — the
  /// equivalent of ExoPlayer's `videoRenderedFrames`. The first such
  /// event (detail `1st_frame`) latches the first frame.
  int _renderedFrames = 0;
  bool _hasFirstFrame = false;

  /// When the current texture attached, for the status' surface-change
  /// clock. Null while no texture exists.
  DateTime? _textureAttachedAt;
  int? _lastTextureId;

  bool _lastOpenUsedProxy = false;

  @override
  bool get lastOpenUsedProxy => _lastOpenUsedProxy;

  /// The MDK texture id driving the preview [Texture] widget. Null
  /// until the player creates its texture after prepare.
  ValueListenable<int?> get textureIdListenable => _textureIdNotifier;

  @override
  Duration get currentPosition {
    final player = _mdkPlayer;
    if (player == null) return Duration.zero;
    return Duration(milliseconds: player.position);
  }

  @override
  Future<bool> hasReadyVideoOutput() async => _hasFirstFrame;

  @override
  Future<VideoOutputStatus> videoOutputStatus() async {
    final textureId = _textureIdNotifier.value;
    final hasTexture = textureId != null && textureId >= 0;
    final generation = hasTexture ? 1 : -1;
    final msSince = _textureAttachedAt == null
        ? -1
        : DateTime.now().difference(_textureAttachedAt!).inMilliseconds;
    return VideoOutputStatus(
      ready: _hasFirstFrame,
      hasAttachedRealSurface: hasTexture,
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
    'playerType': 'fvp',
    'videoRenderedFrames': _renderedFrames,
    'hasFirstFrame': _hasFirstFrame,
    'textureId': _textureIdNotifier.value,
    'state': _mdkPlayer?.state.name,
    'lastOpenUsedProxy': _lastOpenUsedProxy,
  };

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
    // 1.6.60 F4 (#365): never construct the MDK player on API 36+ —
    // libmdk crashes natively at init there. The resolver already
    // prevents this engine being picked on those devices; this is the
    // second lock on the same door.
    final sdkInt = DevicePerformance.sdkInt;
    if (sdkInt != null && sdkInt >= 36) {
      throw StateError(
        'fvp is skipped on Android API $sdkInt (mdk-sdk #365 native '
        'crash at init); use ExoPlayer instead',
      );
    }
    await _disposeMdkPlayer();
    configureTimeline(duration: timelineDuration, offset: timelineOffset);
    clearTracks();
    setSeekable(false);
    _renderedFrames = 0;
    _hasFirstFrame = false;
    _textureAttachedAt = null;
    _lastTextureId = null;
    _lastOpenUsedProxy = false;

    final player = mdk.Player();
    _mdkPlayer = player;

    // Proxy first, before any network touches the media: IPTV + tunnel
    // on -> loopback proxy, fail-closed (see class doc). Tunnel off or
    // non-IPTV -> no property, direct open.
    final tunnel = WarpTunnelService.instance;
    final proxyPort = tunnel.isOn ? tunnel.proxyPort : -1;
    final proxyUrl = (isIptv && proxyPort > 0)
        ? 'http://127.0.0.1:$proxyPort'
        : null;
    if (proxyUrl != null) {
      player.setProperty('avformat.http_proxy', proxyUrl);
      _lastOpenUsedProxy = true;
    }
    // Headers the same way the fvp video_player backend does
    // (`avio.headers`, CRLF-joined) — the panel's streams need them.
    final headers = media.headers;
    if (headers != null && headers.isNotEmpty) {
      final buf = StringBuffer();
      headers.forEach((key, value) => buf.write('$key: $value\r\n'));
      player.setProperty('avio.headers', buf.toString());
    }
    if (isLive) {
      // Live low-latency, mirroring the fvp backend's `lowLatency: 2`:
      // decode ASAP and drop behind-live frames rather than accumulate
      // delay behind the live edge.
      player.setProperty('avformat.fflags', '+nobuffer');
      player.setProperty('avformat.fpsprobesize', '0');
      player.setProperty('avformat.analyzeduration', '100000');
      player.setBufferRange(min: 0, max: 1000, drop: true);
    }
    player.setProperty('avio.reconnect', '1');
    player.setProperty('avio.reconnect_delay_max', '7');

    _eventSubscription = player.onEvent.listen(_onMdkEvent);
    _stateSubscription = player.onStateChanged.listen(_onMdkStateChanged);
    player.textureId.addListener(_onTextureChanged);

    player.media = media.uri;
    final startMs = (media.start ?? timelineOffset).inMilliseconds;
    final prepared = await player.prepare(position: startMs);
    if (prepared < 0) {
      // prepare() returns -10 on internal error, -1 already loading,
      // -4 out of range, 0 invalid media — all visible failures, never
      // a silent black preview.
      throw StateError('fvp prepare failed ($prepared) for ${media.uri}');
    }
    if (play) {
      player.state = mdk.PlaybackState.playing;
    } else {
      player.state = mdk.PlaybackState.paused;
    }
    _armPositionTimer();
  }

  void _onMdkEvent(mdk.MediaEvent event) {
    if (event.category != 'render.video') return;
    _renderedFrames++;
    if (!_hasFirstFrame) {
      _hasFirstFrame = true;
      // The controller's trust path is the base's `playback-restart`
      // latch (`state.hasRenderedFrame` + `playbackRestart` stream):
      // fire it so fvp first frames are trusted exactly like mpv's and
      // ExoPlayer's, with no controller special-casing.
      handlePlayerEvent('playback-restart', null);
    }
  }

  void _onMdkStateChanged(
    ({mdk.PlaybackState oldValue, mdk.PlaybackState newValue}) change,
  ) {
    switch (change.newValue) {
      case mdk.PlaybackState.playing:
      case mdk.PlaybackState.running:
        // MDK `running` is the started/decoding state on the way to
        // `playing` — the stream is live either way.
        handlePropertyChange('pause', false);
      case mdk.PlaybackState.paused:
      case mdk.PlaybackState.stopped:
      case mdk.PlaybackState.notRunning:
        // Stopped is not end-of-file: never fire `eof-reached` here —
        // the controller would read a stop as the stream ending.
        handlePropertyChange('pause', true);
    }
  }

  void _onTextureChanged() {
    final id = _mdkPlayer?.textureId.value;
    _textureIdNotifier.value = (id != null && id >= 0) ? id : null;
    if (id != null && id >= 0 && id != _lastTextureId) {
      _lastTextureId = id;
      _textureAttachedAt = DateTime.now();
    } else if (id == null || id < 0) {
      _lastTextureId = null;
      _textureAttachedAt = null;
    }
  }

  void _armPositionTimer() {
    _positionTimer?.cancel();
    // The base throttles position state to ~4 Hz itself; feed it the
    // MDK position twice a second while playing.
    _positionTimer = Timer.periodic(const Duration(milliseconds: 500), (_) {
      final player = _mdkPlayer;
      if (player == null || disposed) return;
      if (player.state != mdk.PlaybackState.playing) return;
      handlePropertyChange(
        'time-pos',
        player.position / 1000.0,
      );
    });
  }

  @override
  Future<void> play() async {
    _mdkPlayer?.state = mdk.PlaybackState.playing;
  }

  @override
  Future<void> pause() async {
    _mdkPlayer?.state = mdk.PlaybackState.paused;
  }

  @override
  Future<void> stop() async {
    _mdkPlayer?.state = mdk.PlaybackState.stopped;
  }

  @override
  Future<void> seek(Duration position) async {
    final player = _mdkPlayer;
    if (player == null) return;
    await player.seek(position: position.inMilliseconds);
  }

  @override
  Future<void> setVolume(double volume) async {
    // PlayerState volume is 0..100; MDK volume is 0.0..1.0 source level.
    _mdkPlayer?.volume = (volume / 100.0).clamp(0.0, 1.0);
    setVolumeState(volume);
  }

  @override
  Future<void> setRate(double rate) async {
    final player = _mdkPlayer;
    if (player == null) return;
    player.playbackRate = rate;
    setRateState(rate);
  }

  @override
  Future<void> setProperty(String name, String value) async {
    _mdkPlayer?.setProperty(name, value);
  }

  @override
  Future<String?> getProperty(String name) async {
    return _mdkPlayer?.getProperty(name);
  }

  @override
  Future<void> selectAudioTrack(AudioTrack track) async {}

  @override
  Future<void> selectSubtitleTrack(SubtitleTrack track) async {}

  @override
  Future<void> selectSecondarySubtitleTrack(SubtitleTrack track) async {}

  @override
  Future<void> command(List<String> args) async {}

  Future<void> _disposeMdkPlayer() async {
    _positionTimer?.cancel();
    _positionTimer = null;
    // Cancel both MDK subscriptions BEFORE disposing the player: its
    // Dart-side dispose() sets state=stopped, which would otherwise
    // fire a state change into a half-torn-down base.
    await _eventSubscription?.cancel();
    _eventSubscription = null;
    await _stateSubscription?.cancel();
    _stateSubscription = null;
    final player = _mdkPlayer;
    _mdkPlayer = null;
    if (player != null) {
      player.textureId.removeListener(_onTextureChanged);
      player.dispose();
    }
    _textureIdNotifier.value = null;
  }

  @override
  Future<void> dispose({bool preserveDisplayMode = false}) async {
    await _disposeMdkPlayer();
    _textureIdNotifier.dispose();
    await super.dispose(preserveDisplayMode: preserveDisplayMode);
  }
}
