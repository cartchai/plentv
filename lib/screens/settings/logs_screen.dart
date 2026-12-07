import 'dart:async';
import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show SelectedContent;
import 'package:plezy/utils/media_server_http_client.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:flutter/services.dart';
import 'package:logger/logger.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:share_plus/share_plus.dart';
import '../../focus/focusable_action_bar.dart';
import '../../focus/focusable_text_field.dart';
import '../../widgets/dialog_action_button.dart';
import '../../widgets/app_icon.dart';
import '../../focus/key_event_utils.dart';
import '../../navigation/page_refresh_shortcut.dart';
import '../../i18n/strings.g.dart';
import '../../mixins/mounted_set_state_mixin.dart';
import '../../utils/dialogs.dart';
import '../../main.dart' show gitCommit;
import '../../services/auto_dump_service.dart';
import '../../services/background_work_diagnostics_service.dart';
import '../../services/debug_log_export_service.dart';
import '../../services/device_performance.dart';
import 'package:provider/provider.dart';
import '../../database/app_database.dart';
import '../../services/log_submit_service.dart';
import '../../services/lowend/benchmark_mode.dart';
import '../../services/main_thread_watchdog.dart';
import '../../services/settings_service.dart';
import '../../services/startup_diagnostics.dart';
import '../../services/video_decode_capabilities.dart';
import '../../utils/android_exit_diagnostics.dart';
import '../../utils/app_logger.dart';
import '../../utils/formatters.dart';
import '../../utils/platform_detector.dart';
import '../../utils/snackbar_helper.dart';
import '../../widgets/desktop_app_bar.dart';
import '../../widgets/focusable_list_tile.dart';
import '../../widgets/setting_tile.dart';
import '../../widgets/system_bottom_inset.dart';

const previousStartupFailureKey = Key('logs-previous-startup-failure');

/// `SelectionArea` claims plain arrow keys as no-op caret moves, which starves
/// `DirectionalFocusIntent` and pins D-pad focus on the app-bar back button.
/// Only the collapsing (unshifted) variants are disabled; Shift+Arrow selection
/// still reaches the region's own handler via [callingAction].
class _CollapsingSelectionMoveAction<T extends DirectionalCaretMovementIntent> extends Action<T> {
  @override
  bool isEnabled(T intent) => !intent.collapseSelection && (callingAction?.isEnabled(intent) ?? false);

  @override
  bool consumesKey(T intent) => callingAction?.consumesKey(intent) ?? false;

  @override
  Object? invoke(T intent) => callingAction?.invoke(intent);
}

/// `SelectionArea` concatenates adjacent selectables with no separator; each
/// log row (and the device header) is its own paragraph, so a copied
/// drag-selection ran records together. The scrollable owns the delegate that
/// does the concatenation (and the lazy-row/autoscroll bookkeeping), so the
/// boundary is added per record: every selected record ends its text with
/// `\n`, and [_RecordSelectionDelegate] drops the one dangling after the last
/// record so a partial drag copies exactly what was highlighted.
class _RecordBoundaryDelegate extends StaticSelectionContainerDelegate {
  @override
  SelectedContent? getSelectedContent() {
    final text = super.getSelectedContent()?.plainText;
    // A drag ending at offset 0 of a row selects nothing in it: no boundary.
    if (text == null || text.isEmpty) return null;
    return SelectedContent(plainText: '$text\n');
  }
}

class _RecordSelectionDelegate extends StaticSelectionContainerDelegate {
  @override
  SelectedContent? getSelectedContent() {
    final text = super.getSelectedContent()?.plainText;
    if (text == null) return null;
    return SelectedContent(plainText: text.endsWith('\n') ? text.substring(0, text.length - 1) : text);
  }
}

/// One selectable record: the device header or a single log entry.
class _LogRecord extends StatefulWidget {
  const _LogRecord({required this.child});

  final Widget child;

  @override
  State<_LogRecord> createState() => _LogRecordState();
}

class _LogRecordState extends State<_LogRecord> {
  final _RecordBoundaryDelegate _boundary = _RecordBoundaryDelegate();

  @override
  void dispose() {
    _boundary.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SelectionContainer(delegate: _boundary, child: widget.child);
}

class LogsScreen extends StatefulWidget {
  const LogsScreen({super.key, this.httpClient, this.deviceInfoPlugin, this.logSubmitEndpoint});

  final MediaServerHttpClient? httpClient;
  final DeviceInfoPlugin? deviceInfoPlugin;

  /// Test seam: the log-submit Worker URL. Production uses the
  /// build-time [logSubmitEndpoint]; tests pass their fake endpoint here.
  final String? logSubmitEndpoint;

