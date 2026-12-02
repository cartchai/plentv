import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'models.dart';
import 'player/player.dart';
import 'player/video_rect_support.dart';

/// Video widget for displaying player output.
///
/// This widget displays the video output from a [Player] instance
/// and optionally overlays custom controls.
///
/// Example usage:
/// ```dart
/// final player = Player();
///
/// Video(
///   player: player,
///   controls: (context) => MyCustomControls(),
/// )
/// ```
class Video extends StatefulWidget {
  final Player player;
  final Widget Function(BuildContext context)? controls;
  final Color backgroundColor;
  final ValueListenable<bool>? hasFirstFrame;

  /// Called once, the first time the native video rect is sent
  /// successfully (build #15 — feeds the mini-player diagnostic: a
  /// revealed cover with no rect sent means the plane was never
  /// positioned). [rect] is the exact "left,top,right,bottom@dpr" the
  /// native plane received (build #17), so the diagnostic proves the
  /// rect equals the laid-out hole.
  ///
  /// 1.6.52 (a3): also called again on a retune resend (see
  /// [requestRectResend]) — the controller creates a fresh rect
  /// completer per tune, so it needs the callback per tune, not once
  /// per widget lifetime.
  final void Function(String rect)? onVideoRectSent;

  /// 1.6.52 (a3): ask the [Video] for [player] to re-send its rect on
  /// the next layout pass, even when the geometry is unchanged. The
  /// rect cache short-circuits identical geometry (correct for layout,
  /// wrong for a retune: the controller's fresh completer then waits
  /// the full 500 ms for a rect that will never come). The widget
  /// clears the cache for this player once, re-sends, and the callback
  /// fires again so the waiting tune completes from the last-known-good
  /// geometry.
  static final Set<Player> _resendRequested = <Player>{};

  static void requestRectResend(Player player) {
    _resendRequested.add(player);
  }

  /// 1.6.54 (§9.2): the players whose [Video] is currently mounted, so a
  /// caller waiting on a rect can tell "the widget is not mounted" from
  /// "mounted, geometry unchanged". The 1.6.52 rect wait could only guess
  /// from whether a rect was ever sent — a first tune whose layout had
  /// not landed yet misread as not-mounted.
  static final Set<Player> _mountedPlayers = <Player>{};

  static bool isMountedFor(Player player) => _mountedPlayers.contains(player);

  const Video({
    super.key,
    required this.player,
    this.controls,
    this.backgroundColor = Colors.black,
    this.hasFirstFrame,
    this.onVideoRectSent,
  });

  @override
  State<Video> createState() => _VideoState();
}

class _VideoState extends State<Video> {
  // 1.6.54 (§9.2): before the first frame has presented, a sub-threshold
  // rectangle change must not re-send the rect. Resizing the container
  // destroys and recreates the SurfaceView surface — issue #38 proved a
  // 2-px shift 11 ms after the trusted restart tore down the surface the
  // frame had just presented to. The freeze holds until a frame
  // presents; after that, layout changes track the hole as before.
  // The threshold is per edge, against the last SENT rect, so cumulative
  // drift past it still re-sends (a slow slide must not strand the
  // picture off the hole).
  static const int _preFirstFrameRectTolerancePx = 4;
  // The integer physical bounds last handed to the native side, and the scale
  // that went with them. Cached as what was *sent*, not as the logical rect it
  // was derived from, because the rounding in _updateVideoRect is what decides
  // whether a layout change is visible to the plane at all.
  bool _hasSentRect = false;
  int _sentLeft = 0;
  int _sentTop = 0;
  int _sentRight = 0;
  int _sentBottom = 0;
  double _sentDevicePixelRatio = 0;
  bool _hasFirstFrame = false;
  StreamSubscription<void>? _playbackRestartSubscription;

