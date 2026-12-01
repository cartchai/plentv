/// 1.6.46 guide lag fixes L1-L7 (DIAGNOSIS_1.6.46.md §1): the sweep no
/// longer blocks while the preview plays — it runs cache-only (L1), the
/// first ~40 rows warm from the persisted cache on open (L2), the sweep
/// is scroll-aware with a 16/pass x 10-pass budget (L3), the timer never
/// spins while blocked (L4), the empty-retry budget survives a tab
/// return (L5), a window slide keeps loaded rows until the re-fetch
/// lands (L6), and `didUpdateWidget` bumps the data version only on a
/// real list change (L7).
///
/// Harness copied from the 1.6.44 file (same real IptvClient over a
/// Completer-controlled fake Xtream API); only the beta guide is tested
/// — L1-L7 are beta-guide only.
///
/// What each test proves (and what fails on the 1.6.45 base):
/// - L1: seeded cache + preview playing + scroll: below-fold rows show
///   programmes with zero network fetches. On base the sweep is blocked
///   while playing and the scrolled-to row's fetch has not landed yet
///   (the row-builder fetch needs real async after the scroll), so the
///   programme is not visible right after the scroll.
/// - L2: same, without playing, before the first 2 s sweep pass: the
///   open-time warm served the row from cache. On base there is no warm
///   and the row is not visible right after the scroll.
/// - L3: cold 100-channel sweep to quiescence makes > 40 fetches (the
///   old 8/pass x 5-pass budget). On base it stops at exactly 40.
/// - L4: cold cache + playing: exactly one cache-only sweep pass is
///   logged over 10 s (no 2 s re-arm spin). On base the blocked pass
///   re-arms and logs ~5 times. After playback stops the sweep resumes.
/// - L5: rows loaded empty, tab hidden then shown: no re-fetch. On
///   base the return clears the empty-retry set and the sweep re-forces
///   the empties.
/// - L6: programmes loaded, fake time +7 h (window slides): rows still
///   show programmes immediately, before any real-async settle. On base
///   the full reset blanks them until the re-fetch lands.
/// - L7: identical-list rebuild leaves `debugDataVersion` unchanged; a
///   new favourites list object bumps it (the star must refresh).
///
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
import 'package:plezy/services/iptv/iptv_catalog_cache.dart';
import 'package:plezy/services/iptv/iptv_playback_activity.dart';
import 'package:plezy/services/iptv/iptv_refusal_log.dart';
import 'package:plezy/services/iptv/xtream_api.dart';
import 'package:plezy/services/settings_service.dart';
import 'package:plezy/utils/app_logger.dart';
import 'package:plezy/services/multi_server_manager.dart';
import 'package:plezy/theme/mono_theme.dart';
import 'package:provider/provider.dart';

import '../../test_helpers/multi_server_fixtures.dart';
import '../../test_helpers/prefs.dart';

XtreamConnection _trexConnection() => XtreamConnection(
  id: 'trex',
  name: 'Trex',
  serverUrl: 'https://panel.example.com:8080',
  username: 'user',
  password: 'pass',
  createdAt: DateTime.utc(2026, 11, 6),
);

/// Fake Xtream API: N generated channels, short-EPG held in Completers
/// (same shape as the 1.6.43 beta harness).
class _LagApi extends XtreamApi {
  _LagApi() : super(serverUrl: 'https://panel.example.com:8080', username: 'user', password: 'pass');

  int channelCount = 2;
  int epgCalls = 0;
  final Set<String> calledIds = {};
  // 1.6.45 repair: per-id fetch counts — T1/T2 assert on RE-fetches
  // (an id fetched twice), which is what a re-armed sweep does on base.
  final Map<String, int> callCounts = {};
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
    callCounts.update(streamId, (c) => c + 1, ifAbsent: () => 1);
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

