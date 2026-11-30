/// 1.6.44 guide lag fix (DIAGNOSIS_GUIDE_LAG.md §11): failing-first
/// T1–T5 for BOTH guides (beta cable-box guide + old GuideTab).
///
/// The harness is the same shape as the 1.6.43 beta tests and the
/// 1.3.27 rows-fill test: a REAL [IptvClient] over a Completer-controlled
/// fake Xtream API, so the counts below are real fetch calls, not mocks.
///
/// What each test proves (and what fails on the base commit):
/// - T1: a parent rebuild with a FRESH list of identical channels must
///   not re-fetch anything. On base, `didUpdateWidget` sees a new list
///   identity, re-indexes the programmes over the whole catalog and
///   re-arms the sweep, which then fetches below-fold rows again.
/// - T2 (control): the same rebuild with the IDENTICAL list object
///   fetches nothing — passes on base and fix alike.
/// - T3: a whole-guide version bump ([dropEpgFromMemory], the T2/T3
///   trigger) whose re-fetch lands empty must NOT blank rows that
///   already show programmes. On base the empty landing overwrites the
///   row with "No information" blocks; on fix the old programmes stay
///   until the next landing proves the empty genuine.
/// - T4: a fullscreen round-trip (opaque route over the guide) with a
///   version bump landing while covered must start NO fetches until the
///   guide is visible again. On base the bump's listener rebuilds the
///   covered rows, the version check clears their state, and they
///   re-fetch behind the player; on fix the clear waits for the return.
/// - T5: hiding the tab mid-sweep must stop the EPG calls until the
///   tab is shown again. On base the sweep has no visibility gate and
///   keeps fetching while hidden.
///
/// Scale note: the paper's T1 says Trex scale (55,205). These tests run
/// at 60 channels — the behaviour (re-index gate, sweep re-arm) is
/// scale-independent, and the failing-first signal is the fetch count,
/// not the timer: the re-index is O(n) cheap per element, so even at
/// Trex scale its wall time stays under the 1000 ms bar on base too.
/// The Trex-scale timings live in the researcher's measurement file
/// (guide_lag_1643_research_test.dart), run separately. T1 still records
/// the 100 ms timer delay around the rebuild as a printed measurement.
library;

import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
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
import 'package:plezy/services/iptv/xtream_api.dart';
import 'package:plezy/services/multi_server_manager.dart';
import 'package:plezy/theme/mono_theme.dart';
import 'package:provider/provider.dart';

import '../../test_helpers/multi_server_fixtures.dart';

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

  Future<void> pumpOld(WidgetTester tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1280, 720);
    addTearDown(() {
      tester.view.resetDevicePixelRatio();
      tester.view.resetPhysicalSize();
    });
    await tester.pumpWidget(
      _wrap(
        () => GuideTab(
          channels: visibleChannels,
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

  /// Drain pending timers/fetches before the test ends, then pump the
  /// screen away (cancels the now-ticker and sweep timer in dispose).
  Future<void> drain(WidgetTester tester) async {
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 250));
      api.completeAllEmpty();
      await settleOnce(tester);
      if (api.pending.values.every((c) => c.isCompleted)) break;
    }
    await tester.pumpWidget(const SizedBox.shrink());
  }
}