  @override
  void initState() {
    super.initState();
    Video._mountedPlayers.add(widget.player);
    // The player's latched state is the source of truth at mount (build
    // #13): without an external notifier the first frame is learned from
    // the playbackRestart broadcast, and an event fired BEFORE this
    // widget subscribed is missed forever — the Live TV mini-player
    // inserts its Video only after tune() awaits open(), so the restart
    // that fires during open() is missed and the black cover stays up
    // while audio plays. The player latches hasRenderedFrame when the
    // restart is processed, so reading it here catches the already-
    // rendered case; the subscription below still catches a restart
    // that arrives after mount.
    _hasFirstFrame = widget.hasFirstFrame?.value ?? widget.player.state.hasRenderedFrame;
    widget.hasFirstFrame?.addListener(_syncExternalFirstFrame);
    _listenForPlaybackRestart();
  }

  @override
  void didUpdateWidget(covariant Video oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.hasFirstFrame != widget.hasFirstFrame) {
      oldWidget.hasFirstFrame?.removeListener(_syncExternalFirstFrame);
      widget.hasFirstFrame?.addListener(_syncExternalFirstFrame);
      _listenForPlaybackRestart();
      _syncExternalFirstFrame();
    }
    if (oldWidget.player != widget.player) {
      Video._mountedPlayers.remove(oldWidget.player);
      Video._mountedPlayers.add(widget.player);
      _listenForPlaybackRestart();
      _syncExternalFirstFrame();
      // A replacement player may already have rendered (same missed-
      // event shape as mount): read its latched state too.
      if (widget.hasFirstFrame == null) {
        _setHasFirstFrame(widget.player.state.hasRenderedFrame);
      }
      // The cache describes the old player's native surface. Keeping it would
      // let the next frame short-circuit as "geometry unchanged", and the
      // replacement surface stays sizeless — invisible, with no Texture
      // fallback left to cover for it.
      _hasSentRect = false;
    }
  }

  @override
  void dispose() {
    Video._mountedPlayers.remove(widget.player);
    widget.hasFirstFrame?.removeListener(_syncExternalFirstFrame);
    _playbackRestartSubscription?.cancel();
    super.dispose();
  }

  /// Without an external notifier the first playback-restart reveals the
  /// surface. With one, the owner decides: the player screen holds the first
  /// frame behind its loading UI while it negotiates the display mode from
  /// that frame, and revealing on the restart would show the frame frozen
  /// through the HDMI blank.
  void _listenForPlaybackRestart() {
    _playbackRestartSubscription?.cancel();
    _playbackRestartSubscription = null;
    if (widget.hasFirstFrame != null) return;
    _playbackRestartSubscription = widget.player.streams.playbackRestart.listen((_) {
      _setHasFirstFrame(true);
    });
  }

  void _syncExternalFirstFrame() {
    final external = widget.hasFirstFrame;
    if (external == null) return;
    _setHasFirstFrame(external.value);
  }

  void _setHasFirstFrame(bool value) {
    if (_hasFirstFrame == value || !mounted) return;
    setState(() => _hasFirstFrame = value);
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: _hasFirstFrame ? Colors.transparent : widget.backgroundColor,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Video rendering area
          _buildVideoSurface(),

          // Controls overlay
          if (widget.controls != null) widget.controls!(context),
        ],
      ),
    );
  }

  Widget _buildVideoSurface() {
    if (widget.player is VideoRectSupport) {
      return LayoutBuilder(
        builder: (context, constraints) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _updateVideoRect(context, constraints);
          });
          return const SizedBox.expand();
        },
      );
    }
    return const SizedBox.expand();
  }

  void _updateVideoRect(BuildContext context, BoxConstraints _) {
    final renderBox = context.findRenderObject() as RenderBox?;
    if (renderBox == null || !renderBox.hasSize) return;

    final position = renderBox.localToGlobal(Offset.zero);
    final size = renderBox.size;
    final dpr = MediaQuery.devicePixelRatioOf(context);

    // Rounded outward, the same way the native SetRect biases: it floors the
    // position and rounds the buffer size up so the plane always covers at
    // least the region Flutter cut out for it. Truncating the far edges here
    // would undo that a layer earlier - at a fractional layout position the
    // plane comes up a physical pixel short and the desktop shows through the
    // seam, where the point of the plane is that the seam is black. Ceil and
    // floor are identity on an already-integral value, so an integral layout
    // sends exactly the numbers it sent before.
    final left = (position.dx * dpr).floor();
    final top = (position.dy * dpr).floor();
    final right = ((position.dx + size.width) * dpr).ceil();
    final bottom = ((position.dy + size.height) * dpr).ceil();

    // Keyed on the four integers actually sent rather than on a logical-pixel
    // tolerance. A sub-logical-pixel move is a real move at scale 2 or 3 -
    // worth up to three physical pixels of stale placement - while anything too
    // small to change one of these numbers cannot reach the plane at all and is
    // not worth the channel round-trip.
    //
    // The scale is part of what the native side is being told, so it has to be
    // part of what decides whether to tell it. Moving a window between a
    // scale-1 and a scale-2 output can leave all four bounds identical while
    // devicePixelRatio changes, and dropping that call leaves the native
    // surface at the old buffer resolution: soft at half resolution after
    // docking to a HiDPI output, overdrawn at double after undocking. The Steam
    // Deck's dock is exactly this.
    // 1.6.52 (a3): a retune asked for a re-send (the controller's fresh
    // completer cannot be satisfied from the cache). Clear the cache
    // once so this pass re-sends the last-known-good geometry instead
    // of short-circuiting on it.
    if (Video._resendRequested.remove(widget.player)) {
      _hasSentRect = false;
    }
    if (_hasSentRect &&
        _sentLeft == left &&
        _sentTop == top &&
        _sentRight == right &&
        _sentBottom == bottom &&
        _sentDevicePixelRatio == dpr) {
      return;
    }
    // 1.6.54 (§9.2): freeze the rect until the first frame presents.
    // A sub-threshold move is layout settling, not a real move — and
    // every re-send resizes the container and destroys the surface.
    // The sent-rect cache is deliberately NOT updated here: the next
    // layout pass re-measures against what was actually sent, so drift
    // that accumulates past the threshold still re-sends. A device
    // pixel ratio change is a real change (new buffer resolution) and
    // always sends. The first send is unaffected: nothing was sent yet.
    if (_hasSentRect &&
        !_hasFirstFrame &&
        _sentDevicePixelRatio == dpr &&
        (left - _sentLeft).abs() <= _preFirstFrameRectTolerancePx &&
        (top - _sentTop).abs() <= _preFirstFrameRectTolerancePx &&
        (right - _sentRight).abs() <= _preFirstFrameRectTolerancePx &&
        (bottom - _sentBottom).abs() <= _preFirstFrameRectTolerancePx) {
      return;
    }

    _hasSentRect = true;
    _sentLeft = left;
    _sentTop = top;
    _sentRight = right;
    _sentBottom = bottom;
    _sentDevicePixelRatio = dpr;

    final player = widget.player as VideoRectSupport;
    player
        .setVideoRect(left: left, top: top, right: right, bottom: bottom, devicePixelRatio: dpr)
        .then((_) {
          // First successful rect: the native plane now knows where to
          // draw (build #15 — the mini-player diagnostic reads this).
          // 1.6.52 (a3): the callback fires on every successful send,
          // not only the first — a retune's fresh completer needs it
          // again. The controller guards against completing an
          // already-completed completer.
          if (mounted) {
            widget.onVideoRectSent?.call('$left,$top,$right,$bottom@$dpr');
          }
        })
        .catchError((Object e) {
          // Geometry is the only thing that makes the native surface visible,
          // so a rejected rect is a black video area, not a cosmetic glitch.
          // Post-frame callbacks have nobody to rethrow to, so route it to the
          // player's error stream rather than leaving an unhandled async error.
          //
          // Drop the sent-rect cache too: it was recorded before the call
          // resolved, and keeping it would short-circuit every later identical
          // layout pass, freezing the failure in place. Cleared, the next layout
          // or resize retries for free.
          if (mounted &&
              _sentLeft == left &&
              _sentTop == top &&
              _sentRight == right &&
              _sentBottom == bottom &&
              _sentDevicePixelRatio == dpr) {
            _hasSentRect = false;
          }
          if (!player.errorController.isClosed) {
            player.errorController.add(PlayerError('Failed to set video rect: $e'));
          }
        });
  }
}
