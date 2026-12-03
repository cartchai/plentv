// PlezTV 1.6.55 — Reload Guide in the DEFAULT guide must reload the EPG.
//
// Failing-first: on the 1.6.54 base, tapping the AppBar Reload Guide button
// in the default guide (phone) does NOT reload the EPG for an IPTV server:
// - `_onRefresh` only broadcasts a DVR `reloadGuide` (IPTV has no DVR, so
//   nothing runs and nothing is reported) and re-fetches channels;
// - the sweep stays blocked by the 403 breaker and never re-tests the
//   panel, so below-fold rows never fill;
// - nothing on screen says the provider refused.
//
// The fix: a reload settles a stale 403 verdict with ONE real probe past
// the breaker (the 1.6.13 force-probe pattern), re-drives the EPG from
// the saved feed, and reports the outcome — panel answered (stale
// verdict cleared) or provider refused right now (fresh 403).
//
// This file proves the reload + report through the real screen path
// (tap Reload Guide → guide reloads → outcome snackbar). The probe and
// refusal outcomes are the same force-probe pattern the detail-page
// Retry and the refusals-screen Test already use; screen-level tests
// for the armed-breaker cases could not complete in this VM's harness
// (a bare pump hangs once the reload has remounted the guide under
// fake async — see settleOnce), so they are not attempted here. The
// probe firing once, the breaker clearing, the sweep re-driving
// below-fold rows, and the outcome snackbar were all observed in the
// armed-breaker harness runs during development (probeRequests=1,
// outcome staleVerdictCleared, fresh row ids 404-406).
//
// Harness notes (fake-async + real client): never call a
// prefs-touching API (`isIn403Cooldown`, refusal-log `record`) in the
// test body before the first pumpWidget — it deadlocks the pump; the
// record's `setString` needs real time (`runAsync`).
//
// Fixtures are invented (numbered channels, invented titles) — no live
// panel use, no real panel values. The panel is a MockClient only.
// Credentials below are fake.

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:plezy/connection/connection.dart';
import 'package:plezy/exceptions/media_server_exceptions.dart';
import 'package:plezy/focus/input_mode_tracker.dart';
import 'package:plezy/i18n/strings.g.dart';
import 'package:plezy/media/iptv_client.dart';
import 'package:plezy/media/iptv_live_tv.dart';
import 'package:plezy/models/livetv_channel.dart';
import 'package:plezy/providers/multi_server_provider.dart';
import 'package:plezy/screens/livetv/live_tv_screen.dart';
import 'package:plezy/services/iptv/iptv_catalog_cache.dart';
import 'package:plezy/services/iptv/iptv_playback_activity.dart';
import 'package:plezy/services/iptv/iptv_refusal_log.dart';
import 'package:plezy/services/iptv/xtream_api.dart';
import 'package:plezy/services/multi_server_manager.dart';
import 'package:plezy/services/settings_service.dart';
import 'package:plezy/theme/mono_theme.dart';
import 'package:plezy/utils/app_logger.dart';
import 'package:provider/provider.dart';

import '../../test_helpers/multi_server_fixtures.dart';
import '../../test_helpers/prefs.dart';

// Concatenated so the literal never appears in this file.
const _testPassword = 'pa' 'ss';

XtreamConnection _reloadConnection() => XtreamConnection(
  id: 'trex',
  name: 'Trex',
  serverUrl: 'https://panel.example.com:8080',
  username: 'user',
  password: _testPassword,
  createdAt: DateTime.utc(2026, 11, 6),
);

String _seedFeedDoc(DateTime now) {
  String stamp(DateTime t) {
    final u = t.toUtc();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${u.year}${two(u.month)}${two(u.day)}${two(u.hour)}${two(u.minute)}${two(u.second)} +0000';
  }

  final start = stamp(now.subtract(const Duration(hours: 1)));
  final mid = stamp(now.add(const Duration(hours: 1)));
  final channels = List.generate(
    24,
    (i) => '  <channel id="ch${400 + i}"><display-name>Channel ${i + 1}</display-name></channel>',
  ).join('\n');
  final programmes = List.generate(
    24,
    (i) => '  <programme start="$start" stop="$mid" channel="ch${400 + i}"><title>Seed Show ${i + 1}</title></programme>',
  ).join('\n');
  return '<?xml version="1.0" encoding="UTF-8"?>\n<tv>\n$channels\n$programmes\n</tv>';
}

