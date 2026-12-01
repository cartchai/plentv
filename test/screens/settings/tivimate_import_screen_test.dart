// 1.6.48 (issue #27): the TiviMate import failed on a real phone with
// "Illegal argument in isolate message: object is unsendable -
// _AsyncCompleter" before the file was even looked at. The 1.6.47
// decoder tests call `decodeAndParseTivimateBackup` in-process and never
// exercise the screen's `Isolate.run` path, so they passed while the
// device failed. These tests go through the ACTUAL screen: pump
// [TivimateImportScreen], hand it the synthetic fixture backup through
// the file picker, and expect the sources step to appear. On base they
// fail (the isolate call throws, the screen shows the generic error);
// on the fix they pass. Synthetic fixture only — fake host
// (`example.invalid`), fake credentials, never a real backup.
import 'dart:io';

import 'package:drift/native.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plezy/connection/connection_registry.dart';
import 'package:plezy/database/app_database.dart';
import 'package:plezy/i18n/strings.g.dart';
import 'package:plezy/screens/settings/tivimate_import_screen.dart';
import 'package:plezy/services/downloads_media_store.dart';
import 'package:plezy/services/file_picker_service.dart';
import 'package:plezy/services/tivimate/tivimate_backup_files.dart';
import 'package:plezy/theme/mono_theme.dart';
import 'package:plezy/utils/platform_detector.dart';
import 'package:provider/provider.dart';

import '../../test_helpers/prefs.dart';

/// Hands the picker a fixed byte buffer as if the user had picked it.
class _FakePickerDelegate implements FilePickerDelegate {
  _FakePickerDelegate(this.bytes);

  final Uint8List bytes;
  int pickCalls = 0;

  @override
  Future<FilePickerResult?> pickFiles({
    FileType type = FileType.any,
    List<String>? allowedExtensions,
    bool withData = false,
  }) async {
    pickCalls++;
    return FilePickerResult([
      PlatformFile(name: 'fake_backup.tmb', size: bytes.length, bytes: bytes),
    ]);
  }

  @override
  Future<String?> getDirectoryPath({String? dialogTitle}) async => null;

  @override
  Future<String?> saveFile({
    String? dialogTitle,
    String? fileName,
    Uint8List? bytes,
    FileType type = FileType.any,
    List<String>? allowedExtensions,
  }) async =>
      null;
}

/// The Streamer failure: no app handles the system pick-file intent,
/// so file_picker answers `invalid_format_type`.
class _ThrowingPickerDelegate implements FilePickerDelegate {
  @override
  Future<FilePickerResult?> pickFiles({
    FileType type = FileType.any,
    List<String>? allowedExtensions,
    bool withData = false,
  }) async {
    throw PlatformException(code: 'invalid_format_type', message: "Can't handle the provided file type.");
  }

  @override
  Future<String?> getDirectoryPath({String? dialogTitle}) async => null;

  @override
  Future<String?> saveFile({
    String? dialogTitle,
    String? fileName,
    Uint8List? bytes,
    FileType type = FileType.any,
    List<String>? allowedExtensions,
  }) async =>
      null;
}

