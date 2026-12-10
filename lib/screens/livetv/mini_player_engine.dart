import '../../services/device_performance.dart';
import '../../services/settings_service.dart';

/// 1.6.60 — the mini-player engine picker.
///
/// Every method the Live TV preview can play on, and the rendering path
/// each one uses. The picker lists EXACTLY [builtEngines] — no entry
/// for a method that was dropped or never built (libVLC, GSY, mpv
/// TextureView). The default is [exoPlayerSurface]: the current 1.6.59
/// behaviour, so nothing changes until the user switches.
///
/// Rendering paths (Track C taxonomy):
/// - A: below-window SurfaceView + hole punch — proven failing twice
///   (mpv #52/#55, ExoPlayer #56).
/// - B: Flutter Texture / SurfaceProducer — composited inside Flutter,
///   no hole, no Z-order planes.
/// - C: hybrid-composition platform view — engine-managed Z-order,
///   no manual hole punch.
enum MiniPlayerEngine {
  /// ExoPlayer into the below-window SurfaceView (1.6.59 behaviour).
  /// Path A. Default. Seamless handoff (surface swap, no re-tune).
  exoPlayerSurface(
    id: 'exoPlayerSurface',
    label: 'ExoPlayer (SurfaceView)',
    path: 'surface-view',
    coldHandoff: false,
  ),

  /// ExoPlayer into a Flutter Texture (SurfaceProducer). Path B.
  /// Same proved engine, decode, proxy and headers as #56 — only the
  /// output surface changes. Seamless handoff (surface swap).
  exoPlayerTexture(
    id: 'exoPlayerTexture',
    label: 'ExoPlayer (Flutter Texture)',
    path: 'flutter-texture',
    coldHandoff: false,
  ),

  /// ExoPlayer into a TextureView inside an AndroidView (PlayerView
  /// shape, surface_type="texture_view"). Path C. Same proved engine.
  /// Seamless handoff (surface swap).
  exoPlayerTextureView(
    id: 'exoPlayerTextureView',
    label: 'ExoPlayer (TextureView)',
    path: 'texture-view',
    coldHandoff: false,
  ),

  /// fvp 0.39.1 (libmdk) behind a PlayerBase-compatible wrapper.
  /// Path B (Flutter Texture via video_player). Cold handoff:
  /// fullscreen re-tunes on the mpv/ExoPlayer path — stated, not
  /// hidden. Skipped on API 36+ (mdk-sdk #365 still open, see
  /// [MiniPlayerEngineResolver]).
  fvp(
    id: 'fvp',
    label: 'fvp (libmdk)',
    path: 'flutter-texture',
    coldHandoff: true,
  ),

  /// libVLC via a forked/vendored vlc_player (minSdk 29 -> 24).
  /// NOT built in 1.6.60 — no picker entry. See the ship report.
  vlc(
    id: 'vlc',
    label: 'libVLC',
    path: 'platform-view',
    coldHandoff: true,
  ),

  /// GSY via kinetic_player 3.0.0, IJK kernel only. NOT built in
  /// 1.6.60 — no picker entry. See the ship report.
  gsy(
    id: 'gsy',
    label: 'GSY (IJK kernel)',
    path: 'platform-view',
    coldHandoff: true,
  ),

  /// mpv TextureView. Probe-gated (Track B §6) and the probe is
  /// device-only — no picker entry until it passes on device.
  mpvTexture(
    id: 'mpvTexture',
    label: 'mpv (TextureView)',
    path: 'flutter-texture',
    coldHandoff: false,
  );

  const MiniPlayerEngine({
    required this.id,
    required this.label,
    required this.path,
    required this.coldHandoff,
  });

  /// The persisted id (the SettingsService pref value).
  final String id;

  /// The picker row label, verbatim.
  final String label;

  /// The rendering path id, for the F-P0 presentation log block.
  final String path;

  /// True when fullscreen cannot adopt this engine's player and must
  /// re-tune cold. The picker and the log both name it.
  final bool coldHandoff;

  /// The engines actually built in this release, in picker order.
  /// The picker lists exactly these — no more, no fewer.
  static const List<MiniPlayerEngine> builtEngines = [
    exoPlayerSurface,
    exoPlayerTexture,
    exoPlayerTextureView,
    fvp,
  ];

  /// The default: the current 1.6.59 behaviour.
  static const MiniPlayerEngine defaultEngine = exoPlayerSurface;

