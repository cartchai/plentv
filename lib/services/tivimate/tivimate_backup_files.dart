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
/// the system settings page ([openStorageAccessSettings]) when it is
/// missing — that page exists on Android TV and needs no DocumentsUI.
/// The grant is one-time and TV-only in practice: the in-app picker
/// only runs on TV or when the system picker has already failed, so
/// phones never see a new permission prompt.
///
/// 1.6.51: below API 30 (Fire Stick, Fire OS 7) there is no
/// all-files-access page at all. The gate then reports the runtime
/// `READ_EXTERNAL_STORAGE` grant instead of the stubbed true it
/// used to return, and [openStorageAccessSettings] shows the
/// runtime Allow/Deny prompt in-app, falling back to the app-info
/// page only after a denial.
class TivimateBackupFiles {
  /// Test seam for [hasAllFilesAccess] (DownloadsMediaStore pattern):
  /// when set, the channel is never touched.
  @visibleForTesting
  static Future<bool> Function()? debugHasAccessOverride;

  /// Test seam for [openStorageAccessSettings]: when set, the
  /// channel is never touched.
  @visibleForTesting
  static Future<bool> Function()? debugOpenSettingsOverride;

  /// Test seam for [isLegacyStoragePermissionDevice]: when set, the
  /// channel is never touched.
  @visibleForTesting
  static Future<bool> Function()? debugLegacyStorageOverride;

  /// Test seam for [listBackupFiles]: when set, these roots are
  /// listed instead of the device's Downloads + removable volumes.
  @visibleForTesting
  static List<Directory> Function()? debugRootsOverride;

  /// Whether the app may list shared storage (all-files access).
  /// Best-effort, never throws: anything unanswered reads as false.
  ///
  /// API 30+ this is `Environment.isExternalStorageManager()`.
  /// Below API 30 it is the runtime `READ_EXTERNAL_STORAGE` grant
  /// (1.6.51) — the old code answered true unconditionally there,
  /// so the Fire Stick picker never warned and just listed nothing.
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

  /// Whether this device takes the below-API-30 storage path
  /// (1.6.51: Fire Stick, Fire OS 7 — runtime storage permission,
  /// no all-files-access page). The picker needs it to pick the
  /// error text when the trip fails after a denial. Best-effort,
  /// never throws: anything unanswered reads as false (modern path).
  static Future<bool> isLegacyStoragePermissionDevice() async {
    final override = debugLegacyStorageOverride;
    if (override != null) {
      try {
        return await override();
      } catch (_) {
        return false;
      }
    }
    try {
      return await deviceChannel.invokeMethod<bool>('isLegacyStoragePermission') ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    } catch (_) {
      return false;
    }
  }

  /// Opens the system settings page where the user grants this app
  /// file access, so the user can grant it. Returns whether a page
  /// could be opened (or, below API 30, whether the runtime
  /// permission was granted). Best-effort, never throws.
  ///
  /// The name is wider than the old `openAllFilesAccessSettings`
  /// on purpose (1.6.51): at API 30+ the native side walks a
  /// fallback chain — the app's own all-files-access page, then the
  /// app-info page, then the all-apps list, then Settings home —
  /// and below API 30 it shows the runtime storage prompt in-app,
  /// trying the app-info page and Settings home only after a
  /// denial. The app can never flip the switch itself.
  static Future<bool> openStorageAccessSettings() async {
    final override = debugOpenSettingsOverride;
    if (override != null) {
      try {
        return await override();
      } catch (_) {
        return false;
      }
    }
    try {
      return await deviceChannel.invokeMethod<bool>('openStorageAccessSettings') ?? false;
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
