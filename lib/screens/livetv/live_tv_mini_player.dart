import 'dart:async';

import 'package:flutter/material.dart';

import 'package:kinetic_player/kinetic_player.dart';
import 'package:vlc_player/vlc_player.dart';

import '../../i18n/strings.g.dart';
import '../../media/ids.dart';
import '../../media/iptv_live_tv.dart';
import '../../media/live_tv_support.dart';
import '../../media/media_backend.dart';
import '../../models/livetv_channel.dart';
import '../../mpv/models.dart';
import '../../mpv/player/player.dart';
import '../../mpv/player/platform/player_android.dart';
import '../../mpv/player/platform/player_fvp.dart';
import '../../mpv/player/platform/player_gsy.dart';
import '../../mpv/player/platform/player_vlc.dart';
import '../../mpv/player/player_native.dart';
import '../../mpv/player/video_output_status.dart';
import '../../mpv/player/video_rect_support.dart';
import '../../mpv/video.dart';
import '../../providers/multi_server_provider.dart';
import '../../services/decoder_failure_memo.dart';
import '../../services/iptv/iptv_playback_activity.dart';
import '../../services/iptv/iptv_refusal_log.dart';
import '../../services/lowend/slow_op_log.dart';
import '../../services/main_thread_watchdog.dart';
import '../../services/pip_service.dart';
import '../../services/playback_coordinator.dart';
import '../../services/settings_service.dart';
import '../../utils/app_logger.dart';
import '../../utils/live_tv_player_navigation.dart';
import '../video_player/live_stream_release_gate.dart';
import '../video_player/live_tv_session_args.dart';
import '../video_player/playback_open_deadline.dart';
import '../video_player/tv_background_suspend_state.dart';
import 'mini_player_engine.dart';

/// Playback state of the Live TV mini-player (build #12).
enum LiveTvMiniPlayerStatus {
  /// Nothing tuned; the slot is hidden.
  idle,

  /// A tune is in flight.
  tuning,

  /// A channel is loaded on the one player (playing or paused).
  active,

  /// The last tune failed; the slot shows a retry.
  failed,

  /// Stopped for fullscreen; the slot keeps the last channel with a
  /// resume action instead of vanishing.
  stopped,
}

/// What kind of failure ended the last tune (build #17). The failed card
/// and the diagnostic branch on it — a catch-up 404 is a missing
/// recording, not a generic load failure, and a 458 is a busy line, not a
/// missing recording (parent probe 2026-11-08 ~13:02 EST: 458 is
/// transient; only 404 is a stable "no recording").
enum LiveTvMiniPlayerFailureKind {
  /// Any other failure: the generic "Could not start" card + Retry.
  generic,

  /// Catch-up tune whose panel answered 404: the panel has no recording
  /// for that programme on that channel. Card: "No recording available
  /// for `<programme>` on `<channel>`" + Watch live. Never retried — the
  /// panel already answered.
  missingRecording,

  /// Any tune whose panel answered 458: the single connection slot is in
  /// use (max_connections = 1). Card: "Line busy" + Retry.
  lineBusy,
}
///
/// - [event]: a `playback-restart` arrived on the controller's subscription.
/// - [latch]: the player's latched `hasRenderedFrame` was already true when
///   the tune finished opening — no event was needed.
/// - [watchdog]: nothing ever reported a frame while the stream played, so
///   the grace timer revealed the surface rather than leaving a permanent
///   black box. A watchdog reveal is a real finding: it means the backend
///   never signalled a first frame for that tune.
/// - [none]: nothing has revealed the surface yet for the current tune.
enum LiveTvMiniPlayerReveal { none, event, latch, watchdog }

/// The detached preview player + session for the fullscreen handoff
/// (1.6.42): [LiveTvMiniPlayerController.detachForFullscreen] hands the
/// rendering player to the fullscreen screen alive, which returns it via
/// [LiveTvMiniPlayerController.readoptPlayer] on exit.
typedef DetachedMiniPlayer = ({Player player, LiveTvPlaybackSession session});

/// On-device diagnostic for the last mini-player tune (build #15). Held
/// in memory on the controller class (not per instance) so Settings → IPTV
/// can read it after the guide is gone; it resets when the app restarts.
class LiveTvMiniPlayerDiagnostic {
  const LiveTvMiniPlayerDiagnostic({
    required this.at,
    required this.channelName,
    required this.backend,
    required this.restartObserved,
    required this.reveal,
    required this.videoRectSent,
    this.videoRect,
    this.msToReveal,
    this.failReason,
    // 1.6.52 (a1): what the tune actually decoded with, which video
    // output was active, which surface generation the open saw, how the
    // rect wait ended, how long video took to arrive, and whether the
    // memo forced software decode. The Settings → IPTV "Mini-player"
    // row reads this struct — extended, not a second readout.
    this.decoderName,
    this.voTarget,
    this.surfaceGeneration,
    this.rectWaitOutcome,
    this.msToFirstVideoPacket,
    this.memoForced = false,
    this.surfaceReadyAtOpen,
    // 1.6.54 (§9.1/§9.3): how many times the rect was sent for this
    // tune and the biggest per-edge move (C3), and whether a real
    // frame was ever trusted — the diagnostic must be able to tell a
    // watchdog reveal from a trusted frame.
    this.rectSendCount = 0,
    this.rectMaxDeltaPx = 0,
    this.trustedFrame = false,
  });

  /// When the tune started.
  final DateTime at;

  /// The tuned channel's display name.
  final String channelName;

  /// The player backend (`Player.playerType`: 'mpv' or 'exoplayer').
  final String backend;

  /// Whether a `playback-restart` was ever observed for this tune.
  final bool restartObserved;

  /// How the surface was revealed (or [LiveTvMiniPlayerReveal.none]).
  final LiveTvMiniPlayerReveal reveal;

  /// Whether the native video rect was ever sent successfully.
  final bool videoRectSent;

  /// The rect actually sent to the native plane, as
  /// "left,top,right,bottom@dpr" in physical pixels (build #17) — the
  /// diagnostic proves the rect equals the laid-out hole instead of just
  /// saying "yes". Null when no rect was ever sent.
  final String? videoRect;

  /// Milliseconds from tune start to reveal, when revealed.
  final int? msToReveal;

  /// Why the tune failed, when it did (build #16): the "Could not start
  /// the live channel" card used to hide every error — the tune swallowed
  /// them all — so a failed catch-up left nothing to diagnose. The reason
  /// is a short stage label or the player error's cause tag, never a raw
  /// URL (a stream URL carries the provider login).
  final String? failReason;

  /// Decoder actually used for the tune, e.g. "h264 (mediacodec)" or
  /// "h264 (software)" — from `video-codec` + `hwdec-current` after
  /// open. Null before the first packet.
  final String? decoderName;

  /// Active video-output target at open (the `vo` property), e.g.
  /// "gpu-next" or "mediacodec,gpu". Null when unread.
  final String? voTarget;

  /// Dart-side surface generation at open — incremented on every
  /// surface-lost event and every fresh player, so a tune that opened
  /// against a dying surface names it.
  final int? surfaceGeneration;

  /// How the rect wait ended: 'sent' (fresh rect), 'cached'
  /// (last-known-good geometry re-sent on a retune),
  /// 'timeout-not-mounted' (the widget never sent a rect) or
  /// 'timeout-unchanged' (mounted before, geometry unchanged, the
  /// resend did not land in time).
  final String? rectWaitOutcome;

  /// Milliseconds from tune start to the first video packet (the first
  /// `hwdec-current` value — the decoder opened). Null when no video
  /// packet ever arrived.
  final int? msToFirstVideoPacket;

  /// Whether the decoder-failure memo forced this tune to software
  /// decode (a probe tune re-probing hardware reads false).
  final bool memoForced;

  /// Whether the native video output reported ready at open time
  /// (`hasReadyVideoOutput()`). Null when the backend has no readiness
  /// signal (non-mpv).
  final bool? surfaceReadyAtOpen;

  /// How many times the video rect was sent for this tune (C3).
  final int rectSendCount;

  /// The biggest per-edge pixel move between two rect sends for this
  /// tune (C3) — the #38 tune moved 2 px; a tune that still shows
  /// black with a 0 here has no rect churn to blame.
  final int rectMaxDeltaPx;

  /// Whether a restart or latch was ever TRUSTED as a real frame for
  /// this tune. A watchdog reveal leaves this false: the surface was
  /// uncovered with no frame behind it.
  final bool trustedFrame;
}

/// Owns the single player behind the Live TV mini-player (build #12).
///
/// The guide is portrait-only: video plays on top while the user browses
/// the guide below. Exactly one [Player] exists for the mini-player's
/// lifetime — tapping another channel re-opens the same instance (the
/// provider allows one stream at a time) and scrolling the guide never
/// tunes at all. The open sequence mirrors the full player's
/// (`_openLiveStream`): the same `force-seekable=no` option that blocks
/// scrubbing on live (v2.25.5), the same `Accept-Language` header, the
/// same session resolution (`liveTvServerInfoForChannel` +
/// `startPlayback` + `streamUrlAt`), and the same catch-up offset math
/// (`liveTvCatchUpOffsetSeconds`).
///
/// A tune that is superseded mid-flight is abandoned by generation, so a
/// slow session can never overwrite the channel the user actually picked.
///
/// First-frame reveal (build #15): the [Video] cover is driven by the
/// controller-owned [hasFirstFrame] notifier, NOT by the Video widget's
/// own late subscription — the build #13 fix subscribed at Video mount,
/// i.e. after `open()` returned, and on the owner's phone the surface stayed
/// black while audio played. The controller subscribes to
/// `playbackRestart` the moment the player is created (before any open),
/// checks the player's latched `hasRenderedFrame` after every open and
/// on every playing transition, and — as a backstop that cannot depend on
/// any backend event — reveals the surface on a watchdog timer once the
/// stream has played for [firstFrameWatchdogGrace] after the first video
/// packet (the demuxer delivering video) with no frame reported. The
/// watchdog is armed from the packet, not from wall time since open, so
/// a slow provider's video is not pre-empted by it; a tune that never
/// gets video is the open deadline's job and fails with the failed card.
/// A brief black flash is acceptable; a permanent black box is the bug.
class LiveTvMiniPlayerController extends ChangeNotifier with WidgetsBindingObserver {
  LiveTvMiniPlayerController({
    Player Function()? playerFactory,
    Duration? firstFrameWatchdogGrace,
    Duration? openDeadline,
    Duration? backgroundStopGrace,
    List<Duration>? presentationSampleDelays,
  }) : firstFrameWatchdogGrace = firstFrameWatchdogGrace ?? const Duration(seconds: 5),
       openDeadline = openDeadline ?? openDeadlineFor(isLive: true),
       backgroundStopGrace = backgroundStopGrace ?? TvBackgroundSuspendState.playerSuspendGrace,
       presentationSampleDelays = presentationSampleDelays ?? const [Duration(seconds: 5), Duration(seconds: 10)] {
    // 1.6.60 F1: the default factory is engine-aware — it builds the
    // player for [_currentEngine], which tune() resolves from the
    // stored pref (with the fvp API-36 skip) before creating the
    // player. A test-injected factory bypasses this entirely.
    _playerFactory = playerFactory ?? _defaultPlayerFactory;
    // 1.6.25 F2: the mini-player owns its own lifecycle — no app-level
    // handling existed, so a backgrounded mini-player played forever.
    WidgetsBinding.instance.addObserver(this);
  }

  /// 1.6.60 F1: the engine-aware default player factory. The engine
  /// is resolved per tune in [tune] (not at construction), so a switch
  /// mid-tune changes the NEXT tune's player, never the current one.
  Player _defaultPlayerFactory() {
    final engine = _currentEngine;
    final settings = SettingsService.instance;
    // 1.6.59 F3: the preview ALWAYS plays on ExoPlayer now — mpv's
    // video-output chain is the proven-failing layer (black preview
    // with audio on #52/#55), and ExoPlayer's first frame is a real
    // event, not a latch to guess at. The 1.6.54 blocker is gone: the
    // tunnel proxy now applies to ExoPlayer IPTV opens (F2b), so the
    // 403 that killed the old mini-player-only flag cannot recur.
    // The global opt-in still governs fullscreen only.
    // 1.6.60 F4: fvp gets its own player (cold handoff — fullscreen
    // re-tunes, see [canHandOff]); the three ExoPlayer surface
    // variants share one PlayerAndroid, differing only in which
    // output surface the core renders into.
    // 1.6.60-test1: libVLC and GSY get their own players too (both
    // cold handoff — the fullscreen screen speaks Player + the
    // SurfaceView path, so a cold engine falls back to the cold path).
    if (engine == MiniPlayerEngine.fvp) {
      return PlayerFvp();
    }
    if (engine == MiniPlayerEngine.vlc) {
      return PlayerVlc();
    }
    if (engine == MiniPlayerEngine.gsy) {
      return PlayerGsy();
    }
    return Player(
      useExoPlayer: true,
      hardwareDecoding: settings.read(SettingsService.enableHardwareDecoding),
      miniPlayer: true,
    );
  }

  late final Player Function() _playerFactory;

  /// 1.6.60 F1: the engine the current (or next) tune plays on,
  /// resolved in [tune] from the stored pref. The default is the
  /// 1.6.59 behaviour (ExoPlayer SurfaceView).
  MiniPlayerEngine _currentEngine = MiniPlayerEngine.defaultEngine;

  /// The engine the current tune plays on (or the default before the
  /// first tune). The widget branches on this for the surface widget.
  MiniPlayerEngine get currentEngine => _currentEngine;

  /// 1.6.60 F1: the engine the CURRENT player was built for. A tune
  /// reuses its player across channel changes (1.6.59 behaviour) — but
  /// only while the engine matches: a player built for SurfaceView
  /// cannot become a Texture player, and a fvp player cannot become
  /// ExoPlayer. When tune() resolves a different engine, the old
  /// player is disposed and [_ensurePlayer] builds a fresh one.
  MiniPlayerEngine? _playerEngine;

  /// 1.6.60 F2: the Flutter Texture id for the current tune, or null
  /// when the preview is not on the Texture path (or the surface
  /// failed to create — the tune then continues on the SurfaceView
  /// and the presentation block says so).
  int? _previewTextureId;
  int? get previewTextureId => _previewTextureId;

  /// 1.6.60 F-P0: the presentation sample delays after a reveal —
  /// the +5 s / +10 s re-reads of the rendered-frame counter (#56
  /// read it once and never again). Overridable for tests so the
  /// block does not make a test wait 10 s.
  final List<Duration> presentationSampleDelays;

  /// Grace after which a playing tune with no reported frame reveals the
  /// surface anyway (build #15 watchdog). Overridable for tests.
  final Duration firstFrameWatchdogGrace;

  /// How long an opened tune may go with no first frame before it fails
  /// (1.6.25 Q-4): the open returned, no frame, no error — a dead
  /// channel held the spinner with no way out. Live gets the 10 s
  /// budget from [openDeadlineFor]; overridable for tests.
  final Duration openDeadline;

  /// How long a backgrounded mini-player keeps playing before it stops
  /// (1.6.25 F2). Same 30 s grace as the TV/full-player suspend, so one
  /// mechanism, one grace; overridable for tests.
  final Duration backgroundStopGrace;

  /// The last tune's diagnostic, for the Settings → IPTV "Mini-player"
  /// row (build #15). In-memory; cleared when the app restarts.
  static LiveTvMiniPlayerDiagnostic? lastDiagnostic;

  /// Whether the current tune's video surface has been revealed. Owned by
  /// the controller and passed to [Video] as its external `hasFirstFrame`
  /// — the same notifier object across retunes, so the surface re-covers
  /// and re-reveals per tune.
  final ValueNotifier<bool> hasFirstFrame = ValueNotifier<bool>(false);

