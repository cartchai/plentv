import 'package:flutter/material.dart';

import '../../i18n/strings.g.dart';
import '../../services/tivimate/tivimate_backup_files.dart';
import '../../utils/app_logger.dart';
import '../../utils/formatters.dart';
import '../../utils/platform_detector.dart';
import '../../utils/snackbar_helper.dart';
import '../../widgets/focusable_list_tile.dart';
import '../../widgets/focused_scroll_scaffold.dart';

/// In-app `.tmb` backup picker (1.6.49) — the lightweight fallback
/// when the system picker cannot run.
///
/// The Google TV Streamer has no DocumentsUI, so the system pick-file
/// intent has nothing to handle it and the TiviMate import fails
/// before the app ever sees a file. This screen lists the `.tmb`
/// files in Downloads (first) and any attached USB/SD volume, and
/// pops with the picked file's path — the import screen then decodes
/// from that path (1.6.50: never from the bytes).
///
/// No search, no delete/rename, no general file-manager features.
/// Popping with BACK (or the app-bar back) returns null: cancelled.
/// The list refreshes when the app resumes, so a grant made in the
/// system settings page shows up on return without reopening.
///
/// 1.6.50 (c): the 1.6.49 build opened the WRONG settings action —
/// the all-apps list, which ignores the package Uri — so the user had
/// to dig to PlenTV's own toggle himself. The native side now opens
/// the per-app page (`ACTION_MANAGE_APP_ALL_FILES_ACCESS_PERMISSION`
/// with a `package:` Uri); this screen logs the check, the deep link
/// and the return re-check, and says plainly when the page cannot be
/// opened at all. The layout is also TV-sized now: 1.6.49 rendered
/// phone-density rows and text (14 px body, 53 px dense rows) on a
/// 960×540 TV screen — no overflow, just too small to read from the
/// couch — so on TV the rows are taller and the text bigger, while
/// phones keep the exact 1.6.49 sizes.
class TivimateBackupPickerScreen extends StatefulWidget {
  const TivimateBackupPickerScreen({super.key});

  @override
  State<TivimateBackupPickerScreen> createState() => _TivimateBackupPickerScreenState();
}

class _TivimateBackupPickerScreenState extends State<TivimateBackupPickerScreen> {
  AppLifecycleListener? _lifecycleListener;
  bool _loading = true;
  bool _hasAccess = false;
  List<TivimateBackupFile> _files = const [];

  @override
  void initState() {
    super.initState();
    _lifecycleListener = AppLifecycleListener(onResume: _refresh);
    _refresh();
  }

  @override
  void dispose() {
    _lifecycleListener?.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    final hasAccess = await TivimateBackupFiles.hasAllFilesAccess();
    final files = hasAccess ? await TivimateBackupFiles.listBackupFiles() : const <TivimateBackupFile>[];
    // 1.6.50 (c): the 1.6.49 log carried zero picker-flow lines, so a
    // user stuck on this screen left nothing to diagnose — the check
    // and the count land in the log on every refresh, including the
    // resume re-check after a settings trip.
    appLogger.i('TiviMate picker: all-files access=$hasAccess, ${files.length} backup(s) listed');
    if (!mounted) return;
    setState(() {
      _loading = false;
      _hasAccess = hasAccess;
      _files = files;
    });
  }

  /// The one-tap trip to the page where the user grants file
  /// access. The app cannot flip the switch itself — Android only
  /// lets the user do that, on that page — but the page is the exact
  /// switch, not a list to dig through, and coming back re-checks
  /// access (see [_refresh] on resume). A page that cannot be opened
  /// at all says so instead of silently doing nothing.
  ///
  /// 1.6.51: at API 30+ the native side walks a fallback chain
  /// (per-app all-files page → app-info → list → Settings home);
  /// below API 30 (Fire Stick) the tap shows the runtime storage
  /// prompt in-app instead. A granted prompt resolves while this
  /// screen is still in front — no resume fires — so a successful
  /// open re-checks here, and the list fills without reopening. A
  /// failed trip on a legacy device names the manual path through
  /// the Stick's own menus, since its settings have no page for
  /// this app.
  Future<void> _openAccessSettings() async {
    appLogger.i('TiviMate picker: opening storage access settings for this app');
    final opened = await TivimateBackupFiles.openStorageAccessSettings();
    appLogger.i('TiviMate picker: storage access settings opened=$opened');
    if (!mounted) return;
    if (opened) {
      await _refresh();
      return;
    }
    final legacy = await TivimateBackupFiles.isLegacyStoragePermissionDevice();
    if (!mounted) return;
    showErrorSnackBar(
      context,
      legacy
          ? t.settings.tivimateImportPickBackupAllowAccessFailedLegacy
          : t.settings.tivimateImportPickBackupAllowAccessFailed,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // TV-sized rows and text (1.6.50 (c)); phones keep the 1.6.49 sizes.
    final isTv = PlatformDetector.isTV();
    final descriptionStyle = isTv ? theme.textTheme.titleMedium : theme.textTheme.bodyMedium;
    final titleStyle = isTv ? theme.textTheme.titleMedium : theme.textTheme.titleSmall;
    final subtitleStyle = isTv ? theme.textTheme.bodyMedium : theme.textTheme.bodySmall;
    final tilePadding = isTv ? const EdgeInsets.symmetric(horizontal: 16, vertical: 10) : null;

    return FocusedScrollScaffold(
      title: Text(t.settings.tivimateImportPickBackupTitle),
      slivers: [
        if (_loading)
          const SliverFillRemaining(child: Center(child: CircularProgressIndicator()))
        else if (!_hasAccess)
          SliverList.list(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  t.settings.tivimateImportPickBackupAllowAccessDescription,
                  style: descriptionStyle,
                ),
              ),
              FocusableListTile(
                title: Text(t.settings.tivimateImportPickBackupAllowAccess, style: titleStyle),
                dense: !isTv,
                contentPadding: tilePadding,
                onTap: _openAccessSettings,
              ),
            ],
          )
        else if (_files.isEmpty)
          SliverList.list(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  t.settings.tivimateImportPickBackupEmpty,
                  style: descriptionStyle,
                ),
              ),
              FocusableListTile(
                title: Text(t.settings.tivimateImportPickBackupRefresh, style: titleStyle),
                dense: !isTv,
                contentPadding: tilePadding,
                onTap: () {
                  setState(() => _loading = true);
                  _refresh();
                },
              ),
            ],
          )
        else
          SliverList.builder(
            itemCount: _files.length,
            itemBuilder: (context, index) {
              final file = _files[index];
              return FocusableListTile(
                title: Text(_basename(file.path), style: titleStyle),
                subtitle: Text(
                  '${ByteFormatter.formatBytes(file.sizeBytes)} • ${file.folderName}',
                  style: subtitleStyle,
                ),
                dense: !isTv,
                contentPadding: tilePadding,
                onTap: () => Navigator.of(context).pop(file.path),
              );
            },
          ),
      ],
    );
  }

  static String _basename(String path) {
    final slash = path.lastIndexOf('/');
    return slash < 0 ? path : path.substring(slash + 1);
  }
}
