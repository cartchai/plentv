// 1.6.58 F0 — a live channel that ends because its HLS playlist stopped
// refreshing retries through the live ladder (bounded), with a visible
// "Reconnecting…" state; a genuine endlist never retries.
//
// What the phone proved (#50, 2026-12-05): Comedy Central played 7m24s,
// the playlist failed to reload twice
// (`[MPV:ffmpeg/demuxer] hls: Failed to reload playlist 0`), the buffer
// drained 18.6s, mpv hit EOF and the app logged `Video completed: live`
// and did nothing. No retry exists at any layer.
//
// This file proves, through the same path the device uses
// (`debugCompleteVideoForTesting` after a demuxer log line through the
// screen's own log tap):
//   (a) The demuxer line latches, the EOF retries through the live ladder
//       (session.recover runs, the player re-opens), and the
//       "Reconnecting…" state is set while the retry is in flight.
//   (b) The retry budget is 2: two latched EOFs retry, the third parks
//       with the interruption message and no third recovery.
//   (c) The latch resets per open: the recovery's own open clears it, so
//       a stale failure from an earlier tune can never retry the next one.
//   (d) A genuine endlist (no demuxer line) never retries — the old
//       log-and-return stands. A bare-`ffmpeg` transport line does not
//       set the latch either.
//   (e) The classifier itself: only `ffmpeg/demuxer` warn+ lines carrying
//       "Failed to reload playlist" / "Failed to open segment" match.
//   (f) The EOF ring buffer (F12d) keeps the last 20 player log lines.
//   (g) The buffering overlay shows "Reconnecting…" while the
//       reconnecting listenable is true, and hides when it clears.
//
// The screen is pumped with the 1.6.42 same-player handoff: the adopted
// player/session are carried in, so no tune runs and the session is the
// screen's from the first frame. Fixture log text is the real line from
// the #50 log (a demuxer message, no URL, no credential).
import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:plezy/database/app_database.dart';
import 'package:plezy/i18n/strings.g.dart';
import 'package:plezy/media/ids.dart';
import 'package:plezy/media/live_tv_support.dart';
import 'package:plezy/services/decoder_failure_memo.dart';
import 'package:plezy/media/media_source_info.dart';
import 'package:plezy/media/media_backend.dart';
import 'package:plezy/media/media_kind.dart';
import 'package:plezy/media/media_server_client.dart';
import 'package:plezy/media/server_capabilities.dart';
import 'package:plezy/models/livetv_capture_buffer.dart';
import 'package:plezy/models/livetv_channel.dart';
import 'package:plezy/models/transcode_quality_preset.dart';
import 'package:plezy/mpv/mpv.dart';
import 'package:plezy/mpv/player/video_output_status.dart';
import 'package:plezy/providers/multi_server_provider.dart';
import 'package:plezy/providers/offline_mode_provider.dart';
import 'package:plezy/providers/playback_state_provider.dart';
import 'package:plezy/screens/video_player/live_tv_session_args.dart';
import 'package:plezy/screens/video_player/spurious_eof_recovery.dart';
import 'package:plezy/screens/video_player/widgets/player_prompt_overlays.dart';
import 'package:plezy/screens/video_player_screen.dart';
import 'package:plezy/services/multi_server_manager.dart';
import 'package:plezy/services/offline_watch_sync_service.dart';
import 'package:plezy/services/settings_service.dart';
import 'package:plezy/utils/app_logger.dart';
import 'package:plezy/watch_together/providers/watch_together_provider.dart';
import 'package:provider/provider.dart';

import '../../test_helpers/media_items.dart';
import '../../test_helpers/mock_player_channels.dart';
import '../../test_helpers/multi_server_fixtures.dart';
import '../../test_helpers/player_streams.dart';
import '../../test_helpers/prefs.dart';

/// The real demuxer line from the #50 log (07:23:07.919): warn level,
/// `ffmpeg/demuxer` prefix, no URL, no credential.
const _demuxerReloadLine = 'hls: Failed to reload playlist 0';

PlayerLog _demuxerLog([String text = _demuxerReloadLine]) =>
    PlayerLog(level: PlayerLogLevel.warn, prefix: 'ffmpeg/demuxer', text: text);

