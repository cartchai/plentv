import 'dart:async';
import 'dart:io';

import 'package:background_downloader/background_downloader.dart' show RequireWiFi;
import 'package:drift/native.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:plezy/connection/connection.dart';
import 'package:plezy/connection/connection_registry.dart';
import 'package:plezy/database/app_database.dart';
import 'package:plezy/i18n/strings.g.dart';
import 'package:plezy/media/media_backend.dart';
import 'package:plezy/media/media_kind.dart';
import 'package:plezy/media/media_library.dart';
import 'package:plezy/profiles/active_profile_binder.dart';
import 'package:plezy/profiles/active_profile_provider.dart';
import 'package:plezy/profiles/plex_home_service.dart';
import 'package:plezy/profiles/profile.dart';
import 'package:plezy/profiles/profile_connection.dart';
import 'package:plezy/profiles/profile_connection_registry.dart';
import 'package:plezy/profiles/profile_registry.dart';
import 'package:plezy/providers/account_preferences_controller.dart';
import 'package:plezy/providers/multi_server_provider.dart';
import 'package:plezy/providers/hidden_libraries_provider.dart';
import 'package:plezy/providers/libraries_provider.dart';
import 'package:plezy/providers/download_provider.dart';
import 'package:plezy/providers/seerr_account_provider.dart';
import 'package:plezy/providers/theme_provider.dart';
import 'package:plezy/providers/trackers_provider.dart';
import 'package:plezy/screens/settings/settings_screen.dart';
import 'package:plezy/screens/settings/super_spoof_settings_screen.dart';
import 'package:plezy/services/background_work_diagnostics_service.dart';
import 'package:plezy/services/download_storage_service.dart';
import 'package:plezy/services/download_manager_service.dart';
import 'package:plezy/services/file_picker_service.dart';
import 'package:plezy/services/fork_backup_service.dart';
import 'package:plezy/services/multi_server_manager.dart';
import 'package:plezy/services/settings_export_service.dart';
import 'package:plezy/services/settings_service.dart';
import 'package:plezy/services/storage_service.dart';
import 'package:plezy/services/supporter/supporter_mode.dart';
import 'package:plezy/services/supporter/supporter_service.dart';
import 'package:plezy/services/update_service.dart';
import 'package:plezy/theme/mono_theme.dart';
import 'package:plezy/utils/platform_detector.dart';
import 'package:plezy/widgets/app_icon.dart';
import 'package:plezy/widgets/dialog_action_button.dart';
import 'package:plezy/widgets/focusable_list_tile.dart';
import 'package:plezy/widgets/loading_indicator_box.dart';
import 'package:plezy/widgets/setting_tile.dart';
import 'package:provider/provider.dart';

import '../../test_helpers/io_fakes.dart';
import '../../test_helpers/multi_server_fixtures.dart';
import '../../test_helpers/prefs.dart';

/// The channel every `url_launcher` platform implementation talks to; a
/// recorded call means the flow tried to leave the app for a browser.
const _urlLauncherChannel = MethodChannel('plugins.flutter.io/url_launcher');