  @override
  State<LogsScreen> createState() => _LogsScreenState();
}

class _LogsScreenState extends State<LogsScreen> with MountedSetStateMixin {
  List<LogEntry> _logs = [];
  String _deviceInfo = '';
  ({String path, DateTime modified})? _lastAutoDump;
  // 1.6.39: the watchdog snapshot behind the summary lines in the
  // protected submit header — read once when the screen opens (a
  // platform-channel read must never be awaited on the submit path:
  // it never resolves inside a widget test's fake-async zone, and a
  // stalled submit is worse than a seconds-old snapshot).
  // 1.6.45 I1: this is the PREVIOUS run's snapshot — the held one
  // main() took at startup wins, else the prev file. The live run
  // gets its own snapshot below, so the header names the dead run
  // instead of describing the run doing the submitting (#21/#23).
  WatchdogSnapshot _watchdogSnapshot = (ring: const [], lastOp: null, worstGapMs: null, worstGapOp: null, resume: null);
  WatchdogSnapshot _liveWatchdogSnapshot = (ring: const [], lastOp: null, worstGapMs: null, worstGapOp: null, resume: null);
  final ScrollController _scrollController = ScrollController();
  // skipTraversal: selection is pointer-driven; the region must not become a
  // D-pad/Tab stop between the action bar and the scrollable body.
  final FocusNode _selectionFocusNode = FocusNode(skipTraversal: true, debugLabel: 'logs-selection');
  // 1.2.16: the Export row's node, so the app bar's Down navigation has
  // a belt-and-braces path into the log action rows (see onNavigateDown
  // below) even if traversal ever skips them.
  final FocusNode _exportFocusNode = FocusNode(debugLabel: 'logs-export-row');
  final _RecordSelectionDelegate _recordSelection = _RecordSelectionDelegate();

  MediaServerHttpClient get _httpClient => widget.httpClient ?? httpClient;

  @override
  void initState() {
    super.initState();
    _logs = MemoryLogOutput.getLogs();
    _loadDeviceInfo();
    _loadAutoDump();
    unawaited(_refreshWatchdogSnapshot());
  }

  /// Read the watchdog ring + last operation for the submit header.
  /// Never throws (the read tolerates a missing file) and never calls
  /// setState — the snapshot is only consumed when formatting.
  /// 1.6.45 I1: the previous run's snapshot is the held one main()
  /// took at startup (else the prev file) — re-reading the live ring
  /// here is exactly how #21/#23's header ended up describing the run
  /// doing the submitting. The live snapshot is still read for the
  /// "is the app alive now" line.
  Future<void> _refreshWatchdogSnapshot() async {
    _watchdogSnapshot =
        MainThreadWatchdog.heldPreviousSnapshot ?? await MainThreadWatchdog.readPreviousSnapshot();
    _liveWatchdogSnapshot = await MainThreadWatchdog.readSnapshot();
  }

  Future<void> _loadAutoDump() async {
    final dump = await AutoDumpService.lastDump();
    setStateIfMounted(() => _lastAutoDump = dump);
  }

