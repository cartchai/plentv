import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../i18n/strings.g.dart';
import '../services/apk_installer.dart';
import '../services/apk_update_downloader.dart';
import '../services/update_service.dart';
import '../widgets/dialog_action_button.dart';
import 'dialogs.dart';

/// Shows the update-available dialog (build #6, reworked build #10).
///
/// Build #10: on Android the APK is downloaded IN the app instead of
/// opening a browser — Android TV / Google TV has no browser download flow.
/// The dialog walks info → downloading (progress bar + bytes, Cancel) →
/// downloaded (verified against the release asset size) → Install, which
/// opens the system install prompt. A failed, cancelled or truncated
/// download shows a clear message with a retry. Dismissing the dialog
/// mid-download cancels it. On other platforms (and when the release has
/// no APK asset) the old browser flow stays: "Download APK" opens the
/// asset URL in the browser.
Future<void> showUpdateAvailableDialog(
  BuildContext context,
  Map<String, dynamic> updateInfo, {
  required String title,
  required String dismissLabel,
  bool showSkipVersion = false,
}) {
  return showScopedDialog<void>(
    context: context,
    builder: (dialogContext) => _UpdateAvailableDialog(
      updateInfo: updateInfo,
      title: title,
      dismissLabel: dismissLabel,
      showSkipVersion: showSkipVersion,
    ),
  );
}

/// Whether a download progress update should rebuild the dialog (D10
/// throttle): a 146 MB download fires `onProgress` per chunk
/// (~2,300–18,000 `setState` calls rebuilding the whole dialog, notes
/// included). Report at most every 200 ms, or when another 256 KB has
/// arrived — the bar still moves smoothly, the UI thread doesn't churn.
@visibleForTesting
bool shouldReportDownloadProgress({
  required DateTime? lastReportAt,
  required int lastReportedBytes,
  required int receivedBytes,
  required DateTime now,
}) {
  if (lastReportAt == null) return true;
  if (now.difference(lastReportAt) >= const Duration(milliseconds: 200)) return true;
  return receivedBytes - lastReportedBytes >= 256 * 1024;
}

enum _DownloadPhase { info, downloading, downloaded, failed }

class _UpdateAvailableDialog extends StatefulWidget {
  const _UpdateAvailableDialog({
    required this.updateInfo,
    required this.title,
    required this.dismissLabel,
    required this.showSkipVersion,
  });

  final Map<String, dynamic> updateInfo;
  final String title;
  final String dismissLabel;
  final bool showSkipVersion;

  @override
  State<_UpdateAvailableDialog> createState() => _UpdateAvailableDialogState();
}

class _UpdateAvailableDialogState extends State<_UpdateAvailableDialog> {
  _DownloadPhase _phase = _DownloadPhase.info;
  ApkDownloadController? _controller;
  File? _downloadedFile;
  int _received = 0;
  int _total = -1;
  String? _errorMessage;
  String? _installError;
  bool _installing = false;
  // The release page could not be opened on this device (no browser):
  // the dialog stays open and says so instead of vanishing (D5).
  bool _releaseLaunchFailed = false;
  // Progress-report throttle state (D10).
  DateTime? _lastProgressReportAt;
  int _lastProgressReportedBytes = 0;

  String get _latestVersion => widget.updateInfo['latestVersion'] as String;
  String get _releaseUrl => widget.updateInfo['releaseUrl'] as String;
  String? get _apkAssetUrl => widget.updateInfo['apkAssetUrl'] as String?;
  int? get _expectedSize => widget.updateInfo['apkAssetSize'] as int?;
  String get _releaseNotes => (widget.updateInfo['releaseNotes'] as String? ?? '').trim();

  /// The ABI the offered APK was matched on, or null for a fat asset
  /// (1.2.21: the single-asset release carries no per-ABI token).
  String? get _apkAssetAbi => widget.updateInfo['apkAssetAbi'] as String?;

