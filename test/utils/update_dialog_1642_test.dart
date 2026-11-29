import 'dart:async';
import 'dart:ffi' hide Size;
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:intl/date_symbol_data_local.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:plezy/focus/input_mode_tracker.dart';
import 'package:plezy/i18n/strings.g.dart';
import 'package:plezy/services/apk_installer.dart';
import 'package:plezy/services/apk_update_downloader.dart';
import 'package:plezy/services/update_service.dart';
import 'package:plezy/theme/mono_theme.dart';
import 'package:plezy/utils/update_dialog.dart';
import 'package:plezy/widgets/dialog_action_button.dart';

import '../test_helpers/io_fakes.dart';

/// 1.6.42 item-6 tests (T1–T10 from the update-flow audit
/// `~/workspace/tmp_work/plezy-tv-research-1.6.42-update-dialog/AUDIT_UPDATE_DIALOG.md`).
///
/// The shape the old tests missed: the real dialog pumped at logical
/// 960×540 (the user's 1080p TV) with the REAL 1.6.41 release body and
/// the real arm64 size — the old file pumps at 800×1200 with one-line
/// notes, which is exactly why the below-the-fold bar was never caught.
/// Text scale for the 1.3 variant is set on the test view itself
/// (`tester.platformDispatcher.textScaleFactorTestValue`): a MediaQuery
/// wrapper around `home` does NOT reach the dialog, because DialogRoute
/// builds above it.
///
/// The holding fake client keeps its stream open on purpose (one 1 MB
/// chunk, then held) so the dialog can be inspected mid-download. Every
/// test that uses it ends the download with Cancel + one more chunk, so
/// no download future is left pending; tearDown closes the controller.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() => initializeDateFormatting('en'));

  late Directory tempDir;
  late PathProviderPlatform originalPathProvider;
  const installerChannel = MethodChannel('com.plentv.app/apk_install');

  Map<String, dynamic> updateInfo1642({
    int? apkAssetSize,
    Object? apkAssetAbi = _defaultAbi,
    String? apkAssetName,
    bool apkAssetNoMatch = false,
    bool hasApkAsset = true,
    String latestVersion = '1.6.41-2.26.0',
    String releaseNotes = _notes1641,
  }) => {
    'currentVersion': '1.6.40-2.26.0',
    'latestVersion': latestVersion,
    'releaseUrl': 'https://github.com/cartchai/plentv/releases/tag/v1.6.41-2.26.0',
    'releaseNotes': releaseNotes,
    'apkAssetUrl': hasApkAsset
        ? 'https://github.com/cartchai/plentv/releases/download/v1.6.41-2.26.0/PlenTV.v1.6.41-2.26.0-arm64-v8a.apk'
        : null,
    'apkAssetName': hasApkAsset
        ? (apkAssetName ?? 'PlenTV.v1.6.41-2.26.0-arm64-v8a.apk')
        : null,
    'apkAssetSize': hasApkAsset ? (apkAssetSize ?? 146263129) : null,
    'apkAssetAbi': hasApkAsset ? (apkAssetAbi == _defaultAbi ? 'arm64-v8a' : apkAssetAbi as String?) : null,
    'apkAssetNoMatch': apkAssetNoMatch,
  };

  setUp(() async {
    LocaleSettings.setLocaleSync(AppLocale.en);
    tempDir = await Directory.systemTemp.createTemp('pleztv-update-dialog-1642-test-');
    originalPathProvider = PathProviderPlatform.instance;
    PathProviderPlatform.instance = FakePathProvider(tempDir);
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    ApkInstaller.debugPlatformIsAndroid = true;
  });

  tearDown(() async {
    ApkUpdateDownloader.debugClientOverride = null;
    ApkInstaller.debugPlatformIsAndroid = null;
    debugDefaultTargetPlatformOverride = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      installerChannel,
      null,
    );
    PathProviderPlatform.instance = originalPathProvider;
    if (await tempDir.exists()) await tempDir.delete(recursive: true);
  });

  Future<void> pumpDialog1642(WidgetTester tester, Map<String, dynamic> info, {double textScale = 1.0}) async {
    // Logical 960×540: the user's 1080p TV.
    tester.view.devicePixelRatio = 2.0;
    tester.view.physicalSize = const Size(1920, 1080);
    if (textScale != 1.0) {
      tester.platformDispatcher.textScaleFactorTestValue = textScale;
    }
    addTearDown(() {
      tester.view.resetDevicePixelRatio();
      tester.view.resetPhysicalSize();
      tester.platformDispatcher.clearTextScaleFactorTestValue();
    });
    await tester.pumpWidget(
      TranslationProvider(
        child: InputModeTracker(
          child: MaterialApp(
            theme: monoTheme(MonoPalette.dark),
            home: Scaffold(
              body: Builder(
                builder: (context) => ElevatedButton(
                  onPressed: () => showUpdateAvailableDialog(
                    context,
                    info,
                    title: t.update.available,
                    dismissLabel: t.common.close,
                  ),
                  child: const Text('Check'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Check'));
    await tester.pumpAndSettle();
  }

  /// Ends a held download cleanly: Cancel, then one more chunk so the
  /// downloader notices the cancel (it only checks between chunks) and
  /// the download future completes instead of hanging open.
  Future<void> endHoldingDownload(WidgetTester tester, _HoldingFakeClient holding) async {
    await tester.tap(find.text(t.common.cancel));
    await tester.runAsync(() async {
      holding.emit(Uint8List.fromList(List.filled(1024, 9)));
      await Future<void>.delayed(const Duration(seconds: 1));
    });
    await tester.pumpAndSettle();
  }

  testWidgets('T1 (D1): bar, bytes and version line are hittable mid-download at 960x540', (tester) async {
    final holding = _HoldingFakeClient();
    addTearDown(() { holding.close(); });
    ApkUpdateDownloader.debugClientOverride = holding;
    await pumpDialog1642(tester, updateInfo1642());

    // Info phase: the version line is pinned below the notes, not
    // buried under them.
    expect(
      find.text('Download: Version 1.6.41-2.26.0 · arm64-v8a · 139.5 MB'),
      findsOneWidget,
    );
    expect(
      tester.getRect(find.text('Download: Version 1.6.41-2.26.0 · arm64-v8a · 139.5 MB')).top,
      lessThan(540),
    );

    await tester.runAsync(() async {
      await tester.tap(find.text(t.update.download));
      await Future<void>.delayed(const Duration(seconds: 1));
    });
    await tester.pump();

    expect(find.text(t.update.downloading), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    expect(tester.getRect(find.byType(LinearProgressIndicator)).top, lessThan(540));
    expect(find.text('1.0 MB of 139.5 MB'), findsOneWidget);
    expect(tester.getRect(find.text('1.0 MB of 139.5 MB')).top, lessThan(540));
    expect(
      find.text('Download: Version 1.6.41-2.26.0 · arm64-v8a · 139.5 MB'),
      findsOneWidget,
    );
    expect(
      tester.getRect(find.text('Download: Version 1.6.41-2.26.0 · arm64-v8a · 139.5 MB')).top,
      lessThan(540),
    );
    // And the hit test itself: the widgets are reachable, not just
    // painted somewhere below the fold.
    expect(find.byType(LinearProgressIndicator).hitTestable(), findsOneWidget);
    expect(find.text('1.0 MB of 139.5 MB').hitTestable(), findsOneWidget);
    expect(
      find.text('Download: Version 1.6.41-2.26.0 · arm64-v8a · 139.5 MB').hitTestable(),
      findsOneWidget,
    );

    await endHoldingDownload(tester, holding);
    expect(find.text(t.update.downloadCancelled), findsOneWidget);
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('T1b (D1): the version line stays hittable in the downloaded phase', (tester) async {
    ApkUpdateDownloader.debugClientOverride = _ChunkedFakeClient(
      chunks: [Uint8List.fromList(List.filled(1024, 1)), Uint8List.fromList(List.filled(1024, 2))],
      contentLength: 2048,
    );
    await pumpDialog1642(tester, updateInfo1642(apkAssetSize: 2048));

    await tester.runAsync(() async {
      await tester.tap(find.text(t.update.download));
      await Future<void>.delayed(const Duration(seconds: 1));
    });
    await tester.pumpAndSettle();

    expect(find.text(t.update.downloadComplete), findsOneWidget);
    expect(find.text('Download: Version 1.6.41-2.26.0 · arm64-v8a · 2 KB'), findsOneWidget);
    expect(
      find.text('Download: Version 1.6.41-2.26.0 · arm64-v8a · 2 KB').hitTestable(),
      findsOneWidget,
    );
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('T1c (D1): the pinned block holds at text scale 1.3', (tester) async {
    // The scale really is applied: the platform dispatcher carries it,
    // not a MediaQuery wrapper (which never reaches the dialog).
    final holding = _HoldingFakeClient();
    addTearDown(() { holding.close(); });
    ApkUpdateDownloader.debugClientOverride = holding;
    await pumpDialog1642(tester, updateInfo1642(), textScale: 1.3);
    expect(tester.platformDispatcher.textScaleFactor, 1.3);

    expect(
      find.text('Download: Version 1.6.41-2.26.0 · arm64-v8a · 139.5 MB').hitTestable(),
      findsOneWidget,
    );
    await tester.runAsync(() async {
      await tester.tap(find.text(t.update.download));
      await Future<void>.delayed(const Duration(seconds: 1));
    });
    await tester.pump();

    expect(find.byType(LinearProgressIndicator).hitTestable(), findsOneWidget);
    expect(find.text('1.0 MB of 139.5 MB').hitTestable(), findsOneWidget);
    expect(
      find.text('Download: Version 1.6.41-2.26.0 · arm64-v8a · 139.5 MB').hitTestable(),
      findsOneWidget,
    );

    await endHoldingDownload(tester, holding);
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('T2 (D2): the notes render as Markdown, not raw markers', (tester) async {
    await pumpDialog1642(tester, updateInfo1642());

    expect(find.textContaining('**'), findsNothing);
    expect(find.textContaining('#'), findsNothing);
    expect(find.textContaining('- '), findsNothing);
    expect(find.textContaining('What this is for:'), findsOneWidget);
    expect(find.textContaining('The TV sidebar now reads Search, Home'), findsOneWidget);
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('T3 (D3): the bar has a visible track and an 8 dp height', (tester) async {
    final holding = _HoldingFakeClient();
    addTearDown(() { holding.close(); });
    ApkUpdateDownloader.debugClientOverride = holding;
    await pumpDialog1642(tester, updateInfo1642());

    await tester.runAsync(() async {
      await tester.tap(find.text(t.update.download));
      await Future<void>.delayed(const Duration(seconds: 1));
    });
    await tester.pump();

    final indicator = tester.widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator));
    final dialogBackground = monoTheme(MonoPalette.dark).colorScheme.surfaceContainerHigh;
    expect(indicator.backgroundColor, isNotNull);
    expect(indicator.backgroundColor, isNot(dialogBackground));
    expect(indicator.minHeight, greaterThanOrEqualTo(8));

    await endHoldingDownload(tester, holding);
    debugDefaultTargetPlatformOverride = null;
  });

  test('T4 (D4): Quest gets the Quest APK, phones get the phone APK', () {
    final questPicked = UpdateService.selectApkAsset(
      _assets1641,
      deviceAbi: Abi.androidArm64,
      isQuest: true,
    );
    expect(questPicked['apkAssetName'], contains('quest'));
    expect(questPicked['apkAssetUrl'], 'https://example.test/quest.apk');
    expect(questPicked['apkAssetAbi'], 'arm64-v8a');

    final phonePicked = UpdateService.selectApkAsset(
      _assets1641,
      deviceAbi: Abi.androidArm64,
      isQuest: false,
    );
    expect(phonePicked['apkAssetName'], 'PlenTV.v1.6.41-2.26.0-arm64-v8a.apk');

    // A Quest release with no Quest asset offers nothing rather than
    // the wrong file.
    final noQuest = UpdateService.selectApkAsset(
      _assets1641.where((a) => !(a['name'] as String).contains('-quest-')).toList(),
      deviceAbi: Abi.androidArm64,
      isQuest: true,
    );
    expect(noQuest['apkAssetUrl'], isNull);
    expect(noQuest['apkAssetNoMatch'], isTrue);
  });

  testWidgets('T4b (D4/D16): the version line names the Quest build', (tester) async {
    await pumpDialog1642(
      tester,
      updateInfo1642(
        apkAssetName: 'PlenTV.v1.6.41-2.26.0-quest-arm64-v8a.apk',
        apkAssetSize: 147979879,
      ),
    );

    expect(
      find.text('Download: Version 1.6.41-2.26.0 · arm64-v8a · Quest · 141.1 MB'),
      findsOneWidget,
    );
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('T5 (D5): a dead View Release launch leaves the dialog and the download alone', (tester) async {
    const urlLauncherChannel = MethodChannel('plugins.flutter.io/url_launcher');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      urlLauncherChannel,
      (call) async {
        if (call.method == 'canLaunch') return false;
        return null;
      },
    );
    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
        urlLauncherChannel,
        null,
      );
    });
    final holding = _HoldingFakeClient();
    addTearDown(() { holding.close(); });
    ApkUpdateDownloader.debugClientOverride = holding;
    await pumpDialog1642(tester, updateInfo1642());

    await tester.runAsync(() async {
      await tester.tap(find.text(t.update.download));
      await Future<void>.delayed(const Duration(seconds: 1));
    });
    await tester.pump();
    expect(find.text(t.update.downloading), findsOneWidget);

    // No browser on this TV: the dialog stays open, the download keeps
    // running, and the dialog says the launch failed.
    await tester.tap(find.text(t.update.viewRelease));
    await tester.pumpAndSettle();
    expect(find.text(t.update.downloading), findsOneWidget);
    expect(find.text(t.update.releasePageUnavailable), findsOneWidget);

    // Cancel ends it in the failed phase with the kept-progress message.
    await endHoldingDownload(tester, holding);
    expect(find.text(t.update.downloadCancelled), findsOneWidget);
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('T5b (D5/D8): closing mid-download keeps the partial file and its sidecar', (tester) async {
    final holding = _HoldingFakeClient();
    addTearDown(() { holding.close(); });
    ApkUpdateDownloader.debugClientOverride = holding;
    await pumpDialog1642(tester, updateInfo1642());

    await tester.runAsync(() async {
      await tester.tap(find.text(t.update.download));
      await Future<void>.delayed(const Duration(seconds: 1));
    });
    await tester.pump();
    expect(find.text(t.update.downloading), findsOneWidget);

    final partial = File('${tempDir.path}/temp/plentv-update.apk');
    await tester.runAsync(() async {
      expect(await partial.exists(), isTrue);
      expect(await partial.length(), 1024 * 1024);
    });

    // Close mid-download: dispose cancels it, the dialog goes away.
    await tester.tap(find.text(t.common.close));
    await tester.pumpAndSettle();
    expect(find.text(t.update.downloading), findsNothing);

    // One more chunk lets the downloader notice the cancel: the partial
    // and its resume sidecar survive, so the next attempt resumes.
    // (File checks stay inside runAsync: real async disk I/O never
    // completes in the testWidgets fake-async zone.)
    await tester.runAsync(() async {
      holding.emit(Uint8List.fromList(List.filled(1024, 9)));
      await Future<void>.delayed(const Duration(seconds: 1));
      expect(await partial.exists(), isTrue);
      expect(await File('${partial.path}.resume.json').exists(), isTrue);
    });
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('T6 (D6): Cancel has focus once the download starts', (tester) async {
    final holding = _HoldingFakeClient();
    addTearDown(() { holding.close(); });
    ApkUpdateDownloader.debugClientOverride = holding;
    await pumpDialog1642(tester, updateInfo1642());

    await tester.runAsync(() async {
      await tester.tap(find.text(t.update.download));
      await Future<void>.delayed(const Duration(seconds: 1));
    });
    await tester.pumpAndSettle();

    // The focused node is the Cancel action button — the same walk the
    // old Install-focus test uses.
    final primaryFocus = FocusManager.instance.primaryFocus;
    expect(primaryFocus, isNotNull);
    expect(primaryFocus!.hasFocus, isTrue);
    var cancelIsFocused = false;
    primaryFocus.context?.visitAncestorElements((ancestor) {
      final widget = ancestor.widget;
      if (widget is DialogActionButton && widget.label == t.common.cancel) {
        cancelIsFocused = true;
        return false;
      }
      return true;
    });
    expect(cancelIsFocused, isTrue);

    await endHoldingDownload(tester, holding);
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('T7 (D7): a failed download names the HTTP code', (tester) async {
    ApkUpdateDownloader.debugClientOverride = _StatusFakeClient(500);
    await pumpDialog1642(tester, updateInfo1642());

    await tester.runAsync(() async {
      await tester.tap(find.text(t.update.download));
      await Future<void>.delayed(const Duration(seconds: 1));
    });
    await tester.pumpAndSettle();

    expect(find.textContaining('500'), findsOneWidget);
    expect(find.text(t.update.download), findsOneWidget);
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('T7b (D7): a truncated download names both byte counts', (tester) async {
    ApkUpdateDownloader.debugClientOverride = _ChunkedFakeClient(
      chunks: [Uint8List.fromList(List.filled(1000, 1))],
      contentLength: 1000,
    );
    await pumpDialog1642(tester, updateInfo1642(apkAssetSize: 999));

    await tester.runAsync(() async {
      await tester.tap(find.text(t.update.download));
      await Future<void>.delayed(const Duration(seconds: 1));
    });
    await tester.pumpAndSettle();

    expect(
      find.text('Downloaded 1000 B of 999 B — the file didn\'t finish completely. Try again.'),
      findsOneWidget,
    );
    expect(find.text(t.update.download), findsOneWidget);
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('T9 (D9): Install reads "Installing…" while the installer opens', (tester) async {
    ApkUpdateDownloader.debugClientOverride = _ChunkedFakeClient(
      chunks: [Uint8List.fromList(List.filled(1024, 1)), Uint8List.fromList(List.filled(1024, 2))],
      contentLength: 2048,
    );
    String? installedPath;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      installerChannel,
      (call) async {
        // The system is slow to answer: a fake-async delay, so the
        // dialog has to show the installing state meanwhile.
        await Future<void>.delayed(const Duration(seconds: 1));
        installedPath = (call.arguments as Map)['filePath'] as String?;
        return true;
      },
    );
    await pumpDialog1642(tester, updateInfo1642(apkAssetSize: 2048));

    await tester.runAsync(() async {
      await tester.tap(find.text(t.update.download));
      await Future<void>.delayed(const Duration(seconds: 1));
    });
    await tester.pumpAndSettle();
    expect(find.text(t.update.downloadComplete), findsOneWidget);

    await tester.tap(find.text(t.update.install));
    await tester.pump();
    expect(find.text(t.update.installing), findsOneWidget);

    // The delayed installer answer lands: the dialog pops behind it.
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.text(t.update.downloadComplete), findsNothing);
    expect(installedPath, endsWith('plentv-update.apk'));
    debugDefaultTargetPlatformOverride = null;
  });

  test('T10 (D10): the progress throttle reports once for 100 rapid tiny chunks', () {
    final t0 = DateTime(2026, 11, 29, 9, 0, 0);
    DateTime? lastAt;
    var lastBytes = 0;
    var reports = 0;
    for (var i = 0; i < 100; i++) {
      final now = t0.add(Duration(milliseconds: i));
      final received = (i + 1) * 1024;
      if (shouldReportDownloadProgress(
        lastReportAt: lastAt,
        lastReportedBytes: lastBytes,
        receivedBytes: received,
        now: now,
      )) {
        reports++;
        lastAt = now;
        lastBytes = received;
      }
    }
    expect(reports, 1);

    // The rules, directly: first report always; inside 200 ms and
    // under 256 KB, silence; past 200 ms, or a 256 KB jump, report.
    expect(
      shouldReportDownloadProgress(lastReportAt: null, lastReportedBytes: 0, receivedBytes: 0, now: t0),
      isTrue,
    );
    expect(
      shouldReportDownloadProgress(
        lastReportAt: t0,
        lastReportedBytes: 0,
        receivedBytes: 1024,
        now: t0.add(const Duration(milliseconds: 100)),
      ),
      isFalse,
    );
    expect(
      shouldReportDownloadProgress(
        lastReportAt: t0,
        lastReportedBytes: 0,
        receivedBytes: 1024,
        now: t0.add(const Duration(milliseconds: 200)),
      ),
      isTrue,
    );
    expect(
      shouldReportDownloadProgress(
        lastReportAt: t0,
        lastReportedBytes: 0,
        receivedBytes: 256 * 1024,
        now: t0.add(const Duration(milliseconds: 100)),
      ),
      isTrue,
    );
  });

  testWidgets('T10b (D10): a 100-chunk download still completes under the throttle', (tester) async {
    ApkUpdateDownloader.debugClientOverride = _ChunkedFakeClient(
      chunks: [for (var i = 0; i < 100; i++) Uint8List.fromList(List.filled(1024, i))],
      contentLength: 100 * 1024,
    );
    await pumpDialog1642(tester, updateInfo1642(apkAssetSize: 100 * 1024));

    await tester.runAsync(() async {
      await tester.tap(find.text(t.update.download));
      await Future<void>.delayed(const Duration(seconds: 1));
    });
    await tester.pumpAndSettle();

    expect(find.text(t.update.downloadComplete), findsOneWidget);
    expect(find.text('Download: Version 1.6.41-2.26.0 · arm64-v8a · 100 KB'), findsOneWidget);
    debugDefaultTargetPlatformOverride = null;
  });
}

/// The real 1.6.41 release body, verbatim — the notes the user's photo
/// showed raw-markdown in.
const _notes1641 = '''# PlenTV 1.6.41 — Search moves to the top of the TV sidebar

**What this is for:** on the TV, Search sat near the bottom of the sidebar, under Explore. It is now the first thing on the rail, above Home, so it is one press up from Home instead of a long way down.

**What changes:**

- The TV sidebar now reads Search, Home, Libraries, Live TV, Explore, Downloads, Settings. Search is first; everything else stays exactly where it was.
- Pressing Up from Home now lands on Search, and Down from Search lands on Home — the remote moves through the sidebar in the same order you see it.

**What does NOT change:**

- Home is still the screen the app opens on. Only the order changed, not the landing screen.
- The phone bar is untouched — it already had Search on the far left.
- Nothing else in the sidebar changes: Libraries still opens the same way, Live TV, Explore, Downloads and Settings all work exactly as before.

**How to prove it on a real TV:**

1. Open PlenTV on the TV. The app still opens on Home.
2. Open the sidebar: Search is the first item, above Home.
3. Press Up from Home — focus moves to Search. Press Down from Search — focus moves back to Home.
''';

/// The real 1.6.41 asset list in GitHub's order (phone arm64 first,
/// Quest third) with the real sizes.
const _assets1641 = [
  {
    'name': 'PlenTV.v1.6.41-2.26.0-arm64-v8a.apk',
    'browser_download_url': 'https://example.test/arm64.apk',
    'size': 146263129,
  },
  {
    'name': 'PlenTV.v1.6.41-2.26.0-armeabi-v7a.apk',
    'browser_download_url': 'https://example.test/armeabi.apk',
    'size': 136826993,
  },
  {
    'name': 'PlenTV.v1.6.41-2.26.0-quest-arm64-v8a.apk',
    'browser_download_url': 'https://example.test/quest.apk',
    'size': 147979879,
  },
  {
    'name': 'PlenTV.v1.6.41-2.26.0-x86_64.apk',
    'browser_download_url': 'https://example.test/x86_64.apk',
    'size': 158234821,
  },
];

const _defaultAbi = Object();

/// Fake HTTP client returning the given chunks as a streamed response.
/// No real network — the URL is never fetched.
class _ChunkedFakeClient extends http.BaseClient {
  _ChunkedFakeClient({required this.chunks, this.contentLength});

  final List<Uint8List> chunks;
  final int? contentLength;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    return http.StreamedResponse(Stream.fromIterable(chunks), 200, contentLength: contentLength);
  }
}

/// Fake HTTP client that answers with a fixed status and no body.
class _StatusFakeClient extends http.BaseClient {
  _StatusFakeClient(this.statusCode);

  final int statusCode;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    return http.StreamedResponse(const Stream<Uint8List>.empty(), statusCode);
  }
}

/// Fake HTTP client that emits one 1 MB chunk, then holds its stream
/// open forever — the dialog sits mid-download until the test ends it
/// (Cancel + one more chunk). Close the controller in tearDown.
///
/// The chunk is emitted from [send], not the constructor: a chunk
/// buffered before any listener attaches blocks [close] forever, so a
/// test that fails before the download starts would hang in tearDown.
/// For the same reason, tearDown calls [close] without awaiting it: a
/// single-subscription controller's close future only completes once a
/// listener consumes the done event, and a failed-before-download test
/// has no listener.
class _HoldingFakeClient extends http.BaseClient {
  final _controller = StreamController<Uint8List>();

  void emit(Uint8List chunk) => _controller.add(chunk);

  @override
  Future<void> close() => _controller.close();

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    // The downloader subscribes in its await-for right after send
    // returns; 100 ms of real time is safely past that, and the tests
    // wait a full second before pumping.
    Future<void>.delayed(
      const Duration(milliseconds: 100),
      () => _controller.add(Uint8List.fromList(List.filled(1024 * 1024, 1))),
    );
    return http.StreamedResponse(_controller.stream, 200, contentLength: 146263129);
  }
}
