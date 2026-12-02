import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Fire Stick startup crash, issue #37 (1.6.53): on Android 9 (API 28)
/// `android.provider.MediaStore$Downloads` does not exist — it arrived
/// in API 29. The startup recovery sweep called the unguarded
/// `sweepOrphanedPendingEntries` channel method right after the first
/// frame, the JVM threw `NoClassDefFoundError` (an `Error`, not an
/// `Exception`, so the channel handler's catch missed it), and the app
/// died on the main thread on every start.
///
/// There is no API-28 emulator in this VM, so the Kotlin half cannot
/// be executed here — this test is the failing-first harness for it:
/// it reads the channel source and proves, statically, that no
/// `MediaStore.Downloads` reference can be reached on API < 29, and
/// that the legacy path (plain files under `Download/`, gated on the
/// pre-Q `WRITE_EXTERNAL_STORAGE` permission) is wired up. The Dart
/// half of the legacy path — null/false channel answers fall back to
/// the app-private folder — is covered by
/// `test/services/download_storage_public_root_test.dart` and the
/// debug-log/backup export tests.
const _channelPath =
    'android/app/src/main/kotlin/com/plentv/app/DownloadsChannel.kt';
const _activityPath =
    'android/app/src/main/kotlin/com/plentv/app/PlezyActivity.kt';
const _manifestPath = 'android/app/src/main/AndroidManifest.xml';

/// Top-level methods of `DownloadsChannel`, keyed by name: text from
/// each `fun` declaration to the next one. A local `fun` inside a
/// method body (e.g. `entryFor`) sits at a deeper indent, so only
/// two-space `fun` lines split.
///
/// Comments are stripped first: the KDoc above a method (which names
/// the class it documents) textually sits inside the previous
/// method's chunk, and guard comments name `MediaStore.Downloads`
/// too — either would fake a "use before the guard".
Map<String, String> _methods(String source) {
  final code = source
      .replaceAll(RegExp(r'/\*.*?\*/', dotAll: true), '')
      .replaceAll(RegExp(r'//.*'), '');
  final starts = <int>[];
  final names = <String>[];
  final decl = RegExp(r'^  (?:private )?fun (\w+)\(', multiLine: true);
  for (final match in decl.allMatches(code)) {
    starts.add(match.start);
    names.add(match.group(1)!);
  }
  final methods = <String, String>{};
  for (var i = 0; i < starts.length; i++) {
    final end = i + 1 < starts.length ? starts[i + 1] : code.length;
    methods[names[i]] = code.substring(starts[i], end);
  }
  return methods;
}

void main() {
  late String channel;
  late String activity;
  late String manifest;

  setUpAll(() {
    channel = File(_channelPath).readAsStringSync();
    activity = File(_activityPath).readAsStringSync();
    manifest = File(_manifestPath).readAsStringSync();
  });

  group('issue #37: no MediaStore.Downloads touch below API 29', () {
    test('every method touching MediaStore.Downloads guards SDK < Q first', () {
      const guard = 'Build.VERSION.SDK_INT < Build.VERSION_CODES.Q';
      final failures = <String>[];
      for (final entry in _methods(channel).entries) {
        final body = entry.value;
        final firstUse = body.indexOf('MediaStore.Downloads');
        if (firstUse < 0) continue;
        final guardAt = body.indexOf(guard);
        if (guardAt < 0 || guardAt > firstUse) {
          failures.add(entry.key);
        }
      }
      expect(
        failures,
        isEmpty,
        reason:
            'These DownloadsChannel methods reach MediaStore.Downloads '
            'without an SDK < Q guard first — on API 28 that is a '
            'NoClassDefFoundError on the main thread: $failures',
      );
    });

    test('the channel handler catches Throwable, not just Exception', () {
      // NoClassDefFoundError is an Error. A catch of Exception alone
      // lets it escape the MethodChannel handler and kill the app —
      // exactly the issue #37 stack. The guarded methods above must
      // never throw it, but a missed API-level reference must degrade
      // to a null reply, never a crash. (Other methods still catch
      // Exception for their own file I/O — only this boundary, the
      // one whose escape kills the app, needs Throwable.)
      final handler = _methods(channel)['onMethodCall']!;
      expect(handler, contains('catch (e: Throwable)'));
      expect(handler, isNot(contains('catch (e: Exception)')));
    });

    test('legacy helpers never touch MediaStore below API 29', () {
      // findOwnEntry is called from the guarded entry points; it must
      // also be safe on its own, so a future caller cannot re-open
      // the hole.
      final methods = _methods(channel);
      expect(methods, contains('findOwnEntry'));
      expect(
        methods['findOwnEntry']!.indexOf(
          'Build.VERSION.SDK_INT < Build.VERSION_CODES.Q',
        ),
        isNot(-1),
      );
      expect(
        methods['finalizeDownloadEntrySync']!.indexOf(
          'Build.VERSION.SDK_INT < Build.VERSION_CODES.Q',
        ),
        isNot(-1),
      );
    });
  });

  group('issue #37: legacy public-Downloads path on API < 29', () {
    test('WRITE_EXTERNAL_STORAGE is declared, capped at API 28', () {
      // A plain-File legacy path under Download/ needs the pre-Q write
      // permission. maxSdkVersion 28 keeps it off API 29+, where
      // scoped storage governs and the declaration must change
      // nothing. The old tools:node="remove" would strip it entirely
      // and silently break every legacy write.
      final line = manifest
          .split('\n')
          .firstWhere((l) => l.contains('WRITE_EXTERNAL_STORAGE'));
      expect(line, contains('android:maxSdkVersion="28"'));
      expect(line, isNot(contains('tools:node="remove"')));
    });

    test('the legacy storage prompt asks for WRITE as well as READ', () {
      // One system prompt (same permission group) on API < 30: the
      // 1.6.51 picker flow asked for READ only, so the legacy public
      // path could never activate — WRITE was never granted. The
      // picker still keys its result off READ; WRITE rides along.
      final start = activity.indexOf('private fun requestLegacyStoragePermission');
      expect(start, isNot(-1));
      final body = activity.substring(start, start + 2000);
      expect(body, contains('Manifest.permission.WRITE_EXTERNAL_STORAGE'));
      expect(body, contains('Manifest.permission.READ_EXTERNAL_STORAGE'));
    });

    test('legacy branches exist for every channel method', () {
      // Below API 29 each method must do the plain-File equivalent
      // (or answer "nothing to do") instead of returning null and
      // stranding the file in the invisible app folder.
      for (final name in [
        'publicDownloadsRoot',
        'createDownloadEntry',
        'writeToDownloads',
        'finalizeDownloadEntry',
        'markDownloadComplete',
        'deleteDownloadEntry',
        'sweepOrphanedPendingEntries',
      ]) {
        expect(
          _methods(channel),
          contains(name),
          reason: 'DownloadsChannel lost its $name method',
        );
      }
      expect(channel, contains('hasLegacyWriteAccess'));
      expect(channel, contains('legacyDownloadsRoot'));
    });
  });
}
