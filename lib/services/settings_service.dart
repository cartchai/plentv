import 'dart:convert';
import '../media/ids.dart';
import '../media/playback_rate.dart';
import '../media/video_zoom.dart';
import '../media/media_version_preference.dart';
import '../media/media_source_info.dart' show PlaybackExtras;
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:flutter/services.dart';
import '../models/hotkey_model.dart';
import 'image_cache_service.dart';
import 'package:plezy/utils/app_logger.dart';
import '../i18n/app_locale_utils.dart';
import '../i18n/strings.g.dart';
import '../models/mpv_config_models.dart';
import '../models/player_setting_scope.dart';
import '../models/external_player_models.dart';
import '../utils/language_codes.dart';
import 'base_shared_preferences_service.dart';
import 'sensitive_prefs.dart';
import 'device_performance.dart';
import 'shortcut_action.dart';
export 'base_shared_preferences_service.dart'
    show
        Pref,
        BoolPref,
        IntPref,
        DoublePref,
        StringPref,
        NullableStringPref,
        StringListPref,
        EnumPref,
        NullableEnumPref,
        JsonPref;
import '../models/audio_channel_limit.dart';
import '../models/audio_quality_preset.dart';
import '../models/transcode_quality_preset.dart';
import '../navigation/navigation_tabs.dart';
import '../utils/platform_detector.dart';
import 'trackers/tracker_constants.dart';
import '../profiles/profile.dart';
import '../theme/mono_theme.dart' show MonoPalette;
import '../watch_together/services/watch_party_relays.dart';

/// The app theme. Value names are the persisted ids. [system] follows the
/// platform between [light] and [dark]; every other value is one fixed palette,
/// [custom] the one stored in [SettingsService.customThemePalette].
enum ThemeMode {
  system,
  light,
  dark,
  oled,
  ember,
  glacier,
  forest,
  plum,
  paper,
  custom;

  /// The presets and Custom are Supporter perks; the built-ins are free in
  /// every build.
  bool get isSupporterPerk => switch (this) {
    system || light || dark || oled => false,
    ember || glacier || forest || plum || paper || custom => true,
  };
}

/// Library density is now an int 1–5 (1 = most compact, 5 = most comfortable).
/// Default is 3.
class LibraryDensity {
  static const int min = 1;
  static const int max = 5;
  static const int defaultValue = 3;

  /// Returns a 0.0–1.0 factor for interpolation (0 = most compact, 1 = most comfortable).
  static double factor(int density) => (density.clamp(min, max) - min) / (max - min);
}

/// Gap between cards in media grids (#2083, #1597). Touch, pointer and car
/// default to [tight], the pre-setting look; TV defaults to [normal] because
/// gapless cards read as one slab from across the room.
enum GridSpacing { tight, normal, spacious }

extension GridSpacingMetrics on GridSpacing {
  /// Inter-card gutter fed to the grid delegate's cross/main axis spacing.
  double get gridGap => switch (this) {
    GridSpacing.tight => 0,
    GridSpacing.normal => 6,
    GridSpacing.spacious => 12,
  };

  /// Vertical gap between the poster and the title inside a standard grid
  /// card. Only grid cells (Expanded poster) apply this; fixed-height hub-row
  /// cards keep the legacy 2px because their text band cannot absorb more.
  double get posterTitleGap => switch (this) {
    GridSpacing.tight => 2,
    GridSpacing.normal => 4,
    GridSpacing.spacious => 6,
  };
}

enum ViewMode { grid, list }

enum EpisodePosterMode { seriesPoster, seasonPoster, episodeThumbnail }

enum ContinueWatchingAction { play, details }

enum EpisodeAction { play, details }

/// How Specials (season 0) are placed in the episode watch order — the
/// sequence auto-advance, offline next/prev, and "download next N" walk.
enum SpecialsOrdering {
  /// Follow the backend's own ordering: Plex builds the show queue the way
  /// Plex Web does (a continuous queue: regular seasons in season/episode
  /// order, then Specials); Jellyfin's `/Shows/{id}/Episodes` order is
  /// preserved as returned (Specials placed only by explicit `AirsBefore*`
  /// metadata, per the server-wide `DisplaySpecialsWithinSeasons` setting).
  /// Client-side selections with no server order (offline queue, downloads,
  /// offline OnDeck) fall back to Specials-last.
  respectServer,

  /// Interleave Specials between regular episodes by air date on every
  /// surface (#1416). Plex builds the show queue from `/allLeaves`, which
  /// PMS orders purely by air date.
  airDate,

  /// Specials strictly after the regular seasons on every surface (#1952).
  /// On Plex this is the same continuous queue as [respectServer].
  specialsLast,
}

/// What the player does when playback enters an intro or credits marker.
/// One pref per marker kind (#2138).
enum SkipMarkerMode {
  /// Play through: no skip button, no countdown. The marker is invisible.
  off,

  /// Show the skip button; the viewer decides.
  button,

  /// Show the button and skip on its own after [SettingsService.autoSkipDelay].
  auto,
}

enum SubAssOverride { no, yes, scale, force, strip }

/// Resolution ASS/image subtitles are rasterized at.
///
/// iOS/tvOS/macOS (avfoundation VO) use the [screen] vs [video] basis (video is much
/// cheaper on 4K displays; subs can't carry more detail than the video they're
/// typeset against). Android (libass overlay) instead downscales by a fixed
/// fraction of the surface — [screen] is full, and [threeQuarter]/[half]/[third]/
/// [quarter] trade sharpness for raster throughput on render-bound low-end TVs.
enum SubtitleRenderResolution { screen, video, threeQuarter, half, third, quarter }

/// Who reduces HDR content to what the display can actually show, on the Linux
/// native video plane.
///
/// [compositor] hands the compositor the source's own metadata and lets its tone
/// curve do the work — simple, and what Kodi does. [player] tone-maps in mpv to
/// the display's real peak and declares that peak instead, which is mpv's own
/// default and leaves the compositor an identity transform.
enum HdrToneMapping { compositor, player }

extension SubtitleRenderScale on SubtitleRenderResolution {
  /// Android libass overlay render scale (fraction of the surface resolution).
  /// Only Android reads this; the Apple-only [video] basis maps to full scale here.
  double get androidRenderScale => switch (this) {
    SubtitleRenderResolution.screen => 1.0,
    SubtitleRenderResolution.video => 1.0,
    SubtitleRenderResolution.threeQuarter => 0.75,
    SubtitleRenderResolution.half => 0.5,
    SubtitleRenderResolution.third => 1 / 3,
    SubtitleRenderResolution.quarter => 0.25,
  };
}

enum DvConversionModePreference { auto, disabled, dv81, hevcStrip }

extension DvConversionModePreferenceNativeValue on DvConversionModePreference {
  String get nativeValue => switch (this) {
    DvConversionModePreference.auto => 'auto',
    DvConversionModePreference.disabled => 'disabled',
    DvConversionModePreference.dv81 => 'dv81',
    DvConversionModePreference.hevcStrip => 'hevc_strip',
  };
}

/// Who converts HDR for a display without HDR output, on the Android mpv
/// backend.
///
/// [device] leaves the video on the platform's video plane, as ExoPlayer,
/// Kodi and VLC do: free on weak GPUs, colours up to the device. [player]
/// tone-maps in mpv's GL renderer, which 4K outruns on low-end TV GPUs.
/// [auto] picks [device] from Android 9, whose compositor converts an HDR
/// layer itself, and [player] below it.
enum HdrSdrConversion { auto, device, player }

extension HdrSdrConversionNativeValue on HdrSdrConversion {
  String get nativeValue => switch (this) {
    HdrSdrConversion.auto => 'auto',
    HdrSdrConversion.device => 'device',
    HdrSdrConversion.player => 'player',
  };
}

enum PlaybackBufferTier { auto, large, extraLarge }

extension PlaybackBufferTierNativeValue on PlaybackBufferTier {
  String get nativeValue => switch (this) {
    PlaybackBufferTier.auto => 'auto',
    PlaybackBufferTier.large => 'large',
    PlaybackBufferTier.extraLarge => 'extra_large',
  };
}

/// What mpv does with interlaced video. mpv-only by design: ExoPlayer has no
/// filter chain.
///
/// [video] is mpv's `deinterlace=auto` (#2149): content flagged interlaced
/// is deinterlaced, one frame per field. [film] is the fork's
/// `deinterlace=ivtc` (#2710): like [video], except that interlaced 29.97 or
/// 30 fps video is treated as telecined film and rebuilt into its original
/// 23.976 or 24 fps frames. That makes video shot at field rate (sports,
/// concerts) stutter, so it is opt-in and Live TV keeps [video].
enum DeinterlaceMode { off, video, film }

extension DeinterlaceModeMpvValue on DeinterlaceMode {
  /// The mpv `deinterlace` option value.
  String get mpvValue => switch (this) {
    DeinterlaceMode.off => 'no',
    DeinterlaceMode.video => 'auto',
    DeinterlaceMode.film => 'ivtc',
  };
}

const String _bufferSizeMigratedKey = 'buffer_size_migrated_to_auto';
const String _legacyBufferSizeKey = 'buffer_size';
const String _legacyDemuxerModeKey = 'demuxer_mode';
const String _legacyUseSeasonPosterKey = 'use_season_poster';
const String _legacyMpvConfigEntriesKey = 'mpv_config_entries';
const String _legacyUseExoPlayerKey = 'use_exoplayer';
const String _legacyCustomRelayUrlKey = 'custom_relay_url';
const String _legacyAutoSkipIntroKey = 'auto_skip_intro';
const String _legacyAutoSkipCreditsKey = 'auto_skip_credits';
const String _legacyAudioDownmixKey = 'audio_downmix';
const String _legacyDeinterlaceKey = 'deinterlace';
const String _playerScopeGlobalsResetKey = 'player_scope_globals_reset';

/// Migrates from the legacy enum-string format and clamps to 1..5.
class _LibraryDensityPref extends Pref<int> {
  const _LibraryDensityPref() : super('library_density');
  @override
  int get resolvedDefault => LibraryDensity.defaultValue;

  @override
  int readFrom(BaseSharedPreferencesService svc) {
    try {
      final intVal = svc.prefs.getInt(key);
      if (intVal != null) return intVal.clamp(LibraryDensity.min, LibraryDensity.max);
    } on TypeError {
      // Stored value is a String from old enum format — fall through to migration.
    }
    String? strVal;
    try {
      strVal = svc.prefs.getString(key);
    } on TypeError {
      // Value exists but isn't a String either.
    }
    final result = switch (strVal) {
      'compact' => 2,
      'comfortable' => 4,
      _ => LibraryDensity.defaultValue,
    };
    if (strVal != null) svc.prefs.setInt(key, result);
    return result;
  }

  @override
  Future<void> writeTo(BaseSharedPreferencesService svc, int value) =>
      svc.writeInt(key, value.clamp(LibraryDensity.min, LibraryDensity.max));
}

class AutomotiveUiScale {
  static const double min = 1.0;
  static const double max = 2.0;
  static const double defaultValue = 1.35;
}

/// Uses a larger default on car displays while honoring and clamping a stored
/// user adjustment on every platform.
class _AutomotiveUiScalePref extends Pref<double> {
  const _AutomotiveUiScalePref() : super('automotive_ui_scale');
  @override
  double get resolvedDefault => PlatformDetector.isAutomotive() ? AutomotiveUiScale.defaultValue : 1.0;
  @override
  double fromJson(Object? value) {
    if (value is! num || !value.isFinite) throw const FormatException('Expected a finite number');
    return value.toDouble();
  }

  @override
  double readFrom(BaseSharedPreferencesService svc) {
    final fallback = resolvedDefault;
    // Tolerant read, not `prefs.getDouble`: this is read while building the root
    // app, so a mistyped stored value would turn every launch into the error
    // widget instead of dropping the key (#1732).
    return svc.readDouble(key, defaultValue: fallback).clamp(AutomotiveUiScale.min, AutomotiveUiScale.max).toDouble();
  }

  @override
  Future<void> writeTo(BaseSharedPreferencesService svc, double value) =>
      svc.writeDouble(key, value.clamp(AutomotiveUiScale.min, AutomotiveUiScale.max).toDouble());
}

/// Migrates from the legacy `use_season_poster` boolean key.
class _EpisodePosterModePref extends EnumPref<EpisodePosterMode> {
  const _EpisodePosterModePref()
    : super('episode_poster_mode', values: EpisodePosterMode.values, defaultValue: EpisodePosterMode.episodeThumbnail);

  @override
  Future<void> removeFrom(BaseSharedPreferencesService svc, {void Function()? checkCurrent}) async {
    checkCurrent?.call();
    await svc.prefs.remove(_legacyUseSeasonPosterKey);
    await super.removeFrom(svc, checkCurrent: checkCurrent);
  }

  @override
  EpisodePosterMode readFrom(BaseSharedPreferencesService svc) {
    if (svc.prefs.containsKey(key)) return super.readFrom(svc);
    final legacyValue = svc.readNullableBool(_legacyUseSeasonPosterKey);
    if (legacyValue != null) {
      final migrated = legacyValue ? EpisodePosterMode.seasonPoster : EpisodePosterMode.seriesPoster;
      svc.prefs.remove(_legacyUseSeasonPosterKey);
      svc.prefs.setString(key, migrated.name);
      return migrated;
    }
    return super.readFrom(svc);
  }
}