/// Drive the playback start through the real-async zone, then flush the
/// fake-zone microtasks it queued. Awaiting
/// [VideoPlayerScreenState.debugStartPlaybackForTesting] straight from the
/// test body suspends on microtasks the fake clock never flushes (round 5:
/// `microtaskCount=11` at the stall) while the start itself completes
/// fully — a harness artifact, never a device behavior. The real-timer
/// kick flushes them synchronously from real time.
Future<void> _driveStartPlayback(WidgetTester tester, VideoPlayerScreenState state) async {
  await tester.runAsync(() async {
    Timer.run(() => TestWidgetsFlutterBinding.instance.asyncBarrier());
    await state.debugStartPlaybackForTesting();
  });
  TestWidgetsFlutterBinding.instance.asyncBarrier();
}

/// Warms the decoder-failure memo in a real-time window, before the first
/// EOF: the retry's `_openLiveStream` awaits `DecoderFailureMemo.getInstance()`,
/// whose first load never completes in the fake zone (the memo probe hangs
/// in fake time even with the prefs mocks). A standalone runAsync warm is
/// used (warming inside [_driveStartPlayback] does not preserve the pumps
/// below); everything after the warm drives pumps with [_pumpUnawaited].
Future<void> _warmLiveRetryMemo(WidgetTester tester) async {
  await tester.runAsync(() => DecoderFailureMemo.getInstance());
}

/// Drives one pump without awaiting its future: after a runAsync memo warm,
/// an awaited `tester.pump()` never returns (its completion microtask parks
/// in the fake zone), while the pump body itself runs fine. `unawaited` runs
/// the body synchronously and [asyncBarrier] flushes its completion.
void _pumpUnawaited(WidgetTester tester, [Duration? duration]) {
  unawaited(tester.pump(duration));
  TestWidgetsFlutterBinding.instance.asyncBarrier();
}

/// [pumpUntil] with unawaited pumps (see [_pumpUnawaited]): waits up to
/// 400 frames of 10 ms for [condition] (4 s of test clock — the round-2
/// retry waits out a 2 s ladder backoff), then fails. Deliberately
/// synchronous: an async helper that never suspends completes synchronously,
/// so awaiting it parks the test body on a fake-queue microtask nobody
/// flushes. Call without `await`.
void _pumpUntilUnawaited(WidgetTester tester, bool Function() condition) {
  for (var i = 0; i < 400 && !condition(); i++) {
    _pumpUnawaited(tester, const Duration(milliseconds: 10));
  }
  expect(condition(), isTrue);
}

/// Ends a retry widget test: unmounts (unawaited) and pumps 6 s of fake
/// time so the bare 3 s heartbeat delay and the 5 s triage delay fire
/// ([_verifyInvariants] rejects pending timers). Synchronous, for the same
/// reason as [_pumpUntilUnawaited]: call without `await`, then
/// [await] [_schedulePostBodyKick].
void _endRetryTestPumps(WidgetTester tester) {
  unawaited(tester.pumpWidget(const SizedBox.shrink()));
  TestWidgetsFlutterBinding.instance.asyncBarrier();
  unawaited(tester.pump(const Duration(seconds: 6)));
  TestWidgetsFlutterBinding.instance.asyncBarrier();
}