  Future<void> _loadDeviceInfo() async {
    final packageInfo = await PackageInfo.fromPlatform();
    final deviceInfo = widget.deviceInfoPlugin ?? DeviceInfoPlugin();
    final buffer = StringBuffer();
    final commitSuffix = gitCommit.isNotEmpty ? ' ${gitCommit.substring(0, 7)}' : '';
    buffer.writeln('${t.app.title} v${packageInfo.version} (${packageInfo.buildNumber})$commitSuffix');

    if (Platform.isAndroid) {
      final info = await deviceInfo.androidInfo;
      buffer.writeln('Android ${info.version.release} (API ${info.version.sdkInt})');
      buffer.writeln('${info.manufacturer} ${info.model}');
      if (PlatformDetector.isTV()) {
        final reasons = TvDetectionService.tvDetectionReasonsSync();
        final suffix = reasons.isEmpty ? '' : ' (${reasons.join(', ')})';
        buffer.writeln('TV mode: yes$suffix');
      }
      // Renderer + effects tier turn "did the reduced tier engage on this
      // device" into something answerable from any uploaded log (#1349).
      String renderer;
      try {
        renderer = await const MethodChannel('com.plezy/theme').invokeMethod<String>('getRenderer') ?? 'unknown';
      } catch (_) {
        renderer = 'unknown';
      }
      buffer.writeln('Renderer: $renderer');
      // "Are downloads allowed to run in the background" is the single most
      // asked support question; answering it from the uploaded log turns a
      // four-message thread into one reply.
      final backgroundWork = BackgroundWorkDiagnosticsService.instance;
      await backgroundWork.refresh();
      buffer.writeln('Background: ${backgroundWork.describeSync()}');
    } else if (Platform.isIOS) {
      final info = await deviceInfo.iosInfo;
      buffer.writeln('iOS ${info.systemVersion}');
      buffer.writeln(info.utsname.machine);
    } else if (Platform.isMacOS) {
      final info = await deviceInfo.macOsInfo;
      buffer.writeln('macOS ${info.osRelease}');
      buffer.writeln(info.model);
    } else if (Platform.isLinux) {
      final info = await deviceInfo.linuxInfo;
      buffer.writeln('Linux ${info.versionId ?? info.id}');
    }

    buffer.writeln('Effects: ${DevicePerformance.describeSync()}');
    buffer.writeln('Display: ${DevicePerformance.describeDisplay()}');
    buffer.writeln('Video decoders: ${VideoDecodeCapabilities.describeSync()}');

    setStateIfMounted(() => _deviceInfo = buffer.toString().trimRight());
    // 1.6.52 (a1/E5): the AVC decoder dump, so the next "still black"
    // report names the device's H.264 decoders instead of asserting
    // about them. Best-effort and never blocking: the header above is
    // shown first and the dump appends when (and if) the platform
    // answers. An unanswered probe must not hold the header hostage —
    // in tests the channel is unmocked and the call never returns
    // under fake async, which used to leave the header blank.
    unawaited(VideoDecodeCapabilities.getAvcDecoderDump().then((avcDump) {
      if (avcDump == null) return;
      setStateIfMounted(() {
        _deviceInfo = '$_deviceInfo\nAVC decoders: $avcDump';
      });
    }));
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _selectionFocusNode.dispose();
    _exportFocusNode.dispose();
    _recordSelection.dispose();
    super.dispose();
  }

  void _loadLogs() {
    setState(() {
      _logs = MemoryLogOutput.getLogs();
    });
    _loadAutoDump();
  }


  /// Whether there is anything worth copying, uploading or clearing.
  ///
  /// A launch that failed the startup gate leaves an empty in-memory buffer —
  /// that process is gone — but does leave a persisted record. Gating the
  /// actions on the buffer alone would show that record and then refuse to let
  /// the user do anything with it, which is the whole point of #1732.
  bool get _hasDiagnostics => _logs.isNotEmpty || StartupDiagnosticsStore.pending != null;

  /// Clear asks first: a stray tap used to wipe the debug log the user was
  /// about to send, with no way back. Only a confirmed choice runs [_clearLogs].
  Future<void> _confirmClearLogs() async {
    final confirmed = await showConfirmDialog(
      context,
      title: t.logs.clearLogsConfirmTitle,
      message: t.logs.clearLogsConfirmMessage,
      confirmText: t.logs.clearLogsConfirm,
      isDestructive: true,
    );
    if (!confirmed || !mounted) return;
    await _clearLogs();
  }

  Future<void> _clearLogs() async {
    // The startup record is part of the same diagnostic payload, so clearing
    // logs drops it too, or it would silently reappear in the next upload.
    // Awaited before rebuilding so the banner cannot survive the clear.
    await StartupDiagnosticsStore.clear();
    if (!mounted) return;
    setState(() {
      MemoryLogOutput.clearLogs();
      _logs = [];
    });
    showSuccessSnackBar(context, t.messages.logsCleared);
  }

