import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';

import 'app_logger.dart';
import 'device_channel.dart';
import '../services/lowend/phase_rss_sampler.dart';
import '../services/main_thread_watchdog.dart';

enum AndroidStartupPhase {
  nativeOnCreate('native_on_create'),
  dartMain('dart_main'),
  runApp('runApp'),
  firstFrame('first_frame'),
  databaseOpenStarted('database_open_started'),
  databaseReady('database_ready'),
  credentialsLoaded('credentials_loaded'),
  // 1.6.45 — Fire Stick boot crash: the app dies after
  // `credentials_loaded` with no further mark, so each step in the
  // credentials→bind window gets its own phase. A death between two
  // marks names the step in the next dump instead of stopping at
  // `credentials_loaded`.
  profileReloadDone('profile_reload_done'),
  anchorMigrationDone('anchor_migration_done'),
  deepLinkDone('deep_link_done'),
  startupProfileClaimed('startup_profile_claimed'),
  bindingStarted('binding_started'),
  bindingSettled('binding_settled'),
  mainScreen('main_screen');

  const AndroidStartupPhase(this.id);

  final String id;
}

enum AndroidUiState {
  mainScreen('main_screen'),
  player('player');

  const AndroidUiState(this.id);

  final String id;
}

/// Best-effort bridge for the newest Android 11+ historical process exit.
abstract final class AndroidExitDiagnostics {
  static const _allowedReasons = {
    'exit_self',
    'signaled',
    'low_memory',
    'crash',
    'native_crash',
    'anr',
    'initialization_failure',
    'permission_change',
    'excessive_resource_usage',
    'user_requested',
    'dependency_died',
    'freezer',
    'package_state_change',
    'package_updated',
    'other',
  };

  static const _allowedAbis = {'arm64-v8a', 'armeabi-v7a', 'x86_64', 'x86', 'unknown'};
  static const _allowedCodecContexts = {
    'audio:aac',
    'audio:ac3',
    'audio:eac3',
    'audio:dts',
    'audio:truehd',
    'audio:flac',
    'audio:pcm',
    'audio:other',
    'video:dolby_vision',
    'video:hevc',
    'video:avc',
    'video:other',
  };
  static const _allowedUiStates = {'startup', 'authentication', 'main_screen', 'player', 'player_disposed'};
  static const _allowedStartupPhases = {
    'native_on_create',
    'dart_main',
    'runApp',
    'first_frame',
    'database_open_started',
    'database_ready',
    'credentials_loaded',
    'profile_reload_done',
    'anchor_migration_done',
    'deep_link_done',
    'startup_profile_claimed',
    'binding_started',
    'binding_settled',
    'main_screen',
  };
  static final _decoderNamePattern = RegExp(r'^[A-Za-z0-9_.:-]{1,96}$');
  static final _descriptionPattern = RegExp(r'^[A-Za-z0-9 _.:,()\[\]#<>/=-]{1,120}$');
  static const _maxMemoryKb = 64 * 1024 * 1024;
  static final _startupWatch = Stopwatch()..start();
  static var _nativeOnCreateRecorded = false;
  static var _lastElapsedMs = 0;

  /// Persists and records one fixed, privacy-safe startup phase.
  static void markStartupPhase(AndroidStartupPhase phase) {
    try {
      // 1.2.22 §63.6: the phase is also a watchdog breadcrumb — an ANR
      // during startup then shows its last phase in the next dump. A
      // no-op until the watchdog starts (a saver launch must never write
      // into the previous run's ring).
      MainThreadWatchdog.instance.note('startup:${phase.id}');
      if (Platform.isAndroid && !_nativeOnCreateRecorded) {
        _nativeOnCreateRecorded = true;
        _recordPhase(AndroidStartupPhase.nativeOnCreate.id, 0);
      }
      final measuredMs = _startupWatch.elapsedMilliseconds;
      final elapsedMs = measuredMs < _lastElapsedMs ? _lastElapsedMs : measuredMs;
      _lastElapsedMs = elapsedMs;
      _recordPhase(phase.id, elapsedMs);
      // L-51: every phase mark also samples RSS (one syscall) — the
      // dump's Phase RSS table attributes the peak to its phase. The
      // sampler never throws; the phase mark must never fail.
      PhaseRssSampler.instance.sample(phase.id);
      if (Platform.isAndroid) {
        unawaited(_persistStartupPhase(phase.id));
      }
    } catch (_) {
      // Startup diagnostics must never affect the startup path.
    }
  }