/// Schedules a real timer that flushes the fake queue while the framework
/// awaits its post-body pump (see [_pumpUnawaited] — that pump hangs
/// without the kick). Awaits a real-zone future, so awaiting this helper
/// resumes (unlike a helper that completes synchronously).
Future<void> _schedulePostBodyKick(WidgetTester tester) async {
  await tester.runAsync(() async {
    Timer(const Duration(milliseconds: 100), () {
      TestWidgetsFlutterBinding.instance.asyncBarrier();
    });
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const mediaControlChannel = MethodChannel('com.edde746.os_media_controls/methods');
  const mediaControlEvents = MethodChannel('com.edde746.os_media_controls/events');

  setUp(() async {
    resetSharedPreferencesForTest();
    SettingsService.resetForTesting();
    await SettingsService.getInstance();
    await initializeDateFormatting('en');
    MemoryLogOutput.clearLogs();
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(mediaControlChannel, (call) async => null);
    messenger.setMockMethodCallHandler(mediaControlEvents, (call) async => null);
    const windowChannel = MethodChannel('window_manager');
    messenger.setMockMethodCallHandler(
      windowChannel,
      (call) async => call.method.startsWith('is') ? false : null,
    );
  });

  tearDown(() {
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(mediaControlChannel, null);
    messenger.setMockMethodCallHandler(mediaControlEvents, null);
    messenger.setMockMethodCallHandler(const MethodChannel('window_manager'), null);
  });

  group('SpuriousEofRecovery.isDemuxerReloadFailureLog', () {
    test('matches the #50 demuxer reload-failure line', () {
      expect(SpuriousEofRecovery.isDemuxerReloadFailureLog(_demuxerLog()), isTrue);
      expect(
        SpuriousEofRecovery.isDemuxerReloadFailureLog(
          _demuxerLog('hls: Failed to open segment 42'),
        ),
        isTrue,
      );
    });

    test('does not match transport lines, other demuxer text, or info level', () {
      // Bare-`ffmpeg` transport fault: the other classifier's line, not this one.
      expect(
        SpuriousEofRecovery.isDemuxerReloadFailureLog(
          const PlayerLog(level: PlayerLogLevel.error, prefix: 'ffmpeg', text: 'https: Stream ends prematurely'),
        ),
        isFalse,
      );
      // Demuxer prefix but routine mid-file text.
      expect(
        SpuriousEofRecovery.isDemuxerReloadFailureLog(
          const PlayerLog(level: PlayerLogLevel.warn, prefix: 'ffmpeg/demuxer', text: 'hls: discontinuity detected'),
        ),
        isFalse,
      );
      // The right text at info level is chatter, not a failure.
      expect(
        SpuriousEofRecovery.isDemuxerReloadFailureLog(
          const PlayerLog(level: PlayerLogLevel.info, prefix: 'ffmpeg/demuxer', text: _demuxerReloadLine),
        ),
        isFalse,
      );
    });
  });

  group('live EOF retry (1.6.58 F0)', () {
    testWidgets('a latched demuxer EOF retries through the live ladder', (tester) async {
      await withMockPlayerChannels(
        methodChannelName: 'com.plezy/mpv_player',
        eventChannelName: 'com.plezy/mpv_player/events',
        methodHandler: (call) async => call.method == 'initialize' ? false : null,
        testBody: () async {
          final session = _EofLiveSession();
          final player = _EofLivePlayer();
          addTearDown(() async {
            // Dispose in a real-time window; the stream closes complete
            // via microtasks that park in the fake zone.
            await tester.runAsync(() => player.dispose());
          });
          final shell = _EofShell();
          final key = GlobalKey<VideoPlayerScreenState>();
          await tester.pumpWidget(
            shell.screen(key: key, channel: _EofShell.channel, adoptedPlayer: player, adoptedSession: session),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 100));
          final state = key.currentState!;
          state.player = player;
          // The adopted-player seed skips the init path that creates
          // the volume controller the Video build reads (`_volumeController!`).
          await state.debugMarkPlaybackStartedForTesting();
          await state.debugWirePlayerStreamsForTesting();
          await _driveStartPlayback(tester, state);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 100));
          await _warmLiveRetryMemo(tester);

          // The handoff adopted the session without opening: the retry's
          // open below is the first open this player sees.
          expect(player.openCalls, 0);

          // The #50 line arrives through the screen's own log tap.
          player.emitLog(_demuxerLog());
          _pumpUnawaited(tester);
          expect(state.debugDemuxerReloadFailureSeenForTesting, isTrue);
          expect(state.debugRecentPlayerLogLinesForTesting, contains(contains(_demuxerReloadLine)));

          // EOF with the latch set: attempt 1, "Reconnecting…" on.
          state.debugCompleteVideoForTesting();
          expect(state.debugLiveEofRetryAttemptsForTesting, 1);
          expect(state.debugLiveEofReconnectingForTesting, isTrue);

          // Past the 1 s ladder backoff the recovery runs and re-opens.
          _pumpUntilUnawaited(tester, () => player.openCalls == 1);
          expect(session.recoveries, 1);
          // The recovery's own open cleared the latch for its own evidence.
          expect(state.debugDemuxerReloadFailureSeenForTesting, isFalse);

          _endRetryTestPumps(tester);
          await _schedulePostBodyKick(tester);
        },
      );
    });

    testWidgets('the budget is 2: the third latched EOF parks, it does not retry', (tester) async {
      await withMockPlayerChannels(
        methodChannelName: 'com.plezy/mpv_player',
        eventChannelName: 'com.plezy/mpv_player/events',
        methodHandler: (call) async => call.method == 'initialize' ? false : null,
        testBody: () async {
          final session = _EofLiveSession();
          final player = _EofLivePlayer();
          addTearDown(() async {
            // Dispose in a real-time window; the stream closes complete
            // via microtasks that park in the fake zone.
            await tester.runAsync(() => player.dispose());
          });
          final shell = _EofShell();
          final key = GlobalKey<VideoPlayerScreenState>();
          await tester.pumpWidget(
            shell.screen(key: key, channel: _EofShell.channel, adoptedPlayer: player, adoptedSession: session),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 100));
          final state = key.currentState!;
          state.player = player;
          // The adopted-player seed skips the init path that creates
          // the volume controller the Video build reads (`_volumeController!`).
          await state.debugMarkPlaybackStartedForTesting();
          await state.debugWirePlayerStreamsForTesting();
          await _driveStartPlayback(tester, state);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 100));
          await _warmLiveRetryMemo(tester);

          // Two latched EOFs retry; each recovery's open clears the latch,
          // so the next round re-arms it from its own log line — as the
          // device does when the recovered stream's playlist dies again.
          for (var round = 1; round <= 2; round++) {
            player.emitLog(_demuxerLog());
            _pumpUnawaited(tester);
            state.debugCompleteVideoForTesting();
            expect(state.debugLiveEofRetryAttemptsForTesting, round);
            _pumpUntilUnawaited(tester, () => player.openCalls == round);
            expect(session.recoveries, round);
          }

          // Third latched EOF: budget spent — no recovery, no re-open,
          // the interruption message is the visible state.
          player.emitLog(_demuxerLog());
          _pumpUnawaited(tester);
          MemoryLogOutput.clearLogs();
          state.debugCompleteVideoForTesting();
          expect(state.debugLiveEofRetryAttemptsForTesting, 2);
          expect(state.debugLiveEofReconnectingForTesting, isFalse);
          _pumpUnawaited(tester, const Duration(seconds: 3));
          expect(player.openCalls, 2, reason: 'a spent budget must not open a third stream');
          expect(session.recoveries, 2);
          expect(
            MemoryLogOutput.getLogs().any((entry) => entry.message.contains('live-demuxer-eof-budget-spent')),
            isTrue,
          );
          expect(
            MemoryLogOutput.getLogs().any((entry) => entry.message.contains('Live EOF diagnostics')),
            isTrue,
            reason: 'the spent-budget EOF still logs the ring + tunnel diagnostics',
          );

          _endRetryTestPumps(tester);
          await _schedulePostBodyKick(tester);
        },
      );
    });

    testWidgets('a genuine endlist never retries', (tester) async {
      await withMockPlayerChannels(
        methodChannelName: 'com.plezy/mpv_player',
        eventChannelName: 'com.plezy/mpv_player/events',
        methodHandler: (call) async => call.method == 'initialize' ? false : null,
        testBody: () async {
          final session = _EofLiveSession();
          final player = _EofLivePlayer();
          addTearDown(() async {
            // Dispose in a real-time window; the stream closes complete
            // via microtasks that park in the fake zone.
            await tester.runAsync(() => player.dispose());
          });
          final shell = _EofShell();
          final key = GlobalKey<VideoPlayerScreenState>();
          await tester.pumpWidget(
            shell.screen(key: key, channel: _EofShell.channel, adoptedPlayer: player, adoptedSession: session),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 100));
          final state = key.currentState!;
          state.player = player;
          // The adopted-player seed skips the init path that creates
          // the volume controller the Video build reads (`_volumeController!`).
          await state.debugMarkPlaybackStartedForTesting();
          await state.debugWirePlayerStreamsForTesting();
          await _driveStartPlayback(tester, state);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 100));

          // A bare-`ffmpeg` transport line is not a demuxer reload failure.
          player.emitLog(
            const PlayerLog(level: PlayerLogLevel.error, prefix: 'ffmpeg', text: 'https: Stream ends prematurely'),
          );
          await tester.pump();
          expect(state.debugDemuxerReloadFailureSeenForTesting, isFalse);

          MemoryLogOutput.clearLogs();
          state.debugCompleteVideoForTesting();
          expect(state.debugLiveEofRetryAttemptsForTesting, 0);
          expect(state.debugLiveEofReconnectingForTesting, isFalse);
          await tester.pump(const Duration(seconds: 3));
          expect(player.openCalls, 0, reason: 'a genuine endlist must not open a new stream');
          expect(session.recoveries, 0);
          expect(
            MemoryLogOutput.getLogs().any((entry) => entry.message.contains('Video completed: live ')),
            isTrue,
            reason: 'the old log-and-return stands',
          );

          await tester.pumpWidget(const SizedBox.shrink());
        },
      );
    });

    testWidgets('the EOF ring buffer keeps the last 20 player log lines', (tester) async {
      await withMockPlayerChannels(
        methodChannelName: 'com.plezy/mpv_player',
        eventChannelName: 'com.plezy/mpv_player/events',
        methodHandler: (call) async => call.method == 'initialize' ? false : null,
        testBody: () async {
          final session = _EofLiveSession();
          final player = _EofLivePlayer();
          addTearDown(() async {
            // Dispose in a real-time window; the stream closes complete
            // via microtasks that park in the fake zone.
            await tester.runAsync(() => player.dispose());
          });
          final shell = _EofShell();
          final key = GlobalKey<VideoPlayerScreenState>();
          await tester.pumpWidget(
            shell.screen(key: key, channel: _EofShell.channel, adoptedPlayer: player, adoptedSession: session),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 100));
          final state = key.currentState!;
          state.player = player;
          // The adopted-player seed skips the init path that creates
          // the volume controller the Video build reads (`_volumeController!`).
          await state.debugMarkPlaybackStartedForTesting();
          await state.debugWirePlayerStreamsForTesting();
          await _driveStartPlayback(tester, state);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 100));

          // Warn, not info: the log tap only forwards fatal/error/warn
          // to the ring, so info lines never reach it.
          for (var i = 0; i < 25; i++) {
            player.emitLog(PlayerLog(level: PlayerLogLevel.warn, prefix: 'ffmpeg/demuxer', text: 'line $i'));
          }
          await tester.pump();
          final lines = state.debugRecentPlayerLogLinesForTesting;
          expect(lines, hasLength(20));
          expect(lines.first, contains('line 5'));
          expect(lines.last, contains('line 24'));

          await tester.pumpWidget(const SizedBox.shrink());
          // Fire the bare 3 s heartbeat delay before the body returns.
          await tester.pump(const Duration(seconds: 6));
        },
      );
    });

    testWidgets('the overlay shows Reconnecting… while the retry is in flight', (tester) async {
      final reconnecting = ValueNotifier<bool>(false);
      addTearDown(reconnecting.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Stack(
              children: [
                VideoPlayerBufferingOverlay(
                  isBuffering: ValueNotifier<bool>(false),
                  hasFirstFrame: ValueNotifier<bool>(true),
                  isExiting: ValueNotifier<bool>(false),
                  isReconnecting: reconnecting,
                ),
              ],
            ),
          ),
        ),
      );
      // No buffering, first frame up, not reconnecting: nothing shows.
      expect(find.text('Reconnecting…'), findsNothing);

      reconnecting.value = true;
      await tester.pump();
      expect(find.text('Reconnecting…'), findsOneWidget);

      reconnecting.value = false;
      await tester.pump();
      expect(find.text('Reconnecting…'), findsNothing);
    });
  });
}