/// The event channel connectivity_plus listens on for connectivity changes.
/// 1.6.30 (P0.9): the IPTV bind now starts network monitoring, which
/// subscribes to this channel. The test host has no platform plugin for
/// it, so a bare listen throws MissingPluginException and fails any test
/// that binds an IPTV server. Mocked in setUp: listen succeeds and no
/// connectivity events ever arrive.
const _connectivityStatusChannel = MethodChannel('dev.fluttercommunity.plus/connectivity_status');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late PathProviderPlatform originalPathProvider;
  late _FakeDirectoryPicker directoryPicker;
  late Directory temporaryDirectory;

  setUpAll(() {
    originalPathProvider = PathProviderPlatform.instance;
    LocaleSettings.setLocaleSync(AppLocale.en);
  });

  setUp(() async {
    resetSharedPreferencesForTest();
    SettingsService.resetForTesting();
    DownloadStorageService.resetForTesting();
    temporaryDirectory = await Directory.systemTemp.createTemp('plezy_settings_screen_test_');
    PathProviderPlatform.instance = FakePathProvider(temporaryDirectory);
    TvDetectionService.debugSetAppleTVOverride(false);
    PlatformDetector.debugSetIsDesktopOSOverride(false);
    directoryPicker = _FakeDirectoryPicker();
    FilePickerService.setDelegateForTesting(directoryPicker);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      _connectivityStatusChannel,
      (call) async => null,
    );
    await SettingsService.getInstance();
  });

  tearDown(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      _connectivityStatusChannel,
      null,
    );
    TvDetectionService.debugSetAppleTVOverride(null);
    PlatformDetector.debugSetIsDesktopOSOverride(null);
    DownloadStorageService.resetForTesting();
    FilePickerService.setDelegateForTesting(null);
    SettingsService.resetForTesting();
    PathProviderPlatform.instance = originalPathProvider;
    if (temporaryDirectory.existsSync()) {
      await temporaryDirectory.delete(recursive: true);
    }
  });

  testWidgets('system back closes Manage Libraries without popping pushed settings', (tester) async {
    final harness = await _pumpSettingsScreen(
      tester,
      pushSettingsRoute: true,
      initialLibraries: const [
        MediaLibrary(
          id: 'maestro-movies',
          backend: MediaBackend.jellyfin,
          title: 'Maestro Movies',
          kind: MediaKind.movie,
        ),
      ],
    );
    addTearDown(() => harness.dispose(tester));

    await tester.tap(find.text(t.libraries.manageLibraries));
    await _pumpUi(tester);
    expect(find.text('Maestro Movies'), findsOneWidget);

    // Android can dispatch one physical Back through both the focused key
    // path and Navigator.popRoute. The old modal fallback consumed one path
    // and let the other pop Settings itself.
    await tester.sendKeyDownEvent(LogicalKeyboardKey.escape);
    await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.sendKeyUpEvent(LogicalKeyboardKey.escape);
    await _pumpUi(tester);

    expect(find.text('Maestro Movies'), findsNothing, reason: 'system back dismisses the sheet');
    expect(find.text(t.settings.services), findsOneWidget, reason: 'the settings route remains current');
    expect(find.text('Settings launcher'), findsNothing, reason: 'system back must not pop the settings route');
  });

  testWidgets('migrated rows retain the shared compact row geometry and activation', (tester) async {
    final harness = await _pumpSettingsScreen(tester);
    addTearDown(() => harness.dispose(tester));

    final rows = <_MigratedRow>[
      _MigratedRow(title: t.settings.watchTogetherRelay, focusLabel: 'settings_watch_together_relay'),
      _MigratedRow(title: t.settings.clearImageCache, focusLabel: 'settings_clear_image_cache'),
      _MigratedRow(title: t.settings.resetSettings, focusLabel: 'settings_reset_settings'),
      const _MigratedRow(title: 'Test ANR', isVisible: kDebugMode),
    ];

    final referenceHeight = tester.getSize(_focusableTileFor(t.settings.viewLogs)).height;

    for (final row in rows) {
      final navigationTile = _navigationTileFor(row.title);
      if (!row.isVisible) {
        expect(navigationTile, findsNothing, reason: '${row.title} must honor its production gate');
        continue;
      }

      expect(navigationTile, findsOneWidget, reason: '${row.title} must use SettingNavigationTile');
      final focusableFinder = _focusableTileWithin(navigationTile);
      final focusable = tester.widget<FocusableListTile>(focusableFinder);
      final materialTile = tester.widget<ListTile>(
        find.descendant(of: focusableFinder, matching: find.byType(ListTile)),
      );

      expect(focusable.dense, isTrue, reason: '${row.title} must use the shared compact row density');
      expect(focusable.visualDensity, const VisualDensity(vertical: -3));
      expect(materialTile.dense, isTrue);
      expect(materialTile.visualDensity, const VisualDensity(vertical: -3));
      expect(focusable.onTap, isNotNull, reason: '${row.title} must remain pointer activatable');
      expect(materialTile.onTap, isNotNull);
      expect(materialTile.focusNode, isNotNull, reason: '${row.title} must remain D-pad focusable');
      expect(materialTile.focusNode!.canRequestFocus, isTrue);
      final pointerRegions = tester.widgetList<MouseRegion>(
        find.descendant(of: focusableFinder, matching: find.byType(MouseRegion)),
      );
      expect(pointerRegions.any((region) => region.cursor == SystemMouseCursors.click), isTrue);

      if (row.focusLabel != null) {
        expect(focusable.focusNode?.debugLabel, row.focusLabel);
        expect(materialTile.focusNode, same(focusable.focusNode));
      } else {
        expect(focusable.focusNode, isNull, reason: '${row.title} intentionally uses the tile-owned focus node');
      }

      // Subtitle rows occupy the same vertical space as an existing standard
      // SettingNavigationTile in this screen.
      expect(tester.getSize(focusableFinder).height, referenceHeight);
    }

    // Exercise both input paths against real callbacks rather than merely
    // checking that callbacks are non-null.
    final relayMaterialTile = tester.widget<ListTile>(
      find.descendant(of: _focusableTileFor(t.settings.watchTogetherRelay), matching: find.byType(ListTile)),
    );
    relayMaterialTile.focusNode!.requestFocus();
    await tester.pump();
    expect(relayMaterialTile.focusNode!.hasFocus, isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await _pumpUi(tester);
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text(t.settings.watchTogetherRelay), findsWidgets);
    Navigator.of(tester.element(find.byType(AlertDialog))).pop();
    await _pumpUi(tester);

    await tester.tap(find.text(t.settings.clearImageCache));
    await _pumpUi(tester);
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text(t.settings.clearImageCache), findsWidgets);
  });

  // 1.6.25 backup cleanup: the Backup section is exactly two rows —
  // Back up everything / Restore a backup. The preferences-only
  // Export/Import Settings rows are gone.
  testWidgets('backup section has exactly the full-backup and restore rows', (tester) async {
    final harness = await _pumpSettingsScreen(tester);
    addTearDown(() => harness.dispose(tester));

    expect(find.text(t.settings.exportForkBackup), findsOneWidget);
    expect(find.text(t.settings.importForkBackup), findsOneWidget);
    // The deleted rows' labels are literals now — their i18n keys are
    // gone with the rows.
    expect(find.text('Export Settings'), findsNothing);
    expect(find.text('Import Settings'), findsNothing);
  });

  // 1.6.30 (P0.14/B19): the panel-memory pref gates save/restore in
  // QuestPanelWindow, but no settings tile bound it — the user could not
  // toggle it and it stayed default-on. The Advanced section now has the
  // tile (next to the 3D debug switch); tapping it toggles the pref.
  testWidgets('Advanced has the panel-memory tile and it toggles the pref',
      (tester) async {
    final harness = await _pumpSettingsScreen(tester);
    addTearDown(() => harness.dispose(tester));

    final settings = SettingsService.instance;
    expect(settings.read(SettingsService.questPanelWindowMemory), isTrue);
    expect(find.text(t.settings.panelWindowMemory), findsOneWidget);
    expect(find.text(t.settings.panelWindowMemoryDescription), findsOneWidget);
    expect(find.text(t.settings.show3dButtonDebug), findsOneWidget);

    await tester.tap(find.text(t.settings.panelWindowMemory));
    await _pumpUi(tester);
    expect(settings.read(SettingsService.questPanelWindowMemory), isFalse);

    await tester.tap(find.text(t.settings.panelWindowMemory));
    await _pumpUi(tester);
    expect(settings.read(SettingsService.questPanelWindowMemory), isTrue);
  });

  testWidgets('special download and generic update rows keep rich content on the shared compact row', (tester) async {
    final harness = await _pumpSettingsScreen(tester);
    addTearDown(() => harness.dispose(tester));

    if (Platform.isIOS) {
      expect(find.text(t.settings.downloadLocationDefault), findsNothing);
    } else {
      final downloadTileFinder = _focusableTileFor(t.settings.downloadLocationDefault);
      final materialDownloadTile = tester.widget<ListTile>(
        find.descendant(of: downloadTileFinder, matching: find.byType(ListTile)),
      );
      final downloadTile = tester.widget<FocusableListTile>(downloadTileFinder);
      final subtitle = downloadTile.subtitle! as Text;

      expect(_navigationTileFor(t.settings.downloadLocationDefault), findsNothing);
      expect(materialDownloadTile.dense, isTrue);
      expect(materialDownloadTile.visualDensity, const VisualDensity(vertical: -3));
      expect(downloadTile.dense, isTrue);
      expect(downloadTile.visualDensity, const VisualDensity(vertical: -3));
      expect(downloadTile.leading, isA<AppIcon>());
      expect(downloadTile.trailing, isA<AppIcon>());
      expect(subtitle.maxLines, 2);
      expect(subtitle.overflow, TextOverflow.ellipsis);
      expect(downloadTile.onTap, isNotNull);

      await tester.tap(find.text(t.settings.downloadLocationDefault));
      await _pumpUi(tester);
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.text(t.settings.downloadLocationDescription), findsOneWidget);
      Navigator.of(tester.element(find.byType(AlertDialog))).pop();
      await _pumpUi(tester);
    }

    if (!UpdateService.isUpdateCheckAvailable) {
      expect(find.text(t.settings.checkForUpdates), findsNothing);
      return;
    }

    final updateTileFinder = _focusableTileFor(t.settings.checkForUpdates);
    final materialUpdateTile = tester.widget<ListTile>(
      find.descendant(of: updateTileFinder, matching: find.byType(ListTile)),
    );
    final updateTile = tester.widget<FocusableListTile>(updateTileFinder);

    expect(_navigationTileFor(t.settings.checkForUpdates), findsNothing);
    expect(updateTile.dense, isTrue);
    expect(materialUpdateTile.dense, isTrue);
    expect(materialUpdateTile.visualDensity, const VisualDensity(vertical: -3));
    expect(updateTile.visualDensity, const VisualDensity(vertical: -3));
    expect(updateTile.trailing, isA<AppIcon>());
    expect(updateTile.onTap, isNotNull);
    expect(find.descendant(of: updateTileFinder, matching: find.byType(LoadingIndicatorBox)), findsNothing);

    // The generic updater deliberately remains a FocusableListTile: unlike a
    // SettingNavigationTile, its trailing slot can be replaced by the progress
    // indicator and its callback disabled while a request is in flight.
    expect(materialUpdateTile.focusNode, isNotNull);
  });

  testWidgets('background downloads tile renders and opens the injected blocked status', (tester) async {
    const channel = MethodChannel('com.plezy/device.settings-background-test');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, (call) async {
      return switch (call.method) {
        'getBackgroundWorkSignals' => {
          'verdict': 'blocked',
          'reasons': ['background_restricted'],
        },
        'openBackgroundSettings' => true,
        _ => null,
      };
    });
    final diagnostics = BackgroundWorkDiagnosticsService.forTesting(channel: channel);
    await diagnostics.refresh();
    final harness = await _pumpSettingsScreen(tester, backgroundWorkDiagnosticsService: diagnostics);
    addTearDown(() async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, null);
      await harness.dispose(tester);
      diagnostics.dispose();
    });

    expect(find.text(t.downloads.backgroundWarning.statusTile), findsOneWidget);
    expect(find.text(t.downloads.backgroundWarning.statusBlocked), findsOneWidget);

    await tester.tap(find.text(t.downloads.backgroundWarning.statusTile));
    await _pumpUi(tester);

    expect(find.text(t.downloads.backgroundWarning.sheetTitle), findsOneWidget);
  });

  testWidgets('unprobed background diagnostics stay unknown instead of claiming success', (tester) async {
    final diagnostics = BackgroundWorkDiagnosticsService.forTesting();
    final harness = await _pumpSettingsScreen(tester, backgroundWorkDiagnosticsService: diagnostics);
    addTearDown(() async {
      await harness.dispose(tester);
      diagnostics.dispose();
    });

    expect(find.text(t.downloads.backgroundWarning.statusUnknown), findsOneWidget);
    expect(find.text(t.downloads.backgroundWarning.statusOk), findsNothing);
  });

  testWidgets('background downloads tile is absent when diagnostics are unsupported', (tester) async {
    final diagnostics = BackgroundWorkDiagnosticsService.forTesting(supported: false);
    final harness = await _pumpSettingsScreen(tester, backgroundWorkDiagnosticsService: diagnostics);
    addTearDown(() async {
      await harness.dispose(tester);
      diagnostics.dispose();
    });

    expect(find.text(t.downloads.backgroundWarning.statusTile), findsNothing);
  });

  testWidgets('relay dialog rejects invalid bases without persisting them', (tester) async {
    final harness = await _pumpSettingsScreen(tester);
    addTearDown(() => harness.dispose(tester));

    await tester.tap(find.text(t.settings.watchTogetherRelay));
    await _pumpUi(tester);
    await tester.enterText(find.byType(TextField), 'ws://opaque-user@relay.example.test/path?wrong=route');
    await tester.tap(find.text(t.common.save));
    await _pumpUi(tester);

    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text(t.settings.watchTogetherRelayInvalid), findsOneWidget);
    expect(SettingsService.instance.read(SettingsService.watchPartyRelayUrl), isNull);
  });

  testWidgets('relay dialog saves and reopens the canonical base', (tester) async {
    final harness = await _pumpSettingsScreen(tester);
    addTearDown(() => harness.dispose(tester));

    await tester.tap(find.text(t.settings.watchTogetherRelay));
    await _pumpUi(tester);
    await tester.enterText(find.byType(TextField), '  HTTP://Relay.Example.Test:8080/prefix///  ');
    await tester.tap(find.text(t.common.save));
    await _pumpUi(tester);

    expect(find.byType(AlertDialog), findsNothing);
    expect(SettingsService.instance.read(SettingsService.watchPartyRelayUrl), 'http://relay.example.test:8080/prefix');

    await tester.tap(find.text(t.settings.watchTogetherRelay));
    await _pumpUi(tester);
    expect(find.widgetWithText(TextField, 'http://relay.example.test:8080/prefix'), findsOneWidget);
  });

  testWidgets('selected download folder becomes the persisted location', (tester) async {
    final selectedDirectory = Directory('${temporaryDirectory.path}/selected-downloads');
    directoryPicker.directoryPath = selectedDirectory.path;
    final harness = await _pumpSettingsScreen(tester);
    addTearDown(() => harness.dispose(tester));

    await tester.tap(find.text(t.settings.downloadLocationDefault));
    await _pumpUi(tester);
    await tester.tap(find.text(t.settings.selectFolder));
    await _pumpUi(tester);

    expect(SettingsService.instance.read(SettingsService.customDownloadPath), selectedDirectory.path);
  });

  testWidgets('toggling Wi-Fi only re-evaluates downloads that are already queued', (tester) async {
    final requirements = <RequireWiFi>[];
    final harness = await _pumpSettingsScreen(
      tester,
      requireWiFiOverride: (requirement) async {
        requirements.add(requirement);
        return true;
      },
    );
    addTearDown(() => harness.dispose(tester));

    await tester.tap(find.text(t.settings.downloadOnWifiOnly));
    await _pumpUi(tester);
    expect(SettingsService.instance.read(SettingsService.downloadOnWifiOnly), isTrue);

    await tester.tap(find.text(t.settings.downloadOnWifiOnly));
    await _pumpUi(tester);

    expect(requirements, [RequireWiFi.forAllTasks, RequireWiFi.forNoTasks]);
  });

  // 1.6.25 backup cleanup: the settings-import path is gone, so the
  // Wi-Fi requirement is exercised through the Download on Wi-Fi only
  // toggle instead — same SettingsMutationService effect, same
  // already-queued downloads.
  testWidgets('toggling Wi-Fi only applies it to downloads that are already queued', (tester) async {
    final requirements = <RequireWiFi>[];
    final harness = await _pumpSettingsScreen(
      tester,
      requireWiFiOverride: (requirement) async {
        requirements.add(requirement);
        return true;
      },
    );
    addTearDown(() => harness.dispose(tester));

    await tester.tap(find.text(t.settings.downloadOnWifiOnly));
    await _pumpUi(tester);

    expect(SettingsService.instance.read(SettingsService.downloadOnWifiOnly), isTrue);
    expect(requirements, [RequireWiFi.forAllTasks]);
  });

  testWidgets('download location reset uses the provider coordinator', (tester) async {
    await SettingsService.instance.write(
      SettingsService.customDownloadPath,
      '${temporaryDirectory.path}/old-downloads',
    );
    await SettingsService.instance.write(SettingsService.customDownloadPathType, 'file');
    final harness = await _pumpSettingsScreen(tester);
    addTearDown(() => harness.dispose(tester));

    await tester.tap(find.text(t.settings.downloadLocationCustom));
    await _pumpUi(tester);
    await tester.tap(find.text(t.settings.resetToDefault));
    await _pumpUi(tester);

    expect(harness.locationEvents, ['path:null', 'type:null', 'refresh']);
    expect(SettingsService.instance.read(SettingsService.customDownloadPath), isNull);
  });

  testWidgets('Reset All resets download location through the provider first', (tester) async {
    await SettingsService.instance.write(
      SettingsService.customDownloadPath,
      '${temporaryDirectory.path}/old-downloads',
    );
    await SettingsService.instance.write(SettingsService.customDownloadPathType, 'file');
    final harness = await _pumpSettingsScreen(tester);
    addTearDown(() => harness.dispose(tester));

    await tester.tap(find.text(t.settings.resetSettings));
    await _pumpUi(tester);
    await tester.tap(find.text(t.common.reset));
    await _pumpUi(tester);

    expect(harness.locationEvents.take(3), ['path:null', 'type:null', 'refresh']);
    expect(SettingsService.instance.read(SettingsService.customDownloadPath), isNull);
    expect(find.text(t.settings.resetSettingsSuccess), findsOneWidget);
  });

  testWidgets('cancelled directory picker remains silent and leaves the dialog retryable', (tester) async {
    final harness = await _pumpSettingsScreen(tester);
    addTearDown(() => harness.dispose(tester));

    await tester.tap(find.text(t.settings.downloadLocationDefault));
    await _pumpUi(tester);
    await tester.tap(find.text(t.settings.selectFolder));
    await _pumpUi(tester);

    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text(t.settings.saveFailed), findsNothing);
    expect(find.text(t.settings.downloadLocationChanged), findsNothing);
    expect(harness.locationEvents, isEmpty);
  });

  testWidgets('directory picker platform failure uses shared settings feedback', (tester) async {
    directoryPicker.directoryError = PlatformException(code: 'picker_failed');
    final harness = await _pumpSettingsScreen(tester);
    addTearDown(() => harness.dispose(tester));

    await tester.tap(find.text(t.settings.downloadLocationDefault));
    await _pumpUi(tester);
    await tester.tap(find.text(t.settings.selectFolder));
    await _pumpUi(tester);

    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text(t.settings.saveFailed), findsOneWidget);
    expect(harness.locationEvents, isEmpty);
  });

  testWidgets('directory filesystem failure uses shared settings feedback', (tester) async {
    directoryPicker.directoryPath = '${temporaryDirectory.path}/selected-downloads';
    final harness = await _pumpSettingsScreen(
      tester,
      writableChecker: (_) async => throw const FileSystemException('writable check failed'),
    );
    addTearDown(() => harness.dispose(tester));

    await tester.tap(find.text(t.settings.downloadLocationDefault));
    await _pumpUi(tester);
    await tester.tap(find.text(t.settings.selectFolder));
    await _pumpUi(tester);

    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text(t.settings.saveFailed), findsOneWidget);
    expect(harness.locationEvents, isEmpty);
  });

  testWidgets('late directory picker completion does not use a disposed context', (tester) async {
    directoryPicker.directoryGate = Completer<String?>();
    final harness = await _pumpSettingsScreen(tester);

    await tester.tap(find.text(t.settings.downloadLocationDefault));
    await _pumpUi(tester);
    await tester.tap(find.text(t.settings.selectFolder));
    await tester.pump();
    await harness.dispose(tester);

    directoryPicker.directoryGate!.complete('${temporaryDirectory.path}/late-downloads');
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(harness.locationEvents, isEmpty);
  });

  testWidgets('late directory picker failure does not use a disposed context', (tester) async {
    directoryPicker.directoryGate = Completer<String?>();
    final harness = await _pumpSettingsScreen(tester);

    await tester.tap(find.text(t.settings.downloadLocationDefault));
    await _pumpUi(tester);
    await tester.tap(find.text(t.settings.selectFolder));
    await tester.pump();
    await harness.dispose(tester);

    directoryPicker.directoryGate!.completeError(PlatformException(code: 'late_picker_failure'));
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(harness.locationEvents, isEmpty);
  });

  // Build #6 (in-app update): the Updates section only renders when the
  // ENABLE_UPDATE_CHECK dart-define is on — the same flag the Codemagic
  // build passes. These tests skip without it and must be run with
  // --dart-define=ENABLE_UPDATE_CHECK=true.
  testWidgets(
    'update section sits directly above About and links to the GitHub releases page',
    (tester) async {
      final launched = <String>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
        _urlLauncherChannel,
        (call) async {
          switch (call.method) {
            case 'launch':
              launched.add((call.arguments as Map)['url'] as String);
              return true;
            case 'canLaunch':
              return true;
            default:
              return null;
          }
        },
      );
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
          _urlLauncherChannel,
          null,
        ),
      );

      final harness = await _pumpSettingsScreen(tester);
      addTearDown(() => harness.dispose(tester));

      expect(find.text(t.settings.checkForUpdates), findsOneWidget);
      expect(find.text(t.settings.viewReleasesOnGitHub), findsOneWidget);

      final updatesTop = tester.getTopLeft(find.text(t.settings.updates)).dy;
      final aboutTop = tester.getTopLeft(_navigationTileFor(t.settings.about)).dy;
      expect(updatesTop, lessThan(aboutTop), reason: 'Updates must sit directly above About');

      await tester.tap(find.text(t.settings.viewReleasesOnGitHub));
      await _pumpUi(tester);

      expect(launched, contains(UpdateService.releasesUrl));
    },
    skip: !UpdateService.isUpdateCheckAvailable,
  );

  testWidgets(
    'up-to-date check shows the latest-version message',
    (tester) async {
      UpdateService.debugCheckForUpdatesOverride = () async => null;
      addTearDown(() => UpdateService.debugCheckForUpdatesOverride = null);

      final harness = await _pumpSettingsScreen(tester);
      addTearDown(() => harness.dispose(tester));

      await tester.tap(find.text(t.settings.checkForUpdates));
      await _pumpUi(tester);

      expect(find.text(t.update.latestVersion), findsOneWidget);
    },
    skip: !UpdateService.isUpdateCheckAvailable,
  );

  testWidgets(
    'update available opens the dialog with version, notes and a Download APK button',
    (tester) async {
      const apkUrl =
          'https://github.com/cartchai/pleztv/releases/download/v1.0.1/PlezTV.v1.0.1.apk';
      UpdateService.debugCheckForUpdatesOverride = () async => <String, dynamic>{
        'hasUpdate': true,
        'currentVersion': '1.0.0',
        'latestVersion': '1.0.1',
        'releaseUrl': 'https://github.com/cartchai/pleztv/releases/tag/v1.0.1',
        'releaseName': 'PlezTV v1.0.1',
        'releaseNotes': '• Fixed the thing',
        'publishedAt': '2026-11-06T00:00:00Z',
        'apkAssetUrl': apkUrl,
        'apkAssetName': 'PlezTV.v1.0.1.apk',
      };
      addTearDown(() => UpdateService.debugCheckForUpdatesOverride = null);

      final launched = <String>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
        _urlLauncherChannel,
        (call) async {
          switch (call.method) {
            case 'launch':
              launched.add((call.arguments as Map)['url'] as String);
              return true;
            case 'canLaunch':
              return true;
            default:
              return null;
          }
        },
      );
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
          _urlLauncherChannel,
          null,
        ),
      );

      final harness = await _pumpSettingsScreen(tester);
      addTearDown(() => harness.dispose(tester));

      // First tap runs the check; the row then reports the update.
      await tester.tap(find.text(t.settings.checkForUpdates));
      await _pumpUi(tester);
      expect(find.text(t.settings.updateAvailable), findsOneWidget);

      // Second tap opens the update dialog.
      await tester.tap(find.text(t.settings.updateAvailable));
      await _pumpUi(tester);

      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.text('• Fixed the thing'), findsOneWidget);
      expect(find.text(t.update.installApkHint), findsOneWidget);
      expect(find.text(t.update.downloadApk), findsOneWidget);

      await tester.tap(find.text(t.update.downloadApk));
      await _pumpUi(tester);

      expect(launched, contains(apkUrl));
    },
    skip: !UpdateService.isUpdateCheckAvailable,
  );

  testWidgets('Advanced section shows the Last crash row with no record', (tester) async {
    final harness = await _pumpSettingsScreen(tester);
    addTearDown(() => harness.dispose(tester));

    await tester.scrollUntilVisible(find.text(t.settings.lastCrash), 200);
    // The row reads its record from disk in initState (real dart:io via
    // the test's fake path provider) — yield to the real event loop, then
    // pump, until the load lands (same pattern as the guide EPG tests).
    // No crash was recorded in this test's temp dir, and no launch was
    // marked, so the row reads "no Dart error recorded".
    for (var i = 0; i < 10 && find.text(t.settings.lastCrashLoading).evaluate().isNotEmpty; i++) {
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pump();
    }
    expect(find.text(t.settings.lastCrash), findsOneWidget);
    expect(find.text(t.settings.lastCrashNone), findsOneWidget);
  });

  testWidgets('Advanced section links to the Super Spoof page', (tester) async {
    final harness = await _pumpSettingsScreen(tester);
    addTearDown(() => harness.dispose(tester));

    await tester.scrollUntilVisible(find.text(t.settings.superSpoof), 200);
    await tester.pump();
    // The entry tile is the only Super Spoof row on Advanced now — the
    // sub-settings live on their own page, even with the master on.
    await SettingsService.instance.write(SettingsService.iptvSuperSpoof, true);
    await _pumpUi(tester);
    expect(find.text(t.settings.superSpoofUserAgent), findsNothing);
    expect(find.text(t.settings.superSpoofTransport), findsNothing);
    expect(find.text(t.settings.superSpoofHeaders), findsNothing);
    expect(find.text(t.settings.superSpoofStreams), findsNothing);

    await tester.tap(find.text(t.settings.superSpoof));
    await _pumpUi(tester);
    // The new page shows the moved rows.
    expect(find.text(t.settings.superSpoofUserAgent), findsOneWidget);
    expect(find.text(t.settings.superSpoofTransport), findsOneWidget);
    expect(find.text(t.settings.superSpoofHeaders), findsOneWidget);
    expect(find.text(t.settings.superSpoofStreams), findsOneWidget);

    // Back returns to Advanced, at the entry tile. (The escape +
    // handlePopRoute dance leaves the pushed route mid-pop — its app
    // bar and master tile both say "Super Spoof", so the finder below
    // sees two; the app-bar back button plus a pump past the 300 ms
    // transition removes the route first.)
    await tester.pageBack();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.scrollUntilVisible(find.text(t.settings.superSpoof), 200);
    expect(find.text(t.settings.superSpoof), findsOneWidget);
    expect(find.text(t.settings.superSpoofUserAgent), findsNothing);
  });

  testWidgets('moved rows live on Super Spoof only, not Advanced (1.6.26)', (tester) async {
    final harness = await _pumpSettingsScreen(tester);
    addTearDown(() => harness.dispose(tester));

    // The six moved rows — their titles, for the absence checks on
    // Advanced and the presence checks on the Super Spoof page.
    final movedTitles = [
      t.settings.iptvLiveTs,
      t.settings.preferIpv4,
      t.settings.warpVpn,
      t.settings.warpTransport,
      t.settings.warpMasqueVhttp,
      t.settings.resetWarpRegistration,
    ];

    // Advanced has none of the six — only the Super Spoof entry tile.
    // The list builds lazily, so check at both ends of where the rows
    // used to sit (just below Super Spoof, just above View logs):
    // a row that still existed would be built and visible at one of
    // those scroll positions.
    Future<void> expectMovedRowsAbsent() async {
      await tester.scrollUntilVisible(find.text(t.settings.superSpoof), 200);
      await tester.pump();
      for (final title in movedTitles) {
        expect(find.text(title), findsNothing, reason: '$title on Advanced');
      }
      await tester.scrollUntilVisible(find.text(t.settings.viewLogs), 200);
      await tester.pump();
      for (final title in movedTitles) {
        expect(find.text(title), findsNothing, reason: '$title on Advanced');
      }
    }

    await expectMovedRowsAbsent();

    // Open the Super Spoof page: all six are there.
    await tester.scrollUntilVisible(find.text(t.settings.superSpoof), 200);
    await tester.pump();
    await tester.tap(find.text(t.settings.superSpoof));
    await _pumpUi(tester);
    for (final title in movedTitles) {
      expect(
        find.descendant(
          of: find.byType(SuperSpoofSettingsScreen),
          matching: find.text(title),
        ),
        findsOneWidget,
        reason: '$title on Super Spoof',
      );
    }

    // Flip MPEG-TS on in Super Spoof — the pref still flips, and
    // going back to Advanced the row is still absent (moved, not
    // duplicated).
    final rowOnSpoof = find.descendant(
      of: find.byType(SuperSpoofSettingsScreen),
      matching: find.text(t.settings.iptvLiveTs),
    );
    await tester.tap(rowOnSpoof);
    await _pumpUi(tester);
    expect(SettingsService.instance.read(SettingsService.iptvLiveTs), isTrue);
    await tester.pageBack();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await expectMovedRowsAbsent();
  });

  testWidgets('cable box guide toggle lives on Live TV settings, not Advanced (1.6.38)', (tester) async {
    final harness = await _pumpSettingsScreen(tester);
    addTearDown(() => harness.dispose(tester));

    // Advanced has no beta row any more — it moved to Settings → Live
    // TV. The row used to sit between the panel-memory tile and the
    // Super Spoof entry, so check at both ends of that spot: a row
    // that still existed would be built and visible at one of those
    // scroll positions.
    await tester.scrollUntilVisible(find.text(t.settings.superSpoof), 200);
    await tester.pump();
    expect(find.text(t.settings.cableBoxGuideBeta), findsNothing);
    await tester.scrollUntilVisible(find.text(t.settings.viewLogs), 200);
    await tester.pump();
    expect(find.text(t.settings.cableBoxGuideBeta), findsNothing);
  });

  testWidgets('restoring a fork backup re-resolves the active profile before rebinding', (tester) async {
    // 1.3.25 §68 (d): the restore writes the restored active-profile id
    // to storage, but the in-memory provider never learns it — so the
    // post-restore rebind targets the stale profile and the IPTV bind
    // chain never runs. The handler must reload the provider from
    // storage before rebinding, so the rebind targets the restored
    // profile and its catalog syncs on its own.
    //
    // The restored rows are pre-seeded in prePumpSetup (under runAsync,
    // the only place Drift work completes reliably): Drift writes made
    // from inside the handler stall under testWidgets fake async. The
    // restore behaviour under test is the active-id handoff — the
    // backup's active id reaching storage while the provider still
    // points at the stale profile — and the handler's reload. The full
    // row-write ordering (DB rows first, active id after) is covered by
    // the plain-async mechanism test instead.
    late final StorageService storage;

    Future<ForkBackupRestoreReport?> stubImporter() async {
      // What the fork-backup restore does last: writes the restored
      // active-profile id straight to storage, bypassing the provider.
      await storage.setActiveProfileId('local-restored');
      return const ForkBackupRestoreReport(
        prefs: ImportResult(keysImported: 0, keysSkipped: 0),
        epgPrefs: ForkBackupSectionReport(restored: 0, skipped: 0),
        connections: ForkBackupSectionReport(restored: 1, skipped: 0),
        profiles: ForkBackupSectionReport(restored: 1, skipped: 0),
        profileConnections: ForkBackupSectionReport(restored: 1, skipped: 0),
        epg: ForkBackupSectionReport(restored: 0, skipped: 0),
        favorites: ForkBackupSectionReport(restored: 0, skipped: 0),
        hidden: ForkBackupSectionReport(restored: 0, skipped: 0),
        resume: ForkBackupSectionReport(restored: 0, skipped: 0),
        activeProfileRestored: true,
      );
    }

    final harness = await _pumpSettingsScreen(
      tester,
      includeBinder: true,
      forkBackupImporter: stubImporter,
      prePumpSetup: (db, activeProfile) async {
        storage = await StorageService.getInstance();
        final stale = Profile.local(id: 'local-stale', displayName: 'Stale', createdAt: DateTime(2026, 1, 1));
        final restored = Profile.local(id: 'local-restored', displayName: 'Restored', createdAt: DateTime(2026, 1, 1));
        await ProfileRegistry(db).upsert(stale);
        await ProfileRegistry(db).upsert(restored);
        await ConnectionRegistry(db).upsert(
          XtreamConnection(
            id: 'trex',
            name: 'Trex',
            serverUrl: 'http://127.0.0.1:1',
            username: 'user',
            password: 'pa' 'ss',
            createdAt: DateTime(2026, 1, 1),
          ),
        );
        await ProfileConnectionRegistry(db).upsert(
          ProfileConnection(
            profileId: restored.id,
            connectionId: 'trex',
            userToken: null,
            userIdentifier: 'user',
            tokenAcquiredAt: DateTime(2026, 1, 1),
          ),
        );
        await storage.setActiveProfileId(stale.id);
        await activeProfile.initialize();
      },
    );
    addTearDown(() => harness.dispose(tester));
    expect(harness.activeProfile.activeId, 'local-stale');

    await tester.scrollUntilVisible(find.text(t.settings.importForkBackup), 200);
    await tester.tap(find.text(t.settings.importForkBackup));
    await tester.pump();
    await tester.tap(find.widgetWithText(DialogActionButton, t.settings.importForkBackup));
    // Drive the async import (stub, reload, rebind, summary dialog)
    // with real-time yields between pumps — pumpAndSettle never settles
    // while the IPTV catalog chain has timers pending, and the binder's
    // Drift reads need the real event loop to answer (they stall
    // intermittently under fake async alone). No runAsync is in flight
    // anywhere else in this test, so these calls cannot overlap.
    for (var i = 0; i < 40 && find.text(t.settings.importForkBackupSummaryTitle).evaluate().isEmpty; i++) {
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 100));
      });
      await tester.pump();
    }
    expect(find.text(t.settings.importForkBackupSummaryTitle), findsOneWidget);
    expect(harness.activeProfile.activeId, 'local-restored');
    expect(harness.manager?.getIptvClientByConnectionId('trex'), isNotNull);
  });
}