/// Where one player-sheet property persists (see [PlayerSettingScope]).
///
/// [globals] hold the Everywhere value. A keyed scope consults them only as
/// the fallback for a library or title the user never tuned, so entering one
/// from Everywhere or Don't save resets them: kept, the Everywhere value would
/// apply to every such library or title (#2722). Don't save keeps them, as it
/// applies them as the value of every playback.
class PlayerSettingScopePref extends EnumPref<PlayerSettingScope> {
  final List<Pref<Object?>> globals;

  const PlayerSettingScopePref(
    super.key,
    this.globals, {
    PlayerSettingScope super.defaultValue = PlayerSettingScope.global,
  }) : super(values: PlayerSettingScope.values);

  @override
  Future<void> writeTo(BaseSharedPreferencesService svc, PlayerSettingScope value) async {
    final entersKeyedScope = value.keysEntries && !readFrom(svc).keysEntries;
    await super.writeTo(svc, value);
    if (entersKeyedScope) await resetGlobals(svc);
  }

  Future<void> resetGlobals(BaseSharedPreferencesService svc) async {
    for (final pref in globals) {
      await svc.reset(pref);
    }
  }
}

/// An [EnumPref] that replaced a boolean preference stored under [legacyKey].
///
/// The boolean is migrated on first read, and [SettingsService.legacyBoolPrefs]
/// lets the portable settings codec and reset carry an unread one across too.
class LegacyBoolEnumPref<T extends Enum> extends EnumPref<T> {
  final String legacyKey;
  final T legacyTrue;
  final T legacyFalse;

  const LegacyBoolEnumPref(
    super.key, {
    required this.legacyKey,
    required super.values,
    required T super.defaultValue,
    required this.legacyTrue,
    required this.legacyFalse,
  });

  T fromLegacy(bool value) => value ? legacyTrue : legacyFalse;

  @override
  Future<void> removeFrom(BaseSharedPreferencesService svc, {void Function()? checkCurrent}) async {
    checkCurrent?.call();
    await svc.prefs.remove(legacyKey);
    await super.removeFrom(svc, checkCurrent: checkCurrent);
  }

  @override
  T readFrom(BaseSharedPreferencesService svc) {
    // A committed value is authoritative, including one restored before this
    // preference's first read. A leftover boolean must never replace it.
    if (svc.prefs.containsKey(key)) {
      if (svc.prefs.containsKey(legacyKey)) svc.prefs.remove(legacyKey);
      return super.readFrom(svc);
    }
    final legacyValue = svc.readNullableBool(legacyKey);
    if (legacyValue != null) {
      final migrated = fromLegacy(legacyValue);
      svc.prefs.setString(key, migrated.name);
      svc.prefs.remove(legacyKey);
      return migrated;
    }
    return super.readFrom(svc);
  }
}

/// Migrates from the legacy `auto_skip_*` booleans: on → [SkipMarkerMode.auto],
/// off → [SkipMarkerMode.button], which is what each used to mean.
class _SkipMarkerModePref extends LegacyBoolEnumPref<SkipMarkerMode> {
  const _SkipMarkerModePref(super.key, {required super.legacyKey})
    : super(
        values: SkipMarkerMode.values,
        defaultValue: SkipMarkerMode.button,
        legacyTrue: SkipMarkerMode.auto,
        legacyFalse: SkipMarkerMode.button,
      );
}

/// Stored as the locale enum name; null/empty falls back to the device locale.
class _AppLocalePref extends Pref<AppLocale> {
  const _AppLocalePref() : super('app_locale');
  @override
  AppLocale get resolvedDefault => resolvePreferredAppLocale(PlatformDispatcher.instance.locales);
  @override
  AppLocale fromJson(Object? value) => AppLocale.values.firstWhere((v) => v.name == value);
  @override
  List<Object?> get jsonChoices => AppLocale.values.map((v) => v.name).toList(growable: false);

  @override
  AppLocale readFrom(BaseSharedPreferencesService svc) {
    final code = svc.readNullableString(key);
    if (code == null || code.isEmpty) {
      return resolvedDefault;
    }
    return AppLocale.values.asNameMap()[code] ?? AppLocale.en;
  }

  @override
  Future<void> writeTo(BaseSharedPreferencesService svc, AppLocale value) => svc.writeString(key, value.name);
}

/// Uses a macOS-disabled default and is forced off when [PlatformDetector] disables PiP.
class _AutoPipPref extends Pref<bool> {
  const _AutoPipPref() : super('auto_pip');
  @override
  bool get resolvedDefault => PlatformDetector.supportsPictureInPicture() && !Platform.isMacOS;

  @override
  bool readFrom(BaseSharedPreferencesService svc) {
    if (!PlatformDetector.supportsPictureInPicture()) return false;
    return svc.readNullableBool(key) ?? resolvedDefault;
  }

  @override
  Future<void> writeTo(BaseSharedPreferencesService svc, bool value) => svc.writeBool(key, value);
}

class _UseExternalPlayerPref extends Pref<bool> {
  const _UseExternalPlayerPref() : super('use_external_player');
  @override
  bool get resolvedDefault => false;

  @override
  bool readFrom(BaseSharedPreferencesService svc) {
    if (!PlatformDetector.supportsExternalPlayers()) return false;
    return svc.readNullableBool(key) ?? false;
  }

  @override
  Future<void> writeTo(BaseSharedPreferencesService svc, bool value) => svc.writeBool(key, value);
}

/// Native Dolby playback: bitstreaming on Android TV and desktop, Apple's
/// system Dolby decoder on Apple platforms. Defaults on for the living-room
/// form factor; iPhone, iPad, and Mac opt in until that sink is verified on
/// headphone and speaker routes the way it is on Apple TV receivers.
class _AudioPassthroughPref extends Pref<bool> {
  const _AudioPassthroughPref() : super('audio_passthrough');
  @override
  bool get resolvedDefault => PlatformDetector.isAppleTV() || (Platform.isAndroid && PlatformDetector.isTV());

  @override
  bool readFrom(BaseSharedPreferencesService svc) {
    final stored = svc.readNullableBool(key);
    if (stored != null) return stored;
    // TV form factors default to handing Dolby to the TV/AVR, preserving
    // surround. Android TV bitstreams Dolby/DTS; both Android backends decide
    // from the same source — the sink's advertised capabilities: Media3 via
    // AudioCapabilities, mpv via the route-probed audio-spdif list
    // (supportedMpvSpdifCodecs), which names only codecs the live route
    // accepts rather than forcing the whole set. That probe is the only
    // safety net on the mpv path: ao_audiotrack fails the open outright when a
    // route lied about a format, with no decode fallback behind it (#1458,
    // #1703). Apple TV routes E-AC-3 (incl. Atmos) through the native
    // sample-buffer renderer, hardware-verified on real receivers (#1300).
    return resolvedDefault;
  }

  @override
  Future<void> writeTo(BaseSharedPreferencesService svc, bool value) => svc.writeBool(key, value);
}

String? _trimEmptyAsNull(String? v) {
  final t = v?.trim();
  return (t == null || t.isEmpty) ? null : t;
}

String? _normalizeRelayBaseUrl(String? value) {
  if (value == null || value.trim().isEmpty) return null;
  final base = canonicalRelayBaseUrl(value);
  if (base == null) {
    throw FormatException('Invalid Open Watch Party relay base URL');
  }
  return base;
}

String _legacyMpvEntriesToText(List<dynamic> entries) {
  final lines = <String>[];
  for (final item in entries) {
    if (item is Map<String, dynamic>) {
      final k = item['key'] as String? ?? '';
      final v = item['value'] as String? ?? '';
      final enabled = item['isEnabled'] as bool? ?? true;
      if (k.isNotEmpty) {
        lines.add(enabled ? '$k=$v' : '#$k=$v');
      }
    }
  }
  return lines.join('\n');
}

class _MpvConfigTextPref extends StringPref {
  const _MpvConfigTextPref() : super('mpv_config_text');

  @override
  Future<void> removeFrom(BaseSharedPreferencesService svc, {void Function()? checkCurrent}) async {
    checkCurrent?.call();
    await svc.prefs.remove(_legacyMpvConfigEntriesKey);
    await super.removeFrom(svc, checkCurrent: checkCurrent);
  }

  @override
  String readFrom(BaseSharedPreferencesService svc) {
    final text = svc.readNullableString(key);
    if (text != null) return text;

    final legacyJson = svc.readNullableString(_legacyMpvConfigEntriesKey);
    if (legacyJson == null) return '';

    try {
      final migrated = _legacyMpvEntriesToText(json.decode(legacyJson) as List<dynamic>);
      svc.prefs.setString(key, migrated);
      return migrated;
    } catch (e, st) {
      appLogger.w('SettingsService: failed to migrate mpv config', error: e, stackTrace: st);
      return '';
    }
  }
}

List<MpvPreset> _decodeMpvPresets(dynamic raw) {
  return (raw as List).map((e) {
    final map = e as Map<String, dynamic>;
    if (map.containsKey('entries') && !map.containsKey('text')) {
      map['text'] = _legacyMpvEntriesToText(map['entries'] as List);
    }
    return MpvPreset.fromJson(map);
  }).toList();
}

Map<String, HotKey> _defaultKeyboardHotkeys() => {
  for (final action in ShortcutAction.values) action.id: action.defaultHotKey,
};

Map<String, HotKey?> _decodeKeyboardHotkeys(dynamic raw) {
  final result = <String, HotKey?>{};
  for (final entry in (raw as Map<String, dynamic>).entries) {
    final value = entry.value;
    if (value is! Map<String, dynamic>) continue;
    if (value['disabled'] == true) {
      result[entry.key] = null;
      continue;
    }
    final hotkey = SettingsService.deserializeHotKey(value);
    if (hotkey != null) result[entry.key] = hotkey;
  }
  return <String, HotKey?>{..._defaultKeyboardHotkeys(), ...result};
}

/// Shared fan-out for a group of preferences. The first observer installs one
/// listener on each preference; additional builders subscribe only to this
/// notifier. Upstream listeners are removed when the last observer leaves, so
/// short-lived non-const preference lists retain the old mount/unmount behavior.
class _PreferenceGroupListenable extends ChangeNotifier {
  final List<Listenable> _children;
  late final VoidCallback _relay = notifyListeners;

  _PreferenceGroupListenable(this._children);

  @override
  void addListener(VoidCallback listener) {
    final shouldAttach = !hasListeners;
    super.addListener(listener);
    if (!shouldAttach) return;
    for (final child in _children) {
      child.addListener(_relay);
    }
  }

  @override
  void removeListener(VoidCallback listener) {
    final wasAttached = hasListeners;
    super.removeListener(listener);
    if (!wasAttached || hasListeners) return;
    for (final child in _children) {
      child.removeListener(_relay);
    }
  }
}

class SettingsService extends BaseSharedPreferencesService {
  static const String defaultIntroPattern = PlaybackExtras.defaultIntroPattern;
  static const String defaultCreditsPattern = PlaybackExtras.defaultCreditsPattern;

  /// Scripted benchmark mode (1.2.19, L-56): when on, the fixed
  /// benchmark journey is recorded as the app traverses it and a JSON
  /// report is written next to the debug export. Off by default — it
  /// is a diagnostic for measuring the low-end fixes, not a user
  /// feature. Toggled in Settings → Logs; read at startup into
  /// [BenchmarkMode.isEnabledOverride].
  static const benchmarkMode = BoolPref('benchmark_mode', defaultValue: false);
  static const enableHardwareDecoding = BoolPref('enable_hardware_decoding', defaultValue: true);

  /// Live low-latency zapping (1.2.18 C-9): when on, live opens hold
  /// back one 2 s segment before motion instead of three, so zapping
  /// takes ~2 s instead of ~6 s on a good connection. Off by default:
  /// the 3-segment hold-back exists because live segments land late
  /// (#2711), and cutting it re-introduces stalls on jittery Wi-Fi.
  /// mpv only; the ExoPlayer backend does not use cache-pause-wait.
  static const liveLowLatencyZapping = BoolPref('live_low_latency_zapping', defaultValue: false);
  static const enableHDR = BoolPref('enable_hdr', defaultValue: true);
  // Linux native video plane only. Defaults to the compositor: photographed on a
  // 400-nit HDR output against a PQ chart, the compositor keeps 400 -> 1000 nits
  // monotonic and separated while the player leg flattens it. The player path
  // drives mpv's legacy vo_gpu, whose own standalone output scores the same, so
  // the gap is the renderer rather than the wiring. Compositor also needs no
  // knowledge of the display.
  static const hdrToneMapping = EnumPref<HdrToneMapping>(
    'hdr_tone_mapping',
    values: HdrToneMapping.values,
    defaultValue: HdrToneMapping.compositor,
  );
  static const viewMode = EnumPref<ViewMode>('view_mode', values: ViewMode.values, defaultValue: ViewMode.grid);
  static const seekTimeSmall = IntPref('seek_time_small', defaultValue: 10);
  static const seekTimeLarge = IntPref('seek_time_large', defaultValue: 30);
  static const rewindOnResume = IntPref('rewind_on_resume');
  static const showHeroSection = BoolPref('show_hero_section', defaultValue: true);
  static const tvFullCardLayout = BoolPref('tv_full_card_layout', defaultValue: false);
  static const focusGlow = BoolPref('focus_glow', defaultValue: true);
  static const useGlobalHubs = BoolPref('use_global_hubs', defaultValue: true);
  static const showServerNameOnHubs = BoolPref('show_server_name_on_hubs');
  static const groupLibrariesByServer = BoolPref('group_libraries_by_server', defaultValue: true);
  static const sleepTimerDuration = IntPref('sleep_timer_duration', defaultValue: 30);
  static const audioSyncOffset = IntPref('audio_sync_offset');
  static const subtitleSyncOffset = IntPref('subtitle_sync_offset');
  static const subtitleSearchLanguage = NullableStringPref('subtitle_search_language');
  static const volume = DoublePref('volume', defaultValue: 100.0);
  static const rotationLocked = BoolPref('rotation_locked', defaultValue: true);
  static const subtitleFontSize = IntPref('subtitle_font_size', defaultValue: 38);
  static const subtitleTextColor = StringPref('subtitle_text_color', defaultValue: '#FFFFFF');
  static const subtitleBorderSize = IntPref('subtitle_border_size', defaultValue: 3);
  static const subtitleBorderColor = StringPref('subtitle_border_color', defaultValue: '#000000');
  static const subtitleBackgroundColor = StringPref('subtitle_background_color', defaultValue: '#000000');
  static const subtitleBackgroundOpacity = IntPref('subtitle_background_opacity');
  static const subAssOverride = EnumPref<SubAssOverride>(
    'sub_ass_override',
    values: SubAssOverride.values,
    defaultValue: SubAssOverride.no,
  );
  static const subtitleRenderResolution = EnumPref<SubtitleRenderResolution>(
    'subtitle_render_resolution',
    values: SubtitleRenderResolution.values,
    defaultValue: SubtitleRenderResolution.screen,
  );
  static const subtitleBold = BoolPref('subtitle_bold');
  static const subtitleItalic = BoolPref('subtitle_italic');