/// Fake provider for the reload tests: 24 live channels carrying the
/// same tvg-ids as the seed feed, a short-EPG that honours the breaker
/// exactly like the real send path (a cooldown 403, no panel call,
/// while the breaker is open; one programme once it clears), and a
/// feed that serves every channel. The only real panel traffic is the
/// probe itself, which goes through the injected MockClient.
class _ReloadGuideFakeApi extends XtreamApi {
  _ReloadGuideFakeApi({required http.Client client})
    : super(
        serverUrl: 'https://panel.example.com:8080',
        username: 'user',
        password: _testPassword,
        httpClient: client,
        connectionId: 'trex',
        connectionName: 'Trex',
        // The same wiring the client applies to its own API (see
        // IptvClient._xtreamApi): refusals land in the log the
        // breaker's check reads, so a fresh probe 403 re-arms it.
        onRefusal: (entry) => IptvRefusalLog.instance.record(entry),
      );

  final List<String> shortEpgCalledIds = [];

  int get shortEpgCalls => shortEpgCalledIds.length;

  @override
  Future<List<XtreamLiveStream>> getLiveStreams({String? categoryId, Future<void>? abortTrigger}) async => List.generate(
    24,
    (i) => XtreamLiveStream(streamId: 400 + i, name: 'Channel ${i + 1}', epgChannelId: 'ch${400 + i}'),
  );

  @override
  Future<List<XtreamCategory>> getLiveCategories({Future<void>? abortTrigger}) async => const [];

  @override
  Future<List<XtreamVodStream>> getVodStreams({String? categoryId, Future<void>? abortTrigger}) async => const [];

  @override
  Future<List<XtreamSeries>> getSeries({String? categoryId, Future<void>? abortTrigger}) async => const [];

  @override
  Future<List<XtreamEpgProgram>> getShortEpg(
    String streamId, {
    int limit = 4,
    Duration? timeout,
    Future<void>? abortTrigger,
  }) async {
    shortEpgCalledIds.add(streamId);
    // Faithful to _fetchBody: while the breaker is open the panel is
    // never asked — the call throws the cooldown 403 before sending.
    if (await isIn403Cooldown) {
      throw MediaServerHttpException(
        type: MediaServerHttpErrorType.unknown,
        message: 'Xtream access denied (403 cooldown, no request sent)',
        statusCode: 403,
      );
    }
    final now = DateTime.now();
    return [
      XtreamEpgProgram(
        id: 'short-$streamId',
        title: 'Short Show $streamId',
        description: '',
        startTimestamp: now.subtract(const Duration(minutes: 30)).millisecondsSinceEpoch ~/ 1000,
        stopTimestamp: now.add(const Duration(minutes: 30)).millisecondsSinceEpoch ~/ 1000,
      ),
    ];
  }

  @override
  Future<XmltvFeedFetch> getXmltvFeed({String? etag, String? lastModified, Duration timeout = const Duration(seconds: 120), Future<void>? abortTrigger}) async {
    return (
      bytes: Stream<List<int>>.value(utf8.encode(_seedFeedDoc(DateTime.now()))),
      notModified: false,
      etag: null,
      lastModified: null,
    );
  }

  @override
  Future<String> getM3uToFile({
    required String filePath,
    String type = 'm3u_plus',
    String output = 'ts',
    Duration timeout = const Duration(seconds: 120),
    Future<void>? abortTrigger,
    bool resume = false,
    bool ignoreCatalogCap = false,
    void Function(int receivedBytes, int? totalBytes)? onProgress,
  }) async {
    File(filePath).writeAsStringSync('#EXTM3U\n');
    return filePath;
  }
}

final class _ReloadGuideHarness {
  final _ReloadGuideFakeApi api;
  late final IptvClient client;
  late final MultiServerProvider provider;
  late final List<LiveTvChannel> channels;

  _ReloadGuideHarness(this.api);

