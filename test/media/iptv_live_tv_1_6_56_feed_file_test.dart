import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:plezy/media/iptv_live_tv.dart';

/// PlenTV 1.6.56 — the EPG sweep's missing-temp-file loop.
///
/// #44: the SAME PathNotFoundException fired 50x for one missing temp
/// feed file (`cache/iptv_epg/<b64>/feed_xtream:…_…_0.tmp`, errno 2) —
/// the file vanished between download-complete and parse, and every
/// channel's parse attempt died opening it. The parse must check the
/// file exists BEFORE opening it (and before spawning an isolate) and
/// refuse a missing file with a clear StateError, so the failure is
/// recorded once as a failed download instead of grinding
/// channel-by-channel.
///
/// Failing-first: on base `checkFeedFileExists` does not exist (compile
/// failure) and the worker dies with a raw PathNotFoundException.
void main() {
  test('checkFeedFileExists throws a clear StateError for a missing file', () {
    final dir = Directory.systemTemp.createTempSync('plezy_feed_file_');
    addTearDown(() {
      try {
        dir.deleteSync(recursive: true);
      } catch (_) {}
    });
    final missing = File('${dir.path}/feed_xtream:8ebf60e9-test_1796368375043058_0.tmp');
    expect(
      () => IptvLiveTvSupport.checkFeedFileExists(missing, 'xtream:8ebf60e9-test'),
      throwsA(
        isA<StateError>().having(
          (e) => e.message,
          'message',
          allOf(contains('xtream:8ebf60e9-test'), contains('gone')),
        ),
      ),
    );
  });

  test('checkFeedFileExists passes for a file that exists', () {
    final dir = Directory.systemTemp.createTempSync('plezy_feed_file_');
    addTearDown(() {
      try {
        dir.deleteSync(recursive: true);
      } catch (_) {}
    });
    final present = File('${dir.path}/feed_xtream:8ebf60e9-test_1796368375043058_0.tmp')
      ..writeAsStringSync('<tv></tv>');
    expect(() => IptvLiveTvSupport.checkFeedFileExists(present, 'xtream:8ebf60e9-test'), returnsNormally);
  });
}