  /// Allow MPV text subtitles to use space outside the video rectangle.
  /// Authored ASS placement remains controlled by its existing styling rules.
  static const subtitleUseMargins = BoolPref('subtitle_use_margins', defaultValue: true);

  /// Render text subtitles (SRT/VTT/mov_text) anchored to the physical screen
  /// instead of the video rect, so they land in the letterbox bars of
  /// widescreen video (#1730). ExoPlayer backend only; MPV uses
  /// [subtitleUseMargins] instead.
  static const subtitleAnchorToScreen = BoolPref('subtitle_anchor_to_screen');
  static const cleanedOldImageCache = BoolPref('cleaned_old_image_cache');

  /// Last confirmed Supporter entitlement on this device. Runtime state owned
  /// by `SupporterService`: never exported, never reset, and only cleared on a
  /// confirmed revocation so an unreachable store cannot lock perks.
  static const supporterEntitlementCached = BoolPref('supporter_entitlement_cached');
  static const rememberTrackSelections = BoolPref('remember_track_selections', defaultValue: true);

  /// Episode advance follows the server's per-episode audio/subtitle
  /// selections instead of carrying the current choice over (#1717).
  static const followServerTrackSelections = BoolPref('follow_server_track_selections');
  static const showChapterMarkersOnTimeline = BoolPref('show_chapter_markers_on_timeline', defaultValue: true);
  static const clickVideoTogglesPlayback = BoolPref('click_video_toggles_playback');
  static const skipIntroMode = _SkipMarkerModePref('skip_intro_mode', legacyKey: _legacyAutoSkipIntroKey);
  static const skipCreditsMode = _SkipMarkerModePref('skip_credits_mode', legacyKey: _legacyAutoSkipCreditsKey);

  /// Previous format-v1 boolean representations of enum preferences, keyed by
  /// the old key. Shared by the typed migration, reset, and the portable
  /// settings codec.
  static const Map<String, LegacyBoolEnumPref<Enum>> legacyBoolPrefs = {
    _legacyAutoSkipIntroKey: skipIntroMode,
    _legacyAutoSkipCreditsKey: skipCreditsMode,
    _legacyAudioDownmixKey: audioChannelLimit,
    _legacyDeinterlaceKey: deinterlaceMode,
  };

  static const forceSkipMarkerFallback = BoolPref('force_skip_marker_fallback');
  static const autoSkipDelay = IntPref('auto_skip_delay', defaultValue: 5);
  static const introPattern = StringPref('intro_pattern', defaultValue: defaultIntroPattern);
  static const creditsPattern = StringPref('credits_pattern', defaultValue: defaultCreditsPattern);
  static const customDownloadPathType = NullableStringPref('custom_download_path_type');
  static const downloadOnWifiOnly = BoolPref('download_on_wifi_only');
  static const autoRemoveWatchedDownloads = BoolPref('auto_remove_watched_downloads');

  /// 1.4.4: pause IPTV downloads while a stream is playing (Settings →
  /// IPTV). Off by default — downloads keep running while you watch.
  /// In `_portableOnlyPrefs`, so it rides the full backup like the other
  /// IPTV settings.
  static const iptvPauseDownloadsWhileWatching = BoolPref('iptv_pause_downloads_while_watching');

  /// 1.4.61: download run timeout in whole minutes (Settings → IPTV):
  /// how long one expedited native run may transfer before the worker
  /// pauses it as a resume checkpoint. 2 by default; 9 is the library's
  /// non-expedited run cap. The native side clamps to 2–9.
  /// In `_portableOnlyPrefs`, so it rides the full backup like the other
  /// IPTV settings.
  static const iptvDownloadRunTimeoutMinutes = IntPref('iptv_download_run_timeout_minutes', defaultValue: 2);

  /// Set once the user has seen the pre-flight "background downloads are
  /// blocked" dialog. The persistent Downloads-screen banner covers repeat
  /// offenders, so the interrupting dialog is shown exactly once.
  static const backgroundDownloadWarningAcknowledged = BoolPref('background_download_warning_ack');

  /// Remembered state of the "Include Specials" toggle on the show download
  /// dialog. Defaults to true (include) so existing behavior is unchanged;
  /// turning it off persists so the next download keeps the choice.
  static const downloadIncludeSpecials = BoolPref('download_include_specials', defaultValue: true);
  static const autoCheckUpdatesOnStartup = BoolPref('auto_check_updates_on_startup', defaultValue: true);
  static const showPerformanceOverlay = BoolPref('show_performance_overlay');
  static const autoHidePerformanceOverlay = BoolPref('auto_hide_performance_overlay', defaultValue: true);
  static const enableDiscordRPC = BoolPref('enable_discord_rpc');
  static const matchContentFrameRate = BoolPref('match_content_frame_rate');
  static const matchContentResolution = BoolPref('match_content_resolution');
  // 1.2.19 L-27 trial: RenderMode.surface on TV, opt-in, default off.
  // Takes effect on the next cold start; persisted natively by Dart over
  // the device channel (see AndroidDisplayModeService).
  static const surfaceRenderMode = BoolPref('surface_render_mode');
  // 1.2.19 L-18 trial: 1080p UI mode on TV, opt-in, default off.
  // Applied live by Dart over the device channel (see
  // AndroidDisplayModeService); playback still switches up via the
  // existing match-resolution path.
  static const ui1080pMode = BoolPref('ui_1080p_mode');
  static const tunneledPlayback = BoolPref('tunneled_playback', defaultValue: false);
  static const dvConversionMode = EnumPref<DvConversionModePreference>(
    'dv_conversion_mode',
    values: DvConversionModePreference.values,
    defaultValue: DvConversionModePreference.auto,
  );

  /// Play Dolby Vision files as the HDR10/HLG base layer they carry, so a TV
  /// that mishandles Dolby Vision never receives it (#2543). Android mpv and
  /// Apple TV only; Profile 5 has no base layer and stays Dolby Vision on
  /// Android.
  static const disableDolbyVision = BoolPref('disable_dolby_vision');
  static const hdrSdrConversion = EnumPref<HdrSdrConversion>(
    'hdr_sdr_conversion',
    values: HdrSdrConversion.values,
    defaultValue: HdrSdrConversion.auto,
  );
  static const defaultQualityPreset = EnumPref<TranscodeQualityPreset>(
    'default_quality_preset',
    values: TranscodeQualityPreset.values,
    defaultValue: TranscodeQualityPreset.original,
  );

  /// Startup quality cap applied instead of [defaultQualityPreset] when the
  /// device is on a cellular-only connection. Null = follow
  /// [defaultQualityPreset].
  static const cellularQualityPreset = NullableEnumPref<TranscodeQualityPreset>(
    'cellular_quality_preset',
    values: TranscodeQualityPreset.values,
  );

  /// Serve a source that already fits under the selected quality preset by
  /// direct playing the file instead of transcoding it (#2152). Off restores
  /// the pre-#2152 behavior — any non-original preset always transcodes — for
  /// users who deliberately request a server encode to sidestep a decoder
  /// limitation (#2193). Plex-only by design: MediaBrowser servers make the
  /// equivalent direct-play-vs-transcode call server-side.
  static const directPlayCoveredQuality = BoolPref('direct_play_covered_quality', defaultValue: true);

  /// Ids of the [RankedVideoCodec]s the user refused: the server transcodes
  /// them instead of sending them, and never picks them as a transcode output
  /// (#2443). Desktop-only because desktop has no hardware-decode probe; kept
  /// device-local (not exported) because the point is one weak machine
  /// refusing a codec the user's other devices decode fine. Stores the
  /// unchecked codecs so a codec added to the list later starts accepted.
  static const refusedVideoCodecs = StringListPref('refused_video_codecs');
  static const musicQualityPreset = EnumPref<AudioQualityPreset>(
    'music_quality_preset',
    values: AudioQualityPreset.values,
    defaultValue: AudioQualityPreset.original,
  );

  /// Music player volume (0–100), independent of the video player's
  /// [volume] so desktop music listening levels don't drag video loudness
  /// around.
  static const musicVolume = DoublePref('music_volume', defaultValue: 100.0);

  /// Restore the last music session parked-paused on launch (#2148).
  static const resumeMusicOnLaunch = BoolPref('resume_music_on_launch', defaultValue: true);
  static const autoPlayNextEpisode = BoolPref('auto_play_next_episode', defaultValue: true);

  /// Shuffled video queues start every episode at 0:00 instead of resuming
  /// from the server-side view offset (#2303). Off preserves resume behavior.
  static const shuffleStartsFromBeginning = BoolPref('shuffle_starts_from_beginning');

  /// Seconds the Play Next prompt counts down before auto-advancing (#1827).
  /// 0 skips the prompt entirely and starts the next episode immediately.
  /// Only consulted while [autoPlayNextEpisode] is on.
  static final playNextCountdown = IntPref('play_next_countdown', defaultValue: 5, transform: (v) => v.clamp(0, 30));

  /// Touch gestures on the player surface (#1810). Each defaults on; the
  /// edge swipes gate [MobileEdgeAdjustmentTracker] tracking and the zoom
  /// pref gates the pinch recognizer in the player screen.
  static const gestureBrightnessSwipe = BoolPref('gesture_brightness_swipe', defaultValue: true);
  static const gestureVolumeSwipe = BoolPref('gesture_volume_swipe', defaultValue: true);
  static const gesturePinchToZoom = BoolPref('gesture_pinch_to_zoom', defaultValue: true);

  /// Remember the brightness level set by the swipe gesture (#2178). When on,
  /// playback starts at [rememberedBrightnessLevel] instead of the system
  /// level; the player exit still restores the pre-playback brightness.
  static const rememberBrightnessLevel = BoolPref('remember_brightness_level');

  /// Last brightness the swipe gesture settled on while
  /// [rememberBrightnessLevel] was enabled. Negative means "never set";
  /// device-local runtime state, so reset-only in the registry.
  static const rememberedBrightnessLevel = DoublePref('remembered_brightness_level', defaultValue: -1.0);

  /// Replaced the `deinterlace` toggle: on → [DeinterlaceMode.video].
  static const deinterlaceMode = LegacyBoolEnumPref<DeinterlaceMode>(
    'deinterlace_mode',
    legacyKey: _legacyDeinterlaceKey,
    values: DeinterlaceMode.values,
    defaultValue: DeinterlaceMode.off,
    legacyTrue: DeinterlaceMode.video,
    legacyFalse: DeinterlaceMode.off,
  );

  /// Remembered state of the player's always-on-top toggle (#931). The window
  /// flag itself is only held while a player is open; this pref re-applies it
  /// on the next playback (including autoplay episode transitions).
  static const playerAlwaysOnTop = BoolPref('player_always_on_top');

  /// Where Specials (season 0) land in the episode watch order (#1416/#1952).
  /// Consumed by [sortEpisodesByWatchOrder] (Jellyfin online queue, offline
  /// next/prev, download/sync "next N", offline OnDeck, Plex fallback queue)
  /// and by the Plex show play-queue source URI.
  static const specialsOrdering = EnumPref<SpecialsOrdering>(
    'specials_ordering',
    values: SpecialsOrdering.values,
    defaultValue: SpecialsOrdering.respectServer,
  );

  /// mpv is the Android backend; ExoPlayer stays selectable as the escape
  /// hatch while it still ships.
  ///
  /// Deliberately a different key from the `use_exoplayer` it replaces. That
  /// key only ever holds an explicit pick made while ExoPlayer was the
  /// default, and honoring those picks would leave the devices that most
  /// need the new backend on the old one. Dropping it ([onInit]) puts every
  /// install on mpv; choosing ExoPlayer again writes this key and sticks.
  static const useExoPlayer = BoolPref('android_use_exoplayer');
  static const startupSection = EnumPref<NavigationTabId>(
    'startup_section',
    values: NavigationTabId.values,
    defaultValue: NavigationTabId.discover,
  );

