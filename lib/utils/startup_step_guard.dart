import 'dart:async';

import 'app_logger.dart';

/// One startup step with a hard time limit (1.6.45, Fire Stick boot crash).
///
/// The app dies ~1–2 s after `credentials_loaded` on the Fire TV Stick with
/// no further mark and no crash record, so a step that never completes must
/// degrade instead of hanging startup forever — and the next dump must be
/// able to tell a timed-out step from one that ran. [run] awaits the step
/// with a [timeout]; on expiry it logs the step name and returns the
/// [onTimeout] fallback, so the caller continues down its degrade path
/// (AuthScreen / continue) instead of waiting forever.
///
/// The underlying future is NOT cancelled by a timeout — Dart has no
/// cancellation — so a step that finishes late still lands its result; the
/// callers here are idempotent reloads/migrations, and a late finish after
/// the degrade is harmless. A step that throws propagates the error to the
/// caller exactly as an untimed await would.
abstract final class StartupStepGuard {
  static Future<T> run<T>(
    String label,
    Future<T> Function() action, {
    Duration timeout = const Duration(seconds: 5),
    required FutureOr<T> Function() onTimeout,
  }) async {
    try {
      return await action().timeout(timeout);
    } on TimeoutException {
      appLogger.w(
        'Startup step timed out after ${timeout.inSeconds}s: $label — continuing without it',
      );
      return await onTimeout();
    }
  }
}
