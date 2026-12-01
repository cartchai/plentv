import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plezy/i18n/strings.g.dart';
import 'package:plezy/screens/settings/tivimate_backup_picker_screen.dart';
import 'package:plezy/services/tivimate/tivimate_backup_files.dart';
import 'package:plezy/theme/mono_theme.dart';
import 'package:plezy/utils/platform_detector.dart';

/// In-app `.tmb` picker tests (1.6.50 (c)).
///
/// 1.6.49 opened the WRONG settings action — the all-apps list
/// (`ACTION_MANAGE_ALL_FILES_ACCESS_PERMISSION` with a package Uri
/// Android ignores) — so the user landed on a list (or nowhere on
/// TV) and had to dig to PlenTV's own toggle himself. The fix is the
/// per-app page (`ACTION_MANAGE_APP_ALL_FILES_ACCESS_PERMISSION`
/// with a `package:` Uri), built in Kotlin: a Dart method-channel
/// mock can only observe the method name crossing the channel, so
/// this test asserts the tap fires exactly one
/// `openAllFilesAccessSettings` call on the real service path (no
/// debug override), and the Kotlin intent itself is verified by code
/// read + CI compile. The layout fault 1.6.49 shipped was not an
/// overflow — the screen renders phone-density rows and text (14 px
/// body, 53 px dense rows) on a 960×540 TV screen — so the size test
/// asserts TV-sized rows, and that phones keep the 1.6.49 sizes.
void main() {
  setUpAll(() => LocaleSettings.setLocaleSync(AppLocale.en));

  late Directory seededDir;

  setUp(() {
    seededDir = Directory.systemTemp.createTempSync('plezy_picker_test_');
    File('${seededDir.path}/backup.tmb').writeAsBytesSync([1, 2, 3]);
  });

  tearDown(() {
    TivimateBackupFiles.debugHasAccessOverride = null;
    TivimateBackupFiles.debugOpenSettingsOverride = null;
    TivimateBackupFiles.debugRootsOverride = null;
    TvDetectionService.debugReset();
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

  Future<void> forceTv() async {
    await TvDetectionService.getInstance(forceTv: true);
    TvDetectionService.setForceTVSync(true);
  }

  void setTvSize(WidgetTester tester) {
    tester.view.physicalSize = const Size(1920, 1080);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  group('access missing', () {
    testWidgets('the settings action is present and fires the real channel call once', (tester) async {
      TivimateBackupFiles.debugHasAccessOverride = () async => false;
      // No debugOpenSettingsOverride: the tap must travel the real
      // service path to the device channel.
      var channelCalls = 0;
      const channel = MethodChannel('com.plezy/device');
      final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'isExternalStorageManager') return false;
        if (call.method == 'openAllFilesAccessSettings') {
          channelCalls++;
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

      expect(channelCalls, 1);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a settings page that cannot be opened says so instead of doing nothing', (tester) async {
      TivimateBackupFiles.debugHasAccessOverride = () async => false;
      const channel = MethodChannel('com.plezy/device');
      final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'isExternalStorageManager') return false;
        if (call.method == 'openAllFilesAccessSettings') return false;
        return null;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

      await pumpPicker(tester);

      await tester.tap(find.text(t.settings.tivimateImportPickBackupAllowAccess));
      await tester.pumpAndSettle();

      expect(find.text(t.settings.tivimateImportPickBackupAllowAccessFailed), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('coming back with access granted refreshes the list without reopening', (tester) async {
      var access = false;
      TivimateBackupFiles.debugHasAccessOverride = () async => access;
      TivimateBackupFiles.debugRootsOverride = () => [seededDir];

      await pumpPicker(tester);
      expect(find.text(t.settings.tivimateImportPickBackupAllowAccess), findsOneWidget);
      expect(find.text('backup.tmb'), findsNothing);

      // The user flips the switch in settings and comes back: the
      // resume re-check must list the file with no further taps.
      access = true;
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();

      expect(find.text(t.settings.tivimateImportPickBackupAllowAccess), findsNothing);
      expect(find.text('backup.tmb'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('TV size (960x540 logical)', () {
    testWidgets('the file list renders inside TV bounds with TV-sized rows', (tester) async {
      await forceTv();
      setTvSize(tester);
      TivimateBackupFiles.debugHasAccessOverride = () async => true;
      TivimateBackupFiles.debugRootsOverride = () => [seededDir];

      await pumpPicker(tester);

      expect(find.text('backup.tmb'), findsOneWidget);
      expect(tester.takeException(), isNull);
      final tile = tester.getSize(find.byType(ListTile).first);
      expect(tile.width, lessThanOrEqualTo(960));
      expect(
        tile.height,
        greaterThanOrEqualTo(64),
        reason: 'TV rows must be taller than the 53 px phone-dense rows 1.6.49 shipped',
      );
    });

    testWidgets('the no-access state renders inside TV bounds', (tester) async {
      await forceTv();
      setTvSize(tester);
      TivimateBackupFiles.debugHasAccessOverride = () async => false;

      await pumpPicker(tester);

      expect(find.text(t.settings.tivimateImportPickBackupAllowAccess), findsOneWidget);
      expect(find.text(t.settings.tivimateImportPickBackupAllowAccessDescription), findsOneWidget);
      expect(tester.takeException(), isNull);
      final tile = tester.getSize(find.byType(ListTile).first);
      expect(tile.height, greaterThanOrEqualTo(64));
    });

    testWidgets('phones keep the 1.6.49 phone-sized rows', (tester) async {
      TivimateBackupFiles.debugHasAccessOverride = () async => true;
      TivimateBackupFiles.debugRootsOverride = () => [seededDir];

      await pumpPicker(tester);

      expect(find.text('backup.tmb'), findsOneWidget);
      expect(tester.takeException(), isNull);
      final tile = tester.getSize(find.byType(ListTile).first);
      expect(
        tile.height,
        lessThan(64),
        reason: 'the TV sizing must not leak onto phones',
      );
    });
  });
}