  /// Whether the Explore tab (Plex Discover / connected catalog rows) is shown
  /// at all. UI-only: catalog sources stay connected so watchlist surfaces
  /// keep working while the tab is hidden.
  static const showExploreTab = BoolPref('show_explore_tab', defaultValue: true);
  static const alwaysKeepSidebarOpen = BoolPref('always_keep_sidebar_open');

  /// Sidebar Libraries section expansion. Persisted so a collapsed section
  /// stays collapsed across launches instead of springing back open (#1896).
  static const librariesSectionExpanded = BoolPref('libraries_section_expanded', defaultValue: true);
  static const showUnwatchedCount = BoolPref('show_unwatched_count', defaultValue: true);

  /// The corner checkmark on watched posters/thumbnails (#1998). Progress bars
  /// and unwatched counts are unaffected.
  static const showWatchedIndicators = BoolPref('show_watched_indicators', defaultValue: true);
  static const showEpisodeNumberOnCards = BoolPref('show_episode_number_on_cards', defaultValue: true);
  static const showSeasonPostersOnTabs = BoolPref('show_season_posters_on_tabs');
  static const hideSpoilers = BoolPref('hide_spoilers');
  static const showNavBarLabels = BoolPref('show_nav_bar_labels', defaultValue: true);
  static const globalShaderPreset = StringPref('global_shader_preset', defaultValue: 'none');
  static const requireProfileSelectionOnOpen = BoolPref('require_profile_selection_on_open');
  static const useExternalPlayer = _UseExternalPlayerPref();
  static const forceTvMode = BoolPref('force_tv_mode');
  static const visualEffects = EnumPref<VisualEffectsSetting>(
    'visual_effects',
    values: VisualEffectsSetting.values,
    defaultValue: VisualEffectsSetting.auto,
  );
  static const ambientLighting = BoolPref('ambient_lighting');
  static const audioPassthrough = _AudioPassthroughPref();
  static const audioNormalization = BoolPref('audio_normalization');

  /// Replaced the `audio_downmix` stereo toggle: on → [AudioChannelLimit.stereo].
  static const audioChannelLimit = LegacyBoolEnumPref<AudioChannelLimit>(
    'audio_channel_limit',
    legacyKey: _legacyAudioDownmixKey,
    values: AudioChannelLimit.values,
    defaultValue: AudioChannelLimit.original,
    legacyTrue: AudioChannelLimit.stereo,
    legacyFalse: AudioChannelLimit.original,
  );
  static const audioDownmixNormalize = BoolPref('audio_downmix_normalize', defaultValue: true);

  /// mpv `audio-device` name last picked in the player's Audio Output menu;
  /// `auto` leaves the choice to mpv. Applied to each new mpv core only while
  /// that core lists the device (see `applyPreferredAudioDevice`). Names are
  /// per machine, so reset-only in the registry.
  static const audioOutputDevice = StringPref('audio_output_device', defaultValue: 'auto');
  static const liveTvDefaultFavorites = BoolPref('live_tv_default_favorites');

  /// Which Live TV tab opens first (1.6.26): 'guide', 'favorites',
  /// 'whatsOn' or 'recordings'. The first open per app session only —
  /// switching away and back keeps the last-viewed tab. Subsumes
  /// [liveTvDefaultFavorites]: the one-time migration in LiveTvScreen
  /// reads the old bool when no tab value is stored yet, and the old
  /// Appearance row is gone. Unknown / not-currently-visible values
  /// clamp to 'guide'.
  static const liveTvDefaultTab = StringPref('live_tv_default_tab', defaultValue: 'guide');

  /// Cable box guide size (1.6.46 S1): 'compact' | 'standard' | 'large' —
  /// one factor (0.875× / 1.0× / 1.125×) applied to the guide's @1080
  /// reference constants (rows + fonts, DIAGNOSIS_1.6.46 §5.3). Standard
  /// reproduces the verified 1.6.45 values exactly (row 64, title 20,
  /// summary 15, logo 84×56, info title 34). Default 'standard'.
  /// Immediate effect, no restart — the guide rebuilds on this pref.
  static const liveTvGuideSize = StringPref('live_tv_guide_size', defaultValue: 'standard');

  /// Cable box guide (beta) — 1.6.37: when on, the Live TV tab on a TV,
  /// tablet or Quest uses the TiviMate-style guide (groups column sliding
  /// in from the left, preview window top-left, info pane top-right)
  /// instead of the usual guide. Default OFF. Immediate effect, no
  /// restart — the Live TV screen rebuilds on this pref via
  /// [SettingsBuilder]. Phone keeps the usual guide either way.
  static const cableBoxGuideBeta = BoolPref('cable_box_guide_beta', defaultValue: false);

  /// 1.6.52 (e): where the beta guide opens — 'channel1' (first channel,
  /// top of the guide) or 'resume' (where he left off: last focused
  /// channel + guide window, persisted by the guide itself). Default
  /// 'channel1'.
  static const liveTvGuideOpenPosition = StringPref('live_tv_guide_open_position', defaultValue: 'channel1');

  /// 1.6.52 (e): last guide position for the 'resume' open — the focused
  /// channel's key. Device-local, NOT backed up: it is a UI position,
  /// not data. Empty = nothing to resume to.
  static const liveTvGuideLastChannelKey = StringPref('live_tv_guide_last_channel_key', defaultValue: '');

  /// 1.6.52 (e): last guide position for the 'resume' open — the guide
  /// window's start, epoch seconds. 0 = nothing to resume to.
  static const liveTvGuideLastGridStartEpoch = IntPref('live_tv_guide_last_grid_start_epoch', defaultValue: 0);

  /// 1.6.52 (c): show the episode name/number as the second line under
  /// a programme title in the beta guide's cells, instead of the
  /// description. Default OFF — no second line unless he turns it on.
  /// A programme with no episode name/number shows no second line.
  static const liveTvGuideShowEpisodeLine = BoolPref('live_tv_guide_show_episode_line', defaultValue: false);

  /// 1.6.60 F1 — the mini-player engine: which method plays the Live
  /// TV preview ('exoPlayerSurface' | 'exoPlayerTexture' |
  /// 'exoPlayerTextureView' | 'fvp' | 'vlc' | 'gsy'). Default
  /// 'exoPlayerSurface' — the current 1.6.59 behaviour (ExoPlayer
  /// SurfaceView) — so nothing changes until the user switches. Takes
  /// effect on the NEXT tune; switching never re-tunes the current
  /// stream. Unknown values (a dropped engine's stored id) clamp to
  /// the default in [MiniPlayerEngine.fromId]. Device-local, NOT
  /// backed up: it is a per-device test choice (fvp is skipped on API
  /// 36+ phones anyway; GSY is hidden on non-arm64 devices).
  /// 1.6.60-test1: 'vlc' and 'gsy' are built in this test build only.
  static const miniPlayerEngine = StringPref('mini_player_engine', defaultValue: 'exoPlayerSurface');

  /// Cable box guide (beta) — 1.6.37, device-local, NOT backed up: the
  /// first-run hint toast shows once, then this flips true.
  static const cableBoxGuideHintShown = BoolPref('cable_box_guide_hint_shown', defaultValue: false);

  /// Cable box guide (beta) — 1.6.37, device-local, NOT backed up: the
  /// beta search screen's history, most recent first, capped at 10.
  static const cableBoxGuideSearchHistory = StringListPref('cable_box_guide_search_history');

  /// Quest 3D (1.6.29) — every pref here is Quest-only in the UI. The
  /// 3D button, sheet and settings are hidden entirely on phone and TV;
  /// detection still runs everywhere (it is invisible) and feeds the
  /// direct-play rule. The Advanced debug toggle is the one exception:
  /// it deliberately forces the 3D button visible on any device.
  ///
  /// Passthrough brightness (S1.7): -100..100, neutral 0. A global
  /// room-lighting preference, not a per-title one.
  static const questPassthroughBrightness = DoublePref(
    'quest_passthrough_brightness',
    defaultValue: 0.0,
  );

  /// Auto-dim passthrough while a movie plays (S8): the room darkens so
  /// the screen pops; opening the controls brightens it halfway. Same
  /// style value as the brightness slider, tied to playback state.
  static const questAutoDimPassthrough = BoolPref(
    'quest_auto_dim_passthrough',
    defaultValue: true,
  );

  /// Fixed foveated rendering (S18): render the periphery of each eye at
  /// lower resolution. Default on (the standard Meta mitigation); the
  /// user requires an option to turn it off, and this is it.
  static const questFoveatedRendering = BoolPref(
    'quest_foveated_rendering',
    defaultValue: true,
  );

  /// Dynamic resolution (S18): scale the render resolution to hold the
  /// frame rate. Default on; paired with foveated rendering.
  static const questDynamicResolution = BoolPref(
    'quest_dynamic_resolution',
    defaultValue: true,
  );

  /// Immersive refresh rate (S19): 72, 90 or 120 Hz. Default 90 Hz on
  /// Quest 3 (72 Hz is the store minimum; 120 Hz costs battery/heat).
  static const questRefreshRate = IntPref('quest_refresh_rate', defaultValue: 90);

  /// Spatial audio (S20): sound positioned in 3D space, from where the
  /// screen is. Default on.
  static const questSpatialAudio = BoolPref('quest_spatial_audio', defaultValue: true);

  /// Hand tracking in the VR player (S5): pinch to play/pause, grab the
  /// screen to move it, hand raycast for the controls. Default off —
  /// controllers are the primary input.
  static const questHandTracking = BoolPref('quest_hand_tracking', defaultValue: false);

  /// Cooperative overlay (S6): launch the controls panel as an overlay
  /// while inside the immersive activity, so settings float over the
  /// running VR scene instead of leaving VR to change one. Default on.
  static const questCooperativeOverlay = BoolPref(
    'quest_cooperative_overlay',
    defaultValue: true,
  );

  /// Panel window memory (S15): remember the panel's size and position
  /// on Quest between launches, so it opens where it was left instead
  /// of the default. Default on.
  static const questPanelWindowMemory = BoolPref(
    'quest_panel_window_memory',
    defaultValue: true,
  );

  /// Advanced debug toggle: always show the 3D button. Default off.
  /// Gates ONLY the visibility of the 3D button in the player controls —
  /// on every video, on every device. It must NOT gate detection,
  /// actual stereo rendering, or playback decisions.
  static const questShow3dButtonDebug = BoolPref(
    'quest_show_3d_button_debug',
    defaultValue: false,
  );

  /// Global screen defaults for the VR player (per-title overrides live
  /// in the per-title record). Size is a multiplier (1.0 = default),
  /// distance is metres from the viewer, curvature is 0 (flat) to 1
  /// (fully curved), depth is the eye-separation slider (0..1, 0.5 is
  /// the centre).
  static const questScreenSize = DoublePref('quest_screen_size', defaultValue: 1.0);
  static const questScreenDistance = DoublePref('quest_screen_distance', defaultValue: 3.0);
  static const questScreenCurvature = DoublePref('quest_screen_curvature', defaultValue: 0.0);
  static const questDepthSeparation = DoublePref('quest_depth_separation', defaultValue: 0.5);

  /// Subtitle depth default (S11): 'below' (below the screen — the
  /// safest), 'onscreen' or 'follow' (follow the view).
  static const questSubtitleDepth = StringPref('quest_subtitle_depth', defaultValue: 'below');

  /// Screen lock default (B17): 'world' (the screen stays put in the
  /// room) or 'head' (the screen follows the viewer). The 3D sheet
  /// reads this on open and the world/head segment writes it back, so
  /// the choice sticks across titles instead of resetting to 'world'
  /// every time the sheet opens.
  static const questScreenLock = StringPref('quest_screen_lock', defaultValue: 'world');

  /// The per-title 3D records (one JSON object, keyed by
  /// "ratingKey|partId"). Read and written through
  /// [Stereo3dTitleStore]; do not read this pref directly.
  static const questStereo3dTitles = StringPref('quest_stereo3d_titles', defaultValue: '{}');

  /// Show the catch-up badge on Live TV guide channels that offer catch-up
  /// (Xtream `tv_archive = 1`). TiviMate's "Show catch-up icon in channel
  /// list". Default on; applies when the guide reloads.
  static const iptvShowCatchUpBadge = BoolPref('iptv_show_catch_up_badge', defaultValue: true);

  /// EPG / TV guide settings (IPTV), modelled on TiviMate's Settings →
  /// TV guide / EPG. The EPG layer honours them: the fetch window is
  /// [now - iptvEpgPastDays, now + iptvEpgDaysToLoad], per-channel caches
  /// expire after iptvEpgUpdateIntervalHours, and iptvEpgTimeOffsetMinutes
  /// shifts displayed guide times (fixes listings out by whole hours when
  /// the provider's times are not UTC as assumed).
  /// Days of guide to load ahead: 1 / 2 / 3 / 4 / 7. Default 3 (TiviMate
  /// recommends 3–4 days; 14 days for thousands of channels slows start-up).
  static const iptvEpgDaysToLoad = IntPref('iptv_epg_days_to_load', defaultValue: 3);

  /// Hours between EPG refreshes: 6 / 12 / 24, or 0 for manual only.
  /// Default 24 (TiviMate's standard recommendation).
  static const iptvEpgUpdateIntervalHours = IntPref('iptv_epg_update_interval_hours', defaultValue: 24);

  /// Past days of guide to keep (only useful for catch-up scrolling):
  /// 0 / 1 / 2 / 3 / 7. Default 1.
  static const iptvEpgPastDays = IntPref('iptv_epg_past_days', defaultValue: 1);