  /// The offered asset's file name (1.6.42, D16): the version line names
  /// the build flavour from it, so a Quest APK reads differently from
  /// the phone APK.
  String? get _apkAssetName => widget.updateInfo['apkAssetName'] as String?;

  /// True when the release ships split APKs and none of them fits this
  /// device (1.2.21) — no download is offered at all, and the dialog
  /// says so plainly instead of the generic "no APK attached" line.
  bool get _apkAssetNoMatch => (widget.updateInfo['apkAssetNoMatch'] as bool?) ?? false;

  /// The version line under the Download button (1.2.21, the owner): the
  /// offered version, the device ABI the APK was matched on, and its
  /// size — so the user can see what the update will download before
  /// tapping. ABI and size are left out when absent (a fat asset has
  /// no ABI token). 1.6.42 (D16): the build flavour is named too — a
  /// Quest APK and the phone APK differ only by `quest` in the filename,
  /// and this line is the only visible check the right file was picked.
  /// Nothing renders when there is no download to offer — "Download:
  /// Version …" with no APK behind it would be a lie.
  String? get _versionLine {
    if (_apkAssetUrl == null) return null;
    final parts = <String>['${t.update.download}: Version $_latestVersion'];
    final abi = _apkAssetAbi;
    if (abi != null && abi.isNotEmpty) parts.add(abi);
    final assetName = _apkAssetName;
    if (assetName != null && assetName.toLowerCase().contains('-quest-')) {
      parts.add('Quest');
    }
    final size = _expectedSize;
    if (size != null) parts.add(formatDownloadBytes(size));
    return parts.join(' · ');
  }

  bool get _inAppDownload =>
      defaultTargetPlatform == TargetPlatform.android && _apkAssetUrl != null;

  @override
  void dispose() {
    // Dismissing mid-download cancels it. The partial file is KEPT by
    // the downloader (plus a sidecar recording which asset it belongs
    // to), so the next attempt resumes where this one stopped — the old
    // comment said the downloader deletes it, which was never true.
    _controller?.cancel();
    super.dispose();
  }

  Future<void> _startDownload() async {
    final apkAssetUrl = _apkAssetUrl;
    if (apkAssetUrl == null) return;
    final controller = ApkDownloadController();
    setState(() {
      _phase = _DownloadPhase.downloading;
      _controller = controller;
      _received = 0;
      _total = _expectedSize ?? -1;
      _errorMessage = null;
      _installError = null;
    });
    try {
      final cacheDir = await getTemporaryDirectory();
      final file = File('${cacheDir.path}/plentv-update.apk');
      final downloaded = await ApkUpdateDownloader.download(
        url: Uri.parse(apkAssetUrl),
        expectedSizeBytes: _expectedSize,
        destination: file,
        controller: controller,
        onProgress: (received, total) {
          if (!mounted) return;
          // Throttled (D10): most chunks only update the stored counts —
          // the dialog rebuilds at most every 200 ms / 256 KB.
          if (!shouldReportDownloadProgress(
            lastReportAt: _lastProgressReportAt,
            lastReportedBytes: _lastProgressReportedBytes,
            receivedBytes: received,
            now: DateTime.now(),
          )) {
            return;
          }
          _lastProgressReportAt = DateTime.now();
          _lastProgressReportedBytes = received;
          setState(() {
            _received = received;
            _total = total;
          });
        },
      );
      if (!mounted) return;
      setState(() {
        _phase = _DownloadPhase.downloaded;
        _downloadedFile = downloaded;
        _controller = null;
      });
    } on ApkDownloadCancelled {
      if (!mounted) return;
      setState(() {
        _phase = _DownloadPhase.failed;
        _errorMessage = t.update.downloadCancelled;
        _controller = null;
      });
    } on ApkDownloadSizeMismatch catch (e) {
      if (!mounted) return;
      setState(() {
        _phase = _DownloadPhase.failed;
        // The numbers are dynamic, so there is no i18n string for them
        // (same pattern as the no-space message below): a truncated
        // download names how much actually arrived.
        _errorMessage =
            'Downloaded ${formatDownloadBytes(e.actual)} of ${formatDownloadBytes(e.expected)} — the file didn\'t finish completely. Try again.';
        _controller = null;
      });
    } on ApkDownloadNoSpace catch (e) {
      if (!mounted) return;
      setState(() {
        _phase = _DownloadPhase.failed;
        // Plain message (1.2.19, L-16): the numbers are dynamic, so
        // there is no i18n string for them — the message names the
        // exact amount to free, and retrying after freeing space
        // resumes the kept partial instead of restarting.
        _errorMessage =
            'Not enough free space — free ${formatDownloadBytes(e.neededBytes - e.freeBytes)} first to download this update (${formatDownloadBytes(e.freeBytes)} free).';
        _controller = null;
      });
    } on ApkDownloadFailed catch (e) {
      if (!mounted) return;
      setState(() {
        _phase = _DownloadPhase.failed;
        // The reason the code already has (e.g. "Download returned HTTP
        // 500") beats the generic line: a dead release reads differently
        // from a dead connection.
        _errorMessage = '${e.message}. Check your connection and try again.';
        _controller = null;
      });
    }
  }

