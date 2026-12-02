import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:plezy/services/tivimate/tivimate_backup_files.dart';

void main() {
  late Directory tempDir;
  late Directory downloadsDir;
  late Directory usbDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('plezy_tmb_picker_');
    downloadsDir = Directory('${tempDir.path}/Download')..createSync();
    usbDir = Directory('${tempDir.path}/usb-stick')..createSync();
  });

  tearDown(() async {
    TivimateBackupFiles.debugHasAccessOverride = null;
    TivimateBackupFiles.debugOpenSettingsOverride = null;
    TivimateBackupFiles.debugLegacyStorageOverride = null;
    TivimateBackupFiles.debugRootsOverride = null;
    if (await tempDir.exists()) await tempDir.delete(recursive: true);
  });

  test('lists only .tmb files, with sizes, sorted by name', () async {
    File('${downloadsDir.path}/b.tmb').writeAsBytesSync([1, 2, 3]);
    File('${downloadsDir.path}/a.TMB').writeAsBytesSync([1, 2, 3, 4, 5]);
    File('${downloadsDir.path}/notes.txt').writeAsBytesSync([1]);
    File('${downloadsDir.path}/photo.jpg').writeAsBytesSync([1]);
    File('${usbDir.path}/usb-backup.tmb').writeAsBytesSync([1, 2]);
    TivimateBackupFiles.debugRootsOverride = () => [downloadsDir, usbDir];

    final files = await TivimateBackupFiles.listBackupFiles();

    expect(files.map((f) => f.path), [
      '${downloadsDir.path}/a.TMB',
      '${downloadsDir.path}/b.tmb',
      '${usbDir.path}/usb-backup.tmb',
    ]);
    expect(files.map((f) => f.sizeBytes), [5, 3, 2]);
    expect(files.map((f) => f.folderName), ['Download', 'Download', 'usb-stick']);
  });

  test('empty and missing roots list as empty, without throwing', () async {
    File('${downloadsDir.path}/notes.txt').writeAsBytesSync([1]);
    TivimateBackupFiles.debugRootsOverride = () => [
      downloadsDir,
      Directory('${tempDir.path}/does-not-exist'),
      // A file passed as a root: listSync throws, the root is skipped.
      Directory('${downloadsDir.path}/notes.txt'),
    ];

    final files = await TivimateBackupFiles.listBackupFiles();

    expect(files, isEmpty);
  });

  test('access and open-settings overrides answer without touching the channel', () async {
    TivimateBackupFiles.debugHasAccessOverride = () async => true;
    expect(await TivimateBackupFiles.hasAllFilesAccess(), isTrue);

    TivimateBackupFiles.debugHasAccessOverride = () async => false;
    expect(await TivimateBackupFiles.hasAllFilesAccess(), isFalse);

    TivimateBackupFiles.debugOpenSettingsOverride = () async => true;
    expect(await TivimateBackupFiles.openStorageAccessSettings(), isTrue);

    TivimateBackupFiles.debugOpenSettingsOverride = () async => false;
    expect(await TivimateBackupFiles.openStorageAccessSettings(), isFalse);
  });

  test('legacy-device override answers without touching the channel', () async {
    TivimateBackupFiles.debugLegacyStorageOverride = () async => true;
    expect(await TivimateBackupFiles.isLegacyStoragePermissionDevice(), isTrue);

    TivimateBackupFiles.debugLegacyStorageOverride = () async => false;
    expect(await TivimateBackupFiles.isLegacyStoragePermissionDevice(), isFalse);
  });
}