  /// Refresh the guide once when the app starts. Default off (TiviMate
  /// usually leaves this off — it stops a long download on every launch).
  /// With the in-memory EPG cache this forces one fresh fetch per channel
  /// on the first guide open after launch even inside the update interval.
  static const iptvEpgUpdateOnStart = BoolPref('iptv_epg_update_on_start');

  /// Minutes to shift displayed guide times, per TiviMate's per-source time
  /// offset. Default 0 (provider times assumed UTC). Range ±120 in 30-min
  /// steps; applied in the EPG mapper, never stored with the programs.
  static const iptvEpgTimeOffsetMinutes = IntPref('iptv_epg_time_offset_minutes', defaultValue: 0);

  /// ISO-8601 timestamp of the last EPG fetch that stored at least one
  /// programme across all IPTV sources (1.1.2 D9), written by the EPG
  /// layer (throttled to one write per minute). Empty before the first
  /// load. Shown as "Last updated" in IPTV settings.
  static const iptvEpgLastUpdated = StringPref('iptv_epg_last_updated', defaultValue: '');

  /// The loaded guide's size as "channels|programmes" (1.6.32, D4):
  /// distinct feed channels with programmes + total programmes across
  /// every loaded feed, written by the EPG layer when a feed load
  /// lands (same moment as "Last updated"). Empty before the first
  /// load. Shown as the counts row in IPTV settings — the referent
  /// for "the counts above" in the Update-now dialog.
  static const iptvEpgLastGuideCounts = StringPref('iptv_epg_last_guide_counts', defaultValue: '');

  /// ISO-8601 timestamp of the last EPG fetch ATTEMPT across all IPTV
  /// sources (1.1.2 D9), written by the EPG layer (throttled to one write
  /// per minute). Empty before the first attempt. Shown as "Last attempt"
  /// in IPTV settings — unlike "Last updated", it certifies activity,
  /// not data: an attempt that failed or returned empty still stamps it.
  static const iptvEpgLastAttempt = StringPref('iptv_epg_last_attempt', defaultValue: '');

  /// Quiet-hour update time (PlezTV 1.2.0, TiviMate model): the guide
  /// refreshes once a day around this time, so it never competes with
  /// evening viewing. Minutes since midnight; default 240 (04:00). -1
  /// means off. The refresh is an in-app interval check on guide open,
  /// not a background-job promise — the background job reports "Never
  /// run / Blocked by system settings" on the owner's phone.
  static const iptvEpgUpdateTimeMinutes = IntPref('iptv_epg_update_time_minutes', defaultValue: 240);

  /// Re-fetch the EPG when the channel list changes (PlezTV 1.2.0,
  /// TiviMate's "Update on playlist change"). Default on: a refreshed
  /// playlist gets a fresh guide with it. Only a genuine list change
  /// triggers it — hiding a group does not.
  static const iptvEpgUpdateOnPlaylistChange = BoolPref('iptv_epg_update_on_playlist_change', defaultValue: true);

  /// Add the US guide preset (epgshare01) automatically for a
  /// connection (1.3.28). Default off — built-in default vs one-tap
  /// preset is the owner's decision, not the code's. When on, the
  /// preset is added once, the first time the EPG sources screen
  /// loads for a connection. In `_portableOnlyPrefs`, so it rides the
  /// full backup like the other IPTV settings.
  static const iptvEpgUsPresetDefault = BoolPref('iptv_epg_us_preset_default', defaultValue: false);

  /// Xtream User-Agent (build #20): the User-Agent sent on every Xtream
  /// panel request. Trex 403s the app's default Dart UA while TiviMate
  /// works — panels enforce per-user allowed-UA lists, so the name the app
  /// sends is a setting, not a constant. Stored choice key, resolved by
  /// XtreamUserAgent.resolve in services/iptv/xtream_api.dart: 'player'
  /// (default since 1.6.12 — an ordinary Android player default, the
  /// profile TiviMate's working "not set" UA proves the panel accepts;
  /// see XtreamUserAgent.defaultChoice), 'vlc', 'smarters', 'browser',
  /// or 'custom' (takes [iptvXtreamUserAgentCustom]). In
  /// `_portableOnlyPrefs`, so it rides settings export/import like the
  /// other IPTV settings.
  static const iptvXtreamUserAgent = StringPref('iptv_xtream_user_agent', defaultValue: 'player');

  /// Custom Xtream User-Agent text, used when [iptvXtreamUserAgent] is
  /// 'custom'. Blank falls back to the player default at resolve time.
  /// Backed up with the choice above.
  static const iptvXtreamUserAgentCustom = StringPref('iptv_xtream_user_agent_custom', defaultValue: '');

  /// Super Spoof master toggle (1.6.11): one Advanced switch that turns
  /// on ALL the request-spoofing pieces at once — the mimic User-Agent,
  /// the generic request headers, and the stream/artwork disguise — so
  /// provider requests look like a generic player (VLC) instead of the
  /// app's own signature. Default OFF: with it off, every request is
  /// byte-for-byte today's request. In `_portableOnlyPrefs`, so it rides
  /// settings export/import like the other IPTV settings.
  static const iptvSuperSpoof = BoolPref('iptv_super_spoof', defaultValue: false);

  /// Super Spoof sub-setting — the User-Agent piece (1.6.11): which name
  /// the mimic sends while the master is on. 'vlc' (default), 'smarters',
  /// 'browser', or 'off' (leave the normal Xtream User-Agent choice
  /// alone). Resolved by XtreamSuperSpoof.userAgentForChoice.
  static const iptvSuperSpoofUserAgent = StringPref('iptv_super_spoof_user_agent', defaultValue: 'vlc');

  /// Super Spoof sub-setting — the transport piece (1.6.14): which
  /// network stack the Xtream API requests ride while the master is on.
  /// 'cronet' (default — the master rode Cronet since 1.6.13, so the
  /// default keeps existing users' working setup unchanged), 'dart'
  /// (the app's own client), 'ipv4' (the IPv4-only Dart client), or
  /// 'platform' (Android's own HttpURLConnection + platform default
  /// SSLContext — TiviMate's exact stack). Resolved by
  /// XtreamTransportChoice.resolve: the master gates it (off means
  /// Dart), Prefer IPv4 still wins over it. The literal default is
  /// duplicated here (settings_service cannot import the transport
  /// without an import cycle) — it must stay equal to
  /// XtreamTransportChoice.defaultChoice; a test asserts they agree.
  static const iptvSuperSpoofTransport = StringPref('iptv_super_spoof_transport', defaultValue: 'cronet');

  /// Super Spoof sub-setting — the headers piece (1.6.11): send the
  /// generic Accept header with the mimic User-Agent. Default true.
  static const iptvSuperSpoofHeaders = BoolPref('iptv_super_spoof_headers', defaultValue: true);

  /// Super Spoof sub-setting — the streams piece (1.6.11): apply the
  /// same disguise to video-stream and artwork requests, not just the
  /// catalog/guide API calls. Default true.
  static const iptvSuperSpoofStreams = BoolPref('iptv_super_spoof_streams', defaultValue: true);

  /// MPEG-TS live streams (1.6.12): when on, live channels (and catch-up)
  /// are requested as `.ts` streams instead of HLS `.m3u8` playlists —
  /// the shape TiviMate requests on the same provider, which works where
  /// the app's HLS opens get refused. Off by default: HLS stays the
  /// default. In `_portableOnlyPrefs`, so it rides settings export/import
  /// like the other IPTV settings.
  static const iptvLiveTs = BoolPref('iptv_live_ts', defaultValue: false);

  /// Prefer IPv4 for provider requests (1.6.13, H1): when on, the panel
  /// host is resolved to IPv4 addresses only and the connection is made
  /// over IPv4 — the same address family the working Fire Stick uses —
  /// for Wi-Fi networks that refuse the phone's IPv6 connection. TLS is
  /// still verified for the hostname. Off by default: with it off, every
  /// request is byte-for-byte today's request. In `_portableOnlyPrefs`,
  /// so it rides settings export/import like the other IPTV settings.
  static const iptvPreferIpv4 = BoolPref('iptv_prefer_ipv4', defaultValue: false);

  /// In-app VPN (WARP) opt-in (1.6.15): when on, the app routes its own
  /// provider traffic — Xtream API calls, stream opens, artwork from the
  /// panel host, the M3U feed fetch — through a WireGuard tunnel to
  /// Cloudflare's free WARP network, via a small proxy on 127.0.0.1
  /// inside the app. Nothing else on the phone is touched (no
  /// VpnService, no system VPN slot, no notification). Off by default:
  /// with it off, every request is byte-for-byte today's request. The
  /// switch stays off until the WARP registration succeeds — turning it
  /// on first asks the user to accept Cloudflare's terms (see
  /// [iptvWarpTermsAccepted]). In `_portableOnlyPrefs`, so it rides
  /// settings export/import like the other IPTV settings.
  static const iptvWarpVpn = BoolPref('iptv_warp_vpn', defaultValue: false);

  /// WARP terms acceptance (1.6.15): set only when the user explicitly
  /// accepts Cloudflare's WARP terms in the dialog the VPN switch shows
  /// the first time it is turned on. Registration never runs without
  /// this. In `_portableOnlyPrefs`, so a restore keeps the acceptance
  /// (the user already said yes) without asking again.
  static const iptvWarpTermsAccepted = BoolPref('iptv_warp_terms_accepted', defaultValue: false);

  /// The WARP account the app registered for itself (1.6.15): one JSON
  /// object with the account's private key, interface addresses, peer
  /// public key and endpoint, token, and account/client ids — the same
  /// fields the unofficial wgcf tool gets from Cloudflare's registration
  /// API. Empty means not registered. This is a throwaway free account
  /// (no user identity, no payment, re-registrable in one call), and it
  /// lives here — not in a separate store — so a settings export/import
  /// carries the registration with it, the same way the backup already
  /// carries the Xtream login. In `_portableOnlyPrefs`.
  static const iptvWarpRegistration = StringPref('iptv_warp_registration', defaultValue: '');

  /// Which tunnel transport the app uses (1.6.21): 'masque' (Cloudflare
  /// WARP over CONNECT-IP on port 443 — the only transport that works
  /// on a network that blocks UDP 2408) or 'wireguard' (the 1.6.15–
  /// 1.6.20 transport, UDP 2408). Default MASQUE; WireGuard is the
  /// fallback. One stored account is ONE transport — enrolling MASQUE
  /// converts the account, so switching transport re-registers a fresh
  /// account for the new transport (see WarpTunnelService.start). In
  /// `_portableOnlyPrefs`.
  static const iptvWarpTransport = StringPref('iptv_warp_transport', defaultValue: 'masque');

  /// Which MASQUE transport the tunnel uses (1.6.21): 'auto' (try H3
  /// over QUIC/UDP 443, fall back to H2 over TCP 443 when the QUIC
  /// handshake does not complete within 3 s), 'h3' (QUIC only), or
  /// 'h2' (TCP 443 only — the safe leg on a network that filters UDP).
  /// Default Auto. Only read when the transport is MASQUE. In
  /// `_portableOnlyPrefs`.
  static const iptvWarpMasqueVhttp = StringPref('iptv_warp_masque_vhttp', defaultValue: 'auto');

  /// Hours between IPTV catalog syncs (build #23): how often the whole
  /// catalog (live channels, movies, series) is re-downloaded into the
  /// local search index. 6 / 12 / 24 / 168 (once a week), or 0 for
  /// manual only. Default 168 — the owner: "once a week as default but we
  /// may change that". The tradeoff: weekly means new content takes up
  /// to a week to appear in search. A manual refresh (Settings → IPTV)
  /// syncs on demand regardless. In `_portableOnlyPrefs`, so it rides
  /// settings export/import like the other IPTV settings.
  static const iptvCatalogSyncIntervalHours = IntPref('iptv_catalog_sync_interval_hours', defaultValue: 168);

  /// Large downloads on Wi-Fi only (1.2.19, L-42 + L-4): when ON, the
  /// big downloads — the EPG feed, the per-type catalog sync, the APK
  /// update — are deferred on a metered link (mobile data, or a metered
  /// Wi-Fi) until an unmetered link is available; the sync records the
  /// deferral in its last-run tile instead of failing. Default OFF:
  /// the working Trex path for this user IS mobile data (home WiFi is
  /// Trex-blocked), so defaulting this ON would strand the sync/feed
  /// on the user's only working network. In `_portableOnlyPrefs`, so
  /// it rides settings export/import like the other IPTV settings.
  static const iptvLargeDownloadsWifiOnly = BoolPref('iptv_large_downloads_wifi_only', defaultValue: false);

  /// Catalog storage mode (1.2.7, two modes — the owner, 2026-11-13 ~14:19
  /// EST): 'lowRam' (default, first install — only the categories turned
  /// on are stored) or 'instantSearch' (opt-in — the whole catalog is
  /// stored, more RAM + a larger cache file). The value is the same as
  /// [IptvClient.catalogModeLowRam] / [IptvClient.catalogModeInstantSearch];
  /// settings_service cannot import the client (import cycle), so the
  /// literal is duplicated here. In `_portableOnlyPrefs`, so it rides
  /// settings export/import like the other IPTV settings.
  static const iptvCatalogMode = StringPref('iptv_catalog_mode', defaultValue: 'lowRam');

  /// "Low-end mode" preset snapshot (1.2.19, L-43): the pre-preset values
  /// of the toggles the preset flips, as JSON. Empty = the preset is
  /// off; non-empty = on, and Restore writes these back. The snapshot
  /// itself is NOT in `_portableOnlyPrefs`: it is device state, not a
  /// setting to export.
  static const lowEndModeSnapshot = StringPref('low_end_mode_snapshot', defaultValue: '');

