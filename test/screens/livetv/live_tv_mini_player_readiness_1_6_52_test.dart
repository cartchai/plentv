// Failing-first tests for 1.6.52 (a3) — the surface-readiness gate.
//
// The mini-player opens against a surface that may not exist yet (a
// placeholder, or one restoring after a resize). The gate waits, bounded
// (500 ms), for `hasReadyVideoOutput()` before opening — and on timeout
// opens anyway and records that the surface was not ready, instead of
// failing silently inside mpv. A ready surface opens straight through.
//
// These tests drive the real controller with a real [PlayerNative]
// subclass whose readiness answer is stubbed, over mocked method
// channels. On the 1.6.51 base the never-ready test fails (there is no
// gate: no `hasReadyVideoOutput` on [Player], and the diagnostic has no
// `surfaceReadyAtOpen`) and passes on the fix.
//
// Test-hygiene note, from test/mpv/video_android_rect_test.dart: never
// dispose a real [PlayerBase] in a test — dispose awaits native-ownership
// waits that never resolve in the test zone. The players here are never
// disposed; a second instance's first invoke pays the 8 s ownership
// timeout and then proceeds.
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plezy/connection/connection.dart';
import 'package:plezy/media/iptv_client.dart';
import 'package:plezy/models/livetv_channel.dart';
import 'package:plezy/mpv/player/player_native.dart';
import 'package:plezy/mpv/player/video_output_status.dart';
import 'package:plezy/providers/multi_server_provider.dart';
import 'package:plezy/screens/livetv/live_tv_mini_player.dart';
import 'package:plezy/services/iptv/iptv_catalog_cache.dart';
import 'package:plezy/services/iptv/xtream_api.dart';
import 'package:plezy/services/multi_server_manager.dart';

import '../../test_helpers/mock_player_channels.dart';
import '../../test_helpers/multi_server_fixtures.dart';
import '../../test_helpers/prefs.dart';

class _UnitApi extends XtreamApi {
  _UnitApi() : super(serverUrl: 'https://panel.example.com:8080', username: 'user', password: 'pa' 'ss');

  @override
  Future<List<XtreamLiveStream>> getLiveStreams({String? categoryId, Future<void>? abortTrigger}) async => const [
    XtreamLiveStream(streamId: 100, name: 'Trex News', categoryId: '1', tvArchive: true, tvArchiveDuration: 86400),
  ];

  @override
  Future<XmltvFeedFetch> getXmltvFeed({String? etag, String? lastModified, Duration timeout = const Duration(seconds: 120), Future<void>? abortTrigger}) async {
    throw Exception('xmltv feed unavailable in controller tests');
  }
}

/// A real [PlayerNative] whose readiness answer is stubbed — the gate
/// under test polls this, not the channel. One shared instance for the
/// file (see the header note): a second [PlayerBase] on the same channel
/// would wait out the first's never-released native ownership.
class _GatedPlayerNative extends PlayerNative {
  _GatedPlayerNative() : super();

  bool ready = false;

  /// 1.6.54 (§9.4): an outstanding format rejection for the tune.
  bool rejected = false;

  @override
  Future<bool> hasReadyVideoOutput() async => ready;

  // 1.6.54 (§9.4): the gate polls the full status, not the boolean —
  // the stub answers from the same flags.
  @override
  Future<VideoOutputStatus> videoOutputStatus() async => VideoOutputStatus(
        ready: ready && !rejected,
        hasAttachedRealSurface: ready,
        attachedSurfaceGeneration: ready ? 0 : -1,
        currentSurfaceGeneration: 0,
        videoOutputRestoring: false,
        formatRejected: rejected,
        msSinceSurfaceChange: ready ? 1000 : -1,
        osdVisible: null,
      );
}