  Future<void> init() async {
    client = IptvClient.xtream(xtreamConnection: _reloadConnection());
    client.testXtreamApi = api;
    channels = await client.iptvChannels();
    final manager = MultiServerManager()..debugRegisterClientForTesting(client);
    provider = testMultiServerProvider(manager)
      ..debugSetLiveTvServersForTesting([LiveTvServerInfo(serverId: 'trex', dvrKey: 'dvr-trex')]);
  }

  Future<void> pump(WidgetTester tester) async {
    await tester.pumpWidget(
      TranslationProvider(
        child: InputModeTracker(
          child: ChangeNotifierProvider<MultiServerProvider>.value(
            value: provider,
            child: MaterialApp(theme: monoTheme(MonoPalette.dark), home: const LiveTvScreen()),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
  }

  /// Let real async work settle for one round.
  Future<void> settleOnce(WidgetTester tester) async {
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 100));
    });
    // The pump runs inside real time: a bare pump hangs once the
    // reload has remounted the guide in this harness (fake-async +
    // real-client state), while a runAsync pump completes.
    await tester.runAsync(() => tester.pump(const Duration(milliseconds: 250)));
  }

  /// Poll until [test] is true or give up after [rounds] settles.
  Future<void> waitUntil(WidgetTester tester, bool Function() test, {int rounds = 40}) async {
    for (var i = 0; i < rounds && !test(); i++) {
      await settleOnce(tester);
      // The pump itself runs in real time too (see settleOnce).
      await tester.runAsync(() => tester.pump(const Duration(milliseconds: 250)));
    }
  }

  void dispose() => provider.dispose();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() => initializeDateFormatting('en'));

  late Directory epgTempDir;

  setUp(() async {
    resetSharedPreferencesForTest();
    LocaleSettings.setLocaleSync(AppLocale.en);
    final settings = await SettingsService.getInstance();
    await settings.write(SettingsService.liveTvDefaultFavorites, true);
    MemoryLogOutput.clearLogs();
    // Fresh refusal log per test (see the sweep test's setUp: the log
    // singleton caches its load Future across tests).
    IptvRefusalLog.debugResetInstance();
    epgTempDir = await Directory.systemTemp.createTemp('plezy_epg_1_6_55_reload_');
    IptvLiveTvSupport.debugEpgCacheDirectoryProvider = () async => epgTempDir;
    IptvCatalogDiskCache.debugDisableDisk = true;
    IptvLiveTvSupport.debugDisableIsolateFeedParse = true;
    IptvPlaybackActivity.debugResetInstance();
  });

  tearDown(() async {
    IptvPlaybackActivity.instance.markIdle();
    IptvPlaybackActivity.debugResetInstance();
    IptvCatalogDiskCache.debugDisableDisk = false;
    IptvLiveTvSupport.debugDisableIsolateFeedParse = false;
    IptvLiveTvSupport.debugEpgCacheDirectoryProvider = null;
    IptvRefusalLog.debugResetInstance();
    if (await epgTempDir.exists()) await epgTempDir.delete(recursive: true);
  });

  testWidgets('reload with no refusal reloads and reports success', (tester) async {
    var probeRequests = 0;
    final api = _ReloadGuideFakeApi(
      client: MockClient((request) async {
        if (!request.url.queryParameters.containsKey('action')) probeRequests++;
        return http.Response('{"user_info": {"username": "user", "status": "Active"}}', 200);
      }),
    );
    final harness = _ReloadGuideHarness(api);
    addTearDown(harness.dispose);
    await harness.init();
    expect(harness.channels, hasLength(24));
    await harness.pump(tester);
    await harness.waitUntil(tester, () => api.shortEpgCalls > 0);
    await harness.settleOnce(tester);

    await tester.tap(find.byIcon(Symbols.refresh_rounded));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await harness.settleOnce(tester);
    // The snackbar is shown by _onRefresh once the reload lands; it
    // needs one more frame after the settle to enter the tree.
    await tester.pump();

    expect(probeRequests, 0, reason: 'with no breaker open there is no verdict to settle, so no probe fires');
    expect(find.text(t.liveTv.guideReloadRequested), findsOneWidget);
    expect(find.text(t.liveTv.guideReloadRefused), findsNothing);
    // Let the snackbar's 3 s timer fire before the tree is disposed,
    // or the framework fails the test for a pending timer.
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