  Future<void> _install() async {
    final file = _downloadedFile;
    if (file == null || _installing) return;
    setState(() {
      _installing = true;
      _installError = null;
    });
    try {
      final opened = await ApkInstaller.installApk(file);
      if (!mounted) return;
      if (opened) {
        // The system installer takes over from here.
        Navigator.pop(context);
      } else {
        setState(() {
          _installing = false;
          _installError = t.update.installUnavailable;
        });
      }
    } on ApkInstallException {
      if (!mounted) return;
      setState(() {
        _installing = false;
        _installError = t.update.installUnavailable;
      });
    }
  }

  Future<void> _openReleasePage() async {
    final url = Uri.parse(_releaseUrl);
    if (!await canLaunchUrl(url)) {
      // No browser on this device (Android TV): stay open and say so.
      // Popping here would kill a download in flight and strand the
      // user with nothing open and no message.
      if (!mounted) return;
      setState(() => _releaseLaunchFailed = true);
      return;
    }
    await launchUrl(url, mode: LaunchMode.externalApplication);
    // The browser is external: while a download runs, the dialog stays
    // open behind it so the download survives. Otherwise the release
    // page replaces the dialog.
    if (mounted && _phase != _DownloadPhase.downloading) Navigator.pop(context);
  }

  Future<void> _openApkInBrowser() async {
    final apkAssetUrl = _apkAssetUrl;
    if (apkAssetUrl == null) return;
    final url = Uri.parse(apkAssetUrl);
    if (!await canLaunchUrl(url)) {
      if (!mounted) return;
      setState(() => _releaseLaunchFailed = true);
      return;
    }
    await launchUrl(url, mode: LaunchMode.externalApplication);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      // 1.6.42 (D1): only the header + release notes scroll. The phase
      // block (bar + bytes / downloaded hint / failed message) and the
      // version line sit BELOW the scroll view, pinned above the actions
      // — on the 1080p TV they used to render below the fold in every
      // phase, with no remote-driven way to scroll to them.
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Flexible(
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    t.update.versionAvailable(version: _latestVersion),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    t.update.currentVersion(version: widget.updateInfo['currentVersion']),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  if (_releaseNotes.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Text(
                      t.update.releaseNotes,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    const SizedBox(height: 4),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 200),
                      child: SingleChildScrollView(
                        // 1.6.42 (D2): the notes are Markdown (the release
                        // bodies are written that way) — render them as
                        // such instead of printing `**` / `#` / `-`
                        // literally through a plain Text.
                        child: MarkdownBody(
                          data: _releaseNotes,
                          styleSheet: MarkdownStyleSheet(
                            p: Theme.of(context).textTheme.bodySmall,
                            h1: Theme.of(context).textTheme.titleMedium,
                            h2: Theme.of(context).textTheme.titleSmall,
                            h3: Theme.of(context).textTheme.titleSmall,
                            listBullet: Theme.of(context).textTheme.bodySmall,
                            strong: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (_phase == _DownloadPhase.downloading) ...[
            Text(t.update.downloading, style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 8),
            LinearProgressIndicator(
              value: _total > 0 ? _received / _total : null,
              // 1.6.42 (D3): the M3 default track colour is the dialog
              // background in this theme, so the unfilled track was
              // invisible — the slider's trick (text at 12% alpha) plus
              // a thicker bar.
              backgroundColor: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.12),
              minHeight: 8,
            ),
            const SizedBox(height: 8),
            Text(
              t.update.downloadProgress(
                downloaded: formatDownloadBytes(_received),
                total: _total > 0 ? formatDownloadBytes(_total) : '…',
              ),
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 8),
            Text(t.update.downloadCloseHint, style: Theme.of(context).textTheme.bodySmall),
          ] else if (_phase == _DownloadPhase.downloaded) ...[
            Text(t.update.downloadComplete, style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 4),
            Text(t.update.installUpdateHint, style: Theme.of(context).textTheme.bodySmall),
            if (_installError != null) ...[
              const SizedBox(height: 8),
              Text(_installError!, style: Theme.of(context).textTheme.bodySmall),
            ],
          ] else if (_phase == _DownloadPhase.failed) ...[
            Text(_errorMessage ?? t.update.downloadFailed, style: Theme.of(context).textTheme.bodySmall),
          ] else
            Text(
              _apkAssetUrl != null
                  ? (_inAppDownload ? t.update.inAppDownloadHint : t.update.installApkHint)
                  // 1.2.21: a split-only release with no build for this
                  // device is a different dead end from a release with
                  // no APK at all — the user can still open the release
                  // page and pick the right build by hand.
                  : (_apkAssetNoMatch ? t.update.noApkForDevice : t.update.noApkAttached),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          // 1.2.21: the version line sits directly above the action
          // buttons in every phase, so the user sees what the update
          // will download before tapping Download.
          if (_versionLine != null) ...[
            const SizedBox(height: 16),
            Text(_versionLine!, style: Theme.of(context).textTheme.bodySmall),
          ],
          if (_releaseLaunchFailed) ...[
            const SizedBox(height: 8),
            Text(t.update.releasePageUnavailable, style: Theme.of(context).textTheme.bodySmall),
          ],
        ],
      ),
      actions: [
        DialogActionButton(onPressed: () => Navigator.pop(context), label: widget.dismissLabel),
        if (widget.showSkipVersion)
          DialogActionButton(
            onPressed: () async {
              await UpdateService.skipVersion(_latestVersion);
              if (context.mounted) Navigator.pop(context);
            },
            label: t.update.skipVersion,
          ),
        DialogActionButton(onPressed: _openReleasePage, label: t.update.viewRelease),
        if (_phase == _DownloadPhase.downloading)
          DialogActionButton(
            onPressed: () => _controller?.cancel(),
            label: t.common.cancel,
            // D-pad / TV: Cancel takes focus when the download starts —
            // the Download button it replaces had focus, and without
            // this the focus highlight vanishes into the modal scope.
            autofocus: true,
          )
        else if (_phase == _DownloadPhase.downloaded)
          DialogActionButton(
            onPressed: _installing ? null : _install,
            label: _installing ? t.update.installing : t.update.install,
            isPrimary: true,
            // D-pad / TV: the Install button takes focus when it appears.
            autofocus: true,
          )
        else if (_phase == _DownloadPhase.failed)
          DialogActionButton(
            onPressed: _inAppDownload ? _startDownload : _openApkInBrowser,
            label: _inAppDownload ? t.update.download : t.update.downloadApk,
            isPrimary: true,
          )
        else if (_apkAssetUrl != null)
          DialogActionButton(
            onPressed: _inAppDownload ? _startDownload : _openApkInBrowser,
            label: _inAppDownload ? t.update.download : t.update.downloadApk,
            isPrimary: true,
          ),
      ],
    );
  }
}
