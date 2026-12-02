import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plezy/i18n/strings.g.dart';
import 'package:plezy/screens/settings/tivimate_backup_picker_screen.dart';
import 'package:plezy/services/tivimate/tivimate_backup_files.dart';
import 'package:plezy/theme/mono_theme.dart';

/// Settings-trip fallback chain + Fire Stick permission path (1.6.51).
///
/// 1.6.50's channel method was named for what it did on one device
/// only (`openAllFilesAccessSettings` — the per-app all-files page),
/// but the 1.6.51 chain can also land on the app-info page or
/// Settings home, and below API 30 it shows the runtime storage
/// prompt instead. The method is renamed `openStorageAccessSettings`
/// to match; these tests assert the tap fires exactly that name, and
/// never the old one.
///
/// The Kotlin fallback ORDER (per-app → app-info → list → Settings
/// home, each in its own try/catch with per-step logging) cannot be
/// observed from Dart — the channel returns one bool — so the order
/// is verified by code read + CI compile, not here. What Dart can
/// observe, and what this file proves: the renamed call, which error
/// text a failed trip shows (plain on API 30+, the Fire Stick manual
/// path below API 30), and that a granted runtime prompt re-checks
/// and lists the files without reopening.
void main() {
  setUpAll(() => LocaleSettings.setLocaleSync(AppLocale.en));

  late Directory seededDir;

  setUp(() {
    seededDir = Directory.systemTemp.createTempSync('plezy_picker_trip_1_6_51_');
    File('${seededDir.path}/backup.tmb').writeAsBytesSync([1, 2, 3]);
  });

  tearDown(() {
    TivimateBackupFiles.debugHasAccessOverride = null;
    TivimateBackupFiles.debugOpenSettingsOverride = null;
    TivimateBackupFiles.debugRootsOverride = null;
    if (seededDir.existsSync()) seededDir.deleteSync(recursive: true);
  });

  Future<void> pumpPicker(WidgetTester tester) async {
    await tester.pumpWidget(
      TranslationProvider(
        child: MaterialApp(
          theme: monoTheme(MonoPalette.dark),
          home: const TivimateBackupPickerScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  const channel = MethodChannel('com.plezy/device');

  group('renamed storage-settings call', () {
    testWidgets('the tap fires openStorageAccessSettings once, never the old name', (tester) async {
      TivimateBackupFiles.debugHasAccessOverride = () async => false;
      var newCalls = 0;
      var oldCalls = 0;
      final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'openStorageAccessSettings') {
          newCalls++;
          return true;
        }
        if (call.method == 'openAllFilesAccessSettings') {
          oldCalls++;
          return true;
        }
        return null;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

      await pumpPicker(tester);
      await tester.tap(find.text(t.settings.tivimateImportPickBackupAllowAccess));
      await tester.pumpAndSettle();

      expect(newCalls, 1, reason: 'the tap must cross the renamed channel method exactly once');
      expect(oldCalls, 0, reason: 'the old misleading method name must never be called');
      expect(tester.takeException(), isNull);
    });
  });

  group('failed trip error text', () {
    testWidgets('a failed trip on a modern device shows the plain error', (tester) async {
      TivimateBackupFiles.debugHasAccessOverride = () async => false;
      final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'openStorageAccessSettings') return false;
        if (call.method == 'isLegacyStoragePermission') return false;
        return null;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

      await pumpPicker(tester);
      await tester.tap(find.text(t.settings.tivimateImportPickBackupAllowAccess));
      await tester.pumpAndSettle();

      expect(find.text(t.settings.tivimateImportPickBackupAllowAccessFailed), findsOneWidget);
      expect(find.textContaining('Manage Installed Applications'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a failed trip on a legacy device shows the Fire Stick manual path', (tester) async {
      TivimateBackupFiles.debugHasAccessOverride = () async => false;
      final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'openStorageAccessSettings') return false;
        if (call.method == 'isLegacyStoragePermission') return true;
        return null;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

      await pumpPicker(tester);
      await tester.tap(find.text(t.settings.tivimateImportPickBackupAllowAccess));
      await tester.pumpAndSettle();

      // The manual path through the Stick's own menus must be in the
      // error text — the plain "open TV Settings" wording is wrong
      // there, Fire OS 7 has no such page for this app.
      expect(find.textContaining('Manage Installed Applications'), findsOneWidget);
      expect(find.textContaining('Permissions'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('legacy runtime prompt', () {
    testWidgets('a granted prompt lists the backups without reopening', (tester) async {
      var access = false;
      TivimateBackupFiles.debugHasAccessOverride = () async => access;
      TivimateBackupFiles.debugRootsOverride = () => [seededDir];
      final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'openStorageAccessSettings') {
          // The grant resolves before the channel future completes
          // (Kotlin answers from onRequestPermissionsResult), so by
          // the time the tap's await returns, access is held.
          access = true;
          return true;
        }
        return null;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

      await pumpPicker(tester);
      expect(find.text(t.settings.tivimateImportPickBackupAllowAccess), findsOneWidget);
      expect(find.text('backup.tmb'), findsNothing);

      await tester.tap(find.text(t.settings.tivimateImportPickBackupAllowAccess));
      await tester.pumpAndSettle();

      expect(find.text(t.settings.tivimateImportPickBackupAllowAccess), findsNothing);
      expect(find.text('backup.tmb'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('picker gate follows the channel permission state', () {
    testWidgets('no storage permission shows the settings action, not an empty list', (tester) async {
      // No debugHasAccessOverride: the gate must travel the real
      // service path. Below API 30 the channel answers with the
      // runtime READ_EXTERNAL_STORAGE state, not the stubbed true.
      final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'isExternalStorageManager') return false;
        return null;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

      await pumpPicker(tester);

      expect(find.text(t.settings.tivimateImportPickBackupAllowAccess), findsOneWidget);
      expect(find.text('backup.tmb'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('storage permission held lists the backups', (tester) async {
      TivimateBackupFiles.debugRootsOverride = () => [seededDir];
      final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'isExternalStorageManager') return true;
        return null;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

      await pumpPicker(tester);

      expect(find.text(t.settings.tivimateImportPickBackupAllowAccess), findsNothing);
      expect(find.text('backup.tmb'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