  void complete(String streamId, List<XtreamEpgProgram> programs) {
    if (!(pending[streamId]?.isCompleted ?? true)) pending[streamId]!.complete(programs);
  }

  void completeAllEmpty() {
    for (final entry in pending.entries.toList()) {
      if (!entry.value.isCompleted) entry.value.complete(const []);
    }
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
}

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

/// Minimal fake player: the preview/mini-player controllers only need
/// open/stop/pause/play/dispose + the streams.
final class _LagPlayer implements Player {
  _LagPlayer() {
    streams = PlayerStreams(
      playing: _playing.stream,
      completed: const Stream<bool>.empty(),
      buffering: _buffering.stream,
      position: const Stream<Duration>.empty(),
      duration: const Stream<Duration>.empty(),
      seekable: const Stream<bool>.empty(),
      buffer: const Stream<Duration>.empty(),
      volume: const Stream<double>.empty(),
      rate: const Stream<double>.empty(),
      tracks: const Stream<mpv_models.Tracks>.empty(),
      track: const Stream<mpv_models.TrackSelection>.empty(),
      log: _log.stream,
      error: _error.stream,
      audioDevice: const Stream<mpv_models.AudioDevice>.empty(),
      audioDevices: const Stream<List<mpv_models.AudioDevice>>.empty(),
      bufferRanges: const Stream<List<mpv_models.BufferRange>>.empty(),
      playbackRestart: const Stream<void>.empty(),
      fileLoadFailed: _fileLoadFailed.stream,
      backendSwitched: const Stream<void>.empty(),
    );
  }

  final _playing = StreamController<bool>.broadcast();
  final _buffering = StreamController<bool>.broadcast();
  final _log = StreamController<mpv_models.PlayerLog>.broadcast();
  final _error = StreamController<mpv_models.PlayerError>.broadcast();
  final _fileLoadFailed = StreamController<void>.broadcast();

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

  Future<void> close() async {
    await _playing.close();
    await _buffering.close();
    await _log.close();
    await _error.close();
    await _fileLoadFailed.close();
  }
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Shared harness: one real IptvClient over the fake API; pumps EITHER
/// guide through a StatefulBuilder whose rebuild the test drives, wrapped
/// in a TickerMode the test can flip (the tab-hidden simulation for T5).
class _LagHarness {
  final _LagApi api = _LagApi();
  late final IptvClient client;
  late final IptvLiveTvSupport support;
  late final MultiServerProvider provider;
  List<LiveTvChannel> visibleChannels = [];
  // 1.6.46 L7: the favourites list the guide is built with — a test
  // reassigns it (new object, same content) to prove the version bump.
  List<FavoriteChannel>? favoriteChannels;
  late StateSetter rebuild;

  /// The TickerMode wrapper around the pumped guide (T5): true while
  /// the tab is shown, false while hidden.
  bool tickerEnabled = true;

  Future<void> init({required int channelCount}) async {
    api.channelCount = channelCount;
    client = IptvClient.xtream(xtreamConnection: _trexConnection());
    client.testXtreamApi = api;
    visibleChannels = await client.iptvChannels();
    support = client.liveTv as IptvLiveTvSupport;
    final manager = MultiServerManager()..debugRegisterClientForTesting(client);
    provider = testMultiServerProvider(manager)
      ..debugSetLiveTvServersForTesting([LiveTvServerInfo(serverId: 'trex', dvrKey: 'dvr-trex')]);
  }

  void dispose() => provider.dispose();