  LiveTvMiniPlayerStatus _status = LiveTvMiniPlayerStatus.idle;
  LiveTvChannel? _channel;
  int? _catchUpStartEpoch;

  /// Title of the programme a catch-up tune is replaying (build #17) —
  /// the guide passes it so the missing-recording card can name the
  /// programme. Null on live tunes.
  String? _catchUpProgrammeTitle;
  Player? _player;
  LiveTvPlaybackSession? _session;

  /// The session handed to the fullscreen screen by [detachForFullscreen]
  /// (1.6.42 fix): [readoptPlayer] only resumes a session that is this
  /// exact object, or an IPTV session for the same channel (a same-channel
  /// recovery retune in fullscreen adopts a fresh session object). Any
  /// other session — e.g. a zap to another channel while fullscreen —
  /// belongs to a channel this slot is not showing, so the player is
  /// disposed and the slot stays a stopped card instead of showing the
  /// wrong channel's video under this channel's name.
  LiveTvPlaybackSession? _detachedSession;

  /// The session handed to the fullscreen screen by [detachForFullscreen]
  /// (1.6.42 fix): [readoptPlayer] only resumes a session that is this
  /// exact object, or an IPTV session for the same channel (a same-channel
  /// recovery retune in fullscreen adopts a fresh session object). Any
  /// other session — e.g. a zap to another channel while fullscreen —
  /// belongs to a channel this slot is not showing, so the player is
  /// disposed and the slot stays a stopped card instead of showing the
  /// wrong channel's video under this channel's name.

  /// Wait-for-release barrier for retunes (build #28): on a
  /// one-connection line the old stream's socket must die before the new
  /// one opens. Per player instance — the full player holds its own.
  final LiveStreamReleaseGate _releaseGate = LiveStreamReleaseGate();
  bool _isPlaying = false;
  bool _isBuffering = false;
  bool _muted = false;
  bool _disposed = false;
  int _generation = 0;

  StreamSubscription<bool>? _playingSubscription;
  StreamSubscription<bool>? _bufferingSubscription;
  StreamSubscription<PlayerError>? _errorSubscription;
  StreamSubscription<void>? _fileLoadFailedSubscription;
  StreamSubscription<void>? _playbackRestartSubscription;
  StreamSubscription<String>? _hwdecSubscription;
  StreamSubscription<void>? _surfaceLostSubscription;

  /// 1.6.42: the hardware plane rejected the current tune's format
  /// (`vo-format-rejected`) — the vo-switch restart that follows is not
  /// a rendered frame. Set by the subscription below, reset per tune in
  /// [_resetFirstFrame]; while set, a restart neither reveals the
  /// surface nor cancels the open deadline, and the deadline does not
  /// trust the shared base's latched `hasRenderedFrame`.
  StreamSubscription<void>? _voFormatRejectedSubscription;
  bool _voFormatRejectedForTune = false;

  /// 1.6.46 M1: the decoder-failure memo, awaited once per controller
  /// lifetime and cached — the first tune pays one disk read, later
  /// tunes reuse the future. A memo that cannot initialise resolves to
  /// null ("no memo"), never an error, so the tune never stalls on it.
  Future<DecoderFailureMemo?>? _decoderMemoFuture;
  Future<DecoderFailureMemo?> get _decoderMemo {
    return _decoderMemoFuture ??= () async {
      try {
        return await DecoderFailureMemo.getInstance();
      } catch (_) {
        return null;
      }
    }();
  }

  /// 1.6.46 M3: the vo-rejection auto-retry already fired for the
  /// current tune — at most one fresh-player GL-vo retry per tune.
  /// Reset by a fresh (non-retry) tune; the retry tune itself keeps it
  /// set, so a second rejection on the GL vo does not loop.
  bool _voRetryAttemptedForTune = false;

  /// 1.6.46 M3: the provider the last tune used, kept so the
  /// vo-rejection auto-retry can re-tune without a caller in the loop.
  MultiServerProvider? _lastMultiServer;

  /// Whether the current tune's format was rejected by the hardware
  /// plane. The fullscreen handoff gates on this: a preview that only
  /// has audio (rejected restart, no frame) must fall back to the cold
  /// path, which consults the memo and starts on the GL vo.
  bool get hasVoFormatRejectionForTune => _voFormatRejectedForTune;

  /// The log stream (build #17): ffmpeg logs the HTTP status
  /// one warn-level line ahead of the error (`http: HTTP error 404 Not
  /// Found`), and mpv collapses every status into the same "file failed
  /// to load" — the log is the only place the panel's answer survives.
  /// Same latch the full player screen keeps (`_onPlayerLog`).
  StreamSubscription<PlayerLog>? _logSubscription;
  Timer? _firstFrameWatchdog;

  /// 1.6.60 F-P0: the delayed presentation samples armed at the
  /// reveal (+5 s / +10 s by default). Cancelled on retune, stop and
  /// dispose so a dead tune never logs against its successor.
  final List<Timer> _presentationTimers = [];

  /// Open-stall deadline (1.6.25 Q-4): armed when a tune's open returns
  /// with the player active, cancelled only by a REAL first frame (the
  /// restart event or the latched frame state) — never by the watchdog
  /// reveal, which fires with no frame at all.
  Timer? _openDeadlineTimer;

  /// Background-stop grace (1.6.25 F2): armed when the app is hidden
  /// while a tune is active or tuning.
  Timer? _backgroundStopTimer;

  /// True while the app is backgrounded after a hidden event (1.6.25 F2).
  bool _backgrounded = false;

  /// Whether the player was playing when the app was hidden (1.6.25 F2),
  /// so a resume inside the grace can pick it back up.
  bool _wasPlayingBeforeBackground = false;

  /// First-frame state for the current tune (build #15).
  bool _restartObserved = false;
  LiveTvMiniPlayerReveal _revealMethod = LiveTvMiniPlayerReveal.none;
  DateTime? _tuneStartedAt;
  bool _videoRectSent = false;

  /// 1.6.52 (a2): when the first video packet arrived for the current
  /// tune (first `hwdec-current` value — the decoder opened). The
  /// watchdog and the open deadline anchor on this, not on wall time
  /// since open: on this provider video arrives at ~6 s and the 5 s
  /// watchdog used to fire first.
  DateTime? _firstVideoPacketAt;

  /// 1.6.52 (a3): the native surface was lost during the current tune
  /// (surface-lost event). A resume must retune through the readiness
  /// gate instead of resuming audio into a black box.
  bool _surfaceLostForTune = false;

  /// 1.6.52 (a3): Dart-side surface generation — incremented on every
  /// surface-lost event and every fresh player, so the diagnostic can
  /// say which surface generation an open saw.
  int _surfaceGeneration = 0;

  /// 1.6.52 (a3): the last rect the widget successfully sent, kept
  /// across tunes (NOT reset per tune) — a retune with unchanged
  /// layout re-sends this geometry instead of waiting 500 ms for a
  /// rect that the widget's cache will never re-send.
  String? _lastKnownVideoRect;

  /// 1.6.52 (a1): how the rect wait ended for the current tune —
  /// 'sent' / 'cached' / 'timeout-not-mounted' / 'timeout-unchanged'.
  String? _rectWaitOutcome;

  /// 1.6.52 (a3): whether the native video output reported ready at
  /// open time. Null when the backend has no readiness signal.
  bool? _surfaceReadyAtOpen;

  /// 1.6.52 (a1): decoder actually used, e.g. "h264 (mediacodec)".
  String? _decoderName;

  /// 1.6.52 (a1): active video-output target at open, e.g. "gpu-next".
  String? _voTarget;

  /// 1.6.58 F13: the `vo` option this tune actually passed to loadfile
  /// (`gpu` / `gpu-next`), or null when it passed NO override and runs
  /// on the sticky property — so the open-decode line can say "no
  /// override (sticky …)" instead of reporting the sticky value as if
  /// it were requested. The VO decision stays open pending the Streamer
  /// probe runs; this is instrumentation only, no video-output change.
  String? _voOptionForTune;

  /// 1.6.52 (a5): whether the memo forced this tune to software decode.
  bool _memoForcedForTune = false;

  /// 1.6.54 (§9.3): how long a surface must sit untouched before a
  /// restart on it counts as a frame. Matches the native predicate's
  /// settle window (MpvPlayerCore) and the Dart status contract
  /// (VideoOutputStatus.surfaceSettleMs) — one number, three places.
  static const Duration _surfaceStabilityWindow = Duration(milliseconds: 500);

  /// 1.6.54 (§9.3): whether a restart or latch was ever TRUSTED as a
  /// real frame for this tune. This — not the shared base's latched
  /// `hasRenderedFrame`, which fires on every reconfiguration restart —
  /// is what satisfies the open deadline and the fullscreen handoff.
  /// A watchdog reveal never sets it.
  bool _trustedFrameSeen = false;

  /// 1.6.54 (§9.3): when the surface last changed for this tune
  /// (surface-lost event, fresh player, or a rect send that actually
  /// moved the geometry). Null when nothing changed this tune — the
  /// surface is then stable by definition. A restart that arrives
  /// inside the stability window after this moment is a
  /// reconfiguration restart until proven otherwise.
  DateTime? _lastSurfaceChangeAt;

  /// 1.6.54 (§9.3): mpv `frame-count` (frames actually displayed) at
  /// open, and the last value read since. Advancement past the
  /// baseline is frame proof that beats surface instability and even
  /// an outstanding rejection: frames were displayed, whatever else
  /// reconfigured. Null when the backend cannot report it — the
  /// stability rule then decides alone.
  int? _frameCountAtOpen;
  int? _lastFrameCount;

  /// 1.6.54 (§9.3): the settle re-check — one outstanding timer that
  /// re-evaluates the latched frame once the surface has been stable
  /// for [_surfaceStabilityWindow]. The distrust is "not yet", not
  /// "never": a healthy tune whose restart raced a resize still
  /// reveals, ~500 ms late, instead of failing at the deadline.
  Timer? _stabilityRecheckTimer;

  /// 1.6.54 (§9.3): an async frame-count verification is in flight.
  /// At most one per tune at a time — the restart handler and the
  /// latch both funnel through it.
  bool _frameCheckInFlight = false;

  /// 1.6.54 (§9.1, C3): rect sends for this tune — count and biggest
  /// per-edge move, plus the last sent geometry for the delta. A
  /// resend of identical geometry is not a send that moved anything.
  int _rectSendCountForTune = 0;
  int _rectMaxDeltaPxForTune = 0;
  ({int left, int top, int right, int bottom})? _lastSentRectForTune;

  /// 1.6.52 (a2): the generation the open deadline / watchdog timers
  /// belong to, so a first-video-packet re-arm cannot arm timers for a
  /// superseded tune.
  int _activeGeneration = 0;

  /// The rect actually sent for the current tune (build #17), as
  /// "left,top,right,bottom@dpr" in physical pixels.
  String? _videoRect;

  /// Completes when the first rect is sent for the current tune (build
  /// #17): tune() waits on it before opening, so mpv attaches to the
  /// final surface once instead of being stranded by a post-open resize.
  /// Re-created per tune; a tune whose widget never mounts times out
  /// instead of hanging.
  Completer<void>? _rectSentCompleter;

  /// The HTTP status the panel answered with for the current tune's
  /// stream (build #17), latched from the player's log stream. Null
  /// when the log named none — a failure with no status stays generic
  /// and must never be reported as a missing recording.
  int? _lastHttpStatus;

  /// Why the current tune failed, when it did (build #16 — see
  /// [LiveTvMiniPlayerDiagnostic.failReason]).
  String? _failReason;

  /// What kind of failure ended the current tune (build #17).
  LiveTvMiniPlayerFailureKind _failureKind = LiveTvMiniPlayerFailureKind.generic;

  /// What kind of failure ended the current tune.
  LiveTvMiniPlayerFailureKind get failureKind => _failureKind;

  /// The panel's HTTP answer for the current tune, when the player's
  /// log named one (build #17 latch). Exposed so the guide's failed
  /// card can name the failure kind (403 vs 458 vs 404) instead of a
  /// generic line. Null when the log named none.
  int? get lastHttpStatus => _lastHttpStatus;

  /// Title of the programme a catch-up tune is replaying, if any.
  String? get catchUpProgrammeTitle => _catchUpProgrammeTitle;

  /// The catch-up epoch the current tune is replaying from, if any —
  /// carried into fullscreen on a handoff so the screen's failure
  /// policy treats the adopted tune as catch-up, like a fresh one.
  int? get catchUpStartEpoch => _catchUpStartEpoch;

  /// The rect actually sent for the current tune, if any.
  String? get videoRect => _videoRect;

  /// How the current tune's surface was revealed ([LiveTvMiniPlayerReveal.none]
  /// while it is still covered).
  LiveTvMiniPlayerReveal get firstFrameReveal => _revealMethod;

  /// Whether a `playback-restart` was observed for the current tune.
  bool get firstFrameRestartObserved => _restartObserved;

  /// Whether the native video rect was sent for the current tune.
  bool get firstFrameVideoRectSent => _videoRectSent;

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  /// Record the current tune's diagnostic for the on-device readout.
  void _recordDiagnostic() {
    final channel = _channel;
    if (channel == null) return;
    final startedAt = _tuneStartedAt;
    lastDiagnostic = LiveTvMiniPlayerDiagnostic(
      at: startedAt ?? DateTime.now(),
      channelName: channel.displayName,
      backend: _player?.playerType ?? 'unknown',
      restartObserved: _restartObserved,
      reveal: _revealMethod,
      videoRectSent: _videoRectSent,
      videoRect: _videoRect,
      msToReveal: startedAt == null || _revealMethod == LiveTvMiniPlayerReveal.none
          ? null
          : DateTime.now().difference(startedAt).inMilliseconds,
      failReason: _failReason,
      decoderName: _decoderName,
      voTarget: _voTarget,
      surfaceGeneration: _surfaceGeneration,
      rectWaitOutcome: _rectWaitOutcome,
      msToFirstVideoPacket: _firstVideoPacketAt == null || startedAt == null
          ? null
          : _firstVideoPacketAt!.difference(startedAt).inMilliseconds,
      memoForced: _memoForcedForTune,
      surfaceReadyAtOpen: _surfaceReadyAtOpen,
      rectSendCount: _rectSendCountForTune,
      rectMaxDeltaPx: _rectMaxDeltaPxForTune,
      trustedFrame: _trustedFrameSeen,
    );
  }