  static void _recordPhase(String phase, int elapsedMs) {
    try {
      appLogger.i('Startup phase: phase=$phase elapsedMs=$elapsedMs');
    } catch (_) {
      // Local logging is best-effort.
    }
  }

  static Future<void> _persistStartupPhase(String phase) async {
    try {
      await deviceChannel.invokeMethod<bool>('setStartupPhase', phase);
    } catch (_) {
      // Native phase persistence is best-effort.
    }
  }

  static Future<void> markUiState(AndroidUiState state) async {
    if (!Platform.isAndroid) return;
    try {
      await deviceChannel.invokeMethod<bool>('setRuntimeUiState', state.id);
    } catch (_) {
      // Runtime diagnostics are best-effort and must never affect navigation.
    }
  }

  /// Read the native previous-exit report without logging or sending it
  /// (1.2.22 §63.6): the native record is ONE-SHOT — a second
  /// `getPreviousExit` call returns null — so main() reads it BEFORE
  /// the saver decision and holds it (see [holdPreviousExitReport]);
  /// on a saver launch [logPreviousExit] never runs, and without the
  /// early read the dump's "Previous exit" line goes stale. Returns null
  /// off Android, when there is no record, or when the record fails the
  /// allow-lists. Never throws.
  static Future<Map<String, Object?>?> readPreviousExitReport() async {
    if (!Platform.isAndroid) return null;
    try {
      final raw = await deviceChannel.invokeMapMethod<String, Object?>('getPreviousExit');
      return _validate(raw);
    } catch (e) {
      // 1.2.22 §63.6: the runtime type is logged so a re-wrapped
      // channel error is visible (same class as the Bug 4 timeout).
      try {
        appLogger.d('Previous-exit read failed (${e.runtimeType})');
      } catch (_) {}
      return null;
    }
  }

  /// The pre-read report main() took before the saver decision. Held
  /// here so [logPreviousExit] — which runs much later, in normal
  /// startup — can log the SAME record instead of re-reading
  /// the channel (which would return null). 1.6.45 I2: the report stays
  /// held for the whole session (it is NOT cleared after logging any
  /// more) so the Logs screen can still read the dead run's
  /// process-state summary and ANR trace path when the user submits —
  /// the native one-shot already prevents a second read, and
  /// [logPreviousExit] runs once per startup, so clearing bought
  /// nothing and hid the evidence (the #21/#23 gap).
  static Map<String, Object?>? _heldPreviousExitReport;

  static void holdPreviousExitReport(Map<String, Object?>? report) {
    _heldPreviousExitReport = report;
  }

  /// 1.6.45 I2: the held previous-exit report WITHOUT consuming it —
  /// for the Logs screen's submit header, which needs the dead run's
  /// `processStateSummary` and `tracePath` long after startup logged
  /// the same record.
  static Map<String, Object?>? get heldPreviousExitReportForDiagnostics => _heldPreviousExitReport;