  static const matchRefreshRate = BoolPref('match_refresh_rate');
  static const matchDynamicRange = BoolPref('match_dynamic_range');
  static const appLocale = _AppLocalePref();
  static const autoPip = _AutoPipPref();
  static const customDownloadPath = NullableStringPref('custom_download_path');

  /// A self-hosted Open Watch Party relay's base URL; null for the public
  /// relays.
  static final watchPartyRelayUrl = NullableStringPref('watch_party_relay_url', transform: _normalizeRelayBaseUrl);

  static NullableStringPref recentRoomsForProfile(String profileId) {
    if (profileId.trim().isEmpty) {
      throw ArgumentError.value(profileId, 'profileId', 'Must not be empty');
    }
    return NullableStringPref(profileScopedPrefsKey(profileId, 'watch_together_recent_rooms'));
  }

  static NullableStringPref recentMetadataTagsForProfile(String profileId) {
    if (profileId.trim().isEmpty) {
      throw ArgumentError.value(profileId, 'profileId', 'Must not be empty');
    }
    return NullableStringPref(profileScopedPrefsKey(profileId, 'metadata_recent_tags'));
  }

  static final companionRemoteLastHostAddress = NullableStringPref(
    'companion_remote_last_host_address',
    transform: _trimEmptyAsNull,
  );

  static final maxVolume = IntPref('max_volume', defaultValue: 100, transform: (v) => v.clamp(100, 300));
  static final downmixCenterBoost = IntPref('downmix_center_boost', transform: (v) => v.clamp(0, 12));
  // mpv's sub-pos range: values above 100 move subtitles further down than
  // their default bottom margin (#2331). ExoPlayer still caps at 100.
  static final subtitlePosition = IntPref('subtitle_position', defaultValue: 100, transform: (v) => v.clamp(0, 150));
  static final defaultPlaybackSpeed = DoublePref(
    'default_playback_speed',
    defaultValue: 1.0,
    transform: (v) => v.clamp(minimumPlaybackRate, maximumPlaybackRate),
  );
  static final defaultBoxFitMode = IntPref('default_box_fit_mode', transform: (v) => v.clamp(0, 2));

  /// Custom zoom layered on the fit mode; 1.0 is no zoom.
  static final defaultVideoZoom = DoublePref(
    'default_video_zoom',
    defaultValue: 1.0,
    transform: (v) => v.clamp(minimumVideoZoom, maximumVideoZoom),
  );

  // Where a change made in the player's settings sheet persists (see
  // [PlayerSettingScope]). Defaults preserve the pre-existing behavior:
  // every change updates the global default, except zoom, which was
  // session-only before it could be scoped.
  static final playbackSpeedScope = PlayerSettingScopePref('playback_speed_scope', [defaultPlaybackSpeed]);
  static final shaderPresetScope = PlayerSettingScopePref('shader_preset_scope', [globalShaderPreset]);
  static final boxFitScope = PlayerSettingScopePref('box_fit_scope', [defaultBoxFitMode]);
  static final videoZoomScope = PlayerSettingScopePref('video_zoom_scope', [
    defaultVideoZoom,
  ], defaultValue: PlayerSettingScope.off);

  /// One scope for both sync offsets: they are tuned together and a user who
  /// wants per-title subtitle offsets wants per-title audio offsets too.
  static final syncOffsetScope = PlayerSettingScopePref('sync_offset_scope', [audioSyncOffset, subtitleSyncOffset]);
  static final displaySwitchDelay = IntPref('display_switch_delay', transform: (v) => v.clamp(0, 10));

  static ThemeMode _tvAwareThemeModeDefault() => PlatformDetector.isTV() ? ThemeMode.oled : ThemeMode.system;
  static const themeMode = EnumPref<ThemeMode>(
    'theme_mode',
    values: ThemeMode.values,
    defaultValueProvider: _tvAwareThemeModeDefault,
  );

  /// The Custom theme's colours, or null until the theme editor first saves
  /// one. A partial or corrupt stored value also reads as null (Custom then
  /// paints the [themeMode] default) instead of a palette with made-up colours.
  static final customThemePalette = JsonPref<MonoPalette?>(
    'custom_theme_palette',
    defaultValue: null,
    encode: (palette) => json.encode(palette?.toJson()),
    decode: (raw) => raw == null ? null : MonoPalette.fromJson(raw),
  );
  static const videoPlayerNavigationEnabled = BoolPref(
    'video_player_navigation_enabled',
    defaultValueProvider: PlatformDetector.isTV,
  );
  static const enableCompanionRemoteServer = BoolPref(
    'enable_companion_remote_server',
    defaultValueProvider: PlatformDetector.isDesktopOS,
  );
  static const startInFullscreen = BoolPref('start_in_fullscreen');
  static const exitFullscreenOnPlayerClose = BoolPref('exit_fullscreen_on_player_close');

  static const playbackBufferTier = EnumPref<PlaybackBufferTier>(
    'playback_buffer_tier',
    values: PlaybackBufferTier.values,
    defaultValue: PlaybackBufferTier.auto,
  );
  static const libraryDensity = _LibraryDensityPref();
  static GridSpacing _tvAwareGridSpacingDefault() => PlatformDetector.isTV() ? GridSpacing.normal : GridSpacing.tight;
  static const gridSpacing = EnumPref<GridSpacing>(
    'grid_spacing',
    values: GridSpacing.values,
    defaultValueProvider: _tvAwareGridSpacingDefault,
  );
  static const automotiveUiScale = _AutomotiveUiScalePref();
  static const tvCornerSpotlightBackdrop = BoolPref('tv_corner_spotlight_backdrop');
  static const episodePosterMode = _EpisodePosterModePref();
  static const continueWatchingAction = EnumPref<ContinueWatchingAction>(
    'continue_watching_action',
    values: ContinueWatchingAction.values,
    defaultValue: ContinueWatchingAction.play,
  );
  static const episodeAction = EnumPref<EpisodeAction>(
    'episode_action',
    values: EpisodeAction.values,
    defaultValue: EpisodeAction.play,
  );
  static const mpvConfigText = _MpvConfigTextPref();

  static final keyboardHotkeys = JsonPref<Map<String, HotKey?>>(
    'keyboard_hotkeys',
    defaultValue: <String, HotKey?>{..._defaultKeyboardHotkeys()},
    encode: (values) => json.encode(
      values.map((key, hotkey) => MapEntry(key, hotkey == null ? const {'disabled': true} : serializeHotKey(hotkey))),
    ),
    decode: _decodeKeyboardHotkeys,
  );
  static final mediaVersionPreferences = JsonPref<Map<String, MediaVersionPreference>>(
    'media_version_preferences',
    defaultValue: const {},
    encode: (v) => json.encode(v.map((k, pref) => MapEntry(k, pref.toJson()))),
    // Legacy values were bare ints; MediaVersionPreference.fromJson accepts both.
    decode: (raw) => (raw as Map<String, dynamic>).map((k, v) => MapEntry(k, MediaVersionPreference.fromJson(v))),
  );

  /// Library-/title-scoped values for the player-sheet settings, managed by
  /// [ScopedPlayerPrefs]: property id → scope key → `{'v': value, 't': ms}`.
  static final scopedPlayerPrefValues = JsonPref<Map<String, dynamic>>(
    'scoped_player_pref_values',
    defaultValue: const {},
    encode: json.encode,
    decode: (raw) => Map<String, dynamic>.from(raw as Map),
  );

  /// Local record of when items were last played on this device
  /// (item/show globalKey → epoch ms). Written by LocalPlaybackHistory; used
  /// to pick the last-played sibling in the Continue Watching dedup (#1492).
  static final localLastPlayedAt = JsonPref<Map<String, int>>(
    'local_last_played_at',
    defaultValue: const {},
    encode: json.encode,
    decode: (raw) => (raw as Map<String, dynamic>).map((k, v) => MapEntry(k, v as int)),
  );
  static final customShaderPresets = JsonPref<List<Map<String, dynamic>>>(
    'custom_shader_presets',
    defaultValue: const [],
    encode: json.encode,
    decode: (raw) => (raw as List).cast<Map<String, dynamic>>(),
  );
  static final selectedExternalPlayer = JsonPref<ExternalPlayer>(
    'selected_external_player',
    defaultValue: KnownPlayers.systemDefault,
    encode: (p) => json.encode(p.toJson()),
    decode: (raw) => ExternalPlayer.fromJson(raw as Map<String, dynamic>),
  );
  static final customExternalPlayers = JsonPref<List<ExternalPlayer>>(
    'custom_external_players',
    defaultValue: const [],
    encode: (v) => json.encode(v.map((p) => p.toJson()).toList()),
    decode: (raw) => (raw as List).map((e) => ExternalPlayer.fromJson(e as Map<String, dynamic>)).toList(),
  );
  static final mpvPresets = JsonPref<List<MpvPreset>>(
    'mpv_config_presets',
    defaultValue: const [],
    encode: (v) => json.encode(v.map((p) => p.toJson()).toList()),
    decode: _decodeMpvPresets,
  );

  static IntPref watchedThresholdPref(ServerId serverId) => IntPref('watched_threshold_$serverId', defaultValue: 90);

  /// Library section the user last picked as a DVR recording target, keyed by
  /// subscription type (movie/show) so the two don't clobber each other.
  /// 0 = unset (only explicit picks are written; the server template default
  /// keeps applying until the user chooses).
  static IntPref dvrTargetSectionPref(ServerId serverId, int type) => IntPref('dvr_target_section_${type}_$serverId');

  /// Per-service "scrobble to this tracker" toggle.
  static BoolPref scrobblePref(TrackerService s) => BoolPref('enable_${s.name}_scrobble', defaultValue: true);

  static EnumPref<TrackerLibraryFilterMode> trackerFilterModePref(TrackerService s) => EnumPref(
    'tracker_library_filter_mode_${s.name}',
    values: TrackerLibraryFilterMode.values,
    defaultValue: TrackerLibraryFilterMode.blacklist,
  );

  static StringListPref trackerFilterIdsPref(TrackerService s) =>
      StringListPref('tracker_library_filter_ids_${s.name}');

  /// Identity-keyed preference groups. Const list literals are canonicalized,
  /// so every builder at a call site shares one fan-out for the process
  /// lifetime. Dynamic lists receive weak entries: they get the same behavior
  /// as `Listenable.merge` without accumulating in a process-lifetime map.
  final Expando<_PreferenceGroupListenable> _preferenceGroupListenables = Expando<_PreferenceGroupListenable>(
    'settings preference groups',
  );

  Listenable listenableOfAll(List<Pref<Object?>> prefs) {
    return _preferenceGroupListenables[prefs] ??= _PreferenceGroupListenable(
      prefs.map(listenableOf).toList(growable: false),
    );
  }

  SettingsService._();

  static SettingsService? _cachedInstance;

  static Future<SettingsService> getInstance() async {
    _cachedInstance ??= await BaseSharedPreferencesService.initializeInstance(() => SettingsService._());
    return _cachedInstance!;
  }

  /// Synchronous access to the singleton, or null if not yet initialized.
  static SettingsService? get instanceOrNull => _cachedInstance;

  /// Synchronous access to the bootstrapped singleton.
  static SettingsService get instance {
    final instance = _cachedInstance;
    if (instance == null) {
      throw StateError('SettingsService has not been initialized. Call SettingsService.getInstance() first.');
    }
    return instance;
  }

  /// Drop the cached singleton so the next [getInstance] call rebuilds against
  /// the current SharedPreferences state. Test-only — pair with
  /// [BaseSharedPreferencesService.resetForTesting].
  @visibleForTesting
  static void resetForTesting() {
    _cachedInstance = null;
  }

  /// 1.2.19, L-43 — the "Low-end mode" preset: one tap applies the
  /// T1/T2 defaults to the existing toggles — catalog mode Low RAM,
  /// EPG window 1 day, visual effects reduced. The pre-preset values
  /// are snapshotted first ([lowEndModeSnapshot]) so [restoreLowEndModePreset]
  /// returns to them.
  ///
  /// Image quality is NOT in the preset: no image-quality setting
  /// exists in the tree, so there is nothing to flip. The catalog-mode
  /// flip itself (runtime flag + re-sync) is the caller's job — the
  /// IPTV settings row routes it through the catalog-mode confirm
  /// flow; this method only writes the settings.
  Future<void> applyLowEndModePreset() async {
    // A second apply while already on keeps the ORIGINAL snapshot —
    // overwriting it with the preset values would make Restore a no-op.
    if (read(lowEndModeSnapshot).isEmpty) {
      final previous = jsonEncode({
        'catalogMode': read(iptvCatalogMode),
        'epgDays': read(iptvEpgDaysToLoad),
        'visualEffects': read(visualEffects).name,
      });
      await write(lowEndModeSnapshot, previous);
    }
    await write(iptvCatalogMode, 'lowRam');
    await write(iptvEpgDaysToLoad, 1);
    await write(visualEffects, VisualEffectsSetting.reduced);
  }