class _EofShell {
  static final channel = LiveTvChannel(key: 'ch-1', title: 'Channel 5', serverId: 'srv-1');

  _EofShell() {
    final client = _EofLiveClient(_EofLiveSupport());
    serverManager.debugRegisterClientForTesting(client);
    multiServer.debugSetLiveTvServersForTesting([LiveTvServerInfo(serverId: client.serverId.value, dvrKey: 'dvr-1')]);
    addTearDown(() async {
      multiServer.dispose();
      offlineWatch.dispose();
      serverManager.dispose();
      await db.close();
    });
  }

  final AppDatabase db = AppDatabase.forTesting(NativeDatabase.memory());
  final MultiServerManager serverManager = MultiServerManager();
  late final MultiServerProvider multiServer = testMultiServerProvider(serverManager);
  late final OfflineWatchSyncService offlineWatch = OfflineWatchSyncService(database: db, serverManager: serverManager);

  Widget screen({
    required GlobalKey<VideoPlayerScreenState> key,
    required LiveTvChannel channel,
    required Player adoptedPlayer,
    required LiveTvPlaybackSession adoptedSession,
  }) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => PlaybackStateProvider()),
        ChangeNotifierProvider<MultiServerProvider>.value(value: multiServer),
        ChangeNotifierProvider<OfflineWatchSyncService>.value(value: offlineWatch),
        ChangeNotifierProvider<OfflineModeProvider>(create: (_) => OfflineModeProvider(serverManager)),
        ChangeNotifierProvider(create: (_) => WatchTogetherProvider()),
      ],
      child: MaterialApp(
        home: VideoPlayerScreen(
          key: key,
          metadata: testMediaItem(id: channel.key, kind: MediaKind.clip, title: channel.displayName),
          live: LiveTvSessionArgs(channel: channel, adoptedPlayer: adoptedPlayer, adoptedSession: adoptedSession),
        ),
      ),
    );
  }
}