  String _formatAllLogs({int? maxBytes}) {
    // 1.6.52 (F2): re-read the in-memory log at format time, instead
    // of the snapshot taken when the screen opened — a submit must
    // carry the lines written while this screen was open (the freeze,
    // the thaw, the focus move), not a stale copy from open time.
    final freshLogs = MemoryLogOutput.getLogs();
    if (freshLogs.isNotEmpty) _logs = freshLogs;
    // 1.6.52 (F2): the watchdog snapshot in the formatted text is
    // refreshed too — the same staleness applied to it.
    _refreshWatchdogSnapshot();
    final logs = StringBuffer();
    var isFirst = true;
    for (final log in _logs.reversed) {
      if (!isFirst) {
        logs.write('\n');
      }
      isFirst = false;

      logs.write('[${formatTimeWithMillis(log.timestamp)}] [${log.level.name.toUpperCase()}] ${log.message}');
      if (log.error != null) {
        logs.write('\nError: ${log.error}');
      }
      if (log.stackTrace != null) {
        logs.write('\nStack trace:\n${log.stackTrace}');
      }
    }
    final logText = logs.toString();
    // 1.6.39: the summary lines sit in the protected header — the
    // submit trimmer keeps everything before the first '\n---\n', so
    // the previous exit and the watchdog verdict survive a 60 KiB log
    // (issue #15 lost its summary to that trim). The previous exit is
    // read from the held report when main() took one (1.6.45 I2 — the
    // report is no longer consumed by logPreviousExit), else from the
    // log scan, as before.
    final heldReport = AndroidExitDiagnostics.heldPreviousExitReportForDiagnostics;
    final summaryLines = <String>[
      DebugLogExportService.buildPreviousExitSummaryLine(logText, previousExitReport: heldReport),
      // 1.6.45 I2: the dead run's op label — the line that named
      // `guide-materialize` in #18, missing from #21/#23.
      DebugLogExportService.buildProcessStateSummaryLine(heldReport, baseLogsText: logText),
      // 1.6.45 I1: the previous run's watchdog line, when there is a
      // previous run to describe — then the live run's line, so the
      // header says both what the dead run was doing and that this run
      // is alive now.
      if (_watchdogSnapshot.ring.isNotEmpty || _watchdogSnapshot.lastOp != null)
        MainThreadWatchdog.summaryLineForSnapshot(_watchdogSnapshot, label: 'Previous run main thread'),
      MainThreadWatchdog.summaryLine(
        _liveWatchdogSnapshot.ring,
        lastOp: _liveWatchdogSnapshot.lastOp,
        worstGapMs: _liveWatchdogSnapshot.worstGapMs,
        worstGapOp: _liveWatchdogSnapshot.worstGapOp,
        resume: _liveWatchdogSnapshot.resume,
      ),
      // 1.6.45 I5: the UI-thread blocks this run survived.
      MainThreadWatchdog.summarizeGapLines(logText),
    ];
    final sections = <String>[
      if (_deviceInfo.isNotEmpty) _deviceInfo,
      // A launch that failed the startup gate leaves no in-memory log at all —
      // the buffer died with that process. This is the only place its record
      // can reach a maintainer (#1732).
      ?StartupDiagnosticsStore.pending?.describe(),
      summaryLines.join('\n'),
    ];
    final header = sections.isEmpty ? '' : '${sections.join('\n\n')}\n---\n';
    return maxBytes == null
        ? '$header$logText'
        : constrainDiagnosticPayload(header: header, logs: logText, maxBytes: maxBytes);
  }

  /// Android binder transactions are capped around 1 MiB and
  /// `Clipboard.setData` crosses one; an oversized payload aborts with
  /// TransactionTooLargeException. UTF-16 parceling can double the UTF-8
  /// size, so stay well below the limit. Trimming keeps the newest lines,
  /// matching the upload path.
  static const int _maxClipboardBytes = 256 * 1024;

  void _copyAllLogs() {
    Clipboard.setData(ClipboardData(text: _formatAllLogs(maxBytes: _maxClipboardBytes)));
    showSuccessSnackBar(context, t.messages.logsCopied);
  }

  /// Debug file export (1.2.6): the logs plus every setting, memory
  /// numbers and the last crash, saved to a file of the user's
  /// choosing. A null path is the user cancelling the picker — nothing
  /// to report; a throw is a real failure.
  Future<void> _exportDebugFile() async {
    try {
      final path = await DebugLogExportService.exportToFile(baseLogsText: _formatAllLogs());
      if (!mounted || path == null) return;
      // 1.2.21: on TV the export lands in Downloads (or the app docs
      // fallback) with no picker to show where — the path itself is
      // the confirmation. Elsewhere the picker already showed the
      // destination, so the generic line stays.
      if (Platform.isAndroid && PlatformDetector.isTV()) {
        showSuccessSnackBar(context, '${t.messages.debugLogExported}: $path');
      } else {
        showSuccessSnackBar(context, t.messages.debugLogExported);
      }
    } catch (e) {
      if (!mounted) return;
      showErrorSnackBar(context, t.messages.debugLogExportFailed);
    }
  }

  /// Share the last auto-dump file (1.2.9): the system share sheet, so
  /// the owner can send it to another app instead of hunting for the path.
  /// A throw (no share targets, or the file is gone) is a real failure.
  Future<void> _shareAutoDump() async {
    final dump = _lastAutoDump;
    if (dump == null) return;
    try {
      await SharePlus.instance.share(
        ShareParams(files: [XFile(dump.path)], subject: 'PlenTV auto-dump'),
      );
    } catch (_) {
      if (!mounted) return;
      showErrorSnackBar(context, t.messages.autoDumpShareFailed);
    }
  }

