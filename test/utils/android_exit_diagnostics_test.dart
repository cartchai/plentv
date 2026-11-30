import 'package:flutter_test/flutter_test.dart';
import 'package:plezy/utils/android_exit_diagnostics.dart';
import 'package:plezy/utils/app_logger.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('startup phase vocabulary is fixed and elapsed logging is monotonic', () async {
    // 1.6.45: the Fire Stick death-window steps (91a042d85) added four
    // phases between credentials_loaded and binding_started — the
    // vocabulary test still listed the pre-1.6.45 ten.
    expect(AndroidStartupPhase.values.map((phase) => phase.id), [
      'native_on_create',
      'dart_main',
      'runApp',
      'first_frame',
      'database_open_started',
      'database_ready',
      'credentials_loaded',
      'profile_reload_done',
      'anchor_migration_done',
      'deep_link_done',
      'startup_profile_claimed',
      'binding_started',
      'binding_settled',
      'main_screen',
    ]);
    expect(AndroidUiState.values.map((state) => state.id), ['main_screen', 'player']);

    MemoryLogOutput.clearLogs();
    AndroidExitDiagnostics.markStartupPhase(AndroidStartupPhase.databaseOpenStarted);
    AndroidExitDiagnostics.markStartupPhase(AndroidStartupPhase.databaseReady);
    AndroidExitDiagnostics.markStartupPhase(AndroidStartupPhase.credentialsLoaded);
    await Future<void>.delayed(Duration.zero);

    final messages = MemoryLogOutput.getLogs()
        .map((entry) => entry.message)
        .where((message) => message.startsWith('Startup phase:'))
        .toList()
        .reversed
        .toList();
    expect(messages, hasLength(3));
    expect(messages[0], contains('phase=database_open_started'));
    expect(messages[1], contains('phase=database_ready'));
    expect(messages[2], contains('phase=credentials_loaded'));

    final elapsed = messages
        .map((message) => int.parse(RegExp(r'elapsedMs=(\d+)').firstMatch(message)!.group(1)!))
        .toList();
    expect(elapsed[1], greaterThanOrEqualTo(elapsed[0]));
    expect(elapsed[2], greaterThanOrEqualTo(elapsed[1]));
  });

  test('the validator allows the ANR trace path and the process-state summary (1.6.39)', () {
    const base = <String, Object?>{
      'reason': 'anr',
      'status': 0,
      'importance': 100,
      'timestamp': 1792000000000,
      'deviceModel': 'Chromecast',
      'apiLevel': 34,
      'abi': 'armeabi-v7a',
      'lowRam': false,
    };
    final withTrace = AndroidExitDiagnostics.validateForTesting({
      ...base,
      'tracePath': '/tmp/anr_trace_1792000000000.txt',
      'processStateSummary': 'feed-parse:slide',
    });
    expect(withTrace, isNotNull);
    expect(withTrace!['tracePath'], '/tmp/anr_trace_1792000000000.txt');
    expect(withTrace['processStateSummary'], 'feed-parse:slide');

    // An unexpected key is dropped, never trusted.
    final withSurprise = AndroidExitDiagnostics.validateForTesting({
      ...base,
      'tracePath': '/tmp/x.txt',
      'surpriseKey': 'nope',
    });
    expect(withSurprise, isNotNull);
    expect(withSurprise!.containsKey('surpriseKey'), isFalse);

    // A control character in the path fails the whole report, not just
    // the field — the path is never trusted from the channel.
    final badPath = AndroidExitDiagnostics.validateForTesting({...base, 'tracePath': '/tmp/bad\u0000.txt'});
    expect(badPath, isNull);
  });
}