  /// Reveal the surface once, by [method], and stop the watchdog. The
  /// first reveal wins — a later event must not rewrite how it happened.
  void _reveal(LiveTvMiniPlayerReveal method) {
    if (_revealMethod != LiveTvMiniPlayerReveal.none) return;
    _revealMethod = method;
    // 1.6.54 (§9.3): only a real-frame reveal (event / latch) is a
    // trusted frame. A watchdog reveal uncovers the surface with no
    // frame behind it — the deadline must still fire for a dead tune,
    // and the fullscreen handoff must still refuse it.
    if (method == LiveTvMiniPlayerReveal.event || method == LiveTvMiniPlayerReveal.latch) {
      _trustedFrameSeen = true;
    }
    hasFirstFrame.value = true;
    _firstFrameWatchdog?.cancel();
    _firstFrameWatchdog = null;
    // 1.6.54 (§9.1, C2/C5): the reveal-time presentation state, in the
    // submitted log — surface generation, rect churn, active video
    // output, and (async, right behind this line) the attached surface
    // identity, OSD visibility and restoring flag.
    appLogger.i(
      'LiveTvMiniPlayer: reveal by $method for ${_channel?.displayName ?? '?'} '
      '(generation $_surfaceGeneration, rectSends=$_rectSendCountForTune, '
      'rectMaxDeltaPx=${_rectMaxDeltaPxForTune}px, vo=${_voTarget ?? '?'}, trustedFrame=$_trustedFrameSeen)',
    );
    unawaited(_logRevealVideoOutputStatus());
    // 1.6.52 (a1): a real first frame ends the verbose tune window —
    // restore the log level. A watchdog reveal does NOT: the tune is
    // still live until the deadline, and its lines are still needed.
    if (method != LiveTvMiniPlayerReveal.watchdog) {
      unawaited(_setTuneLogLevel('warn'));
    }
    // 1.6.45: the preview's first frame (or the lack of one) — the
    // tune's end, with its duration. The watchdog reveal is NOT a
    // frame (no frame rendered), so it gets its own label.
    final startedAt = _tuneStartedAt;
    if (method == LiveTvMiniPlayerReveal.watchdog) {
      MainThreadWatchdog.instance.note('preview-no-frame');
    } else {
      MainThreadWatchdog.instance.note('preview-first-frame');
      if (startedAt != null) {
        SlowOpLog.instance.record(
          'preview-tune',
          DateTime.now().difference(startedAt).inMilliseconds,
        );
      }
    }
    _recordDiagnostic();
    // 1.6.60 F-P0: the presentation block — one line per tune naming
    // engine + rendering path with renderedFrames at trust time, then
    // again at +5 s / +10 s after the reveal. #56 read the counter
    // once and never again, so the next black preview could not say
    // whether frames kept rendering. The delayed samples are armed
    // here, on the reveal, and cancelled on retune / stop / dispose.
    unawaited(_logPresentationSample(delay: Duration.zero));
    _armPresentationSamples();
    // The tune ended — clear the start so a later failure cannot be
    // timed against this tune.
    _tuneStartedAt = null;
  }

  /// 1.6.60 F-P0: arm the delayed presentation samples for this tune.
  void _armPresentationSamples() {
    _cancelPresentationSamples();
    final generation = _activeGeneration;
    for (final delay in presentationSampleDelays) {
      _presentationTimers.add(
        Timer(delay, () {
          unawaited(_logPresentationSample(delay: delay, generation: generation));
        }),
      );
    }
  }

  void _cancelPresentationSamples() {
    for (final timer in _presentationTimers) {
      timer.cancel();
    }
    _presentationTimers.clear();
  }

  /// 1.6.60 F-P0: one presentation block for the current tune.
  /// `PRESENTATION engine=<playerType> engineId=<picker id>`
  /// `path=<rendering path> channel=<name> renderedFrames=<n|?>`
  /// `renderedFrames@+<delay>s=<n|?> surfaceGeneration=<n|?>`
  /// `lastSurfaceEvent=<event|?> http=<status|?>`.
  /// The delayed samples re-read the counter — a counter that stuck
  /// at 1 while the slot stayed black is the #56 shape, named here
  /// instead of guessed at later. The trust-time sample (delay zero)
  /// logs the same line at the reveal.
  Future<void> _logPresentationSample({required Duration delay, int? generation}) async {
    if (_disposed) return;
    if (generation != null && generation != _activeGeneration) return;
    final player = _player;
    if (player == null) return;
    final engine = _currentEngine;
    final rendered = await _renderedVideoFrames();
    String surfaceGeneration = '?';
    String lastSurfaceEvent = '?';
    try {
      final stats = await player.getStats();
      surfaceGeneration = stats['surfaceGeneration']?.toString() ?? '?';
      lastSurfaceEvent = stats['lastSurfaceEvent']?.toString() ?? '?';
      if (player is PlayerAndroid) {
        final events = player.surfaceLifecycleEvents;
        if (events.isNotEmpty) lastSurfaceEvent = events.last;
      }
    } catch (_) {
      // Stats are best-effort; the frame count above is the signal.
    }
    // Sub-second delays (tests use 150/300 ms) format in ms so two
    // samples never collapse to the same `+0s` label; production
    // delays are whole seconds and keep the `+5s` form.
    final at = delay == Duration.zero
        ? ''
        : '@+${delay.inSeconds >= 1 ? '${delay.inSeconds}s' : '${delay.inMilliseconds}ms'}';
    appLogger.i(
      'LiveTvMiniPlayer: PRESENTATION engine=${player.playerType} engineId=${engine.id} path=${engine.path} '
      'channel=${_channel?.displayName ?? '?'} renderedFrames$at=${rendered ?? '?'} '
      'surfaceGeneration=$surfaceGeneration lastSurfaceEvent=$lastSurfaceEvent http=${_lastHttpStatus ?? '?'}',
    );
  }

  /// 1.6.59 F3: whether the current tune plays on ExoPlayer (the
  /// preview always does now). On this path the mpv latch machinery
  /// below is BYPASSED, not deleted — it still serves the mpv path.
  /// The ExoPlayer trust source is a real rendered frame:
  /// the native `videoRenderedFrames` stats counter, read through
  /// [_renderedVideoFrames]. The base latch (`hasRenderedFrame`) and
  /// the `playback-restart` event alone are NOT frame proof here —
  /// the core also emits `playback-restart` for audio-only readiness
  /// (no video track), and the base latches it as a frame. Trusting
  /// that would uncover a black slot with audio — the #52 symptom.
  bool get _isExoPlayerPreview => _player?.playerType == 'exoplayer';

  /// Rendered video frames for the current tune, or null when the
  /// backend cannot report the counter. On ExoPlayer this is the
  /// native `videoRenderedFrames` stat (Media3 decoder counters:
  /// output buffers actually rendered to the surface). A count above
  /// zero is frames presenting — the only trust signal on this path.
  Future<int?> _renderedVideoFrames() async {
    final player = _player;
    if (player == null) return null;
    try {
      final stats = await player.getStats();
      final rendered = stats['videoRenderedFrames'];
      if (rendered is num) return rendered.toInt();
      return null;
    } catch (_) {
      return null;
    }
  }

  /// One async rendered-frame verification for the ExoPlayer path: a
  /// counter above zero trusts the tune immediately — reveal, cancel
  /// the deadline, record the trusted frame. Anything else (zero,
  /// unreadable) trusts nothing and reveals nothing; the caller
  /// re-checks later and the open deadline bounds the loop, so a tune
  /// that never renders still fails visibly instead of sitting black.
  /// Returns true when a frame was verified.
  Future<bool> _verifyRenderedFramesAsync() async {
    if (_disposed) return false;
    if (_revealMethod != LiveTvMiniPlayerReveal.none) return true;
    final rendered = await _renderedVideoFrames();
    if (rendered == null || rendered <= 0) return false;
    _trustedFrameSeen = true;
    _cancelOpenDeadline();
    _reveal(LiveTvMiniPlayerReveal.latch);
    return true;
  }

  /// The latched state is the backstop for an event the subscription could
  /// not have seen (e.g. a frame rendered before the player was created is
  /// impossible — but a restart the source-id gate dropped leaves the
  /// latch false too, so this also catches a latch set by any other path).
  ///
  /// 1.6.52 (a2): the latch must NOT reveal when the tune's format was
  /// rejected — the vo-switch restart latches `hasRenderedFrame` in the
  /// shared base without a frame ever rendering. The restart handler and
  /// the open deadline already guard on this; the latch did not, so
  /// audio starting (playing → true) uncovered a black surface. A
  /// rejected latch is logged, not silently trusted.
  ///
  /// 1.6.54 (§9.3): the guard is now the full trust rule, shared with
  /// the restart handler — see [_restartDistrustReason]. The base
  /// latch is deliberately NOT fixed in player_base.dart: the base has
  /// no surface-generation or rect context and cannot tell a
  /// reconfiguration restart from a frame restart, and the latch is
  /// shared by fullscreen, the Video widget and the handoff — changing
  /// it there would move every consumer's first-frame signal. The
  /// mini player is the only consumer with the resize/retune
  /// transitions that make restarts untrustworthy, so the gate lives
  /// here, where the tune, the surface and the rejection flag live.
  /// A distrusted latch neither reveals nor cancels the deadline — it
  /// schedules a settle re-check instead.
  void _checkLatch() {
    final player = _player;
    if (player == null) return;
    // 1.6.59 F3: the ExoPlayer path trusts only a counted rendered
    // frame — the base latch may have been set by the audio-only
    // `playback-restart`, which is not a frame.
    if (_isExoPlayerPreview) {
      unawaited(_verifyRenderedFramesAsync());
      return;
    }
    if (player.state.hasRenderedFrame) {
      final distrust = _restartDistrustReason();
      if (distrust != null) {
        appLogger.w(
          'LiveTvMiniPlayer: latched frame distrusted — $distrust, no reveal',
        );
        _scheduleStabilityRecheck();
        return;
      }
      // A real frame: the open-stall deadline is satisfied (1.6.25 Q-4).
      _trustedFrameSeen = true;
      _cancelOpenDeadline();
      _reveal(LiveTvMiniPlayerReveal.latch);
    }
  }

  /// Whether the frame counter has advanced past the open baseline —
  /// mpv counted frames displayed, so frames ARE presenting. Null when
  /// the backend cannot report the counter: the stability rule then
  /// decides alone, never a guess.
  bool _frameCountAdvanced() =>
      _frameCountAtOpen != null && _lastFrameCount != null && _lastFrameCount! > _frameCountAtOpen!;

  /// Milliseconds since the surface last changed for this tune, or
  /// null when nothing changed this tune.
  int? _msSinceLastSurfaceChange() {
    final at = _lastSurfaceChangeAt;
    if (at == null) return null;
    return DateTime.now().difference(at).inMilliseconds;
  }

  /// Null when a restart / latch may be trusted as a real frame;
  /// otherwise the reason it must not reveal or cancel the deadline.
  /// Frame proof beats everything else: counted frames were displayed,
  /// whatever reconfiguration also happened. Without it, a rejection
  /// distrusts (the vo-switch restart), and a restart inside the
  /// stability window after a surface change distrusts (issue #38: the
  /// restart 78 ms after a surfaceChanged, 11 ms before the rect
  /// re-application). A restart on a surface stable for the window is
  /// trusted — that is the frame-present signal when no counter is
  /// readable.
  String? _restartDistrustReason() {
    if (_frameCountAdvanced()) return null;
    if (_voFormatRejectedForTune) return 'vo-format-rejected for this tune';
    final sinceChange = _msSinceLastSurfaceChange();
    if (sinceChange != null && sinceChange < _surfaceStabilityWindow.inMilliseconds) {
      return 'surface changed ${sinceChange}ms ago (generation $_surfaceGeneration)';
    }
    return null;
  }

  /// 1.6.58 F6: the async version of [_restartDistrustReason] — the
  /// restart handler reads the native settle state instead of trusting
  /// Dart's clock alone. #50's native `surfaceChanged` never reached
  /// Dart, so `_lastSurfaceChangeAt` was null while the native surface
  /// had changed 47/62 ms earlier, and both tunes trusted a restart
  /// that was really a reconfiguration. Each read is bounded at ~300 ms;
  /// on timeout the decision falls back to the sync Dart-clock rule —
  /// never trusts on silence. Frame proof still beats everything else.
  Future<String?> _restartDistrustReasonAsync() async {
    // Re-read the counter before deciding: a counter that advanced past
    // the open baseline is frames presenting, whatever else happened.
    int? count;
    try {
      count = await _readFrameCount().timeout(const Duration(milliseconds: 300));
    } catch (_) {
      count = null;
    }
    if (count != null) {
      _lastFrameCount = count;
      if (_frameCountAdvanced()) return null;
    }
    if (_voFormatRejectedForTune) return 'vo-format-rejected for this tune';
    // Native clock first: the surface may have changed without Dart
    // hearing about it (the #50 hole). -1 means "no signal for that
    // clause" — not a recent change, so it does not distrust.
    int? nativeSince;
    try {
      final player = _player;
      if (player != null) {
        final status = await player.videoOutputStatus().timeout(const Duration(milliseconds: 300));
        nativeSince = status.msSinceSurfaceChange;
      }
    } catch (_) {
      nativeSince = null;
    }
    if (nativeSince != null && nativeSince >= 0 && nativeSince < _surfaceStabilityWindow.inMilliseconds) {
      return 'surface changed ${nativeSince}ms ago (native clock, generation $_surfaceGeneration)';
    }
    // Fall back to the Dart-clock rule (which re-checks the fresh frame
    // count above): a timeout is not evidence the surface is stable.
    return _restartDistrustReason();
  }

  /// Parse a "left,top,right,bottom@dpr" rect string, or null when it
  /// does not parse — a malformed rect is a diagnostic gap, never a
  /// tune failure.
  static ({int left, int top, int right, int bottom})? _parseRect(String rect) {
    final at = rect.indexOf('@');
    final numbers = (at >= 0 ? rect.substring(0, at) : rect).split(',');
    if (numbers.length != 4) return null;
    final values = numbers.map(int.tryParse).toList();
    if (values.any((v) => v == null)) return null;
    return (left: values[0]!, top: values[1]!, right: values[2]!, bottom: values[3]!);
  }

  /// Mark the surface changed for this tune (surface-lost event, fresh
  /// player, or a rect send that actually moved the geometry). Restarts
  /// inside the stability window after this moment are distrusted.
  void _noteSurfaceChanged(String reason) {
    _lastSurfaceChangeAt = DateTime.now();
    _recordDiagnostic();
    appLogger.i('LiveTvMiniPlayer: surface changed ($reason, generation $_surfaceGeneration)');
  }

  /// Re-evaluate the latched frame once the surface has been stable
  /// for [_surfaceStabilityWindow]. At most one outstanding timer.
  /// A rejection-only distrust is NOT re-scheduled on a timer: waiting
  /// cannot clear it — only frame proof (the async read below) or a
  /// new restart can. An instability distrust re-schedules for the
  /// remainder of the window, and the open deadline bounds the loop —
  /// a tune that never settles still fails visibly at the deadline.
  void _scheduleStabilityRecheck() {
    if (_disposed || _stabilityRecheckTimer != null) return;
    if (_status != LiveTvMiniPlayerStatus.active && _status != LiveTvMiniPlayerStatus.tuning) return;
    if (_revealMethod != LiveTvMiniPlayerReveal.none) return;
    unawaited(_verifyFrameCountAsync());
    final sinceChange = _msSinceLastSurfaceChange();
    if (sinceChange == null || sinceChange >= _surfaceStabilityWindow.inMilliseconds) return;
    final waitMs = _surfaceStabilityWindow.inMilliseconds - sinceChange;
    _stabilityRecheckTimer = Timer(Duration(milliseconds: waitMs), () {
      _stabilityRecheckTimer = null;
      if (_disposed || _status != LiveTvMiniPlayerStatus.active) return;
      if (_revealMethod != LiveTvMiniPlayerReveal.none) return;
      _checkLatch();
    });
  }

  /// 1.6.58 F6/F7: one `frame-count` read, shared by the async verify and
  /// the restart handler. Returns null when the backend cannot report
  /// the counter. It does NOT call [_checkLatch] — the restart handler
  /// re-reads before deciding, it does not re-decide from inside a read.
  Future<int?> _readFrameCount() async {
    final player = _player;
    if (player == null) return null;
    try {
      return int.tryParse(await player.getProperty('frame-count') ?? '');
    } catch (_) {
      return null;
    }
  }

  /// One async frame-count read: if the counter advanced past the open
  /// baseline, frames are presenting and the latched frame is trusted
  /// immediately — no waiting for the surface to settle.
  Future<void> _verifyFrameCountAsync() async {
    if (_frameCheckInFlight) return;
    _frameCheckInFlight = true;
    try {
      // 1.6.59 F3: on the ExoPlayer path the counter is the rendered
      // frames stat, not the mpv frame-count property (which reads
      // null there).
      if (_isExoPlayerPreview) {
        await _verifyRenderedFramesAsync();
        return;
      }
      final count = await _readFrameCount();
      if (count == null) return;
      _lastFrameCount = count;
      if (_restartObserved && _revealMethod == LiveTvMiniPlayerReveal.none) {
        _checkLatch();
      }
    } catch (_) {
      // A backend that cannot report the counter keeps the stability
      // rule — the re-check timer above still runs.
    } finally {
      _frameCheckInFlight = false;
    }
  }