  /// Parse a persisted id; unknown ids clamp to the default (a
  /// dropped engine's stored value must never strand the preview).
  static MiniPlayerEngine fromId(String? id) {
    for (final engine in MiniPlayerEngine.values) {
      if (engine.id == id) return engine;
    }
    return defaultEngine;
  }

  /// Whether this engine renders through the ExoPlayer core (all
  /// three ExoPlayer surface variants share one player).
  bool get isExoPlayer =>
      this == exoPlayerSurface || this == exoPlayerTexture || this == exoPlayerTextureView;

  /// Whether this engine needs a Flutter Texture widget in the slot
  /// instead of the hole-punch [Video] widget.
  bool get usesFlutterTexture => this == exoPlayerTexture || this == fvp;

  /// Whether this engine needs an AndroidView-hosted TextureView.
  bool get usesTextureView => this == exoPlayerTextureView;

  /// Whether this engine needs the native video rect at all. Only
  /// the SurfaceView path drives a container rect; Texture and
  /// TextureView scale with the Flutter layout, so the tune must not
  /// wait 500 ms for a rect that will never come.
  bool get needsVideoRect => this == exoPlayerSurface;
}

/// What the resolver decided for the next tune, and why. The
/// fvp-on-API-36 fallback is VISIBLE: the log line and the tune
/// diagnostic both name it, so a phone tune that lands on ExoPlayer
/// is never mistaken for a picker bug.
class ResolvedMiniPlayerEngine {
  const ResolvedMiniPlayerEngine({
    required this.engine,
    this.fvpSkippedForApi36 = false,
    this.skipReason,
  });

  final MiniPlayerEngine engine;

  /// True when fvp was selected but skipped for the API-36 rule.
  final bool fvpSkippedForApi36;

  /// The human-readable reason when a skip happened, else null.
  final String? skipReason;
}

/// 1.6.60 F4 — resolves the picked engine for this device.
///
/// mdk-sdk issue #365 (re-checked 2026-12-10, still OPEN): libmdk
/// crashes natively (SIGSEGV/SIGABRT/SIGBUS in
/// libmedia_codeclist_capabilities.so) while probing decoders on
/// Android 16 / API 36 — at player init, before any frame, on
/// Samsung One UI 8 devices including the Z Fold5/6 line. The
/// `os.api=35` workaround is confirmed ineffective. The reporter's
/// workaround is to skip fvp entirely on API 36+.
///
/// The user's phone is a Z Fold 7: launched on Android 16 (API 36),
/// now on Android 17 (API 37) — so fvp NEVER runs on the phone in
/// this build; it falls back visibly to ExoPlayer (SurfaceView).
/// The Streamer (API 34) and the Fire Stick 4K Max (API 28) keep
/// fvp. Never a crash at init, never a silent fallback.
class MiniPlayerEngineResolver {
  /// Resolve [selected] for a device at [sdkInt] (null = unknown:
  /// detection has not run yet — fvp stands, the player-level guard
  /// in PlayerFvp re-checks before creating the MDK player).
  static ResolvedMiniPlayerEngine effectiveEngine({
    required MiniPlayerEngine selected,
    required int? sdkInt,
  }) {
    if (selected == MiniPlayerEngine.fvp && sdkInt != null && sdkInt >= 36) {
      return ResolvedMiniPlayerEngine(
        engine: MiniPlayerEngine.exoPlayerSurface,
        fvpSkippedForApi36: true,
        skipReason:
            'fvp skipped on API $sdkInt (mdk-sdk #365 native crash still open) — falling back to ExoPlayer (SurfaceView)',
      );
    }
    return ResolvedMiniPlayerEngine(engine: selected);
  }

  /// The engine the next tune must use, from the stored pref and the
  /// cached device API level (DevicePerformance detection runs at
  /// startup; null before then means "unknown", see above). A tune
  /// before settings init must not throw — it reads the default.
  static ResolvedMiniPlayerEngine effectiveEngineForDevice() {
    final settings = SettingsService.instanceOrNull;
    final selected = MiniPlayerEngine.fromId(
      settings?.read(SettingsService.miniPlayerEngine) ??
          MiniPlayerEngine.defaultEngine.id,
    );
    return effectiveEngine(selected: selected, sdkInt: DevicePerformance.sdkInt);
  }
}
