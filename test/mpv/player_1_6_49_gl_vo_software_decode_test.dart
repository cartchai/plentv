// Failing-first tests for 1.6.49 (e) — GitHub issue #30, Google TV Streamer.
//
// The preview's first tune hits `vo-format-rejected` (the plane takes
// decoder buffers only; this H.264 stream software-decodes on the
// Streamer, which reports no H.264 hardware decoder), and the 1.6.46 M3
// retry opens on the GL vo (`vo=gpu`) — but keeps hardware decode on, so
// the gpu VO's hwdec interop fails the same way and no frame ever arrives
// (no `playback-restart` in ~10 s in the issue-30 log). The fix: a GL-vo
// open also decodes in software, per file (`hwdec=no` beside `vo=gpu`),
// which is the core's own software-session route.
//
// These tests assert the real `PlayerNative.open` loadfile options that
// reach the native core — the exact mechanism that decides whether the
// Streamer presents a frame. They reference the new `forceSoftwareDecode`
// parameter, so on the 1.6.48 base they fail (unknown named parameter)
// and pass on the fix.
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plezy/mpv/mpv.dart';
import 'package:plezy/mpv/player/player_native.dart';
import 'package:plezy/services/settings_service.dart';

import '../test_helpers/mock_player_channels.dart';
import '../test_helpers/prefs.dart';

class _MpvCoreMock {
  final calls = <MethodCall>[];

  static Map<Object?, Object?> _args(MethodCall call) =>
      Map<Object?, Object?>.from(call.arguments as Map);

  Future<Object?> handle(MethodCall call) async {
    calls.add(call);
    switch (call.method) {
      case 'initialize':
        return true;
      case 'getProperty':
        if (_args(call)['name'] == 'playlist-pos') return '0';
        return null;
      case 'command':
        final args = (_args(call)['args'] as List).cast<Object?>();
        if (args.isNotEmpty && args.first == 'loadfile') {
          return {'playlistEntryId': 1};
        }
        return null;
      default:
        return null;
    }
  }

  /// The loadfile options of the first `loadfile` command, split on ','.
  List<String> loadfileOptions() {
    for (final call in calls) {
      if (call.method != 'command') continue;
      final args = (_args(call)['args'] as List).cast<Object?>();
      if (args.isEmpty || args.first != 'loadfile') continue;
      // loadfile <url> replace <-1> <options> — the options ride as one
      // comma-joined argument.
      final options = args.last as String;
      return options.split(',');
    }
    return const [];
  }
}

Future<void> _run(_MpvCoreMock core, Future<void> Function(PlayerNative player) body) {
  return withMockPlayerChannels(
    methodChannelName: 'com.plezy/mpv_player',
    eventChannelName: 'com.plezy/mpv_player/events',
    methodHandler: core.handle,
    testBody: () async {
      final player = PlayerNative();
      try {
        await body(player);
      } finally {
        await player.dispose();
      }
    },
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    resetSharedPreferencesForTest();
    SettingsService.resetForTesting();
    await SettingsService.getInstance();
  });

  test('GL-vo open with software decode carries vo=gpu-next and hwdec=no', () async {
    // 1.6.52 (a4): the GL-vo probe target is now `vo=gpu-next` (mpv
    // 0.41's default, already the app's software-session route) instead
    // of `vo=gpu` — the old assertion failed against the new code
    // (options carried 'vo=gpu-next'), which is the failing-first
    // evidence for this change.
    final core = _MpvCoreMock();
    await _run(core, (player) async {
      await player.open(
        Media('https://example.test/live.m3u8'),
        isLive: true,
        isIptv: true,
        startOnGlVo: true,
        forceSoftwareDecode: true,
      );

      final options = core.loadfileOptions();
      expect(options, contains('vo=gpu-next'));
      expect(options, contains('hwdec=no'));
    });
  });

  test('software-decode open carries no smooth-motion options', () async {
    // 1.6.52 (a5): the display-resample / interpolation setup is gated
    // off software decode — interpolating a software-decoded stream
    // that is already dropping frames only makes the drops worse.
    final core = _MpvCoreMock();
    PlayerNative.debugLiveDisplayResamplePhoneOverride = true;
    try {
      await _run(core, (player) async {
        await player.open(
          Media('https://example.test/live.m3u8'),
          isLive: true,
          isIptv: true,
          startOnGlVo: true,
          forceSoftwareDecode: true,
        );

        final options = core.loadfileOptions();
        expect(options, isNot(contains('video-sync=display-resample')));
        expect(options, isNot(contains('interpolation=yes')));
        expect(options, isNot(contains('tscale=oversample')));
      });
    } finally {
      PlayerNative.debugLiveDisplayResamplePhoneOverride = null;
    }
  });

  test('hardware-decode live open still carries the smooth-motion options', () async {
    // The control for the test above: with the phone gate on and
    // hardware decode, the smooth-motion setup is still applied.
    final core = _MpvCoreMock();
    PlayerNative.debugLiveDisplayResamplePhoneOverride = true;
    try {
      await _run(core, (player) async {
        await player.open(Media('https://example.test/live.m3u8'), isLive: true, isIptv: true);

        final options = core.loadfileOptions();
        expect(options, contains('video-sync=display-resample'));
        expect(options, contains('interpolation=yes'));
        expect(options, contains('tscale=oversample'));
      });
    } finally {
      PlayerNative.debugLiveDisplayResamplePhoneOverride = null;
    }
  });

  test('plain open carries neither vo=gpu nor hwdec=no', () async {
    final core = _MpvCoreMock();
    await _run(core, (player) async {
      await player.open(Media('https://example.test/live.m3u8'), isLive: true, isIptv: true);

      final options = core.loadfileOptions();
      expect(options, isNot(contains('vo=gpu')));
      expect(options, isNot(contains('hwdec=no')));
    });
  });

  test('GL-vo open without the flag keeps hardware decode on', () async {
    // The separation matters: fullscreen's memo'd opens pass startOnGlVo
    // without the flag (preview-only scope for 1.6.49), so they must not
    // pick up hwdec=no by accident.
    final core = _MpvCoreMock();
    await _run(core, (player) async {
      await player.open(
        Media('https://example.test/live.m3u8'),
        isLive: true,
        isIptv: true,
        startOnGlVo: true,
      );

      final options = core.loadfileOptions();
      expect(options, contains('vo=gpu'));
      expect(options, isNot(contains('hwdec=no')));
    });
  });
}