/// The 1.6.36 event-loop probe: a real 100 ms timer scheduled just
/// before the measured work; its lateness is the UI-thread stall.
Future<int> _timerDelayMs(WidgetTester tester, Future<void> Function() work) async {
  final scheduledAt = DateTime.now();
  DateTime? firedAt;
  await tester.runAsync(() async {
    Timer(const Duration(milliseconds: 100), () {
      firedAt = DateTime.now();
    });
  });
  await work();
  await tester.runAsync(() async {
    await Future<void>.delayed(const Duration(milliseconds: 20));
  });
  // ignore: avoid_print
  print('  timerDelay=${firedAt!.difference(scheduledAt).inMilliseconds}ms');
  return firedAt!.difference(scheduledAt).inMilliseconds;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('guide lag fix (1.6.44)', () {
    testWidgets('BETA T1: fresh-list rebuild fetches nothing', (tester) async {
      final harness = _LagHarness();
      addTearDown(harness.dispose);
      await harness.init(channelCount: 100);
      await harness.pumpBeta(tester);
      await harness.settleSweep(tester);
      final callsBefore = harness.api.epgCalls;
      // The parent rebuilds with a FRESH list of the same channels —
      // exactly what LiveTvScreen._visibleChannels did on every build.
      // ignore: avoid_print
      print('BETA T1: calls before rebuild=$callsBefore');
      final delay = await _timerDelayMs(tester, () async {
        harness.visibleChannels = List.of(harness.visibleChannels);
        harness.rebuild(() {});
        await tester.pump();
      });
      expect(delay, lessThan(1000), reason: 'rebuild must not stall the event loop');
      await harness.settleSweep(tester);
      // ignore: avoid_print
      print('BETA T1: calls after rebuild=${harness.api.epgCalls}');
      expect(
        harness.api.epgCalls,
        callsBefore,
        reason: 'a rebuild with identical channels must not re-arm the sweep',
      );
      await harness.drain(tester);
    });

    testWidgets('OLD T1: fresh-list rebuild fetches nothing', (tester) async {
      final harness = _LagHarness();
      addTearDown(harness.dispose);
      await harness.init(channelCount: 100);
      await harness.pumpOld(tester);
      await harness.settleSweep(tester);
      final callsBefore = harness.api.epgCalls;
      // ignore: avoid_print
      print('OLD T1: calls before rebuild=$callsBefore');
      final delay = await _timerDelayMs(tester, () async {
        harness.visibleChannels = List.of(harness.visibleChannels);
        harness.rebuild(() {});
        await tester.pump();
      });
      expect(delay, lessThan(1000), reason: 'rebuild must not stall the event loop');
      await harness.settleSweep(tester);
      // ignore: avoid_print
      print('OLD T1: calls after rebuild=${harness.api.epgCalls}');
      expect(
        harness.api.epgCalls,
        callsBefore,
        reason: 'a rebuild with identical channels must not re-arm the sweep',
      );
      await harness.drain(tester);
    });

    testWidgets('BETA T2: identical-list rebuild fetches nothing (control)', (tester) async {
      final harness = _LagHarness();
      addTearDown(harness.dispose);
      await harness.init(channelCount: 100);
      await harness.pumpBeta(tester);
      await harness.settleSweep(tester);
      final callsBefore = harness.api.epgCalls;
      harness.rebuild(() {});
      await tester.pump();
      await harness.settleSweep(tester);
      expect(harness.api.epgCalls, callsBefore);
      await harness.drain(tester);
    });

    testWidgets('OLD T2: identical-list rebuild fetches nothing (control)', (tester) async {
      final harness = _LagHarness();
      addTearDown(harness.dispose);
      await harness.init(channelCount: 100);
      await harness.pumpOld(tester);
      await harness.settleSweep(tester);
      final callsBefore = harness.api.epgCalls;
      harness.rebuild(() {});
      await tester.pump();
      await harness.settleSweep(tester);
      expect(harness.api.epgCalls, callsBefore);
      await harness.drain(tester);
    });

    testWidgets('BETA T3: version bump + empty re-fetch keeps old programmes', (tester) async {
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
      final callsBefore = harness.api.epgCalls;
      // Whole-guide bump (relief valve / fullscreen drop / Update now).
      harness.support.dropEpgFromMemory();
      await harness.waitForEpgCalls(tester, callsBefore + 2);
      // The re-fetch lands EMPTY — a transient empty must not blank rows
      // that already show programmes.
      harness.api.completeAllEmpty();
      await harness.settleOnce(tester);
      await tester.pump();
      expect(find.text('Show 100'), findsWidgets);
      expect(find.text('Show 101'), findsWidgets);
      expect(find.text('No information'), findsNothing);
      await harness.drain(tester);
    });

    testWidgets('OLD T3: version bump + empty re-fetch keeps old programmes', (tester) async {
      final harness = _LagHarness();
      addTearDown(harness.dispose);
      await harness.init(channelCount: 2);
      await harness.pumpOld(tester);
      await harness.waitForEpgCalls(tester, 2);
      harness.api.completeAllProgrammes(DateTime.now());
      await harness.settleOnce(tester);
      await tester.pump();
      expect(find.text('Show 100'), findsWidgets);
      expect(find.text('Show 101'), findsWidgets);
      final callsBefore = harness.api.epgCalls;
      harness.support.dropEpgFromMemory();
      await harness.waitForEpgCalls(tester, callsBefore + 2);
      harness.api.completeAllEmpty();
      await harness.settleOnce(tester);
      await tester.pump();
      expect(find.text('Show 100'), findsWidgets);
      expect(find.text('Show 101'), findsWidgets);
      expect(find.text('No information'), findsNothing);
      await harness.drain(tester);
    });

    testWidgets('BETA T4: bump while covered by fullscreen starts no fetches', (tester) async {
      final harness = _LagHarness();
      addTearDown(harness.dispose);
      await harness.init(channelCount: 2);
      await harness.pumpBeta(tester);
      await harness.waitForEpgCalls(tester, 2);
      harness.api.completeAllProgrammes(DateTime.now());
      await harness.settleOnce(tester);
      await tester.pump();
      expect(find.text('Show 100'), findsWidgets);
      final callsBefore = harness.api.epgCalls;
      // Fullscreen: push an opaque route over the guide.
      Navigator.of(tester.element(find.byType(CableBoxGuideScreen))).push(
        MaterialPageRoute<void>(builder: (_) => const Scaffold(body: Text('fullscreen'))),
      );
      await tester.pump();
      await tester.pump();
      expect(find.text('fullscreen'), findsOneWidget);
      // The bump lands while the guide is covered (the T3 drop).
      harness.support.dropEpgFromMemory();
      await harness.settleOnce(tester);
      await tester.pump(const Duration(seconds: 2));
      await harness.settleOnce(tester);
      expect(
        harness.api.epgCalls,
        callsBefore,
        reason: 'the version clear must wait until the guide is visible again',
      );
      // BACK: pop the route, then rebuild the parent the way MainScreen
      // does on return — the deferred clear fires and the rows re-fetch.
      await tester.pageBack();
      await tester.pump();
      harness.rebuild(() {});
      await tester.pump();
      await harness.waitForEpgCalls(tester, callsBefore + 2);
      harness.api.completeAllProgrammes(DateTime.now());
      await harness.settleOnce(tester);
      await tester.pump();
      expect(find.text('Show 100'), findsWidgets);
      await harness.drain(tester);
    });

    testWidgets('OLD T4: bump while covered by fullscreen starts no fetches', (tester) async {
      final harness = _LagHarness();
      addTearDown(harness.dispose);
      await harness.init(channelCount: 2);
      await harness.pumpOld(tester);
      await harness.waitForEpgCalls(tester, 2);
      harness.api.completeAllProgrammes(DateTime.now());
      await harness.settleOnce(tester);
      await tester.pump();
      expect(find.text('Show 100'), findsWidgets);
      final callsBefore = harness.api.epgCalls;
      Navigator.of(tester.element(find.byType(GuideTab))).push(
        MaterialPageRoute<void>(builder: (_) => const Scaffold(body: Text('fullscreen'))),
      );
      await tester.pump();
      await tester.pump();
      expect(find.text('fullscreen'), findsOneWidget);
      harness.support.dropEpgFromMemory();
      await harness.settleOnce(tester);
      await tester.pump(const Duration(seconds: 2));
      await harness.settleOnce(tester);
      expect(
        harness.api.epgCalls,
        callsBefore,
        reason: 'the version clear must wait until the guide is visible again',
      );
      await tester.pageBack();
      await tester.pump();
      harness.rebuild(() {});
      await tester.pump();
      await harness.waitForEpgCalls(tester, callsBefore + 2);
      harness.api.completeAllProgrammes(DateTime.now());
      await harness.settleOnce(tester);
      await tester.pump();
      expect(find.text('Show 100'), findsWidgets);
      await harness.drain(tester);
    });

    testWidgets('BETA T5: sweep stops while the tab is hidden', (tester) async {
      final harness = _LagHarness();
      addTearDown(harness.dispose);
      await harness.init(channelCount: 100);
      await harness.pumpBeta(tester);
      await harness.waitForEpgCalls(tester, 2);
      harness.api.completeAllProgrammes(DateTime.now());
      await harness.settleOnce(tester);
      final callsBefore = harness.api.epgCalls;
      // Hide the tab mid-sweep.
      harness.tickerEnabled = false;
      harness.rebuild(() {});
      await tester.pump();
      for (var i = 0; i < 3; i++) {
        await tester.pump(const Duration(seconds: 2));
        await harness.settleOnce(tester);
      }
      expect(
        harness.api.epgCalls,
        callsBefore,
        reason: 'the sweep must fetch nothing while the tab is hidden',
      );
      // Show the tab again — the sweep resumes below-fold rows.
      harness.tickerEnabled = true;
      harness.rebuild(() {});
      await tester.pump();
      await harness.settleSweep(tester);
      expect(harness.api.epgCalls, greaterThan(callsBefore));
      await harness.drain(tester);
    });

    testWidgets('OLD T5: sweep stops while the tab is hidden', (tester) async {
      final harness = _LagHarness();
      addTearDown(harness.dispose);
      await harness.init(channelCount: 100);
      await harness.pumpOld(tester);
      await harness.waitForEpgCalls(tester, 2);
      harness.api.completeAllProgrammes(DateTime.now());
      await harness.settleOnce(tester);
      final callsBefore = harness.api.epgCalls;
      harness.tickerEnabled = false;
      harness.rebuild(() {});
      await tester.pump();
      for (var i = 0; i < 3; i++) {
        await tester.pump(const Duration(seconds: 2));
        await harness.settleOnce(tester);
      }
      expect(
        harness.api.epgCalls,
        callsBefore,
        reason: 'the sweep must fetch nothing while the tab is hidden',
      );
      harness.tickerEnabled = true;
      harness.rebuild(() {});
      await tester.pump();
      await harness.settleSweep(tester);
      expect(harness.api.epgCalls, greaterThan(callsBefore));
      await harness.drain(tester);
    });
  });
}
