import 'package:flutter/material.dart';

import '../../i18n/strings.g.dart';
import '../../services/tivimate/tivimate_backup_files.dart';
import '../../utils/formatters.dart';
import '../../widgets/focusable_list_tile.dart';
import '../../widgets/focused_scroll_scaffold.dart';

/// In-app `.tmb` backup picker (1.6.49) — the lightweight fallback
/// when the system picker cannot run.
///
/// The Google TV Streamer has no DocumentsUI, so the system pick-file
/// intent has nothing to handle it and the TiviMate import fails
/// before the app ever sees a file. This screen lists the `.tmb`
/// files in Downloads (first) and any attached USB/SD volume, and
/// pops with the picked file's path — the import screen then reads
/// the bytes and feeds the SAME decode path as the system picker.
///
/// No search, no delete/rename, no general file-manager features.
/// Popping with BACK (or the app-bar back) returns null: cancelled.
/// The list refreshes when the app resumes, so a grant made in the
/// system settings page shows up on return without reopening.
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
    if (!mounted) return;
    setState(() {
      _loading = false;
      _hasAccess = hasAccess;
      _files = files;
    });
  }

  @override
  Widget build(BuildContext context) {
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
                  style: TextStyle(color: Theme.of(context).textTheme.bodyMedium?.color),
                ),
              ),
              FocusableListTile(
                title: Text(t.settings.tivimateImportPickBackupAllowAccess),
                onTap: () async {
                  await TivimateBackupFiles.openAllFilesAccessSettings();
                  // The grant lands in the system settings page; the
                  // list re-checks on resume (see _refresh).
                },
              ),
            ],
          )
        else if (_files.isEmpty)
          SliverList.list(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(t.settings.tivimateImportPickBackupEmpty),
              ),
              FocusableListTile(
                title: Text(t.settings.tivimateImportPickBackupRefresh),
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
                title: Text(_basename(file.path)),
                subtitle: Text('${ByteFormatter.formatBytes(file.sizeBytes)} • ${file.folderName}'),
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