/// A live player whose log stream the test drives and whose opens are
/// counted: the retry's re-open is the observable the test asserts on.
/// A live player whose log stream the test drives and whose opens are
/// counted: the retry's re-open is the observable the test asserts on.
///
/// Every [Player] member is a real no-op stub, never a `noSuchMethod`
/// forward: the screen's init/start/retry paths call `setVolume`,
/// `setBoxFitMode`, `updateFrame`, `abandonAudioFocus` and `dispose` on
/// the adopted player, and a forwarding stub throws for each of them
/// (round 4: the V1 fake's forwards failed the init attempt, and the
/// rollback then died on `abandonAudioFocus` too).
class _EofLivePlayer implements Player {
  final _log = StreamController<PlayerLog>.broadcast(sync: true);
  final _playbackRestart = StreamController<void>.broadcast(sync: true);

  int openCalls = 0;
  var _disposed = false;

  void emitLog(PlayerLog log) => _log.add(log);

  @override
  Future<void> dispose({bool preserveDisplayMode = false}) async {
    _disposed = true;
    // Fire-and-forget: awaiting a broadcast close parks — the done
    // delivery needs a microtask flush the tearDown never gets.
    unawaited(_log.close());
    unawaited(_playbackRestart.close());
  }

  @override
  bool get disposed => _disposed;