  /// Records a native-sanitized previous-exit report in local logs.
  /// 1.2.22 §66 (U4): nothing is sent anywhere any more — the Sentry send
  /// is cut; the record lives in the local log, where the user can submit
  /// it from Settings › Logs.
  ///
  /// Native persistence makes this one-shot across launches. Every failure is
  /// intentionally contained because historical diagnostics must not affect
  /// startup.
  static Future<void> logPreviousExit() async {
    if (!Platform.isAndroid) return;
    try {
      // 1.2.22 §63.6: prefer the report main() read before the saver
      // decision — re-reading the channel here returns null (one-shot).
      // 1.6.45 I2: the held report is NOT cleared — the Logs screen
      // reads it later for the submit header.
      final report = _heldPreviousExitReport ?? await readPreviousExitReport();
      if (report == null) return;

      appLogger.w(
        'Previous Android application exit: '
        'reason=${report['reason']} status=${report['status']} '
        'importance=${report['importance']} timestamp=${report['timestamp']} '
        'deviceModel=${report['deviceModel']} apiLevel=${report['apiLevel']} '
        'abi=${report['abi']} lowRam=${report['lowRam']} '
        'startupPhase=${report['startupPhase'] ?? 'omitted'} '
        'description=${report['description'] ?? 'omitted'} '
        'pssKb=${report['pssKb'] ?? 'omitted'} rssKb=${report['rssKb'] ?? 'omitted'} '
        'codecContext=${report['codecContext'] ?? 'omitted'} '
        'channels=${report['channelCount'] ?? 'omitted'} sampleRate=${report['sampleRate'] ?? 'omitted'} '
        'decoder=${report['selectedDecoder'] ?? 'omitted'} '
        'passthrough=${report['passthroughEnabled'] ?? 'omitted'} '
        'downmix=${report['downmixEnabled'] ?? 'omitted'} '
        'normalization=${report['normalizationEnabled'] ?? 'omitted'} '
        'uiState=${report['uiState'] ?? 'omitted'} '
        // 1.6.45: the dead run's op label and the ANR trace's fate, so
        // the log scan can recover them even when the held report is
        // gone (and so an old submitted log still names the step).
        'processStateSummary=${report['processStateSummary'] ?? 'omitted'} '
        'traceStatus=${report['traceStatus'] ?? 'omitted'}',
      );
    } catch (e) {
      // Historical diagnostics are best-effort and must never escape startup.
      // The runtime type is logged so a re-wrapped failure is visible.
      try {
        appLogger.d('Previous-exit log failed (${e.runtimeType})');
      } catch (_) {}
    }
  }