void main() {
  setUpAll(() => LocaleSettings.setLocaleSync(AppLocale.en));

  late AppDatabase db;
  late Uint8List fixtureBytes;
  late _FakePickerDelegate pickerDelegate;
  Directory? seededDir;

  /// Seeds a temp Downloads folder with a copy of the fixture backup
  /// and points the public-downloads root at it, so the in-app picker
  /// lists it through the real `_defaultRoots` path. Returns the
  /// folder; the file tearDown deletes it. Sync I/O only: real async
  /// disk I/O never completes inside a `testWidgets` fake-async zone.
  Directory seedDownloads() {
    final dir = Directory.systemTemp.createTempSync('plezy_tmb_import_');
    File('${dir.path}/backup.tmb').writeAsBytesSync(fixtureBytes);
    DownloadsMediaStore.debugPublicRootOverride = () async => '${dir.path}/PlenTV';
    seededDir = dir;
    return dir;
  }

  setUp(() {
    resetSharedPreferencesForTest();
    fixtureBytes = File('test/fixtures/tivimate/fake_backup.tmb').readAsBytesSync();
    pickerDelegate = _FakePickerDelegate(fixtureBytes);
    FilePickerService.setDelegateForTesting(pickerDelegate);
    db = AppDatabase.forTesting(NativeDatabase.memory());
  });

  tearDown(() async {
    FilePickerService.setDelegateForTesting(null);
    TivimateBackupFiles.debugHasAccessOverride = null;
    TivimateBackupFiles.debugOpenSettingsOverride = null;
    TivimateBackupFiles.debugRootsOverride = null;
    DownloadsMediaStore.debugPublicRootOverride = null;
    TvDetectionService.debugReset();
    final dir = seededDir;
    seededDir = null;
    if (dir != null && await dir.exists()) await dir.delete(recursive: true);
    await db.close();
  });

  Future<void> pumpPage(WidgetTester tester) async {
    await tester.pumpWidget(
      TranslationProvider(
        child: MultiProvider(
          providers: [Provider<ConnectionRegistry>.value(value: ConnectionRegistry(db))],
          child: MaterialApp(theme: monoTheme(MonoPalette.dark), home: const TivimateImportScreen()),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('picking a backup lists its sources (issue #27)', (tester) async {
    await pumpPage(tester);

    expect(find.text(t.settings.tivimateImportPickFile), findsOneWidget);

    await tester.tap(find.text(t.settings.tivimateImportPickFile));
    await tester.pump();
    // The decode runs in a real isolate (PBKDF2 100k) and the registry
    // read is real async work — give it real time, not fake-async
    // ticks, then settle the UI on the result.
    await tester.runAsync(() async {
      await Future.delayed(const Duration(seconds: 5));
    });
    await tester.pumpAndSettle();

    // Sources step: the fixture's first source, with its favourites.
    expect(find.text('Trex'), findsOneWidget);
    expect(find.text(t.settings.tivimateImportPickFailed), findsNothing);
    expect(find.text(t.settings.tivimateImportReadFailed), findsNothing);
    // The phone path still uses the system picker, exactly once.
    expect(pickerDelegate.pickCalls, 1);
  });

  group('in-app .tmb picker (1.6.49 (b))', () {
    setUp(() async {
      seedDownloads();
      TivimateBackupFiles.debugHasAccessOverride = () async => true;
      await TvDetectionService.getInstance(forceTv: true);
      TvDetectionService.setForceTVSync(true);
    });

    testWidgets('on TV, choose-file opens the in-app picker, not the system picker', (tester) async {
      await pumpPage(tester);

      await tester.tap(find.text(t.settings.tivimateImportPickFile));
      // Bounded pumps, not pumpAndSettle: while the import is busy a
      // spinner animates forever, so pumpAndSettle never settles
      // (the original test proves the decode needs a real-time
      // runAsync window first). The picker screen's own refresh is
      // microtask work — two pumps render it.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text(t.settings.tivimateImportPickBackupTitle), findsOneWidget);
      expect(find.text('backup.tmb'), findsOneWidget);
      expect(pickerDelegate.pickCalls, 0, reason: 'the system picker must not run on TV');
      expect(find.text('Trex'), findsNothing);
    });

    testWidgets('picking a listed file decodes it through the real path', (tester) async {
      await pumpPage(tester);

      await tester.tap(find.text(t.settings.tivimateImportPickFile));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(find.text('backup.tmb'));
      await tester.pump();
      // The picked file is read from disk (real async I/O) and then
      // decoded in a real isolate — both need real time, not
      // fake-async ticks. 8 s, not 5 s like the in-memory picker
      // test: the disk read starts the decode later. Bounded pumps
      // after: pumpAndSettle spins here (diagnosing whether the
      // sources step itself keeps a frame scheduled).
      await tester.runAsync(() async {
        await Future.delayed(const Duration(seconds: 8));
      });
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text('Trex'), findsOneWidget);
      expect(find.text(t.settings.tivimateImportPickFailed), findsNothing);
      expect(find.text(t.settings.tivimateImportReadFailed), findsNothing);
    });

    testWidgets('without all-files access, the picker offers the settings page', (tester) async {
      var openSettingsCalls = 0;
      TivimateBackupFiles.debugHasAccessOverride = () async => false;
      TivimateBackupFiles.debugOpenSettingsOverride = () async {
        openSettingsCalls++;
        return true;
      };
      await pumpPage(tester);

      await tester.tap(find.text(t.settings.tivimateImportPickFile));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text(t.settings.tivimateImportPickBackupAllowAccess), findsOneWidget);
      expect(find.text('backup.tmb'), findsNothing);

      await tester.tap(find.text(t.settings.tivimateImportPickBackupAllowAccess));
      await tester.pump();
      expect(openSettingsCalls, 1);
    });
  });

  testWidgets('no system picker handler falls back to the in-app picker', (tester) async {
    seedDownloads();
    TivimateBackupFiles.debugHasAccessOverride = () async => true;
    FilePickerService.setDelegateForTesting(_ThrowingPickerDelegate());
    await pumpPage(tester);

    await tester.tap(find.text(t.settings.tivimateImportPickFile));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text(t.settings.tivimateImportPickBackupTitle), findsOneWidget);
    expect(find.text('backup.tmb'), findsOneWidget);
    expect(find.text(t.settings.tivimateImportPickFailed), findsNothing);
    expect(find.text(t.settings.tivimateImportReadFailed), findsNothing);
  });
}