  @override
  bool get lastOpenUsedProxy => false;

  @override
  PlayerState get state => const PlayerState(position: Duration.zero, duration: Duration.zero, seekable: false);

  @override
  Duration get currentPosition => Duration.zero;

  @override
  Duration? get outgoingSourcePosition => null;

  @override
  PlayerStreams get streams => emptyPlayerStreams(log: _log.stream, playbackRestart: _playbackRestart.stream);

  @override
  Duration get timelineOffset => Duration.zero;

  @override
  bool get audioPassthroughActive => false;

  @override
  String get playerType => 'mpv';

  @override
  Future<bool> hasReadyVideoOutput() async => true;

  @override
  Future<VideoOutputStatus> videoOutputStatus() async => const VideoOutputStatus.unknown();

  @override
  bool get needsDecoderRefreshAfterDisplaySwitch => false;

  @override
  bool get supportsSecondarySubtitles => false;

  @override
  bool get detectsFpsAfterRender => false;

  @override
  bool get providesNativeStats => false;

  @override
  Future<void> play() async {}

  @override
  Future<void> pause() async {}

  @override
  Future<void> playOrPause() async {}

  @override
  Future<void> stop() async {}

  @override
  Future<void> seek(Duration position) async {}

  @override
  Future<void> setNext(Media? media) async {}

  @override
  Future<void> selectAudioTrack(AudioTrack track) async {}

  @override
  Future<void> selectSubtitleTrack(SubtitleTrack track) async {}

  @override
  Future<void> selectSecondarySubtitleTrack(SubtitleTrack track) async {}

  @override
  Future<void> setVolume(double volume) async {}

  @override
  Future<void> setRate(double rate) async {}

  @override
  Future<void> setAudioDevice(AudioDevice device) async {}

  @override
  Future<bool> requestAudioFocus() async => true;

  @override
  Future<void> abandonAudioFocus() async {}

  @override
  Future<void> setProperty(String name, String value) async {}

  @override
  Future<String?> getProperty(String name) async => null;

  @override
  Future<void> setLogLevel(String level) async {}

  @override
  Future<void> command(List<String> args) async {}

