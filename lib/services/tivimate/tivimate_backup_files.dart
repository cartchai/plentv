import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../utils/device_channel.dart';
import '../downloads_media_store.dart';

/// One `.tmb` backup file found by the in-app picker (1.6.49).
class TivimateBackupFile {
  const TivimateBackupFile({
    required this.path,
    required this.sizeBytes,
    required this.folderName,
  });

  /// Absolute path to the file.
  final String path;

  /// File size in bytes.
  final int sizeBytes;

  /// Name of the folder holding the file (`Download`, `PlenTV`, a
  /// USB volume name) — shown under the file name so two backups
  /// with the same name stay distinguishable.
  final String folderName;
}

/// Lists the `.tmb` backups the in-app picker can offer (1.6.49).
///
/// The Google TV Streamer has no DocumentsUI, so the system picker
/// (`ACTION_OPEN_DOCUMENT`) has nothing to handle it and the import
/// fails before the app ever sees a file. The in-app picker reads
/// the usual places directly instead: Downloads first, then any
/// attached USB/SD volume.
///
/// Android 14 needs all-files access for dart:io to list Downloads,
/// so the picker gates on [hasAllFilesAccess] and sends the user to
/// the system settings page ([openAllFilesAccessSettings]) when it is
/// missing — that page exists on Android TV and needs no DocumentsUI.
/// The grant is one-time and TV-only in practice: the in-app picker
/// only runs on TV or when the system picker has already failed, so
/// phones never see a new permission prompt.
class TivimateBackupFiles {
  /// Test seam for [hasAllFilesAccess] (DownloadsMediaStore pattern):
  /// when set, the channel is never touched.
  @visibleForTesting
  static Future<bool> Function()? debugHasAccessOverride;

  /// Test seam for [openAllFilesAccessSettings]: when set, the
  /// channel is never touched.
  @visibleForTesting
  static Future<bool> Function()? debugOpenSettingsOverride;

  /// Test seam for [listBackupFiles]: when set, these roots are
  /// listed instead of the device's Downloads + removable volumes.
  @visibleForTesting
  static List<Directory> Function()? debugRootsOverride;

  /// Whether the app may list shared storage (all-files access).
  /// Best-effort, never throws: anything unanswered reads as false.
  static Future<bool> hasAllFilesAccess() async {
    final override = debugHasAccessOverride;
    if (override != null) {
      try {
        return await override();
      } catch (_) {
        return false;
      }
    }
    try {
      return await deviceChannel.invokeMethod<bool>('isExternalStorageManager') ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    } catch (_) {
      return false;
    }
  }

  /// Opens the system all-files-access settings page for this app so
  /// the user can grant it. Returns whether the page could be opened.
  /// Best-effort, never throws.
  static Future<bool> openAllFilesAccessSettings() async {
    final override = debugOpenSettingsOverride;
    if (override != null) {
      try {
        return await override();
      } catch (_) {
        return false;
      }
    }
    try {
      return await deviceChannel.invokeMethod<bool>('openAllFilesAccessSettings') ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    } catch (_) {
      return false;
    }
  }

  /// The `.tmb` files in the usual places, Downloads first.
  /// Case-insensitive extension, sorted by name within each root.
  /// A root that cannot be read is skipped, never thrown — a missing
  /// or unreadable USB volume must not hide the Downloads files.
  static Future<List<TivimateBackupFile>> listBackupFiles() async {
    final roots = debugRootsOverride != null ? debugRootsOverride!() : await _defaultRoots();
    final found = <TivimateBackupFile>[];
    final seenPaths = <String>{};
    for (final root in roots) {
      final entries = _listRoot(root);
      for (final entry in entries) {
        if (!seenPaths.add(entry.path)) continue;
        found.add(entry);
      }
    }
    return found;
  }

  static List<TivimateBackupFile> _listRoot(Directory root) {
    List<FileSystemEntity> entities;
    try {
      entities = root.listSync();
    } catch (_) {
      return const [];
    }
    final files = <TivimateBackupFile>[];
    for (final entity in entities) {
      if (entity is! File) continue;
      final path = entity.path;
      if (!path.toLowerCase().endsWith('.tmb')) continue;
      int size;
      try {
        size = entity.lengthSync();
      } catch (_) {
        continue;
      }
      files.add(
        TivimateBackupFile(
          path: path,
          sizeBytes: size,
          folderName: _basename(root.path),
        ),
      );
    }
    files.sort((a, b) => _basename(a.path).toLowerCase().compareTo(_basename(b.path).toLowerCase()));
    return files;
  }

  /// Downloads first (the public root itself — `Download/PlenTV/` —
  /// and its parent `Download/`, since backups usually sit in
  /// `Download/` directly), then every removable volume under
  /// `/storage` except the emulated tree and the `self` alias.
  /// Root listings only: no recursion into subfolders.
  static Future<List<Directory>> _defaultRoots() async {
    final roots = <Directory>[];
    final publicRoot = await DownloadsMediaStore.publicDownloadsRoot();
    if (publicRoot != null) {
      final plenTv = Directory(publicRoot);
      roots.add(plenTv);
      final parent = plenTv.parent;
      if (parent.path != plenTv.path) roots.add(parent);
    }
    final storage = Directory('/storage');
    List<FileSystemEntity> volumes;
    try {
      volumes = storage.listSync();
    } catch (_) {
      return roots;
    }
    for (final volume in volumes) {
      if (volume is! Directory) continue;
      final name = _basename(volume.path);
      if (name == 'emulated' || name == 'self') continue;
      roots.add(volume);
    }
    return roots;
  }

  static String _basename(String path) {
    final trimmed = path.endsWith('/') ? path.substring(0, path.length - 1) : path;
    final slash = trimmed.lastIndexOf('/');
    return slash < 0 ? trimmed : trimmed.substring(slash + 1);
  }
}