  static Map<String, Object?>? _validate(Map<String, Object?>? raw) {
    if (raw == null) return null;
    final reason = raw['reason'];
    final status = raw['status'];
    final importance = raw['importance'];
    final timestamp = raw['timestamp'];
    final deviceModel = raw['deviceModel'];
    final apiLevel = raw['apiLevel'];
    final abi = raw['abi'];
    final lowRam = raw['lowRam'];
    final startupPhase = raw['startupPhase'];
    final description = raw['description'];
    final pssKb = raw['pssKb'];
    final rssKb = raw['rssKb'];
    final codecContext = raw['codecContext'];
    final channelCount = raw['channelCount'];
    final sampleRate = raw['sampleRate'];
    final selectedDecoder = raw['selectedDecoder'];
    final passthroughEnabled = raw['passthroughEnabled'];
    final downmixEnabled = raw['downmixEnabled'];
    final normalizationEnabled = raw['normalizationEnabled'];
    final uiState = raw['uiState'];
    if (reason is! String || !_allowedReasons.contains(reason)) return null;
    if (status is! int || importance is! int || timestamp is! int) return null;
    if (deviceModel is! String ||
        deviceModel.isEmpty ||
        deviceModel.length > 80 ||
        deviceModel.runes.any(_isControlCharacter)) {
      return null;
    }
    if (apiLevel is! int || apiLevel < 1 || abi is! String || !_allowedAbis.contains(abi) || lowRam is! bool) {
      return null;
    }
    if (startupPhase != null && (startupPhase is! String || !_allowedStartupPhases.contains(startupPhase))) {
      return null;
    }
    if (description != null && (description is! String || !_descriptionPattern.hasMatch(description))) return null;
    if (pssKb != null && !_isMemoryKb(pssKb)) return null;
    if (rssKb != null && !_isMemoryKb(rssKb)) return null;
    if (codecContext != null && (codecContext is! String || !_allowedCodecContexts.contains(codecContext))) return null;
    if (channelCount != null && (channelCount is! int || channelCount < 1 || channelCount > 32)) return null;
    if (sampleRate != null && (sampleRate is! int || sampleRate < 1 || sampleRate > 768000)) return null;
    if (selectedDecoder != null && (selectedDecoder is! String || !_decoderNamePattern.hasMatch(selectedDecoder))) {
      return null;
    }
    if (passthroughEnabled != null && passthroughEnabled is! bool) return null;
    if (downmixEnabled != null && downmixEnabled is! bool) return null;
    if (normalizationEnabled != null && normalizationEnabled is! bool) return null;
    if (uiState != null && (uiState is! String || !_allowedUiStates.contains(uiState))) return null;
    // 1.6.39 — ANR evidence: the persisted trace's path (native wrote
    // the file, this side only reads it) and the op label the dead
    // process pushed. Both are fixed shapes; anything else fails the
    // whole report, never just the field.
    final tracePath = raw['tracePath'];
    if (tracePath != null &&
        (tracePath is! String ||
            tracePath.isEmpty ||
            tracePath.length > 512 ||
            tracePath.runes.any(_isControlCharacter))) {
      return null;
    }
    final processStateSummary = raw['processStateSummary'];
    if (processStateSummary != null &&
        (processStateSummary is! String ||
            processStateSummary.isEmpty ||
            processStateSummary.length > 256 ||
            processStateSummary.runes.any(_isControlCharacter))) {
      return null;
    }
    // 1.6.45: why the ANR trace is or isn't there — the native side
    // knows (stream null vs persist failed) and the Dart side cannot
    // tell them apart. 'kept' (a trace file was written),
    // 'no-trace' (the system kept no trace for this exit),
    // 'persist-failed' (the stream existed but could not be saved).
    // Anything else fails the whole report, never just the field.
    const allowedTraceStatuses = {'kept', 'no-trace', 'persist-failed'};
    final traceStatus = raw['traceStatus'];
    if (traceStatus != null && (traceStatus is! String || !allowedTraceStatuses.contains(traceStatus))) {
      return null;
    }
    return <String, Object?>{
      'reason': reason,
      'status': status,
      'importance': importance,
      'timestamp': timestamp,
      'deviceModel': deviceModel,
      'apiLevel': apiLevel,
      'abi': abi,
      'lowRam': lowRam,
      if (startupPhase case final String safeStartupPhase) 'startupPhase': safeStartupPhase,
      if (description case final String safeDescription) 'description': safeDescription,
      if (pssKb case final int safePssKb) 'pssKb': safePssKb,
      if (rssKb case final int safeRssKb) 'rssKb': safeRssKb,
      if (codecContext case final String safeCodecContext) 'codecContext': safeCodecContext,
      if (channelCount case final int safeChannelCount) 'channelCount': safeChannelCount,
      if (sampleRate case final int safeSampleRate) 'sampleRate': safeSampleRate,
      if (selectedDecoder case final String safeSelectedDecoder) 'selectedDecoder': safeSelectedDecoder,
      if (passthroughEnabled case final bool safePassthroughEnabled) 'passthroughEnabled': safePassthroughEnabled,
      if (downmixEnabled case final bool safeDownmixEnabled) 'downmixEnabled': safeDownmixEnabled,
      if (normalizationEnabled case final bool safeNormalizationEnabled)
        'normalizationEnabled': safeNormalizationEnabled,
      if (uiState case final String safeUiState) 'uiState': safeUiState,
      if (tracePath case final String safeTracePath) 'tracePath': safeTracePath,
      if (processStateSummary case final String safeProcessStateSummary) 'processStateSummary': safeProcessStateSummary,
      if (traceStatus case final String safeTraceStatus) 'traceStatus': safeTraceStatus,
    };
  }

  /// The channel validator, exposed for tests. The native side is the
  /// only caller in production.
  @visibleForTesting
  static Map<String, Object?>? validateForTesting(Map<String, Object?>? raw) => _validate(raw);

  /// Debug-only seam for the on-device ANR proof (1.6.39): block the
  /// platform thread for 10 s so the system writes an ANR trace. The
  /// native side gates on BuildConfig.DEBUG — a release build answers
  /// false and does nothing. Never awaited: the process is usually
  /// killed by the ANR before the call returns. Returns false off
  /// Android or when the channel is missing.
  static Future<bool> debugBlockMainThread() async {
    if (!Platform.isAndroid) return false;
    try {
      return await deviceChannel.invokeMethod<bool>('debugBlockMainThread') ?? false;
    } catch (_) {
      return false;
    }
  }

  static bool _isMemoryKb(Object value) => value is int && value >= 1 && value <= _maxMemoryKb;

  static bool _isControlCharacter(int rune) => rune < 0x20 || rune == 0x7f;
}