  /// 1.2.19, L-43 — restore the settings the preset replaced (see
  /// [applyLowEndModePreset]). No-op when the preset is off. The
  /// catalog-mode value is returned so the caller can route it through
  /// the catalog-mode confirm flow; the other two are written back
  /// directly. The snapshot is cleared first, so a failed restore never
  /// leaves a half-restored preset behind.
  Future<String> restoreLowEndModePreset() async {
    final raw = read(lowEndModeSnapshot);
    if (raw.isEmpty) return read(iptvCatalogMode);
    final previous = jsonDecode(raw);
    final catalogMode = previous is Map ? previous['catalogMode'] as String? : null;
    final epgDays = previous is Map ? (previous['epgDays'] as num?)?.toInt() : null;
    final effectsName = previous is Map ? previous['visualEffects'] as String? : null;
    final effects = VisualEffectsSetting.values
            .where((v) => v.name == effectsName)
            .firstOrNull ??
        VisualEffectsSetting.auto;
    await write(lowEndModeSnapshot, '');
    await write(iptvEpgDaysToLoad, epgDays ?? iptvEpgDaysToLoad.defaultValue);
    await write(visualEffects, effects);
    await write(iptvCatalogMode, catalogMode ?? iptvCatalogMode.defaultValue);
    return catalogMode ?? iptvCatalogMode.defaultValue;
  }

  /// Whether the "Low-end mode" preset is on (a snapshot is stored).
  bool get isLowEndModeActive => read(lowEndModeSnapshot).isNotEmpty;

  @override
  Future<void> onInit() async {
    _assertCredentialsReadable();

    const legacyRecentRoomsKey = 'watch_together_recent_rooms';
    await prefs.remove(legacyRecentRoomsKey);
    // One-way move to the mpv default: the pre-`android_use_exoplayer` pick is
    // dropped rather than carried over, and nothing reads the old key.
    await prefs.remove(_legacyUseExoPlayerKey);
    await _resetGlobalsOfKeyedPlayerScopes();

    // The custom relay of Plezy's former Watch Together protocol: no Open
    // Watch Party relay answers there.
    await prefs.remove(_legacyCustomRelayUrlKey);
    final storedRelay = readNullableString(watchPartyRelayUrl.key);
    if (storedRelay == null) return;
    final base = canonicalRelayBaseUrl(storedRelay);
    if (base == null) {
      await prefs.remove(watchPartyRelayUrl.key);
    } else if (base != storedRelay) {
      await prefs.setString(watchPartyRelayUrl.key, base);
    }
  }

  /// One-time repair for #2722: a scope switched to per-library or per-title
  /// before [PlayerSettingScopePref] reset its globals still falls back to the
  /// stale Everywhere value. The sentinel keeps later fallback writes (items
  /// without a library or title identity) from being wiped on every launch.
  Future<void> _resetGlobalsOfKeyedPlayerScopes() async {
    if (prefs.containsKey(_playerScopeGlobalsResetKey)) return;
    for (final scope in [playbackSpeedScope, shaderPresetScope, boxFitScope, syncOffsetScope]) {
      if (read(scope).keysEntries) await scope.resetGlobals(this);
    }
    await prefs.setBool(_playerScopeGlobalsResetKey, true);
  }

  /// Raises [UnreadableSensitivePreferenceException] if any stored credential
  /// has a type we cannot read.
  ///
  /// The credential stores themselves — `CredentialVault`, `TrackerAccountStore`,
  /// `SeerrSessionStore` — are consulted long after startup, where a throw
  /// would surface as an unhandled provider error rather than the repair
  /// prompt. Checking here puts the failure inside a fatal gate step, while
  /// the store is open and a surgical single-key repair is still possible
  /// (#1732).
  ///
  /// One pass over the already-cached key set; no I/O.
  void _assertCredentialsReadable() {
    for (final key in prefs.keys) {
      if (isSensitivePrefKey(key)) readTolerantString(prefs, key);
    }
  }

  static Map<String, HotKey> defaultKeyboardHotkeys() => _defaultKeyboardHotkeys();

  /// Unknown libraries are allowed only when no filter is configured.
  bool isLibraryAllowedForTracker(TrackerService service, String? libraryGlobalKey) {
    final filterIds = read(trackerFilterIdsPref(service));
    final mode = read(trackerFilterModePref(service));
    if (libraryGlobalKey == null) {
      return mode == TrackerLibraryFilterMode.blacklist && filterIds.isEmpty;
    }
    final inList = filterIds.contains(libraryGlobalKey);
    return mode == TrackerLibraryFilterMode.blacklist ? !inList : inList;
  }

  static bool validCustomPlayerFields(String name, String value) => name.trim().isNotEmpty && value.trim().isNotEmpty;

  static void validateCustomExternalPlayers(List<ExternalPlayer> players) {
    final ids = <String>{};
    for (final player in players) {
      if (!player.isCustom ||
          player.id.trim().isEmpty ||
          KnownPlayers.findById(player.id) != null ||
          !ids.add(player.id) ||
          player.customType == null ||
          !validCustomPlayerFields(player.name, player.customValue ?? '')) {
        throw const FormatException('Invalid custom player definition');
      }
    }
  }

  Future<void> replaceCustomExternalPlayers(
    List<ExternalPlayer> players, {
    void Function()? checkCurrent,
    bool resetOverride = false,
  }) async {
    validateCustomExternalPlayers(players);
    checkCurrent?.call();
    final selected = read(selectedExternalPlayer);
    if (resetOverride) {
      await reset(customExternalPlayers, checkCurrent: checkCurrent);
    } else {
      await write(customExternalPlayers, players, checkCurrent: checkCurrent);
    }
    checkCurrent?.call();
    if (selected.isCustom) {
      final replacement = players.where((p) => p.id == selected.id).firstOrNull;
      await write(
        selectedExternalPlayer,
        replacement ?? selectedExternalPlayer.resolvedDefault,
        checkCurrent: checkCurrent,
      );
    }
  }

  Future<void> selectExternalPlayer(
    ExternalPlayer player, {
    void Function()? checkCurrent,
    bool resetOverride = false,
  }) async {
    if (player.isCustom && !read(customExternalPlayers).any((p) => p.id == player.id)) {
      throw const FormatException('Unknown custom player');
    }
    checkCurrent?.call();
    if (resetOverride) {
      await reset(selectedExternalPlayer, checkCurrent: checkCurrent);
    } else {
      await write(selectedExternalPlayer, player, checkCurrent: checkCurrent);
    }
  }

  Future<void> removeCustomExternalPlayer(String id) =>
      replaceCustomExternalPlayers(read(customExternalPlayers).where((p) => p.id != id).toList());

  /// Parse raw config text into a `Map<String, String>` (skip blanks and # comments).
  ///
  /// Like mpv's own config-file parser, one pair of matching quotes around the
  /// whole value is stripped (`sub-font = 'Netflix Sans'`). These values are
  /// applied through the property API, which takes strings verbatim, so an
  /// unstripped quote silently selects a nonexistent font family or fails a
  /// numeric parse (#2025).
  static Map<String, String> parseMpvConfigText(String text) {
    final result = <String, String>{};
    for (final line in text.split('\n')) {
      final trimmed = line.trim();
      if (trimmed.isEmpty || trimmed.startsWith('#')) continue;
      final eqIndex = trimmed.indexOf('=');
      if (eqIndex <= 0) continue;
      final k = trimmed.substring(0, eqIndex).trim();
      var v = trimmed.substring(eqIndex + 1).trim();
      if (v.length >= 2 && (v[0] == "'" || v[0] == '"') && v[v.length - 1] == v[0]) {
        v = v.substring(1, v.length - 1);
      }
      if (k.isNotEmpty) result[k] = v;
    }
    return result;
  }

  /// Save a new preset (overwrites existing with same name).
  Future<void> saveMpvPreset(String name, String text) async {
    if (name.trim().isEmpty) throw const FormatException('A preset name is required');
    final presets = read(mpvPresets).where((p) => p.name != name).toList();
    presets.add(MpvPreset(name: name, text: text, createdAt: DateTime.now()));
    await write(mpvPresets, presets);
  }

  Future<void> deleteMpvPreset(String name) async {
    final presets = read(mpvPresets).where((p) => p.name != name).toList();
    await write(mpvPresets, presets);
  }

  Future<void> replaceMpvPresets(List<({String name, String text})> values, {void Function()? checkCurrent}) async {
    final names = <String>{};
    for (final value in values) {
      if (value.name.trim().isEmpty || !names.add(value.name)) throw const FormatException('Invalid preset name');
    }
    final previous = {for (final preset in read(mpvPresets)) preset.name: preset};
    final now = DateTime.now();
    final presets = [
      for (final value in values)
        MpvPreset(name: value.name, text: value.text, createdAt: previous[value.name]?.createdAt ?? now),
    ];
    checkCurrent?.call();
    await write(mpvPresets, presets, checkCurrent: checkCurrent);
  }

  static const _modifierMap = <String, HotKeyModifier>{
    'alt': HotKeyModifier.alt,
    'control': HotKeyModifier.control,
    'shift': HotKeyModifier.shift,
    'meta': HotKeyModifier.meta,
    'capsLock': HotKeyModifier.capsLock,
    'fn': HotKeyModifier.fn,
  };

  static Map<String, dynamic> serializeHotKey(HotKey hotKey) {
    // Use USB HID code for reliable serialization across debug/release modes.
    final usbHidCode = hotKey.key.usbHidUsage.toRadixString(16).padLeft(8, '0');
    return {'key': usbHidCode, 'modifiers': hotKey.modifiers?.map((m) => m.name).toList() ?? []};
  }

  static HotKey? deserializeHotKey(Map<String, dynamic> data) {
    try {
      final keyString = data['key'] as String;
      final modifierNames = (data['modifiers'] as List<dynamic>).cast<String>();
      final modifiers = modifierNames
          .map((name) => _modifierMap[name])
          .where((m) => m != null)
          .cast<HotKeyModifier>()
          .toList();
      // Try parsing as USB HID code first (new format), fall back to string parsing.
      final usbHidCode = int.tryParse(keyString, radix: 16);
      final key = usbHidCode != null ? PhysicalKeyboardKey(usbHidCode) : _findKeyByString(keyString);
      if (key != null) {
        return HotKey(key: key, modifiers: modifiers.isNotEmpty ? modifiers : null);
      }
    } catch (_) {
      // Ignore deserialization errors.
    }
    return null;
  }

  // Pattern-based key name matching (lowercase keys for case-insensitive matching).
  static const _keyNameMap = <String, PhysicalKeyboardKey>{
    'space': PhysicalKeyboardKey.space,
    'backspace': PhysicalKeyboardKey.backspace,
    'delete': PhysicalKeyboardKey.delete,
    'enter': PhysicalKeyboardKey.enter,
    'escape': PhysicalKeyboardKey.escape,
    'tab': PhysicalKeyboardKey.tab,
    'capslock': PhysicalKeyboardKey.capsLock,
    'arrowleft': PhysicalKeyboardKey.arrowLeft,
    'arrowup': PhysicalKeyboardKey.arrowUp,
    'arrowright': PhysicalKeyboardKey.arrowRight,
    'arrowdown': PhysicalKeyboardKey.arrowDown,
    'home': PhysicalKeyboardKey.home,
    'end': PhysicalKeyboardKey.end,
    'pageup': PhysicalKeyboardKey.pageUp,
    'pagedown': PhysicalKeyboardKey.pageDown,
    'equal': PhysicalKeyboardKey.equal,
    'minus': PhysicalKeyboardKey.minus,
  };

  static const _functionKeyMap = <String, PhysicalKeyboardKey>{
    'f1': PhysicalKeyboardKey.f1,
    'f2': PhysicalKeyboardKey.f2,
    'f3': PhysicalKeyboardKey.f3,
    'f4': PhysicalKeyboardKey.f4,
    'f5': PhysicalKeyboardKey.f5,
    'f6': PhysicalKeyboardKey.f6,
    'f7': PhysicalKeyboardKey.f7,
    'f8': PhysicalKeyboardKey.f8,
    'f9': PhysicalKeyboardKey.f9,
    'f10': PhysicalKeyboardKey.f10,
    'f11': PhysicalKeyboardKey.f11,
    'f12': PhysicalKeyboardKey.f12,
  };

  static const _digitKeyMap = <String, PhysicalKeyboardKey>{
    'digit0': PhysicalKeyboardKey.digit0,
    'digit1': PhysicalKeyboardKey.digit1,
    'digit2': PhysicalKeyboardKey.digit2,
    'digit3': PhysicalKeyboardKey.digit3,
    'digit4': PhysicalKeyboardKey.digit4,
    'digit5': PhysicalKeyboardKey.digit5,
    'digit6': PhysicalKeyboardKey.digit6,
    'digit7': PhysicalKeyboardKey.digit7,
    'digit8': PhysicalKeyboardKey.digit8,
    'digit9': PhysicalKeyboardKey.digit9,
  };

  static const _letterKeyMap = <String, PhysicalKeyboardKey>{
    'keya': PhysicalKeyboardKey.keyA,
    'keyb': PhysicalKeyboardKey.keyB,
    'keyc': PhysicalKeyboardKey.keyC,
    'keyd': PhysicalKeyboardKey.keyD,
    'keye': PhysicalKeyboardKey.keyE,
    'keyf': PhysicalKeyboardKey.keyF,
    'keyg': PhysicalKeyboardKey.keyG,
    'keyh': PhysicalKeyboardKey.keyH,
    'keyi': PhysicalKeyboardKey.keyI,
    'keyj': PhysicalKeyboardKey.keyJ,
    'keyk': PhysicalKeyboardKey.keyK,
    'keyl': PhysicalKeyboardKey.keyL,
    'keym': PhysicalKeyboardKey.keyM,
    'keyn': PhysicalKeyboardKey.keyN,
    'keyo': PhysicalKeyboardKey.keyO,
    'keyp': PhysicalKeyboardKey.keyP,
    'keyq': PhysicalKeyboardKey.keyQ,
    'keyr': PhysicalKeyboardKey.keyR,
    'keys': PhysicalKeyboardKey.keyS,
    'keyt': PhysicalKeyboardKey.keyT,
    'keyu': PhysicalKeyboardKey.keyU,
    'keyv': PhysicalKeyboardKey.keyV,
    'keyw': PhysicalKeyboardKey.keyW,
    'keyx': PhysicalKeyboardKey.keyX,
    'keyy': PhysicalKeyboardKey.keyY,
    'keyz': PhysicalKeyboardKey.keyZ,
  };