Finder _navigationTileFor(String title) =>
    find.ancestor(of: find.text(title), matching: find.byType(SettingNavigationTile));

Finder _focusableTileFor(String title) => find.ancestor(of: find.text(title), matching: find.byType(FocusableListTile));
Future<void> _pumpUi(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
}

Finder _focusableTileWithin(Finder navigationTile) =>
    find.descendant(of: navigationTile, matching: find.byType(FocusableListTile));

class _MigratedRow {
  const _MigratedRow({required this.title, this.focusLabel, this.isVisible = true});

  final String title;
  final String? focusLabel;
  final bool isVisible;
}

class _SettingsHarness {
  _SettingsHarness({
    required this.database,
    required this.plexHome,
    required this.activeProfile,
    this.binder,
    this.manager,
    this.multiServerProvider,
    required this.libraries,
    required this.hiddenLibraries,
    required this.theme,
    required this.trackers,
    required this.trackerHttpClients,
    required this.seerr,
    required this.downloadManager,
    required this.downloadProvider,
    required this.locationEvents,
    required this.accountPreferences,
  });

  final AppDatabase database;
  final PlexHomeService plexHome;
  final ActiveProfileProvider activeProfile;
  final ActiveProfileBinder? binder;
  final MultiServerManager? manager;
  final MultiServerProvider? multiServerProvider;
  final LibrariesProvider libraries;
  final HiddenLibrariesProvider hiddenLibraries;
  final ThemeProvider theme;
  final TrackersProvider trackers;
  final List<FakeHttpClient> trackerHttpClients;
  final SeerrAccountProvider seerr;
  final DownloadManagerService downloadManager;
  final DownloadProvider downloadProvider;
  final List<String> locationEvents;
  final AccountPreferencesController accountPreferences;

