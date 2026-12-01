// PlezTV 1.6.49 — favourites-first EPG sweep.
//
// When the guide populates programme data, favourite channels' EPG
// must be fetched before non-favourites', so favourite rows fill in
// first and the rest follow. The sweep is the population path: the
// classic guide tab sweeps its category in list order (8/pass) and
// the beta guide sweeps its filtered list rotated from the viewport
// (16/pass). On the base both sweeps start strictly in list order,
// so a favourite below the fold waits behind every non-favourite
// ahead of it; on the fix the sweep's order is favourites first
// (stable within each half) and the rest keep their existing order.
//
// Both tests assert the ORDER of the sweep's starts (the suffix of
// short-EPG calls the sweep adds begins with the favourites, in list
// order) and that the TOTAL load is unchanged (every channel is still
// fetched by the time the sweep is quiescent).
//
// Fixtures are invented (numbered channels, invented titles) — no
// live panel use, no real panel values.

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:plezy/connection/connection.dart';
import 'package:plezy/focus/input_mode_tracker.dart';
import 'package:plezy/i18n/strings.g.dart';
import 'package:plezy/media/iptv_client.dart';
import 'package:plezy/media/iptv_live_tv.dart';
import 'package:plezy/models/livetv_channel.dart';
import 'package:plezy/mpv/models.dart' as mpv_models;
import 'package:plezy/mpv/player/player.dart';
import 'package:plezy/mpv/player/player_state.dart';
import 'package:plezy/mpv/player/player_streams.dart';
import 'package:plezy/providers/multi_server_provider.dart';
import 'package:plezy/screens/livetv/cable_box/cable_box_guide_screen.dart';
import 'package:plezy/screens/livetv/tabs/guide_tab.dart';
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

const _testPassword = 'pa' 'ss';

XtreamConnection _sweepConnection() => XtreamConnection(
  id: 'trex',
  name: 'Trex',
  serverUrl: 'https://panel.example.com:8080',
  username: 'user',
  password: _testPassword,
  createdAt: DateTime.utc(2026, 11, 6),
);

XtreamEpgProgram _epg({
  String id = 'p1',
  String title = 'Show',
  String description = '',
  required DateTime start,
  required DateTime end,
}) => XtreamEpgProgram(
  id: id,
  title: title,
  description: description,
  startTimestamp: start.millisecondsSinceEpoch ~/ 1000,
  stopTimestamp: end.millisecondsSinceEpoch ~/ 1000,
);

/// Classic-guide fake API: 24 live channels, a short-EPG that answers
/// with ONE programme per row (never empty — an empty answer would
/// mark the row loaded-empty and the sweep would spend its pass
/// retrying visible rows instead of starting the favourites), and an
/// empty guide feed. The short-EPG calls are recorded IN ORDER.
class _FavFirstClassicApi extends XtreamApi {
  _FavFirstClassicApi() : super(serverUrl: 'https://panel.example.com:8080', username: 'user', password: _testPassword);

  final List<String> shortEpgCalledIds = [];

  int get shortEpgCalls => shortEpgCalledIds.length;

  @override
  Future<List<XtreamLiveStream>> getLiveStreams({String? categoryId, Future<void>? abortTrigger}) async => List.generate(
    24,
    (i) => XtreamLiveStream(streamId: 300 + i, name: 'Channel ${i + 1}', epgChannelId: ''),
  );

  @override
  Future<List<XtreamEpgProgram>> getShortEpg(
    String streamId, {
    int limit = 4,
    Duration? timeout,
    Future<void>? abortTrigger,
  }) async {
    shortEpgCalledIds.add(streamId);
    final now = DateTime.now();
    return [
      _epg(
        id: 'p-$streamId',
        title: 'Show $streamId',
        start: now.subtract(const Duration(minutes: 30)),
        end: now.add(const Duration(minutes: 30)),
      ),
    ];
  }