  @override
  Future<void> awaitDisplayModeSwitch({int extraDelayMs = 0}) async {}

  @override
  VideoDecoderHold? holdVideoDecoderAtPreload() => null;

  @override
  Future<void> configureSubtitleFonts() async {}

  @override
  Future<void> setAudioPassthrough(bool enabled) async {}

  @override
  Future<AudioRenderingMode?> getAudioRenderingMode() async => null;

  @override
  Future<void> setAudioNormalization(bool enabled) async {}

  @override
  Future<void> setAudioChannelLimit(
    AudioChannelLimit limit, {
    required int centerBoostDb,
    required bool normalize,
  }) async {}

  @override
  Future<bool> setVisible(bool visible, {bool restoreOnWindowVisible = false}) async => true;

  @override
  Future<void> updateFrame() async {}

  @override
  Future<bool> isHdrOutputSupported() async => false;

  @override
  Future<bool> setVideoFrameRate(
    double fps,
    int durationMs, {
    int extraDelayMs = 0,
    int videoWidth = 0,
    int videoHeight = 0,
    bool matchResolution = false,
  }) async => false;

  @override
  Future<void> clearVideoFrameRate() async {}

  @override
  Future<void> setSubtitleStyle({
    required double fontSize,
    required String textColor,
    required double borderSize,
    required String borderColor,
    required String bgColor,
    required int bgOpacity,
    int subtitlePosition = 100,
    bool bold = false,
    bool italic = false,
    bool anchorToScreen = false,
  }) async {}

  @override
  Future<void> setBoxFitMode(int mode) async {}

  @override
  Future<void> setVideoZoom(double scale) async {}

  @override
  Future<Map<String, dynamic>> getStats() async => const {};

  @override
  Future<String> runtimePlayerType() async => 'mpv';

  @override
  Future<void> open(
    Media media, {
    bool play = true,
    bool isLive = false,
    bool isIptv = false,
    List<SubtitleTrack>? externalSubtitles,
    Duration? timelineDuration,
    Duration timelineOffset = Duration.zero,
    bool startOnGlVo = false,
    bool forceSoftwareDecode = false,
  }) async {
    openCalls++;
  }
}

/// A live session whose recover() returns itself at once and counts: the
/// retry's recovery is the observable the test asserts on.
class _EofLiveSession implements LiveTvPlaybackSession {
  int recoveries = 0;

  @override
  LiveTvBackgroundPolicy get backgroundPolicy => LiveTvBackgroundPolicy.retainSession;

  @override
  CaptureBuffer? get captureBuffer => null;

  @override
  bool get canTimeShift => false;

  @override
  bool get requiresReleaseBeforeOpen => false;

  @override
  LiveProgramInfo get program => LiveProgramInfo.none;

  @override
  List<MediaSubtitleTrack> get subtitleTracks => const [];

  @override
  Map<String, String> get streamHeaders => const {'Accept-Language': 'en'};

  @override
  Future<LiveTimelineUpdate?> reportTimeline({
    required String state,
    required int positionMs,
    required int durationMs,
  }) => Future.value(null);

  @override
  Future<void> discard() async {}

  @override
  Future<LiveTvPlaybackSession?> recover({required bool directStream, required bool directStreamAudio}) async {
    recoveries++;
    return this;
  }

  @override
  Future<String?> streamUrlAt({int? offsetSeconds, MediaSubtitleTrack? subtitleTrack}) =>
      Future.value('http://example.invalid/live.ts');
}

/// The first init's cold path declines the tune (no session): the screen
/// settles on its failure view, and the handoff start below adopts the
/// session without ever tuning.
class _EofLiveSupport implements LiveTvSupport {
  @override
  Future<LiveTvPlaybackSession?> startPlayback(
    String channelKey, {
    String? dvrKey,
    TranscodeQualityPreset quality = TranscodeQualityPreset.original,
  }) async => null;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _EofLiveClient implements MediaServerClient {
  _EofLiveClient(this.liveTv);

  @override
  final LiveTvSupport liveTv;

  @override
  ServerId get serverId => ServerId('srv-1');

  @override
  String? get serverName => 'Server 1';

  @override
  MediaBackend get backend => MediaBackend.jellyfin;

  @override
  ServerCapabilities get capabilities => const ServerCapabilities(liveTv: true);

  @override
  void close() {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