  /// 1.6.54 (§9.1, C2/C5): the attached surface identity, OSD
  /// visibility and restoring flag at reveal, in the submitted log.
  /// Fire-and-forget from [_reveal] — the line lands right behind the
  /// reveal line; a backend with no status reports unknown.
  Future<void> _logRevealVideoOutputStatus() async {
    final player = _player;
    if (player == null) return;
    try {
      final status = await player.videoOutputStatus();
      appLogger.i('LiveTvMiniPlayer: video output at reveal: ${status.describe()}');
    } catch (_) {
      // The reveal already happened; a missing status must not fail it.
    }
  }

  /// 1.6.52 (a2): the first video packet arrived — the decoder opened,
  /// so the demuxer has delivered video. Anchor the watchdog and the
  /// open deadline on this moment, not on wall time since open: on this
  /// provider video arrives at ~6 s, after the 5 s watchdog. Re-arming
  /// both timers from here gives a slow-but-healthy tune its full
  /// budget instead of killing it for the provider's latency.
  void _noteFirstVideoPacket(String hwdecCurrent) {
    if (_videoPacketSeenForTune()) return;
    _firstVideoPacketAt = DateTime.now();
    final startedAt = _tuneStartedAt;
    final ms = startedAt == null ? null : _firstVideoPacketAt!.difference(startedAt).inMilliseconds;
    appLogger.i(
      'LiveTvMiniPlayer: first video packet after ${ms ?? '?'}ms (hwdec-current=$hwdecCurrent) — re-arming watchdog + deadline',
    );
    // 1.6.58 F7: the open-time frame-count read happens ~50–90 ms after
    // open, before the first packet (~3–6 s on this provider) — too
    // early to see a counter, so both #50 tunes read `frame-count=?`.
    // Re-baseline here, at the first video packet: the counter is
    // readable now, and the log carries the second read.
    unawaited(_rebaselineFrameCountAtFirstPacket());
    _recordDiagnostic();
    final generation = _activeGeneration;
    if (_status == LiveTvMiniPlayerStatus.active || _status == LiveTvMiniPlayerStatus.tuning) {
      _armWatchdog();
      _armOpenDeadline(generation);
    }
  }

  /// 1.6.58 F7: re-baseline the frame counter at the first video packet.
  /// Sets the baseline only when it is still null, so a counter the open
  /// already read is never moved — the latch trusts advancement past
  /// this value, and a baseline read at the first packet is the first
  /// one that can actually see frames.
  Future<void> _rebaselineFrameCountAtFirstPacket() async {
    if (_frameCountAtOpen != null) return;
    final count = await _readFrameCount();
    if (count == null) return;
    _frameCountAtOpen = count;
    _lastFrameCount = count;
    appLogger.i(
      'LiveTvMiniPlayer: frame-count at first video packet: $count '
      'for ${_channel?.displayName ?? '?'} (second frame-count read)',
    );
    _recordDiagnostic();
  }

  bool _videoPacketSeenForTune() => _firstVideoPacketAt != null;

  /// 1.6.52 (a3/a8): the native surface was lost. Bump the generation
  /// so the diagnostic names it, and mark the tune — a resume must
  /// retune through the readiness gate instead of resuming audio into
  /// a black box.
  void _onSurfaceLost() {
    _surfaceGeneration++;
    _surfaceLostForTune = true;
    _noteSurfaceChanged('surface-lost');
    appLogger.w('LiveTvMiniPlayer: surface lost (generation $_surfaceGeneration)');
    _recordDiagnostic();
  }

  /// 1.6.52 (a3): wait, bounded, for the native video output to be
  /// ready — a real surface attached, not a placeholder, and not
  /// restoring after a resize. Returns true when ready, false on
  /// timeout (the caller opens anyway and logs that the surface was
  /// not ready, instead of failing silently inside mpv). Non-mpv
  /// backends have no readiness signal and read as ready.
  ///
  /// 1.6.54 (§9.4): the gate now polls the full predicate
  /// ([VideoOutputStatus]) — the 1.6.52 boolean only measured surface
  /// attachment, so it read true in the same second the video output
  /// rejected the format (issue #38). The status also names the
  /// blocking clause, so a timeout logs WHY instead of only that it
  /// timed out. A rejection Dart already knows about fails the gate
  /// even if the native reason was cleared by a new file starting; a
  /// channel that predates the status call falls back to the boolean
  /// signal, which is the same predicate natively.
  /// 1.6.58 F1 (#50): the gate missed by one poll interval on both
  /// Streamer tunes (59 ms on TRUTV, 93 ms on Comedy Central — the
  /// surface changed 47/62 ms into the wait, and the 500 ms bound
  /// expired mid-settle). The bound is now a 1500 ms TOTAL budget from
  /// wait start, still polling every 50 ms: long enough for a surface
  /// change to settle, short enough that a genuinely dead output still
  /// fails the gate instead of hanging the tune.
  Future<bool> _waitForReadyVideoOutput(Player player) async {
    if (player is! PlayerNative) return true;
    final stopwatch = Stopwatch()..start();
    VideoOutputStatus? lastStatus;
    while (stopwatch.elapsed < const Duration(milliseconds: 1500)) {
      if (_voFormatRejectedForTune) return false;
      try {
        final status = await player.videoOutputStatus();
        lastStatus = status;
        if (status.ready) return true;
      } catch (_) {
        try {
          if (await player.hasReadyVideoOutput()) return true;
        } catch (_) {
          return true;
        }
      }
      await Future.delayed(const Duration(milliseconds: 50));
    }
    final reason = _voFormatRejectedForTune
        ? 'format-rejected'
        : (lastStatus?.blockingReason ?? 'timeout');
    appLogger.w(
      'LiveTvMiniPlayer: video output not ready within 1500ms ($reason) for ${_channel?.displayName ?? '?'}',
    );
    return false;
  }

  /// 1.6.52 (a1): verbose mpv logging for the tune window only — `vo`,
  /// `vd`, `autoconvert`, `vf` at verbose, so the next submitted log
  /// contains the decoder-probe and VO-init lines the Streamer/Phone
  /// logs are missing. Restored to `warn` when the tune ends.
  Future<void> _setTuneLogLevel(String level) async {
    final player = _player;
    if (player == null) return;
    try {
      await player.setLogLevel(level);
    } catch (_) {
      // A backend that cannot change its level keeps its own.
    }
  }

  /// 1.6.52 (a5): one-shot interpolation triage for the preview — the
  /// fullscreen screen's `software_decode_triage` extended to the
  /// preview. 5 s after open, if the decoder is software and frames
  /// are dropping, interpolation is switched off: synthesising frames
  /// from late and dropped neighbours smears the damage instead of
  /// smoothing it.
  void _armInterpolationTriage(Player player, int generation) {
    unawaited(() async {
      int? baselineDrops;
      try {
        baselineDrops = int.tryParse(await player.getProperty('frame-drop-count') ?? '');
      } catch (_) {
        return;
      }
      await Future.delayed(const Duration(seconds: 5));
      if (_disposed || generation != _generation) return;
      if (_status != LiveTvMiniPlayerStatus.active) return;
      String? hwdec;
      int? drops;
      try {
        hwdec = await player.getProperty('hwdec-current');
        drops = int.tryParse(await player.getProperty('frame-drop-count') ?? '');
      } catch (_) {
        return;
      }
      if (hwdec == 'no' && drops != null && baselineDrops != null && drops > baselineDrops) {
        try {
          await player.setProperty('interpolation', 'no');
          appLogger.i(
            'LiveTvMiniPlayer: software decode dropping frames ($baselineDrops -> $drops) — interpolation off',
          );
        } catch (_) {
          // A backend that cannot toggle it keeps its own setup.
        }
      }
    }());
  }

  /// Arm the watchdog: once the stream has played for the grace with no
  /// frame reported, reveal anyway and log it — a permanent black box
  /// while audio plays is the bug, a brief flash is not.
  ///
  /// 1.6.52 (a2): the grace runs from the first video packet when one
  /// has arrived; before any packet, the timer fires at the absolute
  /// cap instead — the watchdog must not fire at 5 s on a provider
  /// whose video cannot arrive before ~6 s.
  void _armWatchdog() {
    _firstFrameWatchdog?.cancel();
    _firstFrameWatchdog = null;
    if (_revealMethod != LiveTvMiniPlayerReveal.none || !_isPlaying) return;
    // 1.6.52 (a2, round-2 §10 item 2): the watchdog must not fire
    // before the demuxer has delivered video — arm it from the first
    // video packet, not from wall time since open. On this provider
    // video arrives at ~6 s and the 5 s grace would fire first,
    // revealing a black surface. A tune that never gets video is the
    // open deadline's job: it fails the tune with the failed card +
    // Retry instead of a permanent black box with sound.
    if (_firstVideoPacketAt == null) return;
    _firstFrameWatchdog = Timer(firstFrameWatchdogGrace, () {
      _firstFrameWatchdog = null;
      if (_disposed || _status != LiveTvMiniPlayerStatus.active) return;
      if (!hasFirstFrame.value) {
        unawaited(_onWatchdogFired());
      }
    });
  }

  /// The watchdog fired with no first frame. On the mpv path it reveals
  /// anyway (the historical behaviour — a brief flash beats a permanent
  /// black box while audio plays). On the ExoPlayer path it reveals only
  /// behind a counted rendered frame: the first-frame signal there is
  /// reliable, so a frameless tune must NOT be uncovered — the open
  /// deadline fails it visibly instead.
  Future<void> _onWatchdogFired() async {
    if (_disposed || _status != LiveTvMiniPlayerStatus.active) return;
    if (hasFirstFrame.value) return;
    if (_isExoPlayerPreview) {
      final rendered = await _renderedVideoFrames();
      if (rendered == null || rendered <= 0) {
        appLogger.w(
          'LiveTvMiniPlayer: no first frame ${firstFrameWatchdogGrace.inMilliseconds}ms after the first video packet '
          '(${_channel?.displayName ?? '?'}, restartObserved=$_restartObserved) — NOT revealing by watchdog '
          '(exoplayer, renderedFrames=${rendered ?? '?'})',
        );
        return;
      }
      _trustedFrameSeen = true;
      _cancelOpenDeadline();
      _reveal(LiveTvMiniPlayerReveal.watchdog);
      return;
    }
    appLogger.w(
      'LiveTvMiniPlayer: no first frame ${firstFrameWatchdogGrace.inMilliseconds}ms after the first video packet '
      '(${_channel?.displayName ?? '?'}, restartObserved=$_restartObserved) — revealing by watchdog',
    );
    _reveal(LiveTvMiniPlayerReveal.watchdog);
  }

  /// Reset the first-frame state for a new tune (build #15). Runs
  /// synchronously at the top of [tune] so the surface re-covers the
  /// moment a retune starts, before any await.
  void _resetFirstFrame() {
    _firstFrameWatchdog?.cancel();
    _firstFrameWatchdog = null;
    _cancelOpenDeadline();
    _cancelPresentationSamples();
    _stabilityRecheckTimer?.cancel();
    _stabilityRecheckTimer = null;
    _frameCheckInFlight = false;
    _restartObserved = false;
    _trustedFrameSeen = false;
    _lastSurfaceChangeAt = null;
    _frameCountAtOpen = null;
    _lastFrameCount = null;
    _rectSendCountForTune = 0;
    _rectMaxDeltaPxForTune = 0;
    _lastSentRectForTune = null;
    _voFormatRejectedForTune = false;
    _revealMethod = LiveTvMiniPlayerReveal.none;
    _tuneStartedAt = DateTime.now();
    _videoRectSent = false;
    _videoRect = null;
    _rectSentCompleter = Completer<void>();
    _lastHttpStatus = null;
    _failReason = null;
    _failureKind = LiveTvMiniPlayerFailureKind.generic;
    // 1.6.52 (a2/a3): per-tune state resets here. The last-known-good
    // rect deliberately does NOT reset — the retune re-sends it.
    _firstVideoPacketAt = null;
    _surfaceLostForTune = false;
    _rectWaitOutcome = null;
    _surfaceReadyAtOpen = null;
    _decoderName = null;
    _voTarget = null;
    _voOptionForTune = null;
    _memoForcedForTune = false;
    hasFirstFrame.value = false;
  }

  /// Arm the open-stall deadline for the tune of [generation] (1.6.25
  /// Q-4). Fires only while the same tune is still active with no real
  /// first frame — a superseded tune, a failure, or a frame all cancel
  /// it first. The watchdog reveal does NOT cancel it: the watchdog
  /// fires with no frame, and a stalled tune must still fail.
  ///
  /// 1.6.52 (a2): the budget runs from the first video packet when one
  /// has arrived (a 6 s time-to-video leaves only ~3.5 s of margin in
  /// a 10 s wall-clock budget for the vo-switch and the first frame);
  /// before any packet it runs from tune start, so a tune that never
  /// delivers video still fails instead of hanging.
  void _armOpenDeadline(int generation) {
    _openDeadlineTimer?.cancel();
    final delay = _firstVideoPacketAt == null
        ? openDeadline
        : openDeadline;
    // Before any packet, the budget is measured from tune start, not
    // from now — a re-arm must not extend it.
    final effectiveDelay = _firstVideoPacketAt == null && _tuneStartedAt != null
        ? openDeadline - DateTime.now().difference(_tuneStartedAt!)
        : delay;
    final wait = effectiveDelay.isNegative ? Duration.zero : effectiveDelay;
    _openDeadlineTimer = Timer(wait, () {
      _openDeadlineTimer = null;
      if (_disposed || generation != _generation) return;
      if (_status != LiveTvMiniPlayerStatus.active) return;
      // 1.6.54 (§9.3): only a TRUSTED frame satisfies the deadline. A
      // distrusted restart (reconfiguration, no frame behind it) must
      // not — issue #38's retry tune sat black with audio because the
      // trusted restart cancelled it.
      if (_trustedFrameSeen) return;
      // The packet arrived after this timer was armed: the budget runs
      // from the packet, so re-arm for the remainder instead of failing
      // a tune that only just got its video.
      if (_firstVideoPacketAt != null) {
        final packetAge = DateTime.now().difference(_firstVideoPacketAt!);
        if (packetAge < openDeadline) {
          _openDeadlineTimer = Timer(openDeadline - packetAge, () {
            _openDeadlineTimer = null;
            if (_disposed || generation != _generation) return;
            if (_status != LiveTvMiniPlayerStatus.active) return;
            if (_trustedFrameSeen) return;
            _failOpenDeadline();
          });
          return;
        }
      }
      _failOpenDeadline();
    });
  }

  /// The deadline fired with no trusted frame: log the presentation
  /// state (C1/C2/C3) and fail visibly — a tune with no real frame
  /// shows the failed card with a Retry instead of sitting black with
  /// audio. A healthy GL-vo switch that genuinely renders is no longer
  /// the casualty it was in 1.6.42: frame proof (the counter advancing)
  /// trusts it before the deadline.
  void _failOpenDeadline() {
    // 1.6.45 I11: the tune deadline already exists (10 s) — log when
    // it fires, so a dead tune names itself in the submitted log
    // instead of only showing as a failed card.
    appLogger.w(
      'LiveTvMiniPlayer: open deadline fired — no first frame in ${openDeadline.inSeconds}s '
      'for ${_channel?.displayName ?? '?'} '
      '(generation $_surfaceGeneration, restartObserved=$_restartObserved, '
      'rectSends=$_rectSendCountForTune, rectMaxDeltaPx=${_rectMaxDeltaPxForTune}px, '
      'vo=${_voTarget ?? '?'}, decoder=${_decoderName ?? '?'})',
    );
    _fail('no first frame in ${openDeadline.inSeconds}s');
  }

