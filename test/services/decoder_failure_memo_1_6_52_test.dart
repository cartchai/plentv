// Failing-first tests for 1.6.52 (a5) — the memo ratchet.
//
// A memo'd channel opened in the preview with `hwdec=no`, so a clean
// hardware decode could never clear it there and it was software-decoded
// until the 7-day TTL expired (or a fullscreen tune cleared it). The fix:
// a memo'd channel is due a hardware probe tune once its last rejection is
// older than the probe interval (default one day) — the preview then opens
// it with hardware decode on, and a clean decode clears the memo.
//
// These tests reference `DecoderFailureMemo.probeDue`, so on the 1.6.51
// base they fail (unknown method) and pass on the fix. The probe interval
// is passed explicitly (zero) to simulate a day passing without waiting.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:plezy/services/decoder_failure_memo.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../test_helpers/prefs.dart';

void main() {
  setUp(() {
    resetSharedPreferencesForTest();
    DecoderFailureMemo.debugResetForTesting();
  });

  Future<DecoderFailureMemo> memoedMemo() async {
    final memo = await DecoderFailureMemo.getInstance();
    await memo.recordRejection('chan-a');
    await memo.recordRejection('chan-a');
    expect(memo.shouldStartOnGlVo('chan-a'), isTrue);
    return memo;
  }

  test('a freshly memo\'d channel is not due a probe (1.6.52 a5)', () async {
    final memo = await memoedMemo();
    // The last rejection was just now — a probe tune right after memoing
    // would just re-pay the same rejection.
    expect(memo.probeDue('chan-a'), isFalse);
  });

  test('a memo\'d channel is due a probe once the interval passes (1.6.52 a5)', () async {
    final memo = await memoedMemo();
    // A zero interval simulates the last rejection being older than the
    // probe interval (a day, by default).
    expect(memo.probeDue('chan-a', probeInterval: Duration.zero), isTrue);
  });

  test('an unmemo\'d channel is never due a probe (1.6.52 a5)', () async {
    final memo = await DecoderFailureMemo.getInstance();
    await memo.recordRejection('chan-a');
    expect(memo.shouldStartOnGlVo('chan-a'), isFalse);
    expect(memo.probeDue('chan-a', probeInterval: Duration.zero), isFalse);
    expect(memo.probeDue('never-seen', probeInterval: Duration.zero), isFalse);
  });

  test('a probe that decodes clean clears the memo (1.6.52 a5)', () async {
    final memo = await memoedMemo();
    expect(memo.probeDue('chan-a', probeInterval: Duration.zero), isTrue);
    // The probe tune decoded in hardware — the clean decode clears it.
    await memo.recordSuccess('chan-a');
    expect(memo.shouldStartOnGlVo('chan-a'), isFalse);
    expect(memo.probeDue('chan-a', probeInterval: Duration.zero), isFalse);
  });

  test('a probe that fails again keeps the memo (1.6.52 a5)', () async {
    final memo = await memoedMemo();
    expect(memo.probeDue('chan-a', probeInterval: Duration.zero), isTrue);
    await memo.recordRejection('chan-a');
    expect(memo.shouldStartOnGlVo('chan-a'), isTrue);
    // The failed probe re-recorded the rejection, so a fresh probe is
    // not due again immediately.
    expect(memo.probeDue('chan-a'), isFalse);
  });

  test('a memo older than the TTL is not due a probe either (1.6.52 a5)', () async {
    final staleMs = DateTime.now().subtract(const Duration(days: 8)).millisecondsSinceEpoch;
    await SharedPreferencesAsync().setString(
      'decoder_failure_memo_v1',
      jsonEncode({
        'chan-a': {'failures': 2, 'lastRejectedAtMs': staleMs},
      }),
    );
    final memo = await DecoderFailureMemo.getInstance();
    expect(memo.shouldStartOnGlVo('chan-a'), isFalse);
    expect(memo.probeDue('chan-a', probeInterval: Duration.zero), isFalse);
  });
}
