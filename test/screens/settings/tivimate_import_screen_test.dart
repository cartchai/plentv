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
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plezy/connection/connection_registry.dart';
import 'package:plezy/database/app_database.dart';
import 'package:plezy/i18n/strings.g.dart';
import 'package:plezy/screens/settings/tivimate_import_screen.dart';
import 'package:plezy/services/file_picker_service.dart';
import 'package:plezy/theme/mono_theme.dart';
import 'package:provider/provider.dart';

import '../../test_helpers/prefs.dart';

/// Hands the picker a fixed byte buffer as if the user had picked it.
class _FakePickerDelegate implements FilePickerDelegate {
  _FakePickerDelegate(this.bytes);

  final Uint8List bytes;

  @override
  Future<FilePickerResult?> pickFiles({
    FileType type = FileType.any,
    List<String>? allowedExtensions,
    bool withData = false,
  }) async {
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

void main() {
  setUpAll(() => LocaleSettings.setLocaleSync(AppLocale.en));

  late AppDatabase db;
  late Uint8List fixtureBytes;

  setUp(() {
    resetSharedPreferencesForTest();
    fixtureBytes = File('test/fixtures/tivimate/fake_backup.tmb').readAsBytesSync();
    FilePickerService.setDelegateForTesting(_FakePickerDelegate(fixtureBytes));
    db = AppDatabase.forTesting(NativeDatabase.memory());
  });

  tearDown(() async {
    FilePickerService.setDelegateForTesting(null);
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
  });
}