  void _cancelOpenDeadline() {
    _openDeadlineTimer?.cancel();
    _openDeadlineTimer = null;
  }

  void _cancelStabilityRecheck() {
    _stabilityRecheckTimer?.cancel();
    _stabilityRecheckTimer = null;
  }

  /// Arm the background-stop grace (1.6.25 F2). Fires only while the app
  /// is still backgrounded and PiP is not active — entering PiP is a
  /// backgrounding the user chose, and the stream must keep playing.
  void _armBackgroundStopTimer() {
    _backgroundStopTimer?.cancel();
    _backgroundStopTimer = Timer(backgroundStopGrace, () {
      _backgroundStopTimer = null;
      if (_disposed || !_backgrounded) return;
      if (PipService().isPipActive.value) return;
      if (_status != LiveTvMiniPlayerStatus.active && _status != LiveTvMiniPlayerStatus.tuning) return;
      unawaited(stopForBackground());
    });
  }

  void _cancelBackgroundStopTimer() {
    _backgroundStopTimer?.cancel();
    _backgroundStopTimer = null;
  }

  Future<void> _pauseQuietly(Player player) async {
    try {
      await player.pause();
    } catch (_) {
      // A rejected pause surfaces on the playing stream, not here.
    }
  }

  Future<void> _playQuietly(Player player) async {
    try {
      await player.play();
    } catch (_) {
      // A rejected play surfaces on the playing stream, not here.
    }
  }