Future<Object?> _channelHandler(MethodCall call) async {
  final args = call.arguments is Map ? Map<Object?, Object?>.from(call.arguments as Map) : const <Object?, Object?>{};
  switch (call.method) {
    case 'initialize':
      return true;
    case 'getProperty':
      return null;
    case 'command':
      final commandArgs = (args['args'] as List?)?.cast<Object?>();
      if (commandArgs != null && commandArgs.isNotEmpty && commandArgs.first == 'loadfile') {
        return {'playlistEntryId': 1};
      }
      return null;
    default:
      return null;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late IptvClient client;
  late MultiServerProvider provider;
  late List<LiveTvChannel> channels;

  setUp(() async {
    resetSharedPreferencesForTest();
    LiveTvMiniPlayerController.lastDiagnostic = null;
    IptvCatalogDiskCache.debugDisableDisk = true;
    addTearDown(() => IptvCatalogDiskCache.debugDisableDisk = false);
    client = IptvClient.xtream(
      xtreamConnection: XtreamConnection(
        id: 'trex',
        name: 'Trex',
        serverUrl: 'https://panel.example.com:8080',
        username: 'user',
        password: 'pass',
        createdAt: DateTime.utc(2026, 11, 6),
      ),
    );
    client.testXtreamApi = _UnitApi();
    channels = await client.iptvChannels();
    final manager = MultiServerManager()..debugRegisterClientForTesting(client);
    provider = testMultiServerProvider(manager)
      ..debugSetLiveTvServersForTesting([LiveTvServerInfo(serverId: 'trex', dvrKey: 'dvr-trex')]);
    addTearDown(provider.dispose);
  });

  // The one shared player for the file; created on the first tune.
  _GatedPlayerNative? sharedPlayer;

  Future<LiveTvMiniPlayerController> tuneWithReadiness(bool ready) async {
    // The shared player is created lazily, inside the mocked channels,
    // on the first tune — a PlayerNative built outside them subscribes
    // to an unmocked event channel.
    final player = sharedPlayer ??= _GatedPlayerNative();
    player.ready = ready;
    final controller = LiveTvMiniPlayerController(playerFactory: () => player);
    await withMockPlayerChannels(
      methodChannelName: 'com.plezy/mpv_player',
      eventChannelName: 'com.plezy/mpv_player/events',
      methodHandler: _channelHandler,
      testBody: () async {
        await controller.tune(channel: channels.firstWhere((c) => c.key == '100'), multiServer: provider);
      },
    );
    return controller;
  }

  test('a tune against a never-ready surface still opens, and records it (1.6.52 a3)', () async {
    final controller = await tuneWithReadiness(false);

    expect(controller.status, LiveTvMiniPlayerStatus.active);
    expect(
      LiveTvMiniPlayerController.lastDiagnostic?.surfaceReadyAtOpen,
      isFalse,
      reason: 'the gate timed out and the tune opened anyway — the diagnostic must say so',
    );
  });

  test('a tune against a ready surface records ready at open (1.6.52 a3)', () async {
    final controller = await tuneWithReadiness(true);

    expect(controller.status, LiveTvMiniPlayerStatus.active);
    expect(LiveTvMiniPlayerController.lastDiagnostic?.surfaceReadyAtOpen, isTrue);
  });

  test('a tune against a status with an outstanding format rejection records not-ready at open (1.6.54 §9.4)', () async {
    // The 1.6.52 boolean read true through a rejection (issue #38,
    // 08:46:03.050 rejection vs 08:46:03.089 "ready"); the full
    // predicate must read false while one is outstanding for the tune.
    final player = sharedPlayer ??= _GatedPlayerNative();
    player.ready = false;
    player.rejected = true;
    addTearDown(() => player.rejected = false);
    final controller = LiveTvMiniPlayerController(playerFactory: () => player);
    await withMockPlayerChannels(
      methodChannelName: 'com.plezy/mpv_player',
      eventChannelName: 'com.plezy/mpv_player/events',
      methodHandler: _channelHandler,
      testBody: () async {
        await controller.tune(channel: channels.firstWhere((c) => c.key == '100'), multiServer: provider);
      },
    );

    expect(controller.status, LiveTvMiniPlayerStatus.active);
    expect(
      LiveTvMiniPlayerController.lastDiagnostic?.surfaceReadyAtOpen,
      isFalse,
      reason: 'the full predicate reads false while a format rejection is outstanding',
    );
  });
}