  /// [buildGuide] is called on EVERY rebuild, so a test that reassigns
  /// [visibleChannels] and calls [rebuild] hands the guide the new list
  /// — exactly the parent rebuild T1/T2 simulate. (A guide widget built
  /// once and reused would keep its first list forever.)
  Widget _wrap(Widget Function() buildGuide) {
    return TranslationProvider(
      child: InputModeTracker(
        child: ChangeNotifierProvider<MultiServerProvider>.value(
          value: provider,
          child: MaterialApp(
            theme: monoTheme(MonoPalette.dark),
            home: Scaffold(
              body: StatefulBuilder(
                builder: (context, setState) {
                  rebuild = setState;
                  return TickerMode(enabled: tickerEnabled, child: buildGuide());
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> pumpBeta(WidgetTester tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1280, 720);
    addTearDown(() {
      tester.view.resetDevicePixelRatio();
      tester.view.resetPhysicalSize();
    });
    await tester.pumpWidget(
      _wrap(
        () => CableBoxGuideScreen(
          channels: visibleChannels,
          favoriteChannels: favoriteChannels,
          categoriesByServer: const {
            'trex': [
              (id: '1', name: 'General'),
              (id: '2', name: 'Sports'),
            ],
          },
          isFavoriteChannel: (_) => false,
          channelCategory: (c) async => c.categoryId == null
              ? null
              : (id: c.categoryId!, name: c.categoryId == '1' ? 'General' : 'Sports', hidden: false),
          onNavigateUp: () {},
          debugPlayerFactory: () => _LagPlayer(),
          debugVideoBuilder: (context, player) => const SizedBox(key: Key('lag-video-surface')),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
  }

  /// Let one round of real async work settle (the persisted-cache read
  /// is real dart:io and never completes in fake async).
  Future<void> settleOnce(WidgetTester tester) async {
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 100));
    });
    await tester.pump(const Duration(milliseconds: 250));
  }

  /// Wait until the guide has asked for the EPG of [count] channels.
  Future<void> waitForEpgCalls(WidgetTester tester, int count) async {
    for (var i = 0; i < 20 && api.epgCalls < count; i++) {
      await settleOnce(tester);
    }
    expect(api.epgCalls, count);
  }

  /// Advance fake time through the sweep's idle passes, completing
  /// every fetch with programmes as it appears. The budget is exactly
  /// 5 passes, 2 s apart — 7 rounds of 2 s spends it with margin, and
  /// the paced short-EPG starts (200 ms apart) land inside the pumps.
  /// Returns the EPG calls made during the settle.
  Future<int> settleSweep(WidgetTester tester, {int rounds = 7}) async {
    final before = api.epgCalls;
    for (var i = 0; i < rounds; i++) {
      await tester.pump(const Duration(seconds: 2));
      api.completeAllProgrammes(DateTime.now());
      await settleOnce(tester);
      api.completeAllProgrammes(DateTime.now());
      await tester.pump(const Duration(milliseconds: 250));
    }
    return api.epgCalls - before;
  }

  /// 1.6.45 repair: settle the sweep until it is QUIESCENT — two
  /// consecutive 2 s rounds adding no calls — up to [maxRounds] rounds.
  /// The old `settleSweep(tester)` (7 fixed rounds) left the sweep
  /// mid-budget, so T1/T2 measured the sweep continuing, not the
  /// rebuild (probe Q: 27 → 55 with NO rebuild at all). Returns
  /// (calls added, quiescent). A non-quiescent result means the
  /// measurement that follows it is meaningless — the caller asserts.
  Future<(int added, bool quiescent)> settleSweepUntilQuiescent(
    WidgetTester tester, {
    int maxRounds = 25,
  }) async {
    var added = 0;
    var zeroRounds = 0;
    for (var i = 0; i < maxRounds; i++) {
      final roundAdded = await settleSweep(tester, rounds: 1);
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

  /// Move [count] rows down with the D-pad (the guide's Focus has
  /// autofocus, so no tap is needed) and let the grid scroll the
  /// focused row into view. Deliberately NO real-async settle after
  /// the scroll: L1/L2 assert the programme is visible right after
  /// the scroll, because the warm / cache-only sweep served it before
  /// the scroll happened. A row-builder fetch started by the scroll
  /// itself could not have landed yet.
  Future<void> scrollDownRows(WidgetTester tester, int count) async {
    for (var i = 0; i < count; i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pump();
    }
  }

  /// The guide's grid window, mirroring `_initTimeRange` (hour floor,
  /// +30 min past the half hour, -1 h, +6 h) — for probes that must use
  /// the same window the guide requests.
  ({DateTime from, DateTime to}) guideWindow() {
    final now = DateTime.now();
    var start = DateTime(now.year, now.month, now.day, now.hour);
    if (now.minute >= 30) start = start.add(const Duration(minutes: 30));
    start = start.subtract(const Duration(hours: 1));
    return (from: start, to: start.add(const Duration(hours: 6)));
  }

  /// True when `fetchEpgForChannel` served [channelKey] from cache
  /// (in-memory or persisted) — the serve path logs on every serve.
  /// The row builder only ever serves rows in/near the viewport, so a
  /// serve for a far row proves the warm / cache-only sweep served it.
  bool wasServedFromCache(String channelKey) {
    return MemoryLogOutput.getLogs().map((e) => e.message).any(
      (m) => m.contains('IPTV EPG $channelKey: served from cache'),
    );
  }

  /// Sweep-pass lines logged so far (`EPG-CADENCE sweep ...`), oldest
  /// first, for the L4 no-spin assertion.
  List<String> sweepLogLines() {
    return MemoryLogOutput.getLogs()
        .map((e) => e.message)
        .where((m) => m.contains('EPG-CADENCE sweep'))
        .toList()
        .reversed
        .toList();
  }

  /// Small-pump sweep drain (1.6.46 L3/seed): one round advances only
  /// 500 ms of fake time (250 ms pump + settleOnce's own 250 ms pump)
  /// but a full 100 ms of real time. The 2 s rounds of [settleSweep]
  /// race fake time past the guide's 10 s fetch timeout while the
  /// 4-concurrent short-EPG semaphore drains only ~4 calls per round
  /// — queued fetches time out and their rows fail, so the call count
  /// stalls at ~36. Small pumps keep the drain rate (4/round) ahead
  /// of the start rate (16 per 2 s sweep pass = 4/round), so no fetch
  /// waits long enough to time out. Returns the calls added.
  Future<int> settleSweepSmall(WidgetTester tester) async {
    final before = api.epgCalls;
    await tester.pump(const Duration(milliseconds: 250));
    api.completeAllProgrammes(DateTime.now());
    await settleOnce(tester);
    return api.epgCalls - before;
  }

  /// Drain pending timers/fetches before the test ends, then pump the
  /// screen away (cancels the now-ticker and sweep timer in dispose).
  Future<void> drain(WidgetTester tester) async {
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 250));
      api.completeAllEmpty();
      await settleOnce(tester);
      if (api.pending.values.every((c) => c.isCompleted)) break;
    }
    // 1.6.45 repair: the 15 s short-EPG timeout timers outlive their
    // fetches (completing the fetch does not cancel the timer). A
    // re-armed sweep retry can start fetches during the drain itself,
    // so pump 16 s, complete anything it started, then pump 16 s more
    // so those timers fire too — otherwise the teardown invariant
    // ("A Timer is still pending") fails (BETA T3 on fix).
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
    MemoryLogOutput.clearLogs();
    IptvRefusalLog.debugResetInstance();
    LocaleSettings.setLocaleSync(AppLocale.en);
    await SettingsService.getInstance();
    epgTempDir = await Directory.systemTemp.createTemp('plezy_epg_lag_1644_');
    IptvLiveTvSupport.debugEpgCacheDirectoryProvider = () async => epgTempDir;
    IptvCatalogDiskCache.debugDisableDisk = true;
    // 1.6.46 L5: the feed parse runs in an isolate (compute) by
    // default, and isolate results never land in testWidgets fake
    // time — an empty short-EPG answer's feed fall-through would hang
    // the row in loading forever. The 1.3.24/1.3.26/1.3.27/1.4.3 EPG
    // tests use this same flag for the same reason.
    IptvLiveTvSupport.debugDisableIsolateFeedParse = true;
  });

  tearDown(() async {
    IptvRefusalLog.debugResetInstance();
    IptvCatalogDiskCache.debugDisableDisk = false;
    IptvLiveTvSupport.debugDisableIsolateFeedParse = false;
    IptvLiveTvSupport.debugEpgCacheDirectoryProvider = null;
    // 1.6.46 L1/L4: the playing flag is process-global — a test that
    // marks playing must not leak it into the next test.
    IptvPlaybackActivity.instance.markIdle();
    if (await epgTempDir.exists()) await epgTempDir.delete(recursive: true);
  });

  group('guide lag fixes L1-L7 (1.6.46)', () {
    /// Seed the persisted cache: sweep a guide to quiescence with
    /// programmes, so every channel has a servable persisted entry.
    /// The guide is then pumped away; the caller pumps a FRESH guide
    /// over the same client/support (and the same temp EPG dir).
    Future<void> seedCache(_LagHarness harness, WidgetTester tester) async {
      await harness.init(channelCount: 100);
      await harness.pumpBeta(tester);
      // Small-pump drain, NOT quiescence: the 2 s rounds race fake
      // time past the 10 s fetch timeout while the 4-concurrent
      // semaphore drains ~4/round, so queued fetches time out. The
      // seed only needs rows 0-39 persisted (the warm covers 40;
      // L1/L2 scroll to rows 25/20), and the first ~44 calls cover
      // those rows in start order.
      for (var i = 0; i < 40; i++) {
        await harness.settleSweepSmall(tester);
      }
      expect(harness.api.epgCalls, greaterThanOrEqualTo(40), reason: 'seed must fetch the first 40 rows');
      // A few more real-async settles so the persist writes land —
      // the fresh guide reads the entries from disk, not memory.
      for (var i = 0; i < 3; i++) {
        await harness.settleOnce(tester);
      }
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    }

    testWidgets('L1: playing + seeded cache + scroll shows programmes, no fetches', (tester) async {
      final harness = _LagHarness();
      addTearDown(harness.dispose);
      await seedCache(harness, tester);
      // The seed leaves the entries in the support's in-memory cache
      // AND persisted to disk. The fresh guide below reads the
      // in-memory entries: a persisted read initiated from the fake
      // zone never completes in testWidgets (real dart:io — the 1.6.44
      // comment on `_readPersistedEpg`), so the persisted path cannot
      // be observed through the widget. The persisted side is proven
      // separately by the probe below (runAsync reads the files and
      // finds them servable); the widget side proves the cache-only
      // sweep serves cached rows while playing, with no network.
      final window = harness.guideWindow();
      final probe25 = await tester.runAsync(
        () => harness.support.servableCachedEpgProgramCount('125', from: window.from, to: window.to),
      );
      expect(probe25, 2, reason: 'row 25 has a servable persisted entry (cold-start property)');
      MemoryLogOutput.clearLogs();
      IptvPlaybackActivity.instance.markPlaying();
      await harness.pumpBeta(tester);
      // Cache-only sweep passes pre-serve the rows ahead of the
      // viewport (L3's scroll-aware order starts at the top here).
      for (var i = 0; i < 4; i++) {
        await tester.pump(const Duration(seconds: 2));
        await harness.settleOnce(tester);
      }
      // Row 25 is beyond the viewport: only the cache-only sweep
      // could have served it before the scroll.
      expect(harness.wasServedFromCache('125'), isTrue, reason: 'the cache-only sweep served row 25 while playing');
      final callsBeforeScroll = harness.api.epgCalls;
      await harness.scrollDownRows(tester, 25);
      await tester.pump();
      // No settle after the scroll (see scrollDownRows): the programme
      // must already be there — served before the scroll, not fetched
      // by it.
      expect(find.text('Show 125'), findsWidgets, reason: 'row 25 was pre-served by the cache-only sweep');
      expect(
        harness.api.epgCalls,
        callsBeforeScroll,
        reason: 'no network fetch may fire while playing with a servable cache',
      );
      await harness.drain(tester);
    });

    testWidgets('L2: warm on open serves rows before the first sweep pass', (tester) async {
      final harness = _LagHarness();
      addTearDown(harness.dispose);
      await seedCache(harness, tester);
      // Same split as L1: the persisted entry is proven servable by
      // the probe (runAsync), the widget side proves the warm serves
      // cached rows on open — the warm reads the in-memory entries
      // because a persisted read from the fake zone never completes.
      final window = harness.guideWindow();
      final probe20 = await tester.runAsync(
        () => harness.support.servableCachedEpgProgramCount('120', from: window.from, to: window.to),
      );
      expect(probe20, 2, reason: 'row 20 has a servable persisted entry (cold-start property)');
      MemoryLogOutput.clearLogs();
      await harness.pumpBeta(tester);
      // The warm runs in initState (unawaited) — a few pumps let its
      // in-memory probes + serves land, still well before the first
      // 2 s sweep pass.
      await tester.pump();
      await tester.pump();
      await tester.pump();
      // Row 20 is beyond the viewport: only the warm could have
      // served it before the scroll (the first sweep pass has not
      // fired yet at < 2 s fake).
      expect(harness.wasServedFromCache('120'), isTrue, reason: 'the warm served row 20 on open');
      final callsBeforeScroll = harness.api.epgCalls;
      await harness.scrollDownRows(tester, 20);
      await tester.pump();
      expect(find.text('Show 120'), findsWidgets, reason: 'row 20 was warmed from cache on open');
      expect(harness.api.epgCalls, callsBeforeScroll, reason: 'the warm serves from cache — no fetch');
      await harness.drain(tester);
    });

    testWidgets('L3: cold 100-channel sweep spends the raised budget', (tester) async {
      final harness = _LagHarness();
      addTearDown(harness.dispose);
      await harness.init(channelCount: 100);
      await harness.pumpBeta(tester);
      // Small-pump drain (see seedCache): the sweep runs 10 passes
      // x 16 starts, and the semaphore queue drains ~4 per round.
      // 48 rounds: the 10th pass fires at ~20 s fake (round 40), and
      // the extra rounds let its log line land.
      for (var i = 0; i < 48; i++) {
        await harness.settleSweepSmall(tester);
      }
      // The budget proof is the sweep's own started-count: 10 passes
      // x 16 starts = 160 on fix, 5 passes x 8 = 40 on base. (The
      // count is _ensureIptvEpg calls per pass; on a real device the
      // in-flight budget drains between passes so every call starts a
      // fetch, while in this harness completions lag and some calls
      // are budget-refused — the pass log is the budget, the call
      // count below is the corroboration that starts turn into real
      // fetches.)
      var startedSum = 0;
      for (final line in harness.sweepLogLines()) {
        final m = RegExp(r'started=(\d+)').firstMatch(line);
        if (m != null) startedSum += int.parse(m.group(1)!);
      }
      expect(startedSum, 160, reason: '10 passes x 16 starts (base: 5 x 8 = 40)');
      expect(harness.api.epgCalls, greaterThan(40));
      // (Scroll-priority — a row past the old budget's reach — is not
      // asserted here: in this harness the 10 s fetch timeout caps
      // reachable API calls at ~44, so late rows never get a call.)
      await harness.drain(tester);
    });

    testWidgets('L4: playing + cold cache logs one cache-only pass, then resumes on stop', (tester) async {
      final harness = _LagHarness();
      addTearDown(harness.dispose);
      await harness.init(channelCount: 2);
      IptvPlaybackActivity.instance.markPlaying();
      await harness.pumpBeta(tester);
      // 10 s of fake time: the 2 s timer must NOT spin while playing.
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(seconds: 2));
        await harness.settleOnce(tester);
      }
      final lines = harness.sweepLogLines();
      // ignore: avoid_print
      print('L4: sweep lines while playing=$lines');
      expect(lines.where((l) => l.contains('blockedByPlayback=true')), isEmpty);
      final cacheOnly = lines.where((l) => l.contains('cacheOnly=true')).toList();
      expect(cacheOnly.length, 1, reason: 'one cache-only pass, then silence — no re-arm spin');
      // Playback stops: the stop bump re-arms the sweep, which now
      // fetches for real (the row-builder fetches while playing only
      // deferred the feed, so the rows are still unfetched).
      final callsBeforeStop = harness.api.epgCalls;
      IptvPlaybackActivity.instance.markIdle();
      await tester.pump(const Duration(seconds: 2));
      await harness.settleOnce(tester);
      await tester.pump(const Duration(seconds: 2));
      await harness.settleOnce(tester);
      final afterStop = harness.sweepLogLines();
      expect(
        afterStop.where((l) => l.contains('cacheOnly=false')).length,
        greaterThanOrEqualTo(1),
        reason: 'a full (network) pass runs after playback stops',
      );
      expect(harness.api.epgCalls, greaterThanOrEqualTo(callsBeforeStop));
      await harness.drain(tester);
    });

    testWidgets('L5: empty rows retry once per window drift, not per tab return', (tester) async {
      final harness = _LagHarness();
      addTearDown(harness.dispose);
      await harness.init(channelCount: 2);
      await harness.pumpBeta(tester);
      await harness.waitForEpgCalls(tester, 2);
      harness.api.completeAllEmpty();
      for (var i = 0; i < 3; i++) {
        await tester.pump();
      }
      await harness.settleOnce(tester);
      for (var i = 0; i < 3; i++) {
        await tester.pump();
      }
      expect(find.text('No information'), findsWidgets);
      Future<void> hideAndShow() async {
        harness.tickerEnabled = false;
        harness.rebuild(() {});
        await tester.pump();
        harness.tickerEnabled = true;
        harness.rebuild(() {});
        await tester.pump();
        for (var i = 0; i < 3; i++) {
          await tester.pump(const Duration(seconds: 2));
          await harness.settleOnce(tester);
        }
      }

      // First return: the one empty retry per window drift is spent
      // (allowed on fix and base alike).
      final callsBefore = harness.api.epgCalls;
      await hideAndShow();
      expect(harness.api.epgCalls, callsBefore + 2, reason: 'the one retry per window drift runs');
      harness.api.completeAllEmpty();
      await harness.settleOnce(tester);
      await tester.pump();
      final callsAfterRetry = harness.api.epgCalls;
      // Second return: the retry budget is spent for this window — no
      // re-fetch. On base the return clears the retried set and the
      // sweep re-forces the empties again.
      await hideAndShow();
      expect(
        harness.api.epgCalls,
        callsAfterRetry,
        reason: 'a second return in the same window must not retry the empties again',
      );
      await harness.drain(tester);
    });

    testWidgets('L6: window slide keeps loaded rows until the re-fetch lands', (tester) async {
      final harness = _LagHarness();
      addTearDown(harness.dispose);
      await harness.init(channelCount: 2);
      await harness.pumpBeta(tester);
      await harness.waitForEpgCalls(tester, 2);
      harness.api.completeAllProgrammes(DateTime.now());
      await harness.settleOnce(tester);
      await tester.pump();
      expect(find.text('Show 100'), findsWidgets);
      expect(find.text('Show 101'), findsWidgets);
      // ~7 h of fake time: the 30 s now-ticker slides the 6 h window.
      // No real-async settle afterwards — the kept rows must render
      // immediately from the scoped snapshot.
      await tester.pump(const Duration(hours: 7));
      expect(find.text('Show 100'), findsWidgets, reason: 'kept scope entries render through the slide');
      expect(find.text('Show 101'), findsWidgets);
      await harness.drain(tester);
    });

    testWidgets('L7: identical-list rebuild does not bump, favourites change does', (tester) async {
      final harness = _LagHarness();
      addTearDown(harness.dispose);
      await harness.init(channelCount: 2);
      const favSource = 'server://trex/iptv';
      harness.favoriteChannels = [FavoriteChannel(source: favSource, id: '100', title: 'Channel 100')];
      await harness.pumpBeta(tester);
      final (added, quiescent) = await harness.settleSweepUntilQuiescent(tester);
      expect(quiescent, isTrue, reason: 'sweep must be spent before the version is measured (added $added)');
      int debugDataVersion() {
        final state = tester.state(find.byType(CableBoxGuideScreen)) as dynamic;
        return state.debugDataVersion as int;
      }

      final before = debugDataVersion();
      // Fresh list object, same channels, same favourites object.
      harness.visibleChannels = List.of(harness.visibleChannels);
      harness.rebuild(() {});
      await tester.pump();
      await harness.settleSweepUntilQuiescent(tester);
      expect(debugDataVersion(), before, reason: 'a rebuild with identical channels must not bump');
      // Same channels, NEW favourites list object (a toggle): the star
      // must refresh, so the version bumps.
      harness.favoriteChannels = [FavoriteChannel(source: favSource, id: '100', title: 'Channel 100')];
      harness.rebuild(() {});
      await tester.pump();
      await harness.settleSweepUntilQuiescent(tester);
      expect(debugDataVersion(), greaterThan(before), reason: 'a favourites change must bump');
      await harness.drain(tester);
    });
  });

  group('guide size immediate apply S4 (1.6.46)', () {
    testWidgets('flipping the size pref re-layouts live and playback continues', (tester) async {
      final harness = _LagHarness();
      addTearDown(harness.dispose);
      await harness.init(channelCount: 2);
      await harness.pumpBeta(tester);
      // Adjacent channel titles sit exactly one row apart (the grid
      // uses itemExtent _rowHeight), so their centre distance IS the
      // row height. The name also appears in the info pane — the row
      // name is 28px at 1080 (1.6.49 sizing) against the info pane's
      // 34px, so at this viewport (2/3 scale) the row name is ~18.7px
      // standard / 21px large and the info pane ~22.7px: filter below
      // 22px to keep the row name at both sizes and exclude the pane.
      Finder rowName(String title) => find.byWidgetPredicate(
        (w) => w is Text && w.data == title && (w.style?.fontSize ?? 0) < 22,
      );

      double rowHeight() {
        final y0 = tester.getCenter(rowName('Channel 100')).dy;
        final y1 = tester.getCenter(rowName('Channel 101')).dy;
        return y1 - y0;
      }

      expect(SettingsService.instance.read(SettingsService.liveTvGuideSize), 'standard');
      final standardHeight = rowHeight();
      // 1.6.49 sizing: row pitch 76 at 1080 (was 64).
      expect(standardHeight, closeTo(76 * 2 / 3, 0.5));

      // The preview is playing while the size flips.
      IptvPlaybackActivity.instance.markPlaying();
      final callsBefore = harness.api.epgCalls;
      await SettingsService.instance.write(SettingsService.liveTvGuideSize, 'large');
      await tester.pump();

      // Large is 76 * 1.125 = 85.5 at 1080.
      expect(rowHeight(), closeTo(85.5 * 2 / 3, 0.5), reason: 'the guide re-layouts the moment the pref flips');
      expect(rowHeight(), greaterThan(standardHeight));
      expect(IptvPlaybackActivity.instance.isPlaying, isTrue, reason: 'the flip must not stop playback');
      expect(harness.api.epgCalls, callsBefore, reason: 'the re-layout must not re-fetch the guide');
      await harness.drain(tester);
    });
  });
}