  Future<void> dispose(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    binder?.dispose();
    multiServerProvider?.dispose();
    downloadProvider.dispose();
    downloadManager.dispose();
    hiddenLibraries.dispose();
    libraries.dispose();
    theme.dispose();
    trackers.dispose();
    seerr.dispose();
    activeProfile.dispose();
    accountPreferences.dispose();
    await plexHome.dispose();
    await database.close();
    // 1.5.2: the constructor builds exactly 1 eager tracker client
    // (MDBList — Trakt, Simkl, MAL and AniList are gone). The leak
    // check below (every created client closed exactly once) is the
    // part that matters.
    expect(trackerHttpClients, hasLength(1));
    expect(trackerHttpClients.toSet().length, trackerHttpClients.length);
    for (final client in trackerHttpClients) {
      expect(client.closeCount, 1);
    }
  }
}

Future<_SettingsHarness> _pumpSettingsScreen(
  WidgetTester tester, {
  Future<bool> Function(Directory directory)? writableChecker,
  Future<ForkBackupRestoreReport?> Function()? forkBackupImporter,
  Future<void> Function(AppDatabase database, ActiveProfileProvider activeProfile)? prePumpSetup,
  bool includeBinder = false,
  BackgroundWorkDiagnosticsService? backgroundWorkDiagnosticsService,
  bool pushSettingsRoute = false,
  List<MediaLibrary> initialLibraries = const [],
  Future<bool> Function(RequireWiFi requirement)? requireWiFiOverride,
}) async {
  tester.view.physicalSize = const Size(1800, 3200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final database = AppDatabase.forTesting(NativeDatabase.memory());
  final connections = ConnectionRegistry(database);
  final profileConnections = ProfileConnectionRegistry(database);
  final profiles = ProfileRegistry(database);
  final plexHome = PlexHomeService(
    connections: connections,
    profileConnections: profileConnections,
    plexHomeUserFetcher: (_) async => const [],
  );
  final activeProfile = ActiveProfileProvider(
    registry: profiles,
    plexHome: plexHome,
    connections: connections,
    profileConnections: profileConnections,
  );
  // 1.3.25 §68 (d): the restore test needs a real binder in the tree —
  // the handler rebinds through it — but only that test wants one, so
  // it stays opt-in and the other tests keep their existing tree.
  final MultiServerManager? manager = includeBinder ? MultiServerManager() : null;
  final MultiServerProvider? multiServerProvider = manager == null ? null : testMultiServerProvider(manager);
  final ActiveProfileBinder? binder = includeBinder
      ? ActiveProfileBinder(
          activeProfile: activeProfile,
          connections: connections,
          profileConnections: profileConnections,
          serverManager: manager!,
          multiServerProvider: multiServerProvider!,
          pinPrompt: (_, {String? errorMessage}) async => null,
          shouldDeferInitialBind: (_) async => false,
        )
      : null;
  if (prePumpSetup != null) {
    // Real event loop: the setup touches the Drift database, whose
    // futures never complete inside testWidgets fake async.
    await tester.runAsync(() => prePumpSetup(database, activeProfile));
  }
  final libraries = _FixtureLibrariesProvider(initialLibraries);
  final hiddenLibraries = HiddenLibrariesProvider(storageService: _FakeHiddenLibrariesStorage());
  await hiddenLibraries.ensureInitialized();
  final supporter = SupporterService.forTesting(availability: SupporterAvailability.hidden);
  addTearDown(supporter.dispose);
  final theme = ThemeProvider(supporter: supporter);
  final trackerHttpClients = <FakeHttpClient>[];
  FakeHttpClient trackerHttpClientFactory() {
    final client = FakeHttpClient(HttpStatus.ok, const <int>[]);
    trackerHttpClients.add(client);
    return client;
  }

  final trackers = TrackersProvider(httpClientFactory: trackerHttpClientFactory);
  final seerr = SeerrAccountProvider();
  // Left unattached: with no registries wired it resolves no accounts, so the
  // Account preferences row stays hidden and these tests keep their existing
  // section list.
  final accountPreferences = AccountPreferencesController();
  final settingsService = SettingsService.instance;
  final storageService = DownloadStorageService.instance;
  await tester.runAsync(() => storageService.initialize(settingsService));
  final locationEvents = <String>[];
  final downloadManager = DownloadManagerService(
    database: database,
    storageService: _WritableDownloadStorage(),
    clientResolver: (_, {clientScopeId}) => null,
    downloadsSupportedOverride: requireWiFiOverride != null,
    requireWiFiOverride: requireWiFiOverride,
    downloadLocationReader: () => (
      path: settingsService.read(SettingsService.customDownloadPath),
      type: settingsService.read(SettingsService.customDownloadPathType),
    ),
    downloadPathWriter: (value) async {
      locationEvents.add('path:$value');
      await settingsService.write(SettingsService.customDownloadPath, value);
    },
    downloadPathTypeWriter: (value) async {
      locationEvents.add('type:$value');
      await settingsService.write(SettingsService.customDownloadPathType, value);
    },
    downloadStorageRefresher: () async {
      locationEvents.add('refresh');
    },
  )..recoveryFuture = Future<void>.value();
  final downloadProvider = DownloadProvider.forTesting(downloadManager: downloadManager, database: database);
  final harness = _SettingsHarness(
    database: database,
    plexHome: plexHome,
    activeProfile: activeProfile,
    binder: binder,
    manager: manager,
    multiServerProvider: multiServerProvider,
    libraries: libraries,
    hiddenLibraries: hiddenLibraries,
    theme: theme,
    trackers: trackers,
    trackerHttpClients: trackerHttpClients,
    seerr: seerr,
    downloadManager: downloadManager,
    downloadProvider: downloadProvider,
    locationEvents: locationEvents,
    accountPreferences: accountPreferences,
  );

  await tester.pumpWidget(
    TranslationProvider(
      child: MultiProvider(
        providers: [
          ChangeNotifierProvider<ActiveProfileProvider>.value(value: activeProfile),
          if (binder != null) Provider<ActiveProfileBinder>.value(value: binder),
          ChangeNotifierProvider<LibrariesProvider>.value(value: libraries),
          ChangeNotifierProvider<HiddenLibrariesProvider>.value(value: hiddenLibraries),
          ChangeNotifierProvider<ThemeProvider>.value(value: theme),
          ChangeNotifierProvider<TrackersProvider>.value(value: trackers),
          ChangeNotifierProvider<SeerrAccountProvider>.value(value: seerr),
          ChangeNotifierProvider<DownloadProvider>.value(value: downloadProvider),
          ChangeNotifierProvider<AccountPreferencesController>.value(value: accountPreferences),
        ],
        child: MaterialApp(
          theme: monoTheme(MonoPalette.dark).copyWith(platform: TargetPlatform.android),
          home: pushSettingsRoute
              ? Builder(
                  builder: (context) => Scaffold(
                    body: Center(
                      child: ElevatedButton(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => SettingsScreen(
                              downloadDirectoryWritableChecker: writableChecker ?? (_) async => true,
                              forkBackupImporter: forkBackupImporter,
                              backgroundWorkDiagnosticsService: backgroundWorkDiagnosticsService,
                            ),
                          ),
                        ),
                        child: const Text('Settings launcher'),
                      ),
                    ),
                  ),
                )
              : SettingsScreen(
                  downloadDirectoryWritableChecker: writableChecker ?? (_) async => true,
                  forkBackupImporter: forkBackupImporter,
                  backgroundWorkDiagnosticsService: backgroundWorkDiagnosticsService,
                ),
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
  if (binder != null) {
    binder.start();
    await tester.pump();
  }
  if (pushSettingsRoute) {
    await tester.tap(find.text('Settings launcher'));
    await _pumpUi(tester);
  }
  return harness;
}

class _FixtureLibrariesProvider extends LibrariesProvider {
  _FixtureLibrariesProvider(this.libraries);

  @override
  final List<MediaLibrary> libraries;

  @override
  bool get hasLibraries => libraries.isNotEmpty;
}

class _WritableDownloadStorage extends Fake implements DownloadStorageService {
  @override
  Future<bool> isDirectoryWritable(Directory dir) async => true;
}

class _FakeHiddenLibrariesStorage implements StorageService {
  @override
  Set<String> getHiddenLibraries() => {};

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeDirectoryPicker implements FilePickerDelegate {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);

  String? directoryPath;
  Object? directoryError;
  Completer<String?>? directoryGate;

  @override
  Future<String?> getDirectoryPath({
    String? dialogTitle,
    String? initialDirectory,
    bool lockParentWindow = false,
  }) async {
    final gate = directoryGate;
    if (gate != null) return gate.future;
    final error = directoryError;
    if (error != null) throw error;
    return directoryPath;
  }
}