  @override
  Future<XmltvFeedFetch> getXmltvFeed({String? etag, String? lastModified, Duration timeout = const Duration(seconds: 120), Future<void>? abortTrigger}) async {
    return (
      bytes: Stream<List<int>>.value(utf8.encode('<?xml version="1.0" encoding="UTF-8"?><tv></tv>')),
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

final class _ClassicHarness {
  final _FavFirstClassicApi api;
  late final IptvClient client;
  late final IptvLiveTvSupport support;
  late final MultiServerProvider provider;
  late final List<LiveTvChannel> channels;

  /// The channels the guide is told are favourites.
  Set<LiveTvChannel> favorites = {};

  _ClassicHarness(this.api);

  Future<void> init() async {
    client = IptvClient.xtream(xtreamConnection: _sweepConnection());
    client.testXtreamApi = api;
    channels = await client.iptvChannels();
    support = client.liveTv as IptvLiveTvSupport;
    final manager = MultiServerManager()..debugRegisterClientForTesting(client);
    provider = testMultiServerProvider(manager)
      ..debugSetLiveTvServersForTesting([LiveTvServerInfo(serverId: 'trex', dvrKey: 'dvr-trex')]);
  }

  Future<void> pump(WidgetTester tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1280, 720);
    addTearDown(() {
      tester.view.resetDevicePixelRatio();
      tester.view.resetPhysicalSize();
    });

    await tester.pumpWidget(
      TranslationProvider(
        child: InputModeTracker(
          child: ChangeNotifierProvider<MultiServerProvider>.value(
            value: provider,
            child: MaterialApp(
              theme: monoTheme(MonoPalette.dark),
              home: Scaffold(
                body: GuideTab(channels: channels, isFavoriteChannel: favorites.contains),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
  }

  Future<void> settleOnce(WidgetTester tester) async {
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 100));
    });
    await tester.pump();
  }

  Future<void> waitUntil(WidgetTester tester, bool Function() test, {int rounds = 40}) async {
    for (var i = 0; i < rounds && !test(); i++) {
      await settleOnce(tester);
      await tester.pump(const Duration(milliseconds: 250));
    }
  }

  Future<void> drainPacedCalls(WidgetTester tester, int Function() count) async {
    var last = count();
    var stable = 0;
    for (var i = 0; i < 16 && stable < 2; i++) {
      await tester.pump(const Duration(milliseconds: 250));
      final now = count();
      stable = now == last ? stable + 1 : 0;
      last = now;
    }
  }

  void dispose() => provider.dispose();
}

/// Beta-guide fake API: N generated channels, short-EPG held in
/// Completers (same shape as the 1.6.46 lag harness), with the calls
/// recorded IN ORDER as well as in a set.
class _FavFirstBetaApi extends XtreamApi {
  _FavFirstBetaApi() : super(serverUrl: 'https://panel.example.com:8080', username: 'user', password: 'pass');

  int channelCount = 40;
  int epgCalls = 0;
  final Set<String> calledIds = {};
  final List<String> calledOrder = [];
  final Map<String, Completer<List<XtreamEpgProgram>>> pending = {};

  @override
  Future<List<XtreamLiveStream>> getLiveStreams({String? categoryId, Future<void>? abortTrigger}) async {
    return List.generate(
      channelCount,
      (i) => XtreamLiveStream(streamId: 100 + i, name: 'Channel ${100 + i}', categoryId: i.isEven ? '1' : '2'),
    );
  }

  @override
  Future<List<XtreamEpgProgram>> getShortEpg(
    String streamId, {
    int limit = 4,
    Duration? timeout,
    Future<void>? abortTrigger,
  }) {
    epgCalls++;
    calledIds.add(streamId);
    calledOrder.add(streamId);
    final completer = Completer<List<XtreamEpgProgram>>();
    pending[streamId] = completer;
    return completer.future;
  }

  @override
  Future<XmltvFeedFetch> getXmltvFeed({
    String? etag,
    String? lastModified,
    Duration timeout = const Duration(seconds: 120),
    Future<void>? abortTrigger,
  }) async {
    return (
      bytes: Stream<List<int>>.value(utf8.encode('<?xml version="1.0" encoding="UTF-8"?><tv></tv>')),
      notModified: false,
      etag: null,
      lastModified: null,
    );
  }

  void completeAllProgrammes(DateTime now) {
    for (final entry in pending.entries.toList()) {
      if (entry.value.isCompleted) continue;
      final id = entry.key;
      entry.value.complete([
        _epg(
          id: 'p-$id-a',
          title: 'Show $id',
          start: now.subtract(const Duration(minutes: 30)),
          end: now.add(const Duration(minutes: 30)),
        ),
        _epg(
          id: 'p-$id-b',
          title: 'Later $id',
          start: now.add(const Duration(minutes: 30)),
          end: now.add(const Duration(hours: 1, minutes: 30)),
        ),
      ]);
    }
  }

  void completeAllEmpty() {
    for (final entry in pending.entries.toList()) {
      if (!entry.value.isCompleted) entry.value.complete(const []);
    }
  }
}

/// Minimal fake player: the beta preview only needs open/stop/dispose
/// + the streams (same shape as the 1.6.46 lag harness).
final class _FavFirstBetaPlayer implements Player {
  _FavFirstBetaPlayer() {
    streams = PlayerStreams(
      playing: _playing.stream,
      completed: const Stream<bool>.empty(),
      buffering: const Stream<bool>.empty(),
      position: const Stream<Duration>.empty(),
      duration: const Stream<Duration>.empty(),
      seekable: const Stream<bool>.empty(),
      buffer: const Stream<Duration>.empty(),
      volume: const Stream<double>.empty(),
      rate: const Stream<double>.empty(),
      tracks: const Stream<mpv_models.Tracks>.empty(),
      track: const Stream<mpv_models.TrackSelection>.empty(),
      log: const Stream<mpv_models.PlayerLog>.empty(),
      error: const Stream<mpv_models.PlayerError>.empty(),
      audioDevice: const Stream<mpv_models.AudioDevice>.empty(),
      audioDevices: const Stream<List<mpv_models.AudioDevice>>.empty(),
      bufferRanges: const Stream<List<mpv_models.BufferRange>>.empty(),
      playbackRestart: const Stream<void>.empty(),
      fileLoadFailed: const Stream<void>.empty(),
      backendSwitched: const Stream<void>.empty(),
    );
  }

  final _playing = StreamController<bool>.broadcast();

  @override
  late final PlayerStreams streams;
  @override
  PlayerState state = const PlayerState();
  @override
  String get playerType => 'mpv';

  @override
  Future<void> open(
    mpv_models.Media media, {
    bool play = true,
    bool isLive = false,
    bool isIptv = false,
    List<mpv_models.SubtitleTrack>? externalSubtitles,
    Duration? timelineDuration,
    Duration timelineOffset = Duration.zero,
    bool startOnGlVo = false,
    bool forceSoftwareDecode = false,
  }) async {
    if (play) _playing.add(true);
  }

  @override
  Future<void> play() async => _playing.add(true);
  @override
  Future<void> pause() async => _playing.add(false);
  @override
  Future<void> playOrPause() async {}
  @override
  Future<void> stop() async => _playing.add(false);
  @override
  Future<void> setVolume(double volume) async {}
  @override
  Future<void> setProperty(String name, String value) async {}
  @override
  Future<void> dispose({bool preserveDisplayMode = false}) async {}

  Future<void> close() async => _playing.close();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class _BetaHarness {
  final _FavFirstBetaApi api = _FavFirstBetaApi();
  late final IptvClient client;
  late final IptvLiveTvSupport support;
  late final MultiServerProvider provider;
  List<LiveTvChannel> visibleChannels = [];

  /// The channels the guide is told are favourites.
  Set<LiveTvChannel> favorites = {};

  Future<void> init({required int channelCount}) async {
    api.channelCount = channelCount;
    client = IptvClient.xtream(xtreamConnection: _sweepConnection());
    client.testXtreamApi = api;
    visibleChannels = await client.iptvChannels();
    support = client.liveTv as IptvLiveTvSupport;
    final manager = MultiServerManager()..debugRegisterClientForTesting(client);
    provider = testMultiServerProvider(manager)
      ..debugSetLiveTvServersForTesting([LiveTvServerInfo(serverId: 'trex', dvrKey: 'dvr-trex')]);
  }

  void dispose() => provider.dispose();

  Future<void> pumpBeta(WidgetTester tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1280, 720);
    addTearDown(() {
      tester.view.resetDevicePixelRatio();
      tester.view.resetPhysicalSize();
    });
    await tester.pumpWidget(
      TranslationProvider(
        child: InputModeTracker(
          child: ChangeNotifierProvider<MultiServerProvider>.value(
            value: provider,
            child: MaterialApp(
              theme: monoTheme(MonoPalette.dark),
              home: Scaffold(
                body: CableBoxGuideScreen(
                  channels: visibleChannels,
                  categoriesByServer: const {
                    'trex': [
                      (id: '1', name: 'General'),
                      (id: '2', name: 'Sports'),
                    ],
                  },
                  isFavoriteChannel: favorites.contains,
                  channelCategory: (c) async => c.categoryId == null
                      ? null
                      : (id: c.categoryId!, name: c.categoryId == '1' ? 'General' : 'Sports', hidden: false),
                  onNavigateUp: () {},
                  debugPlayerFactory: () => _FavFirstBetaPlayer(),
                  debugVideoBuilder: (context, player) => const SizedBox(key: Key('fav-video-surface')),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
  }

  Future<void> settleOnce(WidgetTester tester) async {
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 100));
    });
    await tester.pump(const Duration(milliseconds: 250));
  }

  /// One small-pump sweep round: 250 ms of fake time, complete every
  /// fetch with programmes, then a real-async settle (same shape as
  /// the 1.6.46 lag harness — the 2 s rounds race fake time past the
  /// 10 s fetch timeout while the semaphore drains).
  Future<int> settleSweepSmall(WidgetTester tester) async {
    final before = api.epgCalls;
    await tester.pump(const Duration(milliseconds: 250));
    api.completeAllProgrammes(DateTime.now());
    await settleOnce(tester);
    return api.epgCalls - before;
  }

  /// Settle until the sweep is QUIESCENT — two consecutive rounds
  /// adding no calls — up to [maxRounds] rounds.
  Future<(int added, bool quiescent)> settleSweepUntilQuiescent(WidgetTester tester, {int maxRounds = 30}) async {
    var added = 0;
    var zeroRounds = 0;
    for (var i = 0; i < maxRounds; i++) {
      final roundAdded = await settleSweepSmall(tester);
      added += roundAdded;
      if (roundAdded == 0) {
        zeroRounds++;
        if (zeroRounds >= 2) return (added, true);
      } else {
        zeroRounds = 0;
      }
    }
    return (added, false);
  }

  Future<void> drain(WidgetTester tester) async {
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 250));
      api.completeAllEmpty();
      await settleOnce(tester);
      if (api.pending.values.every((c) => c.isCompleted)) break;
    }
    await tester.pump(const Duration(seconds: 16));
    api.completeAllEmpty();
    await tester.pump(const Duration(seconds: 16));
    await tester.pumpWidget(const SizedBox.shrink());
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() => initializeDateFormatting('en'));

  late Directory epgTempDir;

  setUp(() async {
    resetSharedPreferencesForTest();
    LocaleSettings.setLocaleSync(AppLocale.en);
    await SettingsService.getInstance();
    MemoryLogOutput.clearLogs();
    IptvRefusalLog.debugResetInstance();
    epgTempDir = await Directory.systemTemp.createTemp('plezy_epg_fav_first_1649_');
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

  testWidgets('classic guide: the sweep starts favourites before non-favourites', (tester) async {
    final api = _FavFirstClassicApi();
    final harness = _ClassicHarness(api);
    addTearDown(harness.dispose);
    await harness.init();
    expect(harness.channels, hasLength(24));
    // Favourites below the fold (channels 21-24): the visible rows
    // fetch on open, so anything the sweep starts for these four can
    // only come from the sweep itself. (The classic guide shows ~18
    // rows at 720p — favourites at 17-20 were row-fetched before the
    // sweep fired, which is why they sit deeper here.)
    harness.favorites = {for (var i = 20; i < 24; i++) harness.channels[i]};
    const favoriteIds = ['320', '321', '322', '323'];
    await harness.pump(tester);

    // Let the visible rows fetch — stop the fake clock short of the
    // 2 s sweep window, so the snapshot below counts only the rows'
    // own fetches.
    for (var i = 0; i < 7; i++) {
      await tester.pump(const Duration(milliseconds: 250));
    }
    await harness.settleOnce(tester);
    final visibleCalls = api.shortEpgCalls;
    expect(visibleCalls, greaterThan(0), reason: 'the visible rows fetch on open');
    expect(visibleCalls, lessThan(24), reason: 'some rows remain unfetched for the sweep');
    expect(
      api.shortEpgCalledIds.where(favoriteIds.contains),
      isEmpty,
      reason: 'no favourite fetched before the sweep — they are below the fold',
    );

    // Fire the sweep (2 s idle) and let its first pass log.
    await tester.pump(const Duration(milliseconds: 250));
    await harness.waitUntil(
      tester,
      () => MemoryLogOutput.getLogs().any((e) => e.message.contains('EPG-CADENCE sweep pass=1')),
    );

    // The pass log records the channels it started IN START ORDER.
    // (The raw fetch-call order cannot prove this: the starts queue
    // behind the 200 ms pacer, so row-builder starts already queued
    // land before the sweep's starts. The log is the sweep's own
    // order.) The favourites the pass starts must LEAD it, in list
    // order — every unfetched favourite precedes every non-favourite
    // the pass starts. On the base the pass starts non-favourites
    // first and reaches no favourite at all in its 8 slots. The
    // prefix form (not take(4)) tolerates a favourite the rows
    // already fetched before the sweep fired: it is skipped, not
    // started, and the remaining favourites still lead.
    final startedKeys = _sweepPassStartedKeys(pass: 1);
    final favoriteKeys = [for (var i = 20; i < 24; i++) liveTvChannelScopeKey(harness.channels[i])];
    final startedFavorites = startedKeys.where(favoriteKeys.contains).toList();
    expect(startedFavorites, isNotEmpty, reason: 'the first pass reaches a favourite');
    expect(
      startedKeys.take(startedFavorites.length),
      startedFavorites,
      reason: 'the sweep starts the favourites before any non-favourite',
    );
    expect(
      startedFavorites,
      favoriteKeys.where(startedKeys.contains).toList(),
      reason: 'the favourites start in list order',
    );

    await harness.drainPacedCalls(tester, () => api.shortEpgCalls);

    // No regression in total load: the sweep still fetches every
    // channel by the time it is done (base: same total, different order).
    await harness.waitUntil(tester, () => api.shortEpgCalls >= 24, rounds: 60);
    expect(api.shortEpgCalls, 24, reason: 'every channel is still fetched');
    expect(api.shortEpgCalledIds.toSet(), hasLength(24), reason: 'no channel fetched twice, none missed');

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('beta guide: the sweep starts favourites before non-favourites', (tester) async {
    final harness = _BetaHarness();
    addTearDown(harness.dispose);
    await harness.init(channelCount: 40);
    expect(harness.visibleChannels, hasLength(40));
    // Favourites below the fold (channels 29-32): the visible rows
    // fetch on open, so anything the sweep starts for these four can
    // only come from the sweep itself.
    harness.favorites = {for (var i = 28; i < 32; i++) harness.visibleChannels[i]};
    const favoriteIds = ['128', '129', '130', '131'];
    await harness.pumpBeta(tester);

    // Let the visible rows fetch — a few small rounds, still short
    // of the 2 s sweep window, so the snapshot below counts only the
    // rows' own fetches.
    for (var i = 0; i < 4; i++) {
      await harness.settleSweepSmall(tester);
    }
    expect(harness.api.calledOrder, isNotEmpty, reason: 'the visible rows fetch on open');
    expect(
      harness.api.calledOrder.where(favoriteIds.contains),
      isEmpty,
      reason: 'no favourite fetched before the sweep — they are below the fold',
    );

    // Fire the sweep (2 s idle) and let its first pass log.
    var passLogged = false;
    for (var i = 0; i < 16 && !passLogged; i++) {
      await harness.settleSweepSmall(tester);
      passLogged = MemoryLogOutput.getLogs().any((e) => e.message.contains('EPG-CADENCE sweep pass=1'));
    }
    expect(passLogged, isTrue, reason: 'the first sweep pass ran');

    // The pass log records the channels it started IN START ORDER
    // (the raw fetch-call order cannot prove this: the starts queue
    // behind the pacer/semaphore, so row-builder starts already
    // queued land before the sweep's starts). On the fix the
    // favourites lead it, in list order; on the base it starts with
    // the earliest unfetched non-favourites.
    final startedKeys = _sweepPassStartedKeys(pass: 1);
    final favoriteKeys = [for (var i = 28; i < 32; i++) liveTvChannelScopeKey(harness.visibleChannels[i])];
    expect(startedKeys.length, greaterThanOrEqualTo(4), reason: 'the first pass starts at least the favourites');
    expect(
      startedKeys.take(4),
      favoriteKeys,
      reason: 'the sweep starts the favourites before any non-favourite',
    );

    // No regression in total load: the sweep still fetches every
    // channel by the time it is quiescent (base: same total,
    // different order).
    final (added, quiescent) = await harness.settleSweepUntilQuiescent(tester);
    expect(quiescent, isTrue, reason: 'the sweep reaches quiescence ($added more calls after the order check)');
    expect(harness.api.calledIds, hasLength(40), reason: 'every channel is still fetched');

    await harness.drain(tester);
  });
}

/// The scope keys a sweep pass started, in start order, read off its
/// cadence-log line — the sweep's own order, unmixed with the
/// row-builder starts that share the pacer queue.
List<String> _sweepPassStartedKeys({required int pass}) {
  final line = MemoryLogOutput.getLogs()
      .map((e) => e.message)
      .firstWhere(
        (m) => m.contains('EPG-CADENCE sweep pass=$pass '),
        orElse: () => '',
      );
  final match = RegExp(r'startedKeys=([^\s]+)').firstMatch(line);
  if (match == null) return const [];
  return match.group(1)!.split(',');
}
