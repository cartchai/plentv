// 1.6.45 — Fire Stick boot-crash instrumentation (F2 + F3) + Fire TV icon.
//
// Failing-first: the new phase enum values, StartupStepGuard, the JVM
// crash read and the enlarged icon art do not exist on base `c4e33bc56`
// — this file fails to compile there for the new-API tests, and fails
// behaviourally for the icon tests (the base mark is 61% wide, the base
// banner is a different render of the wordmark).
//
// NOTE (harness limit, stated honestly): the paper's T1/T2 spec pumps
// SetupScreen with a stubbed ConnectionRegistry. That harness does not
// exist — SetupScreen's _loadSavedCredentials runs the real bootstrap,
// migrations and provider tree before the death window, and no test
// stubs any of it. What IS proven here: the marks themselves fire in
// order through the real markStartupPhase path (ring order + allow-list),
// and the timeout guard degrades a never-completing step instead of
// hanging. Whether SetupScreen calls them is proven by the code change
// itself plus the tester re-reading the diff, not by a widget test.
import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:plezy/services/debug_log_export_service.dart';
import 'package:plezy/services/last_crash_store.dart';
import 'package:plezy/services/main_thread_watchdog.dart';
import 'package:plezy/utils/android_exit_diagnostics.dart';
import 'package:plezy/utils/startup_step_guard.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('plezy_firestick_1645_');
    LastCrashStore.debugDirectoryOverride = tempDir;
  });

  tearDown(() async {
    MainThreadWatchdog.instance.debugResetForTesting();
    LastCrashStore.debugDirectoryOverride = null;
    LastCrashStore.resetForTesting();
    if (tempDir.existsSync()) await tempDir.delete(recursive: true);
  });

  group('F2 startup breadcrumbs', () {
    test('the new death-window phases mark in order in the watchdog ring', () async {
      MainThreadWatchdog.debugDirectoryOverride = tempDir;
      MainThreadWatchdog.instance.start();
      addTearDown(MainThreadWatchdog.instance.debugResetForTesting);

      const phases = [
        AndroidStartupPhase.credentialsLoaded,
        AndroidStartupPhase.profileReloadDone,
        AndroidStartupPhase.anchorMigrationDone,
        AndroidStartupPhase.deepLinkDone,
        AndroidStartupPhase.startupProfileClaimed,
        AndroidStartupPhase.bindingStarted,
      ];
      for (final phase in phases) {
        AndroidExitDiagnostics.markStartupPhase(phase);
      }
      // Let the async directory resolve land; notes persist sync via the
      // override either way, but the read must see the last write.
      await Future<void>.delayed(const Duration(milliseconds: 50));

      final snapshot = await MainThreadWatchdog.readSnapshot();
      final marks = snapshot.ring.map((e) => e.label).where((l) => l.startsWith('startup:')).toList();
      expect(
        marks,
        [
          'startup:credentials_loaded',
          'startup:profile_reload_done',
          'startup:anchor_migration_done',
          'startup:deep_link_done',
          'startup:startup_profile_claimed',
          'startup:binding_started',
        ],
      );
      expect(snapshot.lastOp?.label, 'startup:binding_started');
    });

    test('a previous-exit report may carry the new phase ids', () {
      for (final phase in ['profile_reload_done', 'anchor_migration_done', 'deep_link_done', 'startup_profile_claimed']) {
        final report = AndroidExitDiagnostics.validateForTesting({
          'reason': 'crash',
          'status': 0,
          'importance': 100,
          'timestamp': 1795990000000,
          'deviceModel': 'AFTKA',
          'apiLevel': 28,
          'abi': 'armeabi-v7a',
          'lowRam': false,
          'startupPhase': phase,
        });
        expect(report, isNotNull, reason: 'phase $phase must pass the allow-list');
        expect(report!['startupPhase'], phase);
      }
    });
  });

  group('F2 startup step timeout', () {
    test('a step that finishes in time returns its value', () async {
      final value = await StartupStepGuard.run<String>(
        'fast step',
        () async => 'done',
        timeout: const Duration(seconds: 5),
        onTimeout: () => 'fallback',
      );
      expect(value, 'done');
    });

    test('a step that never completes degrades to the fallback instead of hanging', () async {
      final stopwatch = Stopwatch()..start();
      final value = await StartupStepGuard.run<String>(
        'hung step',
        () => Completer<String>().future,
        timeout: const Duration(milliseconds: 50),
        onTimeout: () => 'fallback',
      );
      stopwatch.stop();
      expect(value, 'fallback');
      expect(stopwatch.elapsed, lessThan(const Duration(seconds: 5)));
    });

    test('a step that throws still throws to the caller', () async {
      await expectLater(
        StartupStepGuard.run<String>(
          'throwing step',
          () async => throw StateError('boom'),
          timeout: const Duration(seconds: 5),
          onTimeout: () => 'fallback',
        ),
        throwsStateError,
      );
    });
  });

  group('F3 JVM crash record', () {
    const jvmText =
        'JVM crash\n'
        'When: 2026-11-30T00:05:23.403Z\n'
        'Thread: main\n'
        'Error: java.lang.RuntimeException\n'
        'Message: boom ?password=hunter2&user=someone\n'
        'Stack trace:\n'
        'java.lang.RuntimeException: boom\n'
        '\tat com.plentv.app.PlezyActivity.onCreate(PlezyActivity.kt:1)\n';

    test('no file means no record', () async {
      expect(await LastCrashStore.readJvmCrash(), isNull);
      expect(await DebugLogExportService.buildJvmCrashSection(), 'none recorded');
      expect(await DebugLogExportService.buildLastCrashSummaryLine(), 'Last crash: none recorded');
    });

    test('the record reads back redacted, with its timestamp parsed', () async {
      await File('${tempDir.path}/jvm_crash.txt').writeAsString(jvmText);
      final text = await LastCrashStore.readJvmCrash();
      expect(text, isNotNull);
      expect(text, contains('java.lang.RuntimeException'));
      expect(text, contains('PlezyActivity.onCreate'));
      expect(text, isNot(contains('hunter2')), reason: 'credential params are redacted on read');
      expect(text, contains('password=[REDACTED]'));
      expect(LastCrashStore.jvmCrashTimestamp(text!), DateTime.utc(2026, 11, 30, 0, 5, 23, 403));
      expect(await DebugLogExportService.buildJvmCrashSection(), contains('JVM crash'));
    });

    test('the summary line names a JVM-only crash', () async {
      await File('${tempDir.path}/jvm_crash.txt').writeAsString(jvmText);
      final line = await DebugLogExportService.buildLastCrashSummaryLine();
      expect(line, contains('[jvm]'));
      expect(line, contains('java.lang.RuntimeException'));
      expect(line, contains('2026-11-30T00:05:23.403Z'));
    });

    test('the newer of the Dart and JVM records wins the summary', () async {
      await File('${tempDir.path}/jvm_crash.txt').writeAsString(jvmText);
      LastCrashStore.record(
        StateError('older dart crash'),
        source: 'uncaught',
        timestamp: DateTime.utc(2026, 11, 29, 12),
      );
      expect(await DebugLogExportService.buildLastCrashSummaryLine(), contains('[jvm]'));

      LastCrashStore.record(
        StateError('newer dart crash'),
        source: 'uncaught',
        timestamp: DateTime.utc(2026, 11, 30, 1),
      );
      final line = await DebugLogExportService.buildLastCrashSummaryLine();
      expect(line, contains('[uncaught]'));
      expect(line, contains('newer dart crash'));
    });

    test('clear deletes the JVM file too', () async {
      await File('${tempDir.path}/jvm_crash.txt').writeAsString(jvmText);
      await LastCrashStore.clear();
      expect(await LastCrashStore.readJvmCrash(), isNull);
    });
  });

  group('Fire TV icon art', () {
    bool isGold(int r, int g, int b) => r > 180 && g > 100 && g < 190 && b < 60;

    Future<({int width, int height, List<int> rgba})> decode(File file) async {
      final bytes = await file.readAsBytes();
      final codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      final image = frame.image;
      final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
      return (width: image.width, height: image.height, rgba: data!.buffer.asUint8List());
    }

    double goldWidthFraction(List<int> rgba, int width, int height) {
      var minX = width;
      var maxX = -1;
      for (var y = 0; y < height; y++) {
        for (var x = 0; x < width; x++) {
          final i = (y * width + x) * 4;
          if (isGold(rgba[i], rgba[i + 1], rgba[i + 2])) {
            if (x < minX) minX = x;
            if (x > maxX) maxX = x;
          }
        }
      }
      return (maxX - minX + 1) / width;
    }

    test('the launcher icon is an opaque full-bleed square at every density', () async {
      for (final entry in {'mdpi': 48, 'hdpi': 72, 'xhdpi': 96, 'xxhdpi': 144, 'xxxhdpi': 192}.entries) {
        final file = File('android/app/src/main/res/mipmap-${entry.key}/ic_launcher.png');
        expect(file.existsSync(), isTrue, reason: entry.key);
        final decoded = await decode(file);
        expect(decoded.width, entry.value, reason: entry.key);
        expect(decoded.height, entry.value, reason: entry.key);
        // Opaque: every alpha byte is 255 — no transparent corners for
        // Fire OS to show grey through.
        for (var i = 3; i < decoded.rgba.length; i += 4) {
          expect(decoded.rgba[i], 255, reason: '${entry.key} pixel ${i ~/ 4}');
        }
      }
      // The mark fills the tile now (base: 61% wide).
      final xxxhdpi = await decode(File('android/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png'));
      expect(goldWidthFraction(xxxhdpi.rgba, xxxhdpi.width, xxxhdpi.height), greaterThanOrEqualTo(0.70));
    });

    test('the adaptive foreground and monochrome match the enlarged mark', () async {
      for (final entry in {'mdpi': 108, 'hdpi': 162, 'xhdpi': 216, 'xxhdpi': 324, 'xxxhdpi': 432}.entries) {
        final fg = await decode(File('android/app/src/main/res/drawable-${entry.key}/ic_launcher_foreground.png'));
        expect(fg.width, entry.value, reason: 'foreground ${entry.key}');
        expect(goldWidthFraction(fg.rgba, fg.width, fg.height), greaterThanOrEqualTo(0.70));
        final mono = await decode(File('android/app/src/main/res/drawable-${entry.key}/ic_launcher_monochrome.png'));
        expect(mono.width, entry.value, reason: 'monochrome ${entry.key}');
        // Monochrome is a white silhouette: its alpha bbox matches the mark.
        var minX = mono.width;
        var maxX = -1;
        for (var y = 0; y < mono.height; y++) {
          for (var x = 0; x < mono.width; x++) {
            if (mono.rgba[(y * mono.width + x) * 4 + 3] > 0) {
              if (x < minX) minX = x;
              if (x > maxX) maxX = x;
            }
          }
        }
        expect((maxX - minX + 1) / mono.width, greaterThanOrEqualTo(0.70));
      }
    });

    test('the banner is the supplied wordmark at every density', () async {
      final wordmark = File('../../user/files/10282_1_px4d.png');
      expect(wordmark.existsSync(), isTrue, reason: 'the supplied wordmark must be present to compare against');
      final wm = await decode(wordmark);
      expect(wm.width, 2048);
      expect(wm.height, 1143);
      // The wordmark is 9px short of exact 16:9: crop the width to 2032.
      const cropW = 2032;
      const cropLeft = 8;

      for (final entry in {'xhdpi': (320, 180), 'xxhdpi': (480, 270), 'xxxhdpi': (640, 360)}.entries) {
        final banner = await decode(File('android/app/src/main/res/drawable-${entry.key}/tv_banner.png'));
        expect((banner.width, banner.height), entry.value, reason: entry.key);
        for (var i = 3; i < banner.rgba.length; i += 4) {
          expect(banner.rgba[i], 255, reason: '${entry.key} pixel ${i ~/ 4} is opaque');
        }
      }
      // Pixel check on the xxxhdpi banner: sample every 8th pixel against
      // the wordmark at the matching source point. The fix is a direct
      // downscale of this JPEG (mean diff ~0); the base banner is a
      // different render (mean diff ~41).
      final banner = await decode(File('android/app/src/main/res/drawable-xxxhdpi/tv_banner.png'));
      var total = 0;
      var count = 0;
      for (var y = 0; y < banner.height; y += 8) {
        for (var x = 0; x < banner.width; x += 8) {
          final bi = (y * banner.width + x) * 4;
          final sx = cropLeft + (x * cropW ~/ banner.width);
          final sy = y * wm.height ~/ banner.height;
          final wi = (sy * wm.width + sx) * 4;
          total += (banner.rgba[bi] - wm.rgba[wi]).abs();
          total += (banner.rgba[bi + 1] - wm.rgba[wi + 1]).abs();
          total += (banner.rgba[bi + 2] - wm.rgba[wi + 2]).abs();
          count += 3;
        }
      }
      expect(total / count, lessThan(5.0), reason: 'banner must be the supplied wordmark, not the old render');
    });
  });
}