  /// App lifecycle (1.6.25 F2): the mini-player owns its own background
  /// handling. Hidden pauses immediately and arms the grace stop;
  /// resumed inside the grace resumes. PiP is exempt at both ends —
  /// backgrounding BECAUSE the user entered the system pop-out window
  /// must never pause or stop the stream.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.hidden:
        _onAppHidden();
      case AppLifecycleState.resumed:
        _onAppResumed();
      case AppLifecycleState.inactive:
      case AppLifecycleState.paused:
      case AppLifecycleState.detached:
        break;
    }
  }

  void _onAppHidden() {
    if (_disposed) return;
    if (PipService().isPipActive.value) return;
    if (_status != LiveTvMiniPlayerStatus.active && _status != LiveTvMiniPlayerStatus.tuning) return;
    _backgrounded = true;
    _wasPlayingBeforeBackground = _isPlaying;
    final player = _player;
    if (player != null) unawaited(_pauseQuietly(player));
    _armBackgroundStopTimer();
  }

  void _onAppResumed() {
    if (!_backgrounded) return;
    _backgrounded = false;
    _cancelBackgroundStopTimer();
    final wasPlaying = _wasPlayingBeforeBackground;
    _wasPlayingBeforeBackground = false;
    if (!wasPlaying) return;
    final player = _player;
    if (player != null && _status == LiveTvMiniPlayerStatus.active) {
      // 1.6.52 (a3/a8): do not resume audio blind — re-check surface
      // readiness first (and after any rotation/resize, which also
      // destroys the surface). If the surface was lost, or is not
      // ready, retune through the readiness gate instead of resuming
      // into a black box.
      unawaited(_resumeOrRetune(player));
    }
  }

  Future<void> _resumeOrRetune(Player player) async {
    if (_disposed) return;
    if (_surfaceLostForTune) {
      appLogger.w('LiveTvMiniPlayer: surface lost while backgrounded — retuning instead of resuming');
      await _retuneAfterResume();
      return;
    }
    if (player is! PlayerNative) {
      // No readiness signal on this backend — resume exactly as
      // before, without an intervening await: the play call itself
      // runs synchronously, so a resume inside the grace resumes the
      // paused stream on the same frame (1.6.25 F2).
      await _playQuietly(player);
      return;
    }
    final ready = await _waitForReadyVideoOutput(player);
    if (_disposed) return;
    if (!ready) {
      appLogger.w('LiveTvMiniPlayer: surface not ready on resume — retuning instead of resuming');
      await _retuneAfterResume();
      return;
    }
    await _playQuietly(player);
  }

  Future<void> _retuneAfterResume() async {
    final channel = _channel;
    final multiServer = _lastMultiServer;
    if (channel == null || multiServer == null) return;
    await tune(channel: channel, multiServer: multiServer);
  }

  void noteVideoRectSent(String rect) {
    _videoRect = rect;
    _lastKnownVideoRect = rect;
    // 1.6.54 (§9.1, C3): count the send and measure the move. Only a
    // send that actually moved the geometry counts as a surface
    // change — a retune resend of identical geometry moves nothing.
    // The rect is "left,top,right,bottom@dpr" in physical pixels.
    final parsed = _parseRect(rect);
    if (parsed != null) {
      final previous = _lastSentRectForTune;
      if (previous != null) {
        final delta = [
          (parsed.left - previous.left).abs(),
          (parsed.top - previous.top).abs(),
          (parsed.right - previous.right).abs(),
          (parsed.bottom - previous.bottom).abs(),
        ].reduce((a, b) => a > b ? a : b);
        if (delta > 0) {
          _rectMaxDeltaPxForTune = delta > _rectMaxDeltaPxForTune ? delta : _rectMaxDeltaPxForTune;
          _noteSurfaceChanged('video-rect ${previous.left},${previous.top},${previous.right},${previous.bottom} -> '
              '${parsed.left},${parsed.top},${parsed.right},${parsed.bottom}');
        }
      }
      _lastSentRectForTune = parsed;
    }
    _rectSendCountForTune++;
    // 1.6.52 (a3): the widget re-sends on a retune resend, so the
    // completer for the current tune may already be completed — a
    // second complete() throws. Guard it; the outcome is recorded by
    // the tune, not here.
    if (!(_rectSentCompleter?.isCompleted ?? true)) {
      _rectSentCompleter?.complete();
    }
    if (_videoRectSent) return;
    _videoRectSent = true;
    _recordDiagnostic();
  }

  /// The shutdown the coordinator calls to stop this player (app
  /// background, agent stop). Registered when the player is created and
  /// unregistered when it is released, so the identity the coordinator
  /// compares is always this controller's own stop.
  late final Future<void> Function() _coordinatorShutdown = stop;

  LiveTvMiniPlayerStatus get status => _status;
  LiveTvChannel? get channel => _channel;
  Player? get player => _player;
  bool get isPlaying => _isPlaying;
  bool get isBuffering => _isBuffering;
  bool get isMuted => _muted;

  /// Tune (or retune) the mini-player to [channel], opening the stream on
  /// the one player. [catchUpStartEpoch] starts the archive at the
  /// programme's own start time (guide catch-up entry points);
  /// [catchUpProgrammeTitle] names that programme for the
  /// missing-recording card (build #17). [forceGlVo] starts on the GL vo
  /// directly (1.6.46 M3: the vo-rejection auto-retry); [forceFreshPlayer]
  /// disposes the current player first, so the retry opens on a core
  /// the plane never stranded.
  Future<void> tune({
    required LiveTvChannel channel,
    required MultiServerProvider multiServer,
    int? catchUpStartEpoch,
    String? catchUpProgrammeTitle,
    bool forceGlVo = false,
    bool forceFreshPlayer = false,
  }) async {
    final generation = ++_generation;
    _activeGeneration = generation;
    final previousSession = _session;
    _session = null;
    _lastMultiServer = multiServer;
    // 1.6.46 M3: a fresh tune gets a fresh auto-retry budget; the GL-vo
    // retry tune keeps the flag set (no second retry on the GL vo).
    if (!forceGlVo) _voRetryAttemptedForTune = false;
    // A new tune invalidates any outstanding detached record: the
    // fullscreen screen can no longer hand back a session for the
    // channel this slot was showing.
    _detachedSession = null;
    if (previousSession != null) unawaited(previousSession.discard());
    _channel = channel;
    _catchUpStartEpoch = catchUpStartEpoch;
    _catchUpProgrammeTitle = catchUpProgrammeTitle;
    _status = LiveTvMiniPlayerStatus.tuning;
    _isPlaying = false;
    _isBuffering = true;
    // Re-cover the surface for the new tune before any await (build #15).
    _resetFirstFrame();
    // 1.6.45 I4: the preview tune started — synchronous, before any
    // await, so the note lands even if the tune stalls at its first
    // await. The first-frame / fail notes below close the tune out.
    MainThreadWatchdog.instance.note('preview-tune');
    // 1.6.56: the tune is playing from HERE, not from the open — the
    // rect wait (500 ms), surface-ready wait (500 ms), session build
    // and decoder-memo read all run before `player.open` returns, and
    // during them `isPlaying` was false, so the sweep kept firing
    // full network passes concurrently with the tune and the feed
    // download was not deferred (the #46 preview-tune 10 s hits).
    // Marking playing at tune start makes the sweep cache-only and
    // defers the feed until the tune settles; a failed tune clears it
    // again ([_fail] marks idle), and a stale tune never reaches here
    // for the newer generation. The post-open mark below stays as a
    // no-op confirmation.
    IptvPlaybackActivity.instance.markPlaying();
    // 1.6.42: attribute any format rejection this tune earns to the
    // channel (the fullscreen does the same at open), so preview tunes
    // teach the memo instead of paying the failed plane attempt on
    // every tune of an affected channel.
    DecoderFailureMemo.currentChannelKey = channel.key;
    _notify();

    final serverInfo = liveTvServerInfoForChannel(multiServer, channel);
    if (serverInfo == null) {
      _fail('no live server for this channel');
      return;
    }
    final client = multiServer.getClientForServer(ServerId(serverInfo.serverId));

    // Build #17 — rect BEFORE open: create the player now and mount the
    // hole (notify) so the Video sends the rect to the native plane
    // before any stream opens. On v2.25.12 the rect arrived after open()
    // and its container resize destroyed and recreated the SurfaceView
    // while mpv was starting, stranding mpv on a placeholder surface
    // with no frame ever reported ("Restart seen: no"). Attaching to the
    // final surface once removes that race instead of hardening it.
    // Players without rect support (fakes, non-Android backends) skip
    // the wait — there is no rect to wait for.
    // 1.6.46 M3: a fresh player for the GL-vo retry — the stranded core
    // is disposed before a new one is created, never alongside it
    // (one panel stream at a time; the tune's session discard above
    // already released the old slot).
    if (forceFreshPlayer) {
      await _disposePlayer();
      if (generation != _generation) return;
    }
    // 1.6.60 F1: resolve the engine for THIS tune, from the stored
    // pref — a switch mid-tune changes the next tune's player, never
    // the current one. The fvp API-36 skip is visible: the log names
    // it, so a phone tune landing on ExoPlayer is never mistaken for
    // a picker bug.
    final resolvedEngine = MiniPlayerEngineResolver.effectiveEngineForDevice();
    _currentEngine = resolvedEngine.engine;
    if (resolvedEngine.skipReason != null) {
      appLogger.w('LiveTvMiniPlayer: ${resolvedEngine.skipReason} for ${channel.displayName}');
    }
    // 1.6.60 F1: an engine switch builds a fresh player — the old one
    // was built for another engine and cannot morph (its surface and
    // backend are fixed at creation). Same-engine retunes still reuse
    // the player, exactly as 1.6.59 did.
    if (_player != null && _playerEngine != null && _playerEngine != _currentEngine) {
      await _disposePlayer();
      if (generation != _generation) return;
    }
    final player = _ensurePlayer();
    _notify();
    // 1.6.60 F2/F3: put the preview on its surface before the open —
    // the Texture surface is created (and attached) here so the
    // Texture widget exists by the time the tune reveals; the
    // TextureView mode is recorded so the AndroidView's surface
    // attaches to the core when it appears. A failed Texture
    // creation does NOT fail the tune: it falls back to the
    // SurfaceView and the presentation block says so.
    await _preparePreviewSurface(player);
    if (generation != _generation) return;
    if (player is VideoRectSupport && _currentEngine.needsVideoRect) {
      // 1.6.52 (a3): a retune with unchanged layout never gets a fresh
      // rect from the widget's cache — ask it to re-send the
      // last-known-good geometry so this tune's completer can complete
      // from it instead of timing out.
      if (_lastKnownVideoRect != null) {
        Video.requestRectResend(player);
      }
      final rectWaitHadKnownGeometry = _lastKnownVideoRect != null;
      var rectWaitCompleted = false;
      try {
        await _rectSentCompleter?.future.timeout(const Duration(milliseconds: 500));
        rectWaitCompleted = true;
      } on TimeoutException {
        // 1.6.54 (§9.2): the widget reports whether it is mounted for
        // this player, so the log line distinguishes "widget not
        // mounted" from "mounted, geometry unchanged" instead of
        // guessing from whether a rect was ever sent.
        if (!Video.isMountedFor(player)) {
          _rectWaitOutcome = 'timeout-not-mounted';
          appLogger.w(
            'LiveTvMiniPlayer: no video rect within 500ms for ${channel.displayName} — '
            'opening without one (the widget is not mounted for this player)',
          );
        } else if (rectWaitHadKnownGeometry) {
          _rectWaitOutcome = 'timeout-unchanged';
          appLogger.w(
            'LiveTvMiniPlayer: no video rect within 500ms for ${channel.displayName} — '
            'opening without one (geometry unchanged since last tune; last-known-good rect stands)',
          );
        } else {
          _rectWaitOutcome = 'timeout-mounted-no-rect';
          appLogger.w(
            'LiveTvMiniPlayer: no video rect within 500ms for ${channel.displayName} — '
            'opening without one (the widget is mounted but no rect landed yet)',
          );
        }
      }
      if (generation != _generation) return;
      if (rectWaitCompleted) {
        _rectWaitOutcome = rectWaitHadKnownGeometry ? 'cached' : 'sent';
      }
    }
    // 1.6.52 (a3): the open must not start until the surface is
    // attached, valid, and not restoring after the resize. Bound the
    // wait at 1500 ms total (1.6.58 F1: the 500 ms bound missed by one
    // poll interval on both #50 tunes); on timeout open anyway and log
    // that the surface was not ready — instead of failing silently
    // inside mpv. The same gate covers the M3 retry's fresh player (it
    // retunes through here) and retunes. It sits outside the rect branch
    // above: a player without rect support still needs a ready surface,
    // and the gate itself no-ops for non-mpv backends.
    _surfaceReadyAtOpen = await _waitForReadyVideoOutput(player);
    // 1.6.52 (a1): the readiness value at open time, in the submitted
    // log — a tune that opened against a dead surface names it.
    appLogger.i(
      'LiveTvMiniPlayer: video output ready at open: $_surfaceReadyAtOpen for ${channel.displayName}',
    );
    if (!_surfaceReadyAtOpen!) {
      appLogger.w(
        'LiveTvMiniPlayer: opening without a ready video output for ${channel.displayName} '
        '(surface not ready within 1500ms)',
      );
    }
    if (generation != _generation) return;

    LiveTvPlaybackSession? session;
    if (client != null) {
      try {
        session = await client.liveTv.startPlayback(channel.key, dvrKey: serverInfo.dvrKey);
      } catch (_) {
        session = null;
      }
    }
    if (generation != _generation) {
      if (session != null) unawaited(session.discard());
      return;
    }
    if (session == null) {
      _fail('startPlayback returned no session');
      return;
    }
    _session = session;

    int? offsetSeconds;
    if (catchUpStartEpoch != null) {
      offsetSeconds = liveTvCatchUpOffsetSeconds(
        catchUpStartEpoch: catchUpStartEpoch,
        captureBuffer: session.captureBuffer,
        nowEpoch: DateTime.now().millisecondsSinceEpoch ~/ 1000,
      );
    }
    String? url;
    try {
      url = await session.streamUrlAt(offsetSeconds: offsetSeconds);
    } catch (_) {
      url = null;
    }
    if (generation != _generation) {
      unawaited(session.discard());
      return;
    }
    if (url == null) {
      _fail('no stream URL for the requested offset');
      return;
    }

    try {
      // Live streams are not seekable: the same one-line option the full
      // player applies before every live open.
      await player.setProperty('force-seekable', 'no');
      // Build #28: on a one-connection line the old stream's slot is
      // still counted until its socket dies, so the new stream must not
      // open until the old one is released. The release is the player
      // stop — there is no panel disconnect call — and the gate bounds
      // the wait at 1.5 s, never blocking the retune on a failed stop.
      // Only when the previous session requires it: Plex/Jellyfin and
      // multi-connection lines keep opening straight onto the player.
      if (previousSession != null && previousSession.requiresReleaseBeforeOpen) {
        await _releaseGate.release(() => player.stop());
        if (generation != _generation) return;
      }
      // Build #22: the session's headers carry the configured Xtream
      // User-Agent for IPTV, so the stream carries the same identity as
      // the API calls. Covers the live edge and catch-up alike — both
      // open through this session.
      // 1.6.22: the client's own backend decides IPTV-ness — m3u/xtream
      // go through the tunnel proxy, Plex/Jellyfin never do. The session
      // only exists when the client did, so a null client reads as direct.
      // 1.6.46 M1: the memo is awaited once per controller lifetime
      // (cached future) before opening — a channel with 2 recorded
      // rejections starts on the GL vo in the preview too, exactly
      // like fullscreen. The first tune pays one disk read; a memo
      // that cannot initialise reads as "no memo", never an error,
      // and a retune during the read invalidates this tune.
      final memo = await _decoderMemo;
      if (generation != _generation) return;
      final memoForced = memo?.shouldStartOnGlVo(channel.key) ?? false;
      // 1.6.52 (a5): the memo ratchet — a memo'd channel is
      // software-decoded in the preview forever (until a fullscreen
      // tune or the 7-day TTL clears it), because the preview forces
      // `hwdec=no` and a clean hardware decode can never fire there.
      // Once a day, probe it with hardware decode on instead: a clean
      // decode clears the memo (the player base records it on
      // `hwdec-current=mediacodec`); a failed probe just re-records.
      final probeDue = memo?.probeDue(channel.key) ?? false;
      final startOnGlVo = forceGlVo || memoForced;
      _memoForcedForTune = memoForced && !probeDue;
      // 1.6.58 F13: record the `vo` option this tune passes to loadfile —
      // `gpu-next` for a software-decoded GL open, `gpu` for a memo probe
      // tune, none at all for a first tune of a non-memo'd channel (which
      // runs plane-first on the sticky property). The open-decode line
      // below reports this beside the sticky read, so the probe can tell
      // a requested vo from an inherited one.
      _voOptionForTune = startOnGlVo ? (probeDue ? 'gpu' : 'gpu-next') : null;
      if (probeDue) {
        appLogger.i('LiveTvMiniPlayer: memo probe tune for ${channel.displayName} — hardware decode on');
      }
      // 1.6.54 (§9.6): the video-output choice, explicit and logged on
      // every path. A first tune of a non-memo'd channel passes NO vo
      // override and runs plane-first (mediacodec,gpu); the arbiter
      // targets gpu, not gpu-next — the submitted log must show which
      // path each tune took, so the E4 probe can be decided from it.
      // No video-output change in this build: the probe decides.
      appLogger.i(
        'LiveTvMiniPlayer: opening ${channel.displayName} startOnGlVo=$startOnGlVo '
        'forceSoftwareDecode=${startOnGlVo && !probeDue} memoForced=$memoForced probeDue=$probeDue',
      );
      // 1.6.52 (a1): verbose mpv logging for the tune window — the
      // decoder-probe and VO-init lines the submitted logs are missing.
      await _setTuneLogLevel('verbose');
      await player.open(
        Media(url, headers: session.streamHeaders),
        play: true,
        isLive: true,
        isIptv: client?.backend == MediaBackend.m3u || client?.backend == MediaBackend.xtream,
        startOnGlVo: startOnGlVo,
        // 1.6.49 (e, issue #30): a GL-vo open alone does not show a
        // picture for a stream the plane rejected — the 1.6.46 M3 retry
        // proved it: `vo=gpu` with hardware decode still on never
        // presents a frame on the Streamer (the gpu VO's hwdec interop
        // fails for the software-decoded frames, same as the plane).
        // Decode in software for this file whenever the preview opens
        // on the GL vo (memo'd channel or M3 retry) — except a memo
        // probe tune, which must decode in hardware to clear the memo.
        forceSoftwareDecode: startOnGlVo && !probeDue,
      );
    } catch (e) {
      if (generation != _generation) return;
      _fail('open failed (${e.runtimeType})');
      return;
    }
    if (generation != _generation) return;
    if (_backgrounded) {
      // 1.6.25 F2: the tune finished while the app was backgrounded —
      // the open just started audio behind the user's back. Pause it
      // now; the grace timer armed at hidden still stops it.
      await _pauseQuietly(player);
    }
    _status = LiveTvMiniPlayerStatus.active;
    _isPlaying = !_backgrounded;
    // Build #28: the stream is playing — background panel work waits
    // until it stops (see [IptvPlaybackActivity]).
    IptvPlaybackActivity.instance.markPlaying();
    _isBuffering = false;
    // The open returned: the frame may already be latched (build #15),
    // and the watchdog starts from here if it is not.
    _checkLatch();
    _armWatchdog();
    _armOpenDeadline(generation);
    // 1.6.52 (a1/a5): record what the tune actually decoded with, and
    // arm the interpolation triage for a software fallback that only
    // shows up after the open.
    unawaited(_recordOpenDecode(player, generation));
    _armInterpolationTriage(player, generation);
    _recordDiagnostic();
    _notify();
  }

  /// 1.6.52 (a1): read the decoder + vo actually in use for this tune
  /// (`video-codec`, `hwdec-current`, `vo`) and record them in the
  /// diagnostic, so the next "still software decoding" report names
  /// the decoder and the output instead of guessing.
  ///
  /// 1.6.54 (§9.1, C1): the active `vo` is also written to the
  /// SUBMITTED log — the diagnostic already read it, but the value
  /// never left the device, which is why issue #38 could not prove
  /// whether `gpu-next` was ever active on the mini-player instance.
  /// The mpv frame counter is baselined here too: advancement past
  /// this value is the frame proof the latch trusts.
  Future<void> _recordOpenDecode(Player player, int generation) async {
    try {
      final codec = await player.getProperty('video-codec');
      final hwdec = await player.getProperty('hwdec-current');
      final vo = await player.getProperty('vo');
      final frameCount = int.tryParse(await player.getProperty('frame-count') ?? '');
      if (_disposed || generation != _generation) return;
      if (codec != null && codec.isNotEmpty) {
        _decoderName = hwdec == null || hwdec.isEmpty ? codec : '$codec ($hwdec)';
      } else if (hwdec != null && hwdec.isNotEmpty) {
        _decoderName = hwdec == 'no' ? 'software decode' : 'hardware decode ($hwdec)';
      }
      // 1.6.59 F3: ExoPlayer has no `vo` property — name the engine so
      // the F7/deadline lines say which backend failed, not '?'.
      // 1.6.60-test1: same for the VLC/GSY backends (their getProperty
      // answers null for everything).
      if (player.playerType == 'exoplayer') {
        _voTarget = 'exoplayer';
      } else if (player.playerType == 'vlc' || player.playerType == 'gsy') {
        _voTarget = player.playerType;
      } else if (vo != null && vo.isNotEmpty) {
        _voTarget = vo;
      }
      if (frameCount != null) {
        _frameCountAtOpen = frameCount;
        _lastFrameCount = frameCount;
      }
      // 1.6.58 F13: the `vo` in this line is the sticky property, not
      // the requested one — TRUTV read `gpu-next` and Comedy Central
      // `mediacodec,gpu` with identical open flags. Name the requested
      // option beside it, so a tune that passed no override says so
      // instead of looking like it asked for the sticky value.
      final requestedVo = _voOptionForTune == null
          ? 'no override (sticky ${_voTarget ?? '?'})'
          : _voOptionForTune!;
      appLogger.i(
        'LiveTvMiniPlayer: open decode for ${_channel?.displayName ?? '?'}: '
        'decoder=${_decoderName ?? '?'} vo=${_voTarget ?? '?'} frame-count=${frameCount ?? '?'} '
        'requested-vo=$requestedVo',
      );
      _recordDiagnostic();
    } catch (_) {
      // A backend that cannot report its decoder keeps the diagnostic
      // without it — the tune itself is unaffected.
    }
  }

  /// Re-tune the last channel (failed card's Retry, stopped card's
  /// resume). No-op when nothing was ever tuned. A catch-up retry
  /// replays the same programme from its start.
  Future<void> retry({required MultiServerProvider multiServer}) async {
    final channel = _channel;
    if (channel == null) return;
    await tune(
      channel: channel,
      multiServer: multiServer,
      catchUpStartEpoch: _catchUpStartEpoch,
      catchUpProgrammeTitle: _catchUpProgrammeTitle,
      // 1.6.46 M3: the failed tune was rejected by the hardware plane —
      // its memo count is only 1 (below the GL-vo threshold of 2), so
      // a plain retry would strand on the plane again. Force the GL vo
      // on a fresh player for this retry.
      forceGlVo: _voFormatRejectedForTune,
      forceFreshPlayer: _voFormatRejectedForTune,
    );
  }

  /// Watch the last channel live (build #17): the missing-recording
  /// card's one action. Same channel, no catch-up epoch — the panel has
  /// no recording for the programme, but the live stream works.
  Future<void> watchLive({required MultiServerProvider multiServer}) async {
    final channel = _channel;
    if (channel == null) return;
    await tune(channel: channel, multiServer: multiServer);
  }

  Future<void> togglePlayPause() async {
    final player = _player;
    if (player == null || _status != LiveTvMiniPlayerStatus.active) return;
    try {
      await player.playOrPause();
    } catch (_) {
      // The playing stream is the source of truth; a rejected toggle
      // surfaces there, not here.
    }
  }

  Future<void> toggleMute() async {
    final player = _player;
    if (player == null) return;
    _muted = !_muted;
    try {
      await player.setVolume(_muted ? 0 : 100);
    } catch (_) {
      _muted = !_muted;
    }
    _notify();
  }

  /// Stop playback and release the player; the slot hides (status idle).
  Future<void> stop() async {
    _generation++;
    _status = LiveTvMiniPlayerStatus.idle;
    _channel = null;
    _catchUpStartEpoch = null;
    _catchUpProgrammeTitle = null;
    _isPlaying = false;
    _isBuffering = false;
    // Build #28: the stream stopped — background panel work may run again.
    IptvPlaybackActivity.instance.markIdle();
    await _releasePlayerAndSession();
    _notify();
  }

  /// Stop for the fullscreen handoff: the player is released but the slot
  /// stays as a stopped card for the same channel, so one tap resumes it
  /// when the user comes back from the full player.
  Future<void> stopForFullscreen() async {
    _generation++;
    _status = LiveTvMiniPlayerStatus.stopped;
    _isPlaying = false;
    _isBuffering = false;
    // Build #28: the stream stopped — background panel work may run again.
    // (The full player marks playing again at its first frame.)
    IptvPlaybackActivity.instance.markIdle();
    await _releasePlayerAndSession();
    _notify();
  }

  /// Whether the preview is rendering video and can be handed to the
  /// fullscreen screen as-is (1.6.42): status active, a player and a
  /// session exist, a frame actually rendered, and no format rejection
  /// is outstanding for the tune. Anything else falls back to today's
  /// cold fullscreen — a preview with audio but no picture must never
  /// be carried over, or fullscreen would show black too.
  ///
  /// 1.6.54 (§9.3): "a frame actually rendered" is the TRUSTED frame,
  /// not the shared base's latched `hasRenderedFrame` — a distrusted
  /// reconfiguration restart used to hand a black preview over.
  bool get canHandOff {
    final player = _player;
    if (_status != LiveTvMiniPlayerStatus.active || player == null || _session == null) return false;
    // 1.6.60 F4: cold-handoff engines (fvp) cannot be adopted — the
    // fullscreen screen speaks Player + the SurfaceView path, so a
    // cold engine falls back to the cold path (stop, open fresh).
    // Never hand a player over that fullscreen cannot render.
    if (_currentEngine.coldHandoff) return false;
    if (_voFormatRejectedForTune) return false;
    if (_trustedFrameSeen) return true;
    // 1.6.54 (§9.3): a frame latched in the player's state is trusted
    // by the same rule the restart handler and latch use — frame-count
    // proof, or a stable surface with no rejection. The latch alone is
    // not trusted while the surface is still settling after a teardown
    // (issue #38), and a rejection never trusts. This matters when the
    // latch was set without an event reaching the controller (the
    // fullscreen handoff's renderFrame path sets the base latch
    // directly): the handoff must still refuse a black surface, but
    // must not refuse a frame that is presenting.
    return player.state.hasRenderedFrame && _restartDistrustReason() == null;
  }

  /// Detach the rendering player + session for the fullscreen handoff
  /// (1.6.42): the player keeps playing — no stop, no session discard,
  /// no player dispose. Returns null unless [canHandOff]. The caller
  /// hands the record to the fullscreen screen, which returns it via
  /// [readoptPlayer] on exit. The slot stays as a stopped card for the
  /// same channel while the player is away.
  DetachedMiniPlayer? detachForFullscreen() {
    final player = _player;
    final session = _session;
    if (!canHandOff || player == null || session == null) return null;
    _detachedSession = session;
    _generation++;
    _cancelPlayerSubscriptions();
    // No timer may fire against the detached state: the watchdog's
    // status guard would no-op it anyway, but a stray timer is a stray
    // timer — and the background grace must not stop a player the
    // fullscreen screen now owns.
    _firstFrameWatchdog?.cancel();
    _firstFrameWatchdog = null;
    _cancelOpenDeadline();
    _cancelBackgroundStopTimer();
    // No retirement: nothing is retiring — the stream moves, it does
    // not die. The panel slot stays held by the same stream (contrast
    // [stopForFullscreen], which releases it), so the fullscreen open
    // pays no retirement wait and the panel never sees two streams.
    PlaybackCoordinator.instance.unregisterVideoSession(_coordinatorShutdown);
    DecoderFailureMemo.currentChannelKey = null;
    _player = null;
    _playerEngine = null;
    _session = null;
    _status = LiveTvMiniPlayerStatus.stopped;
    _isPlaying = false;
    _isBuffering = false;
    _notify();
    return (player: player, session: session);
  }

  /// Take the player + session back from the fullscreen screen on its
  /// exit (1.6.42): re-wire the subscriptions, mark the slot active
  /// again, and resume the preview where it left off — no re-tune, no
  /// new panel session. If this controller is already disposed (the
  /// guide went away while fullscreen was open), the player is disposed
  /// here instead of leaking.
  void readoptPlayer(Player player, LiveTvPlaybackSession session) {
    if (_disposed) {
      unawaited(player.dispose());
      return;
    }
    // 1.6.42 fix: the fullscreen screen may hand back a player tuned to
    // another channel (CH+/CH− zap while fullscreen adopts a new session
    // for the new channel). Resuming it would show the wrong channel's
    // video under this slot's channel name — refuse it: drop the player
    // and stay a stopped card, the pre-handoff behaviour. Accept only
    // the exact session that left, or an IPTV session for this slot's
    // channel (a same-channel recovery retune adopts a fresh session
    // object for the same channel).
    final detached = _detachedSession;
    _detachedSession = null;
    final sameSession = detached != null && identical(session, detached);
    final sameChannel =
        session is IptvLiveTvPlaybackSession && session.channelKey == _channel?.key;
    if (!sameSession && !sameChannel) {
      unawaited(player.dispose());
      return;
    }
    _generation++;
    _player = player;
    _playerEngine = _currentEngine;
    _session = session;
    _status = LiveTvMiniPlayerStatus.active;
    _isPlaying = player.state.playing;
    _isBuffering = player.state.buffering;
    // The tune is the same one that left: the frame already rendered.
    hasFirstFrame.value = player.state.hasRenderedFrame;
    final channel = _channel;
    if (channel != null) DecoderFailureMemo.currentChannelKey = channel.key;
    _wirePlayerSubscriptions(player);
    _notify();
  }

  /// Stop for the app-background grace (1.6.25 F2): same shape as
  /// [stopForFullscreen] — the player is released but the slot stays as
  /// a stopped card for the same channel, so one tap resumes it when
  /// the user comes back. Never [stop]: that clears the channel and
  /// hides the slot, leaving no resume path.
  Future<void> stopForBackground() async {
    _generation++;
    _cancelBackgroundStopTimer();
    _backgrounded = false;
    _wasPlayingBeforeBackground = false;
    _status = LiveTvMiniPlayerStatus.stopped;
    _isPlaying = false;
    _isBuffering = false;
    // Build #28: the stream stopped — background panel work may run again.
    IptvPlaybackActivity.instance.markIdle();
    await _releasePlayerAndSession();
    _notify();
  }

  Player _ensurePlayer() {
    final existing = _player;
    if (existing != null) return existing;
    final player = _playerFactory();
    _player = player;
    _playerEngine = _currentEngine;
    // 1.6.54 (§9.3): a fresh player brings a fresh surface, but that
    // is the tune's STARTING surface, not a teardown — deliberately NO
    // surface-change stamp here. Stamping it distrusted the first
    // restart of EVERY tune (it arrives milliseconds after creation)
    // and delayed every reveal by the settle window. The dangerous
    // event is a surface being destroyed and recreated DURING a tune
    // (surface-lost, or a rect send that moves the geometry) — those
    // stamp separately, and restarts after them are distrusted until
    // the surface settles.
    _wirePlayerSubscriptions(player);
    return player;
  }

  /// 1.6.60 F2/F3 — put the preview on its surface for the current
  /// engine, before the open. Texture: create the SurfaceProducer
  /// surface (initialises the core) and keep its id for the widget.
  /// TextureView: record the mode so the AndroidView's surface
  /// attaches when it appears. SurfaceView: return to the 1.6.59
  /// surface (a retune on a reused player may be coming off a
  /// Texture tune). A failed Texture creation falls back to the
  /// SurfaceView — the tune proceeds and the presentation block names
  /// the mode it actually got.
  Future<void> _preparePreviewSurface(Player player) async {
    if (player is! PlayerAndroid) return;
    final engine = _currentEngine;
    _previewTextureId = null;
    try {
      if (engine == MiniPlayerEngine.exoPlayerTexture) {
        _previewTextureId = await player.createPreviewTextureSurface();
        if (_previewTextureId == null) {
          appLogger.w(
            'LiveTvMiniPlayer: Texture surface creation failed for ${_channel?.displayName ?? '?'} '
            '(engine=exoPlayerTexture) — continuing on the SurfaceView',
          );
          await player.setPreviewSurfaceMode('surfaceView');
        }
      } else if (engine == MiniPlayerEngine.exoPlayerTextureView) {
        await player.setPreviewSurfaceMode('textureView');
      } else {
        await player.setPreviewSurfaceMode('surfaceView');
      }
    } catch (_) {
      // A failed surface swap keeps the current surface; the tune
      // proceeds on it and the presentation block names the mode.
    }
  }

  /// 1.6.60 F2/F3 — fullscreen handoff, surface half. Called by the
  /// guide AFTER [detachForFullscreen] and BEFORE the fullscreen
  /// screen mounts: the adopted player renders into the SurfaceView
  /// again, so fullscreen's Video + rect see the picture. The same
  /// player, same stream — a surface swap, never a re-tune. Takes
  /// the detached player because [detachForFullscreen] already
  /// cleared [_player].
  Future<void> prepareForFullscreen(Player player) async {
    if (player is PlayerAndroid) {
      await player.setPreviewSurfaceMode('surfaceView');
    }
  }

  /// 1.6.60 F2/F3 — the return half: after [readoptPlayer], put the
  /// preview back on its picked surface. The Texture surface is
  /// re-created (the old producer was released with the detach);
  /// the TextureView re-attaches when its AndroidView remounts.
  Future<void> restorePreviewSurface() async {
    final player = _player;
    if (player == null) return;
    await _preparePreviewSurface(player);
    _notify();
  }

  /// 1.6.60 F1 — the video widget for the current engine. The
  /// SurfaceView path keeps the hole-punch [Video] widget; the
  /// Texture path renders a normal Flutter [Texture]; the TextureView
  /// path hosts the native view in an [AndroidView]; fvp renders its
  /// MDK texture; libVLC renders its platform view through the
  /// `VlcPlayer` widget; GSY renders its native view through
  /// `CommonVideoPlayerView` (IJK kernel). A Texture tune whose surface
  /// failed to create falls back to the [Video] widget (the core is
  /// back on the SurfaceView — see [_preparePreviewSurface]).
  Widget buildPreviewVideo(BuildContext context, Player player) {
    final engine = _currentEngine;
    if (engine == MiniPlayerEngine.exoPlayerTexture) {
      final textureId = _previewTextureId;
      if (textureId != null) {
        return Texture(textureId: textureId);
      }
      return const ColoredBox(color: Colors.black);
    }
    if (engine == MiniPlayerEngine.exoPlayerTextureView) {
      return const AndroidView(
        viewType: 'com.plezy/exo_texture_view',
        layoutDirection: TextDirection.ltr,
      );
    }
    if (player is PlayerVlc) {
      // 1.6.60-test1: the VLC platform view, driven by the player's
      // controller notifier. Black until the first open creates the
      // controller — the first-frame latch, not a counter, is what
      // lifts the cover.
      return ValueListenableBuilder<VlcPlayerController?>(
        valueListenable: player.controllerListenable,
        builder: (context, controller, _) {
          if (controller != null) return VlcPlayer(controller: controller);
          return const ColoredBox(color: Colors.black);
        },
      );
    }
    if (player is PlayerGsy) {
      // 1.6.60-test1: the GSY native view (IJK kernel). Keyed by URL
      // so a retune mounts a fresh view — creationParams are only
      // read at view creation, so a new URL without a new view would
      // keep playing the old channel. Black until the first open
      // stores a source.
      return ValueListenableBuilder<GsySource?>(
        valueListenable: player.sourceListenable,
        builder: (context, source, _) {
          if (source == null) return const ColoredBox(color: Colors.black);
          return CommonVideoPlayerView(
            key: ValueKey<String>('gsy-${source.url}'),
            url: source.url,
            config: PlayerGsy.buildConfig(
              url: source.url,
              headers: source.headers,
              userAgent: source.userAgent,
            ),
            onPlatformViewCreated: player.attachGsyController,
          );
        },
      );
    }
    if (player is PlayerFvp) {
      // 1.6.60 F4: the MDK texture, driven by the player's stable
      // texture-id notifier. Black until the texture exists (prepare
      // has not produced one yet) — the first-frame latch, not a
      // counter, is what lifts the cover.
      return ValueListenableBuilder<int?>(
        valueListenable: player.textureIdListenable,
        builder: (context, textureId, _) {
          if (textureId != null) return Texture(textureId: textureId);
          return const ColoredBox(color: Colors.black);
        },
      );
    }
    return Video(
      player: player,
      hasFirstFrame: hasFirstFrame,
      onVideoRectSent: noteVideoRectSent,
    );
  }

  /// Wire the controller's stream subscriptions for [player] and
  /// register the coordinator shutdown (1.6.42: shared by
  /// [_ensurePlayer] and [readoptPlayer] — the fullscreen hand-back
  /// re-wires the same subscriptions onto the same player).
  void _wirePlayerSubscriptions(Player player) {
    PlaybackCoordinator.instance.registerVideoSession(shutdown: _coordinatorShutdown);
    _playingSubscription = player.streams.playing.listen((playing) {
      if (_isPlaying == playing) return;
      _isPlaying = playing;
      if (playing) {
        // A playing transition is another chance to notice a frame the
        // restart subscription could not have seen (build #15).
        _checkLatch();
        _armWatchdog();
      }
      _notify();
    });
    _bufferingSubscription = player.streams.buffering.listen((buffering) {
      if (_isBuffering == buffering) return;
      _isBuffering = buffering;
      _notify();
    });
    _errorSubscription = player.streams.error.listen((error) {
      _onPlayerError(
        _reasonForError(error),
        _classifyFailure(errorCause: error.cause),
      );
    });
    _fileLoadFailedSubscription = player.streams.fileLoadFailed.listen(
      (_) => _onPlayerError('file failed to load', _classifyFailure()),
    );
    // Build #17: the log stream carries the panel's HTTP answer (ffmpeg
    // logs `http: HTTP error <status>` before the end-file); mpv
    // collapses every status into the same "file failed to load", so
    // without this latch a catch-up 404 and a busy line look identical.
    _logSubscription = player.streams.log.listen(_onPlayerLog);
    // Build #15: subscribe the moment the player is created — BEFORE any
    // open() — so a restart fired during the open is caught. The build #13
    // Video-widget subscription mounted after open() returned and missed it.
    _playbackRestartSubscription = player.streams.playbackRestart.listen((_) async {
      // 1.6.42: the restart after a vo-format-rejected is mpv's vo
      // switch, not a rendered frame — the rebuild cannot complete on
      // live (force-seekable=no), so no frame ever follows it. Do not
      // reveal, do not cancel the open deadline: a dead tune must fail
      // visibly at the deadline instead of sitting black with audio.
      // 1.6.52 (a1): log whether this restart was trusted as a frame —
      // a distrusted restart must be visible, not silent.
      // 1.6.54 (§9.3): the distrust is now the full trust rule, not
      // just the rejection — a restart that arrives because the surface
      // just changed is a reconfiguration restart too (issue #38: 78 ms
      // after a surfaceChanged). It neither reveals nor cancels the
      // deadline; the settle re-check re-evaluates the latched frame
      // once the surface is stable, and the frame-count read can
      // trust it sooner when frames are actually presenting.
      // 1.6.58 F6: the trust decision is async — it re-reads the frame
      // count and the native msSinceSurfaceChange before deciding, so a
      // surface change Dart never heard about (#50) still distrusts.
      // Bounded at ~300 ms per read; on timeout it falls back to the
      // Dart-clock rule, never trusts on silence.
      _restartObserved = true;
      // 1.6.59 F3: on the ExoPlayer path a `playback-restart` is NOT
      // frame proof on its own — the core also emits it for audio-only
      // readiness (no video track). Trust only a counted rendered
      // frame; anything else distrusts and re-checks, and the open
      // deadline bounds the loop. The mpv trust rule below is untouched.
      if (_isExoPlayerPreview) {
        final rendered = await _renderedVideoFrames();
        if (rendered != null && rendered > 0) {
          appLogger.i(
            'LiveTvMiniPlayer: playback-restart trusted as first frame '
            '(exoplayer, generation $_surfaceGeneration, renderedFrames=$rendered)',
          );
          _trustedFrameSeen = true;
          _cancelOpenDeadline();
          _reveal(LiveTvMiniPlayerReveal.event);
        } else {
          appLogger.w(
            'LiveTvMiniPlayer: playback-restart distrusted (no rendered video frame yet, '
            'renderedFrames=${rendered ?? '?'}) '
            '(generation $_surfaceGeneration)',
          );
          _scheduleStabilityRecheck();
          _recordDiagnostic();
        }
        return;
      }
      final distrust = await _restartDistrustReasonAsync();
      if (distrust != null) {
        appLogger.w(
          'LiveTvMiniPlayer: playback-restart distrusted ($distrust) '
          '(generation $_surfaceGeneration, frameCount=${_lastFrameCount ?? '?'})',
        );
        _scheduleStabilityRecheck();
        _recordDiagnostic();
        return;
      }
      appLogger.i(
        'LiveTvMiniPlayer: playback-restart trusted as first frame '
        '(generation $_surfaceGeneration, frameCount=${_lastFrameCount ?? '?'})',
      );
      // A real first frame: the open-stall deadline is satisfied (Q-4).
      _trustedFrameSeen = true;
      _cancelOpenDeadline();
      _reveal(LiveTvMiniPlayerReveal.event);
    });
    // 1.6.52 (a2): the first `hwdec-current` value is the
    // first-video-packet signal — the decoder opened, so video packets
    // have arrived. Anchor the watchdog and the deadline on it.
    _hwdecSubscription = player.streams.hwdecCurrent.listen(_noteFirstVideoPacket);
    // 1.6.52 (a3/a8): surface loss reaches Dart as an event, so the
    // controller can retune instead of holding a stale "active".
    _surfaceLostSubscription = player.streams.surfaceLost.listen((_) => _onSurfaceLost());
    // 1.6.42: the plane's format rejection, ahead of the restart it
    // causes — the restart handler above consults this flag.
    _voFormatRejectedSubscription = player.streams.voFormatRejected.listen((_) {
      _voFormatRejectedForTune = true;
      // 1.6.46 M3: the reused player is stranded after a vo rejection —
      // the mpv vo-switch restart cannot complete on live, so no frame
      // ever follows it. Retry once on a FRESH player starting on the
      // GL vo, instead of reopening on the same core. Once per tune;
      // only while a tune is live (tuning or active), never after the
      // user stopped or the tune already failed.
      if (_voRetryAttemptedForTune) return;
      if (_status != LiveTvMiniPlayerStatus.tuning && _status != LiveTvMiniPlayerStatus.active) return;
      final channel = _channel;
      final multiServer = _lastMultiServer;
      if (channel == null || multiServer == null) return;
      _voRetryAttemptedForTune = true;
      unawaited(
        tune(
          channel: channel,
          multiServer: multiServer,
          catchUpStartEpoch: _catchUpStartEpoch,
          catchUpProgrammeTitle: _catchUpProgrammeTitle,
          forceGlVo: true,
          forceFreshPlayer: true,
        ),
      );
    });
  }

  /// Cancel the controller's stream subscriptions without touching the
  /// player itself (1.6.42: shared by [_disposePlayer], which then
  /// disposes the player, and [detachForFullscreen], which hands it
  /// away alive). Fire-and-forget: a broadcast subscription's cancel()
  /// future only resolves on the event queue, which never drains inside
  /// a widget test's fake async zone — awaiting it stalls teardown
  /// there (and buys nothing: event delivery stops at the cancel()
  /// call itself, so no listener can fire after this point).
  void _cancelPlayerSubscriptions() {
    unawaited(_playingSubscription?.cancel());
    unawaited(_bufferingSubscription?.cancel());
    unawaited(_errorSubscription?.cancel());
    unawaited(_fileLoadFailedSubscription?.cancel());
    unawaited(_playbackRestartSubscription?.cancel());
    unawaited(_hwdecSubscription?.cancel());
    unawaited(_surfaceLostSubscription?.cancel());
    unawaited(_voFormatRejectedSubscription?.cancel());
    unawaited(_logSubscription?.cancel());
    _playingSubscription = null;
    _bufferingSubscription = null;
    _errorSubscription = null;
    _fileLoadFailedSubscription = null;
    _playbackRestartSubscription = null;
    _hwdecSubscription = null;
    _surfaceLostSubscription = null;
    _voFormatRejectedSubscription = null;
    _logSubscription = null;
  }

  /// Latch the panel's HTTP answer for the current tune from the
  /// player's log stream (build #17). ffmpeg logs the status one
  /// warn-level line ahead of the error; the full player screen keeps
  /// the same latch (`_onPlayerLog`). Reset per tune, so a stale status
  /// from an earlier tune can never mislabel the next failure.
  void _onPlayerLog(PlayerLog log) {
    final status = PlayerError.httpStatusFromLog(log.text);
    if (status != null) _lastHttpStatus = status;
  }

  /// Classify a playback failure from the panel's answer (build #17).
  /// 458 is the busy line on any tune (the single slot is in use);
  /// 404 is a missing recording ONLY on a catch-up tune — a live 404
  /// is a dead stream, not a missing recording. Anything else, and
  /// anything with no HTTP status at all, stays generic: a network
  /// error, an auth failure, or a bad URL must never be reported as a
  /// missing recording. [errorCause] is the error event's cause tag
  /// (`server-http-404`), a fallback when the log line never arrived.
  LiveTvMiniPlayerFailureKind _classifyFailure({String? errorCause}) {
    final status = _lastHttpStatus ?? (errorCause == PlayerError.serverHttp404 ? 404 : null);
    if (status == 458) return LiveTvMiniPlayerFailureKind.lineBusy;
    if (status == 404 && _catchUpStartEpoch != null) {
      return LiveTvMiniPlayerFailureKind.missingRecording;
    }
    return LiveTvMiniPlayerFailureKind.generic;
  }

  /// A load/playback failure once a stream is up: the slot shows the
  /// failed card with a retry. Errors during a tune are handled by the
  /// tune itself (the open's catch), not here.
  void _onPlayerError([String? reason, LiveTvMiniPlayerFailureKind kind = LiveTvMiniPlayerFailureKind.generic]) {
    if (_status != LiveTvMiniPlayerStatus.active) return;
    _fail(reason, kind);
  }

  /// Short failure reason for the diagnostic from a player error (build
  /// #16). The cause tag wins when the backend set one (`server-http-404`
  /// names the failure outright); otherwise the message's first line,
  /// truncated, with any `://user:pass@` credentials stripped — a stream
  /// URL must never land in a readout the user might screenshot.
  static String _reasonForError(PlayerError error) {
    final cause = error.cause;
    if (cause != null && cause.isNotEmpty) return cause;
    var line = error.message.split('\n').first.trim();
    line = line.replaceAll(RegExp(r'://[^/\s]*@'), '://…@');
    if (line.length > 120) line = '${line.substring(0, 117)}…';
    return line.isEmpty ? 'player error' : line;
  }

  void _fail([String? reason, LiveTvMiniPlayerFailureKind kind = LiveTvMiniPlayerFailureKind.generic]) {
    // 1.6.52 (a1): the tune is over — restore the mpv log level so the
    // verbose tune window does not flood the log forever.
    unawaited(_setTuneLogLevel('warn'));
    // 1.6.45: the preview tune failed — name it, with the tune's
    // duration, so a dead preview names its step.
    MainThreadWatchdog.instance.note('preview-tune-failed');
    final tuneStartedAt = _tuneStartedAt;
    if (tuneStartedAt != null) {
      SlowOpLog.instance.record(
        'preview-tune',
        DateTime.now().difference(tuneStartedAt).inMilliseconds,
      );
    }
    _failureKind = kind;
    // Build #17: the diagnostic carries the missing-recording / line-busy
    // state distinctly from a generic load failure, naming the programme
    // and channel — "Could not start: file failed to load" told the owner
    // nothing about a catch-up that the panel simply has no recording for.
    _failReason = switch (kind) {
      LiveTvMiniPlayerFailureKind.missingRecording =>
        'no recording for ${_catchUpProgrammeTitle ?? 'this programme'} on ${_channel?.displayName ?? 'this channel'}',
      LiveTvMiniPlayerFailureKind.lineBusy => 'line busy: HTTP 458',
      LiveTvMiniPlayerFailureKind.generic => reason,
    };
    // 1.6.59 F7: every failure names itself in the submitted log — not
    // just the deadline path. Before this, only `_failOpenDeadline`
    // logged at the fail site; the other five call sites were silent
    // in the log and the reason survived only in memory (Settings →
    // IPTV). No behaviour change, no card-text change, no deadline
    // change — pure attribution, so the NEXT failure mode is
    // identifiable from the log alone.
    final tuneDurationMs = tuneStartedAt == null
        ? null
        : DateTime.now().difference(tuneStartedAt).inMilliseconds;
    appLogger.i(
      'LiveTvMiniPlayer: tune failed — ${_failReason ?? 'unknown'} (kind=$kind) '
      'for ${_channel?.displayName ?? '?'} '
      'after ${tuneDurationMs == null ? '?' : '${tuneDurationMs}ms'} '
      '(generation $_surfaceGeneration, restartObserved=$_restartObserved, '
      'rectSends=$_rectSendCountForTune, http=${_lastHttpStatus ?? '?'}, '
      'vo=${_voTarget ?? '?'}, decoder=${_decoderName ?? '?'})',
    );
    _status = LiveTvMiniPlayerStatus.failed;
    _isPlaying = false;
    _isBuffering = false;
    // Build #28: the stream stopped — background panel work may run again.
    IptvPlaybackActivity.instance.markIdle();
    final session = _session;
    _session = null;
    // Build #27: a tune the panel answered with an HTTP status is a
    // refusal — record it so it shows in Settings → IPTV → Connection
    // refusals. Only when the session carried a User-Agent: IPTV
    // sessions do (build #22); Plex/Jellyfin sessions return the
    // default Accept-Language-only headers, so their failures are not
    // panel refusals and are never recorded. Fire-and-forget: the log
    // write must never hold up the failed card. The connection id is
    // not held here — the channel name in the action identifies the
    // tune (the owner has one Trex line).
    final httpStatus = _lastHttpStatus;
    final userAgent = session?.streamHeaders['User-Agent'];
    if (httpStatus != null && userAgent != null && userAgent.isNotEmpty) {
      final channelName = _channel?.displayName ?? 'live channel';
      final action = _catchUpStartEpoch != null ? 'timeshift: $channelName' : 'live: $channelName';
      unawaited(
        IptvRefusalLog.instance.record(
          IptvRefusalEntry(
            timestamp: DateTime.now(),
            action: action,
            statusCode: httpStatus,
            failureKind: 'http',
            userAgent: userAgent,
          ),
        ),
      );
    }
    if (session != null) unawaited(session.discard());
    // Record the tune as failed (reveal: none) before the player goes.
    _firstFrameWatchdog?.cancel();
    _firstFrameWatchdog = null;
    _cancelOpenDeadline();
    _cancelStabilityRecheck();
    _recordDiagnostic();
    // The tune ended — clear the start so a later failure cannot be
    // timed against this tune.
    _tuneStartedAt = null;
    // The failed card replaces the video: release the player so a stale
    // stream does not keep playing behind it.
    unawaited(_disposePlayer());
    _notify();
  }

  Future<void> _releasePlayerAndSession() async {
    final session = _session;
    _session = null;
    _detachedSession = null;
    if (session != null) unawaited(session.discard());
    await _disposePlayer();
  }

  Future<void> _disposePlayer() async {
    final player = _player;
    _player = null;
    _playerEngine = null;
    if (player == null) return;
    _cancelPlayerSubscriptions();
    _firstFrameWatchdog?.cancel();
    _firstFrameWatchdog = null;
    _cancelOpenDeadline();
    _cancelPresentationSamples();
    _cancelStabilityRecheck();
    _cancelBackgroundStopTimer();
    _backgrounded = false;
    _wasPlayingBeforeBackground = false;
    // 1.6.60 F2: the Texture surface is owned by the plugin's
    // SurfaceProducer, not by the core — release it with the player
    // or it leaks across tunes. The core itself drops the reference
    // on dispose; the producer is released here.
    if (player is PlayerAndroid) {
      try {
        await player.releasePreviewTextureSurface();
      } catch (_) {
        // Dispose must not throw out of the stop paths.
      }
    }
    _previewTextureId = null;
    // 1.6.42: the player is gone, so a later rejection can never belong
    // to this tune — release the memo key with it (the fullscreen sets
    // its own key at open; see live_tv.dart).
    DecoderFailureMemo.currentChannelKey = null;
    PlaybackCoordinator.instance.unregisterVideoSession(_coordinatorShutdown);
    try {
      await player.dispose();
    } catch (_) {
      // Dispose must not throw out of the stop paths.
    }
  }

  @override
  Future<void> dispose() async {
    _generation++;
    _disposed = true;
    WidgetsBinding.instance.removeObserver(this);
    _firstFrameWatchdog?.cancel();
    _firstFrameWatchdog = null;
    _cancelOpenDeadline();
    _cancelPresentationSamples();
    _cancelStabilityRecheck();
    _cancelBackgroundStopTimer();
    _backgrounded = false;
    _wasPlayingBeforeBackground = false;
    // Build #28: the stream stopped — background panel work may run again.
    IptvPlaybackActivity.instance.markIdle();
    await _releasePlayerAndSession();
    hasFirstFrame.dispose();
    super.dispose();
  }
}

