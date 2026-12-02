/// The native video-output status for one player (1.6.54 §9.4).
///
/// The 1.6.52 readiness signal (`hasReadyVideoOutput()`) only measured
/// surface attachment — it read `true` in the same second the video
/// output rejected the format (issue #38, 08:46:03.050 rejection vs
/// 08:46:03.089 "ready at open: true"). The full predicate also requires:
/// no outstanding format rejection for the tune, the attached surface is
/// the current surface generation, and no rectangle change /
/// `surfaceChanged` within the last ~500 ms. The native side reports the
/// whole predicate plus the raw fields, so the Dart gate can say WHICH
/// clause failed instead of only that something did.
///
/// A backend with no readiness signal reports [unknown] — callers treat
/// that as "proceed as before", never as a reason to stall.
class VideoOutputStatus {
  const VideoOutputStatus({
    required this.ready,
    required this.hasAttachedRealSurface,
    required this.attachedSurfaceGeneration,
    required this.currentSurfaceGeneration,
    required this.videoOutputRestoring,
    required this.formatRejected,
    required this.msSinceSurfaceChange,
    required this.osdVisible,
  });

  /// No signal (non-mpv backend, or the channel predates the call).
  /// Ready by default: the caller proceeds exactly as before.
  const VideoOutputStatus.unknown()
    : ready = true,
      hasAttachedRealSurface = false,
      attachedSurfaceGeneration = -1,
      currentSurfaceGeneration = -1,
      videoOutputRestoring = false,
      formatRejected = false,
      msSinceSurfaceChange = -1,
      osdVisible = null;

  /// Parse the map the native `videoOutputStatus` method returns.
  /// Missing keys read as "no signal for that clause" — a status that
  /// cannot name a clause must never claim a failure it cannot prove.
  factory VideoOutputStatus.fromMap(Map<Object?, Object?> map) {
    int intField(String key, int fallback) {
      final value = map[key];
      if (value is num) return value.toInt();
      return fallback;
    }

    bool boolField(String key, bool fallback) {
      final value = map[key];
      if (value is bool) return value;
      return fallback;
    }

    final osd = map['osdVisible'];
    return VideoOutputStatus(
      ready: boolField('ready', true),
      hasAttachedRealSurface: boolField('hasAttachedRealSurface', false),
      attachedSurfaceGeneration: intField('attachedSurfaceGeneration', -1),
      currentSurfaceGeneration: intField('currentSurfaceGeneration', -1),
      videoOutputRestoring: boolField('videoOutputRestoring', false),
      formatRejected: boolField('formatRejected', false),
      msSinceSurfaceChange: intField('msSinceSurfaceChange', -1),
      osdVisible: osd is bool ? osd : null,
    );
  }

  /// The full predicate, as the native side computed it.
  final bool ready;

  /// A real surface is attached (not a placeholder).
  final bool hasAttachedRealSurface;

  /// The surface generation the video output is attached to (-1: none).
  final int attachedSurfaceGeneration;

  /// The current surface generation (-1: none yet).
  final int currentSurfaceGeneration;

  /// The output is restoring after a surface loss / resize.
  final bool videoOutputRestoring;

  /// A format rejection is outstanding for this file.
  final bool formatRejected;

  /// Milliseconds since the last rectangle change / `surfaceChanged`
  /// (-1: never recorded — e.g. no surface yet).
  final int msSinceSurfaceChange;

  /// Whether the OSD/subtitle plane is visible (null: no OSD surface,
  /// or the backend has none to report).
  final bool? osdVisible;

  /// How long a surface must be untouched before it counts as settled
  /// — the same 500 ms the native predicate uses.
  static const int surfaceSettleMs = 500;

  /// The clause that fails, or null when nothing in the fields fails.
  /// The gate logs this on timeout so a tune that opened against an
  /// unsettled surface names the reason instead of only saying "not
  /// ready". Clauses are checked in the order a reader would triage
  /// them: rejection first (the output cannot display the stream),
  /// then the surface itself, then its stability. A ready status —
  /// including [unknown], which reports ready — blocks nothing.
  String? get blockingReason {
    if (ready) return null;
    if (formatRejected) return 'format-rejected';
    if (!hasAttachedRealSurface) return 'no-surface';
    if (videoOutputRestoring) return 'restoring';
    if (attachedSurfaceGeneration >= 0 &&
        currentSurfaceGeneration >= 0 &&
        attachedSurfaceGeneration != currentSurfaceGeneration) {
      return 'surface-generation';
    }
    if (msSinceSurfaceChange >= 0 && msSinceSurfaceChange < surfaceSettleMs) {
      return 'surface-unstable (${msSinceSurfaceChange}ms)';
    }
    return null;
  }

  /// One-line summary for the submitted log (reveal / deadline / open).
  String describe() {
    final osd = osdVisible == null ? '?' : (osdVisible! ? 'visible' : 'gone');
    return 'ready=$ready osd=$osd attachedGen=$attachedSurfaceGeneration '
        'currentGen=$currentSurfaceGeneration restoring=$videoOutputRestoring '
        'formatRejected=$formatRejected msSinceSurfaceChange=$msSinceSurfaceChange';
  }
}