  /// 1.2.22 §66 (U1): submit the debug log to OUR GitHub repo via our
  /// Cloudflare Worker — never to the upstream relay again. The log is
  /// redacted on-device first (see [redactDiagnosticLogForSubmit]) and
  /// the Worker answers with the created issue, shown below with a copy
  /// button — that issue link replaces the old upstream "Log ID".
  /// Known identifiers are gathered best-effort from the connection and
  /// profile registries; when the screen has no database in scope (widget
  /// tests) the submit still runs on pattern redaction alone.
  ///
  /// [userDescription] is the owner's note from the long-press prompt
  /// (1.6.50): it rides the same submit, at the top of the issue body.
  /// A normal tap calls this with no description, exactly as before.
  Future<void> _submitLogs({String? userDescription}) async {
    // 1.6.52 (F2): refresh the watchdog snapshot at submit time — the
    // format below reads the snapshot fields, and a submit taken
    // minutes after open must carry the current snapshot, not the one
    // from screen open.
    await _refreshWatchdogSnapshot();
    if (!mounted) return;
    final endpoint = widget.logSubmitEndpoint ?? logSubmitEndpoint;
    if (endpoint.isEmpty) {
      showErrorSnackBar(context, t.messages.logSubmitNotConfigured);
      return;
    }
    Set<String> sensitiveValues = const {};
    try {
      sensitiveValues = await collectSensitiveValuesForLogSubmit(context.read<AppDatabase>());
    } catch (_) {
      // Best effort: pattern redaction still applies.
    }
    if (!mounted) return;
    // 1.6.45 I3: the submitted issue carries the ANR trace and JVM
    // crash sections, spliced into the protected header — a manual
    // submit after an ANR could never carry the trace before (#21/#23).
    final logText = await DebugLogExportService.buildSubmitLogText(
      formattedLogs: _formatAllLogs(),
      previousExitReport: AndroidExitDiagnostics.heldPreviousExitReportForDiagnostics,
    );
    if (!mounted) return;

    showLoadingDialog(context);

    try {
      final issue = await submitDiagnosticLog(
        title: 'PlenTV debug log ${DateTime.now().toUtc().toIso8601String().substring(0, 10)}',
        logText: logText,
        userDescription: userDescription,
        sensitiveValues: sensitiveValues,
        client: _httpClient,
        endpointOverride: endpoint,
      );

      if (!mounted) return;
      Navigator.of(context).pop(); // dismiss loading

      unawaited(
        showScopedDialog<void>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text(t.messages.logsUploaded),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${t.messages.githubIssue}:'),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: SelectableText(
                        issue.url,
                        style: const TextStyle(fontWeight: .bold, fontFamily: 'monospace', fontSize: 14),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      icon: const AppIcon(Symbols.content_copy_rounded, size: 20),
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: issue.url));
                        showSuccessSnackBar(context, t.messages.logsCopied);
                      },
                    ),
                  ],
                ),
              ],
            ),
            actions: [
              DialogActionButton(autofocus: true, onPressed: () => Navigator.of(ctx).pop(), label: t.common.close),
            ],
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      Navigator.of(context).pop(); // dismiss loading
      showErrorSnackBar(context, t.messages.logsUploadFailed);
    }
  }

  /// 1.6.50: long-press on Submit asks what the log is about first.
  /// The prompt is the shared TV-aware text dialog (field autofocuses,
  /// Send/Cancel are D-pad reachable, BACK dismisses). Cancel, BACK or
  /// barrier-dismiss returns null and nothing is sent; an empty note
  /// submits exactly like a normal tap.
  Future<void> _promptDescriptionAndSubmit() async {
    final description = await showTextInputDialog(
      context,
      title: t.logs.uploadDescriptionTitle,
      labelText: t.logs.uploadDescriptionMessage,
      hintText: t.logs.uploadDescriptionHint,
      confirmText: t.common.submit,
      allowEmpty: true,
      multiline: true,
      // 1.6.52 (g): the Android system keyboard (Leanback/Gboard TV,
      // with voice input) — not the app's own Flutter keyboard
      // overlay, which has no voice typing.
      tvTextInputPresentation: TvTextInputPresentation.platform,
    );
    if (description == null || !mounted) return;
    final trimmed = description.trim();
    await _submitLogs(userDescription: trimmed.isEmpty ? null : trimmed);
  }

  Color _getLevelColor(Level level) {
    switch (level) {
      case Level.error:
      case Level.fatal:
        return Colors.red;
      case Level.warning:
        return Colors.orange;
      case Level.info:
        return Colors.blue;
      case Level.debug:
      case Level.trace:
        return Colors.grey;
      default:
        return Colors.grey;
    }
  }

  void _scroll(double delta) {
    final pos = _scrollController.position;
    _scrollController.animateTo(
      (pos.pixels + delta).clamp(pos.minScrollExtent, pos.maxScrollExtent),
      duration: const Duration(milliseconds: 100),
      curve: Curves.easeOut,
    );
  }

  TextStyle? _logTextStyle(ThemeData theme) =>
      theme.textTheme.bodySmall?.copyWith(fontFamily: 'monospace', fontSize: 12, height: 1.5);

  List<TextSpan> _buildDeviceInfoSpans() {
    return [
      TextSpan(
        text: '$_deviceInfo\n',
        style: TextStyle(color: Colors.grey.withValues(alpha: 0.6)),
      ),
      TextSpan(
        text: '---',
        style: TextStyle(color: Colors.grey.withValues(alpha: 0.3)),
      ),
    ];
  }

  List<TextSpan> _buildEntrySpans(LogEntry log) {
    final color = _getLevelColor(log.level);
    return [
      TextSpan(
        text: '[${formatTimeWithMillis(log.timestamp)}] ',
        style: TextStyle(color: color.withValues(alpha: 0.6)),
      ),
      TextSpan(
        text: '[${log.level.name.toUpperCase()}] ',
        style: TextStyle(color: color, fontWeight: .bold),
      ),
      TextSpan(text: log.message),
      if (log.error != null)
        TextSpan(
          text: '\n  Error: ${log.error}',
          style: TextStyle(color: color),
        ),
      if (log.stackTrace != null)
        TextSpan(
          text: '\n  ${log.stackTrace.toString().replaceAll('\n', '\n  ')}',
          style: TextStyle(color: Colors.grey.withValues(alpha: 0.7)),
        ),
    ];
  }

  /// Banner for a startup failure recorded by an earlier launch.
  ///
  /// Returns null when there is none, so the caller can splice it in with a
  /// null-aware element.
  Widget? _buildPreviousFailureBanner(ThemeData theme) {
    final failure = StartupDiagnosticsStore.pending;
    if (failure == null) return null;

    return SliverToBoxAdapter(
      key: previousStartupFailureKey,
      child: Container(
        margin: const EdgeInsets.fromLTRB(12, 12, 12, 0),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: theme.colorScheme.errorContainer, borderRadius: BorderRadius.circular(8)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                AppIcon(Symbols.error_rounded, size: 18, color: theme.colorScheme.onErrorContainer),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    t.startup.previousFailureTitle,
                    style: theme.textTheme.titleSmall?.copyWith(color: theme.colorScheme.onErrorContainer),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            SelectableText(
              failure.describe(),
              style: theme.textTheme.bodySmall?.copyWith(
                fontFamily: 'monospace',
                fontSize: 12,
                color: theme.colorScheme.onErrorContainer,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Row for the last auto-dump (1.2.9): what it is, where it lives, and
  /// what tapping it does — all in words. Shown only when a dump exists.
  /// Tapping the row (or the Share button) opens the system share sheet
  /// for the saved file; Copy path puts the path on the clipboard, and a
  /// TV file manager can open the app-specific external files dir
  /// directly from it.
  ///
  /// Returns null when there is none, so the caller can splice it in with a
  /// null-aware element.
  Widget? _buildAutoDumpRow(ThemeData theme) {
    final dump = _lastAutoDump;
    if (dump == null) return null;
    final modified = dump.modified.toLocal();
    final stamp =
        '${modified.year}-${padNumber(modified.month, 2)}-${padNumber(modified.day, 2)} '
        '${padNumber(modified.hour, 2)}:${padNumber(modified.minute, 2)}:${padNumber(modified.second, 2)}';
    return SliverToBoxAdapter(
      // Chrome, not log content: keep it out of drag-selection (the
      // select-all copy must start at the device header, like the
      // app-bar title above). The path is still copyable via its button.
      child: SelectionContainer.disabled(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
          // A Material carries the background, not a DecoratedBox:
          // ListTile paints its ink on the nearest Material, and a
          // background-coloured DecoratedBox above it hides the ink
          // (and trips a framework assertion in checked mode).
          child: Material(
            color: theme.colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(8),
            clipBehavior: Clip.antiAlias,
            child: FocusableListTile(
              leading: const AppIcon(Symbols.bug_report_rounded, size: 18),
              title: Text(t.logs.lastAutoDump, style: theme.textTheme.titleSmall),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SelectableText(
                    dump.path,
                    style: theme.textTheme.bodySmall?.copyWith(fontFamily: 'monospace', fontSize: 12),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '$stamp — ${t.logs.autoDumpTapToShare}',
                    style: theme.textTheme.bodySmall?.copyWith(color: Colors.grey),
                  ),
                  Row(
                    children: [
                      TextButton.icon(
                        icon: const AppIcon(Symbols.share_rounded, size: 18),
                        label: Text(t.logs.shareAutoDump),
                        onPressed: _shareAutoDump,
                      ),
                      TextButton.icon(
                        icon: const AppIcon(Symbols.content_copy_rounded, size: 18),
                        label: Text(t.logs.copyAutoDumpPath),
                        onPressed: () {
                          Clipboard.setData(ClipboardData(text: dump.path));
                          showSuccessSnackBar(context, t.messages.autoDumpPathCopied);
                        },
                      ),
                    ],
                  ),
                ],
              ),
              trailing: const AppIcon(Symbols.share_rounded, size: 20),
              onTap: _shareAutoDump,
            ),
          ),
        ),
      ),
    );
  }

  /// Labelled log actions (1.2.9, the owner ~2026-11-14 02:17 EST): every
  /// action is a row with WORDS — a title saying what it is and a
  /// subtitle saying what it does. The debug export used to be a bare
  /// download icon in the app bar, and nobody could tell it was the
  /// debug log; no icon-only button for these actions any more (an icon
  /// sits next to the words, it never replaces them). The export row is
  /// always enabled — it still carries Settings + Memory + Last crash
  /// with an empty log buffer. Submit / copy / clear need diagnostics
  /// to act on (a log, or a recorded startup failure).
  Widget _buildLogActionsSection(ThemeData theme) {
    final diagnostics = _hasDiagnostics;
    return SliverToBoxAdapter(
      // Chrome, not log content: keep it out of drag-selection (the
      // select-all copy must start at the device header, like the
      // app-bar title above).
      child: SelectionContainer.disabled(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
          // A Material carries the background, not a DecoratedBox:
          // ListTile paints its ink on the nearest Material, and a
          // background-coloured DecoratedBox above it hides the ink
          // (and trips a framework assertion in checked mode).
          child: Material(
            color: theme.colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(8),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                FocusableListTile(
                  focusNode: _exportFocusNode,
                  leading: const AppIcon(Symbols.description_rounded, size: 20),
                  title: Text(t.logs.exportDebugLog, style: theme.textTheme.titleSmall),
                  subtitle: Text(t.logs.exportDebugLogDescription),
                  onTap: _exportDebugFile,
                ),
                FocusableListTile(
                  leading: const AppIcon(Symbols.upload_rounded, size: 20),
                  title: Text(t.logs.uploadLogs, style: theme.textTheme.titleSmall),
                  subtitle: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(t.logs.uploadLogsDescription),
                      Text(
                        t.logs.uploadLogsLongPressHint,
                        style: theme.textTheme.bodySmall?.copyWith(color: Colors.grey),
                      ),
                    ],
                  ),
                  enabled: diagnostics,
                  onTap: diagnostics ? _submitLogs : null,
                  // 1.6.50: hold to add a description first — touch
                  // long-press, and holding SELECT on the remote (the
                  // tile's D-pad long-press path).
                  onLongPress: diagnostics ? _promptDescriptionAndSubmit : null,
                ),
                FocusableListTile(
                  leading: const AppIcon(Symbols.content_copy_rounded, size: 20),
                  title: Text(t.logs.copyLogs, style: theme.textTheme.titleSmall),
                  subtitle: Text(t.logs.copyLogsDescription),
                  enabled: diagnostics,
                  onTap: diagnostics ? _copyAllLogs : null,
                ),
                FocusableListTile(
                  leading: const AppIcon(Symbols.delete_outline_rounded, size: 20),
                  title: Text(t.logs.clearLogs, style: theme.textTheme.titleSmall),
                  subtitle: Text(t.logs.clearLogsDescription),
                  enabled: diagnostics,
                  onTap: diagnostics ? _confirmClearLogs : null,
                ),
                // 1.2.19, L-56: scripted benchmark mode — the toggle the
                // benchmark recorder reads through [BenchmarkMode].
                SettingSwitchTile(
                  pref: SettingsService.benchmarkMode,
                  icon: Symbols.speed_rounded,
                  title: t.logs.benchmarkMode,
                  subtitle: t.logs.benchmarkModeDescription,
                  onAfterWrite: (enabled) async {
                    BenchmarkMode.isEnabledOverride = enabled;
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Focus(
      canRequestFocus: false,
      onKeyEvent: (node, event) {
        final backResult = handleBackKeyNavigation(context, event);
        if (backResult != KeyEventResult.ignored) return backResult;
        final refreshResult = handlePageRefreshShortcut(event, _loadLogs);
        if (refreshResult != KeyEventResult.ignored) return refreshResult;
        if (event is KeyDownEvent || event is KeyRepeatEvent) {
          if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
            // D-pad gate (1.2.16): the unconditional scroll below used to
            // eat every Down press, so the remote could never reach the
            // log action rows and focus stayed pinned on the app-bar back
            // button. Scroll only when focus is on the log body itself
            // (the selection node) or nowhere; when focus is on a control,
            // let the key through to the app-level Shortcuts, which turn
            // it into a DirectionalFocusIntent and move focus between
            // rows — the same path every other settings screen relies on.
            final focused = FocusManager.instance.primaryFocus;
            if (focused == null || focused == _selectionFocusNode) {
              _scroll(80);
              return KeyEventResult.handled;
            }
            return KeyEventResult.ignored;
          }
          if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
            final focused = FocusManager.instance.primaryFocus;
            if (focused == null || focused == _selectionFocusNode) {
              _scroll(-80);
              return KeyEventResult.handled;
            }
            return KeyEventResult.ignored;
          }
        }
        return KeyEventResult.ignored;
      },
      child: PrimaryScrollController(
        controller: _scrollController,
        child: Scaffold(
          body: Actions(
            actions: <Type, Action<Intent>>{
              ExtendSelectionByCharacterIntent: _CollapsingSelectionMoveAction<ExtendSelectionByCharacterIntent>(),
              ExtendSelectionVerticallyToAdjacentLineIntent:
                  _CollapsingSelectionMoveAction<ExtendSelectionVerticallyToAdjacentLineIntent>(),
            },
            child: SelectionArea(
              focusNode: _selectionFocusNode,
              child: SelectionContainer(
                delegate: _recordSelection,
                // Horizontal-only SafeArea: log rows clear a landscape notch
                // or iPhone Duo's portrait sensor column.
                child: SafeArea(
                  top: false,
                  bottom: false,
                  child: CustomScrollView(
                    primary: true,
                    slivers: [
                      CustomAppBar(
                        // Chrome is not log content; keep it out of drag-selection.
                        title: SelectionContainer.disabled(child: Text(t.screens.logs)),
                        pinned: true,
                        actions: [
                          FocusableActionBar(
                            // 1.2.16: Down from the app bar drops focus
                            // straight onto the Export row — a
                            // belt-and-braces path into the log action
                            // rows alongside the traversal gate above.
                            onNavigateDown: () => _exportFocusNode.requestFocus(),
                            actions: [
                              // The log actions (upload / export / copy /
                              // clear) live as labelled rows in the body
                              // below (1.2.9) — a bare icon never says what
                              // the action is. Refresh stays here: it is
                              // the one standard glyph, and the bar needs
                              // an action for D-pad traversal.
                              FocusableAction(
                                icon: Symbols.refresh_rounded,
                                tooltip: t.common.refresh,
                                onPressed: _loadLogs,
                              ),
                            ],
                          ),
                        ],
                      ),
                      // A launch that failed the startup gate leaves nothing in the
                      // in-memory buffer — that process is gone. Show its record
                      // here, where the user can actually act on it (#1732).
                      ?_buildPreviousFailureBanner(theme),
                      _buildLogActionsSection(theme),
                      ?_buildAutoDumpRow(theme),
                      if (_logs.isEmpty)
                        SliverFillRemaining(child: Center(child: Text(t.messages.noLogsAvailable)))
                      else ...[
                        if (_deviceInfo.isNotEmpty)
                          SliverPadding(
                            padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
                            sliver: SliverToBoxAdapter(
                              child: _LogRecord(
                                child: Text.rich(
                                  TextSpan(style: _logTextStyle(theme), children: _buildDeviceInfoSpans()),
                                ),
                              ),
                            ),
                          ),
                        SliverPadding(
                          padding: EdgeInsets.fromLTRB(12, _deviceInfo.isEmpty ? 12 : 0, 12, 12),
                          // One widget per entry so only the visible slice is laid
                          // out. The buffer holds up to 5 MiB of text; as a single
                          // paragraph that was a multi-second frame and hundreds of
                          // MB of glyph data — an OOM kill on phones and TVs.
                          sliver: SliverList.builder(
                            itemCount: _logs.length,
                            itemBuilder: (context, index) => _LogRecord(
                              child: Text.rich(
                                TextSpan(style: _logTextStyle(theme), children: _buildEntrySpans(_logs[index])),
                              ),
                            ),
                          ),
                        ),
                        // Only the log body needs it: the empty state already fills
                        // the viewport, so a trailing inset would just add slack.
                        const SliverSystemBottomInset(),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