/// The mini-player slot itself (build #12): 16:9 video on top, channel +
/// programme info and controls below it, sitting above the guide in the
/// portrait guide column — video and guide visible at the same time, like
/// the Plex reference.
///
/// Hidden entirely while [LiveTvMiniPlayerStatus.idle]; a stopped card
/// while [LiveTvMiniPlayerStatus.stopped] (fullscreen return); a retry
/// card while [LiveTvMiniPlayerStatus.failed].
class LiveTvMiniPlayer extends StatelessWidget {
  const LiveTvMiniPlayer({
    super.key,
    required this.controller,
    required this.nowPlayingTitle,
    required this.onFullscreen,
    required this.onResume,
    this.onWatchLive,
    this.videoBuilder,
  });

  final LiveTvMiniPlayerController controller;

  /// Title of the programme currently airing on the tuned channel, from
  /// the guide's EPG (null while the guide has none).
  final String? nowPlayingTitle;

  /// Fullscreen handoff: the guide stops the mini-player, then opens the
  /// full player for the tuned channel.
  final VoidCallback onFullscreen;

  /// Retry (failed card) / resume (stopped card): re-tunes the last
  /// channel. The guide supplies the provider.
  final Future<void> Function() onResume;

  /// Watch live (build #17): the missing-recording card's one action —
  /// re-tunes the last channel live, without the catch-up epoch. The
  /// guide supplies it; null falls back to [onResume].
  final Future<void> Function()? onWatchLive;