  static PhysicalKeyboardKey? _findKeyByString(String keyString) {
    final normalized = keyString.toLowerCase();

    // Try extracting USB HID code from toString() output:
    // PhysicalKeyboardKey#ec9ed(usbHidUsage: "0x0007002c", debugName: "Space")
    final usbHidMatch = RegExp(r'usbhidusage: "0x([0-9a-f]+)"').firstMatch(normalized);
    if (usbHidMatch != null) {
      final code = int.tryParse(usbHidMatch.group(1)!, radix: 16);
      if (code != null) return PhysicalKeyboardKey(code);
    }

    for (final entry in _keyNameMap.entries) {
      if (normalized.contains(entry.key)) return entry.value;
    }
    // Function keys before digits to avoid f1 matching f10.
    for (final entry in _functionKeyMap.entries) {
      if (normalized.contains(entry.key)) return entry.value;
    }
    for (final entry in _digitKeyMap.entries) {
      if (normalized.contains(entry.key)) return entry.value;
    }
    for (final entry in _letterKeyMap.entries) {
      if (normalized.contains(entry.key)) return entry.value;
    }

    return null;
  }

  /// Preference registry behind "Reset All Settings" and settings export.
  /// Every participating preference is named exactly once, in the group that
  /// states its policy; anything absent from all three groups takes part in
  /// neither surface (credentials, runtime state, migration sentinels).
  ///
  /// Group one: reset *and* exported — the ordinary case.
  static final List<Pref<Object?>> _resetAndPortablePrefs = [
    enableHardwareDecoding,
    liveLowLatencyZapping,
    benchmarkMode,
    enableHDR,
    hdrToneMapping,
    viewMode,
    seekTimeSmall,
    seekTimeLarge,
    showHeroSection,
    sleepTimerDuration,
    audioSyncOffset,
    subtitleSyncOffset,
    subtitleSearchLanguage,
    volume,
    subtitleFontSize,
    subtitleTextColor,
    subtitleBorderSize,
    subtitleBorderColor,
    subtitleBackgroundColor,
    subtitleBackgroundOpacity,
    rememberTrackSelections,
    followServerTrackSelections,
    downloadOnWifiOnly,
    backgroundDownloadWarningAcknowledged,
    downloadIncludeSpecials,
    autoCheckUpdatesOnStartup,
    showPerformanceOverlay,
    autoHidePerformanceOverlay,
    enableDiscordRPC,
    // Scrobble toggle, one per tracker service.
    for (final s in TrackerService.values) scrobblePref(s),
    matchContentFrameRate,
    matchContentResolution,
    tunneledPlayback,
    dvConversionMode,
    disableDolbyVision,
    hdrSdrConversion,
    musicVolume,
    resumeMusicOnLaunch,
    autoPlayNextEpisode,
    playNextCountdown,
    shuffleStartsFromBeginning,
    gestureBrightnessSwipe,
    gestureVolumeSwipe,
    gesturePinchToZoom,
    rememberBrightnessLevel,
    directPlayCoveredQuality,
    deinterlaceMode,
    playerAlwaysOnTop,
    specialsOrdering,
    useExoPlayer,
    startupSection,
    showExploreTab,
    alwaysKeepSidebarOpen,
    librariesSectionExpanded,
    showUnwatchedCount,
    showWatchedIndicators,
    showEpisodeNumberOnCards,
    showSeasonPostersOnTabs,
    hideSpoilers,
    showNavBarLabels,
    globalShaderPreset,
    requireProfileSelectionOnOpen,
    useExternalPlayer,
    forceTvMode,
    visualEffects,
    ambientLighting,
    audioPassthrough,
    audioNormalization,
    audioChannelLimit,
    audioDownmixNormalize,
    appLocale,
    autoPip,
    maxVolume,
    downmixCenterBoost,
    subtitlePosition,
    subtitleUseMargins,
    subtitleAnchorToScreen,
    defaultPlaybackSpeed,
    defaultBoxFitMode,
    defaultVideoZoom,
    playbackSpeedScope,
    shaderPresetScope,
    boxFitScope,
    videoZoomScope,
    syncOffsetScope,
    scopedPlayerPrefValues,
    themeMode,
    customThemePalette,
    videoPlayerNavigationEnabled,
    playbackBufferTier,
    libraryDensity,
    gridSpacing,
    automotiveUiScale,
    tvCornerSpotlightBackdrop,
    episodePosterMode,
    continueWatchingAction,
    episodeAction,
    keyboardHotkeys,
    // Library filters, one pair per tracker service.
    for (final s in TrackerService.values) ...[trackerFilterModePref(s), trackerFilterIdsPref(s)],
  ];

  /// Group two: exported but *not* reset. Mirrors the original reset surface —
  /// user-customized data (intro/credits regex patterns) and opt-in toggles
  /// prior versions didn't reset, so behavior stays identical for users.
  static final List<Pref<Object?>> _portableOnlyPrefs = [
    rewindOnResume,
    tvFullCardLayout,
    focusGlow,
    useGlobalHubs,
    showServerNameOnHubs,
    groupLibrariesByServer,
    rotationLocked,
    subAssOverride,
    subtitleRenderResolution,
    subtitleBold,
    subtitleItalic,
    showChapterMarkersOnTimeline,
    clickVideoTogglesPlayback,
    skipIntroMode,
    skipCreditsMode,
    forceSkipMarkerFallback,
    autoSkipDelay,
    introPattern,
    creditsPattern,
    autoRemoveWatchedDownloads,
    defaultQualityPreset,
    cellularQualityPreset,
    musicQualityPreset,
    liveTvDefaultFavorites,
    liveTvDefaultTab,
    liveTvGuideSize,
    cableBoxGuideBeta,
    liveTvGuideOpenPosition,
    liveTvGuideLastChannelKey,
    liveTvGuideLastGridStartEpoch,
    liveTvGuideShowEpisodeLine,
    miniPlayerEngine,
    iptvShowCatchUpBadge,
    iptvXtreamUserAgent,
    iptvXtreamUserAgentCustom,
    iptvSuperSpoof,
    iptvSuperSpoofUserAgent,
    iptvSuperSpoofTransport,
    iptvSuperSpoofHeaders,
    iptvSuperSpoofStreams,
    iptvLiveTs,
    iptvPreferIpv4,
    iptvWarpVpn,
    iptvWarpTermsAccepted,
    iptvWarpRegistration,
    iptvWarpTransport,
    iptvWarpMasqueVhttp,
    iptvCatalogSyncIntervalHours,
    iptvLargeDownloadsWifiOnly,
    iptvCatalogMode,
    iptvPauseDownloadsWhileWatching,
    iptvDownloadRunTimeoutMinutes,
    iptvEpgUsPresetDefault,
    matchRefreshRate,
    matchDynamicRange,
    displaySwitchDelay,
    enableCompanionRemoteServer,
    startInFullscreen,
    exitFullscreenOnPlayerClose,
  ];

  /// Group three: reset but *not* exported — device-local paths, endpoints and
  /// per-device state plus user-authored player configuration, none of which
  /// should travel between installations.
  static final List<Pref<Object?>> _resetOnlyPrefs = [
    customDownloadPathType,
    mediaVersionPreferences,
    localLastPlayedAt,
    customDownloadPath,
    mpvConfigText,
    mpvPresets,
    customShaderPresets,
    selectedExternalPlayer,
    customExternalPlayers,
    watchPartyRelayUrl,
    companionRemoteLastHostAddress,
    rememberedBrightnessLevel,
    refusedVideoCodecs,
    audioOutputDevice,
  ];

  /// Settings that "Reset All Settings" actually resets.
  static List<Pref<Object?>> get _resettablePrefs => [..._resetAndPortablePrefs, ..._resetOnlyPrefs];

  /// Settings carried by settings export/import files.
  static List<Pref<Object?>> get portablePrefs => [..._resetAndPortablePrefs, ..._portableOnlyPrefs];

  /// Public local settings inventory. Export/reset policy remains independent.
  /// Compound resources are exposed through their owning domain APIs instead.
  static final List<Pref<Object?>> editableAppPrefs = List.unmodifiable([
    for (final pref in [..._resetAndPortablePrefs, ..._portableOnlyPrefs])
      if (pref != backgroundDownloadWarningAcknowledged &&
          pref != scopedPlayerPrefValues &&
          pref != keyboardHotkeys &&
          pref != globalShaderPreset)
        pref,
    mpvConfigText,
    watchPartyRelayUrl,
    rememberedBrightnessLevel,
  ]);

  /// Numeric constraints used by both the settings tiles and typed callers.
  static (num, num)? numericBounds(Pref<Object?> pref) => switch (pref.key) {
    'seek_time_small' || 'seek_time_large' => (1, 120),
    'rewind_on_resume' || 'display_switch_delay' => (0, 10),
    'sleep_timer_duration' => (5, 240),
    'play_next_countdown' => (0, 30),
    'auto_skip_delay' => (1, 30),
    'subtitle_font_size' => (10, 80),
    'subtitle_border_size' => (0, 5),
    'subtitle_position' => (0, 150),
    'subtitle_background_opacity' || 'music_volume' => (0, 100),
    'volume' => (0, 300),
    'max_volume' => (100, 300),
    'downmix_center_boost' => (0, 12),
    'default_playback_speed' => (minimumPlaybackRate, maximumPlaybackRate),
    'default_box_fit_mode' => (0, 2),
    'default_video_zoom' => (minimumVideoZoom, maximumVideoZoom),
    'library_density' => (LibraryDensity.min, LibraryDensity.max),
    'automotive_ui_scale' => (AutomotiveUiScale.min, AutomotiveUiScale.max),
    'remembered_brightness_level' => (-1, 1),
    _ => null,
  };

  static bool isValidSkipPattern(String value) {
    if (value.trim().isEmpty) return false;
    try {
      RegExp(value, caseSensitive: false);
      return true;
    } on FormatException {
      return false;
    }
  }

  static void validateEditableValue(Pref<Object?> pref, Object? value) {
    final bounds = numericBounds(pref);
    if (value is num && (!value.isFinite || (bounds != null && (value < bounds.$1 || value > bounds.$2)))) {
      throw const FormatException('Value is outside the supported range');
    }
    if ((pref == introPattern || pref == creditsPattern) && !isValidSkipPattern(value as String)) {
      throw const FormatException('Expected a nonempty valid regular expression');
    }
    if (pref == subtitleSearchLanguage && value != null && LanguageCodes.getIso6391Code(value as String) == null) {
      throw const FormatException('Expected an ISO 639 language code');
    }
    if (pref == rememberedBrightnessLevel && value is num && value < 0 && value != -1) {
      throw const FormatException('Brightness must be -1 (unset) or in 0..1');
    }
    if (pref == subtitleTextColor || pref == subtitleBorderColor || pref == subtitleBackgroundColor) {
      if (value is! String || !RegExp(r'^#[0-9a-fA-F]{6}$').hasMatch(value)) {
        throw const FormatException('Expected a six-digit hex color');
      }
    }
    if (pref == startupSection && !startupSectionTabs.contains(value)) {
      throw const FormatException('Unsupported startup section');
    }
    if (pref is StringListPref) {
      final values = value as List<String>;
      if (values.any((v) => v.trim().isEmpty) || values.toSet().length != values.length) {
        throw const FormatException('Expected unique nonempty identifiers');
      }
    }
  }

  Future<void> resetAllSettings() async {
    // Materialize an unread legacy choice before retiring its old key, just as
    // if it had already been read — but only where the new preference survives
    // the reset (the portable-only marker modes); the rest are reset anyway.
    final resettable = _resettablePrefs.toSet();
    for (final entry in legacyBoolPrefs.entries) {
      final pref = entry.value;
      if (!resettable.contains(pref) && !prefs.containsKey(pref.key)) {
        final legacyValue = readNullableBool(entry.key);
        if (legacyValue != null) await pref.writeTo(this, pref.fromLegacy(legacyValue));
      }
      await prefs.remove(entry.key);
    }
    await Future.wait([
      ..._resettablePrefs.map((p) => prefs.remove(p.key)),
      // Legacy migration sentinels — removed alongside the keys they guarded.
      prefs.remove(_legacyUseSeasonPosterKey),
      prefs.remove(_legacyMpvConfigEntriesKey),
      prefs.remove(_legacyBufferSizeKey),
      prefs.remove(_legacyDemuxerModeKey),
      prefs.remove(_bufferSizeMigratedKey),
    ]);
    refreshListenables();
  }

  /// Push current stored values into every active listenable. Use after bulk
  /// operations that bypass [write] (e.g. import-from-file rewrites the
  /// underlying SharedPreferences directly).
  void refreshListenables() {
    refreshActiveListenables();
  }

  Future<void> clearImageCache() async {
    PaintingBinding.instance.imageCache.clear();
    PaintingBinding.instance.imageCache.clearLiveImages();
    await PlexImageCacheManager.instance.emptyCache();
  }
}