  /// Builds the video surface for [player]. Defaults to the real [Video]
  /// widget; tests inject a placeholder so no native surface is created.
  final Widget Function(BuildContext context, Player player)? videoBuilder;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final status = controller.status;
        if (status == LiveTvMiniPlayerStatus.idle) return const SizedBox.shrink();
        final channel = controller.channel;
        if (channel == null) return const SizedBox.shrink();
        final theme = Theme.of(context);
        final isStopped = status == LiveTvMiniPlayerStatus.stopped;
        final isFailed = status == LiveTvMiniPlayerStatus.failed;
        final isTuning = status == LiveTvMiniPlayerStatus.tuning;
        final nowPlaying = nowPlayingTitle;
        // Build #17: NO opaque color on this container. On v2.25.12 it
        // was black, and the native surface below the Flutter view can
        // only show through transparent Flutter pixels — so the Video's
        // own transparent hole revealed this black, not the video, on
        // every tune. Black survives only where it is a fallback: the
        // stopped card (no player) and the failed overlay below.
        return Container(
          key: const Key('live-tv-mini-player'),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AspectRatio(
                aspectRatio: 16 / 9,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (isStopped)
                      ColoredBox(
                        color: Colors.black,
                        child: Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                key: const Key('mini-player-resume'),
                                tooltip: t.common.play,
                                iconSize: 48,
                                onPressed: () => unawaited(onResume()),
                                icon: const Icon(Icons.play_arrow, color: Colors.white),
                              ),
                              Text(
                                channel.displayName,
                                style: theme.textTheme.titleMedium?.copyWith(color: Colors.white),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                      )
                    else if (controller.player != null)
                      // Build #15: the Video cover is driven by the
                      // controller-owned hasFirstFrame notifier (subscribed
                      // at player creation) plus the rect-sent callback for
                      // the diagnostic — not by Video's own late
                      // subscription, which missed the restart on the phone.
                      // 1.6.60 F1: the video widget itself is engine-aware
                      // (Texture / TextureView / fvp / SurfaceView) — see
                      // [LiveTvMiniPlayerController.buildPreviewVideo].
                      (videoBuilder ??
                          ((context, player) => controller.buildPreviewVideo(context, player)))(
                        context,
                        controller.player!,
                      )
                    else
                      const ColoredBox(color: Colors.black),
                    if ((isTuning || controller.isBuffering) && !isFailed)
                      const Center(child: CircularProgressIndicator(color: Colors.white)),
                    if (isFailed)
                      ColoredBox(
                        color: Colors.black.withValues(alpha: 0.7),
                        child: Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.error_outline, color: Colors.white, size: 32),
                              const SizedBox(height: 8),
                              // Build #17: the failure kind decides the
                              // card. A missing recording names the
                              // programme and channel and offers Watch
                              // live — never a retry (the panel already
                              // answered) and never the generic "Could not
                              // start". A busy line offers Retry.
                              Text(
                                switch (controller.failureKind) {
                                  LiveTvMiniPlayerFailureKind.missingRecording =>
                                    controller.catchUpProgrammeTitle != null
                                        ? t.iptv.miniPlayerMissingRecording(
                                            programme: controller.catchUpProgrammeTitle!,
                                            channel: channel.displayName,
                                          )
                                        : t.iptv.miniPlayerMissingRecordingNoProgramme(
                                            channel: channel.displayName,
                                          ),
                                  LiveTvMiniPlayerFailureKind.lineBusy => t.iptv.miniPlayerLineBusy,
                                  LiveTvMiniPlayerFailureKind.generic => t.liveTv.failedToStartChannel,
                                },
                                style: theme.textTheme.bodyMedium?.copyWith(color: Colors.white),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 8),
                              if (controller.failureKind == LiveTvMiniPlayerFailureKind.missingRecording &&
                                  onWatchLive != null)
                                TextButton(
                                  key: const Key('mini-player-watch-live'),
                                  onPressed: () => unawaited(onWatchLive!()),
                                  child: Text(t.iptv.miniPlayerWatchLive),
                                )
                              else
                                TextButton(
                                  key: const Key('mini-player-retry'),
                                  onPressed: () => unawaited(onResume()),
                                  child: Text(t.common.retry),
                                ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Container(
                color: theme.colorScheme.surface,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            channel.displayName,
                            style: theme.textTheme.titleSmall,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          if (nowPlaying != null)
                            Text(
                              nowPlaying,
                              style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                        ],
                      ),
                    ),
                    IconButton(
                      key: const Key('mini-player-play-pause'),
                      tooltip: isStopped || !controller.isPlaying ? t.common.play : t.common.pause,
                      onPressed: isStopped || isFailed
                          ? () => unawaited(onResume())
                          : () => unawaited(controller.togglePlayPause()),
                      icon: Icon(isStopped || !controller.isPlaying ? Icons.play_arrow : Icons.pause),
                    ),
                    if (!isStopped && !isFailed)
                      IconButton(
                        key: const Key('mini-player-mute'),
                        tooltip: controller.isMuted ? t.videoControls.unmuteButton : t.common.mute,
                        onPressed: () => unawaited(controller.toggleMute()),
                        icon: Icon(controller.isMuted ? Icons.volume_off : Icons.volume_up),
                      ),
                    if (!isStopped && !isFailed)
                      IconButton(
                        key: const Key('mini-player-fullscreen'),
                        tooltip: t.common.fullscreen,
                        onPressed: onFullscreen,
                        icon: const Icon(Icons.fullscreen),
                      ),
                    IconButton(
                      key: const Key('mini-player-close'),
                      tooltip: t.common.close,
                      onPressed: () => unawaited(controller.stop()),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
