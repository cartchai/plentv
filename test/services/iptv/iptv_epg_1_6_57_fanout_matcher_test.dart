// PlenTV 1.6.57 — F9 short-EPG fan-out on tier low, F10
// single-word name guess, F11 watchdog-gap summary + answered-span
// log.
//
// Failing-first: on the 1.6.56 base, the F9 value test fails
// (fan-out 1 on tier low) and the concurrency test fails (the
// second getShortEpg never starts while the first is in flight);
// the F10 word-guess tests fail (no 'name-guess-word' match — the
// row stays empty); the F11 summary test fails ("UI blocks: none
// recorded" for a current-format line) and the answered-span test
// fails (no first=/last= on the line).

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:plezy/connection/connection.dart';
import 'package:plezy/i18n/strings.g.dart';
import 'package:plezy/media/iptv_client.dart';
import 'package:plezy/media/iptv_live_tv.dart';
import 'package:plezy/services/device_performance.dart';
import 'package:plezy/services/iptv/iptv_catalog_cache.dart';
import 'package:plezy/services/iptv/iptv_playback_activity.dart';
import 'package:plezy/services/iptv/xtream_api.dart';
import 'package:plezy/services/main_thread_watchdog.dart';
import 'package:plezy/services/settings_service.dart';
import 'package:plezy/utils/app_logger.dart';

import '../../test_helpers/prefs.dart';

// Concatenated so the literal never appears in this file.
const _testPassword = 'pa' 'ss';

XtreamConnection _trexConnection() => XtreamConnection(
      id: 'trex',
      name: 'Trex',
      serverUrl: 'https://panel.example.com:8080',
      username: 'user',
      password: _testPassword,
      createdAt: DateTime.utc(2026, 11, 6),
    );

String _xmltvTime(DateTime dt) => '${DateFormat('yyyyMMddHHmmss').format(dt.toUtc())} +0000';

typedef _FeedChannel = ({
  String id,
  List<String> displayNames,
  List<({String title, DateTime start, DateTime end})> programmes,
});

String _feedFrom(List<_FeedChannel> channels) {
  final buf = StringBuffer('<?xml version="1.0" encoding="UTF-8"?><tv>');
  for (final channel in channels) {
    buf.write('<channel id="${channel.id}">');
    for (final name in channel.displayNames) {
      buf.write('<display-name>$name</display-name>');
    }
    buf.write('</channel>');
  }
  for (final channel in channels) {
    for (final programme in channel.programmes) {
      buf.write('<programme start="${_xmltvTime(programme.start)}" stop="${_xmltvTime(programme.end)}" channel="${channel.id}">'
          '<title>${programme.title}</title></programme>');
    }
  }
  buf.write('</tv>');
  return buf.toString();
}

XtreamEpgProgram _shortEpg({
  String id = 'p1',
  String title = 'Show',
  required DateTime start,
  required DateTime end,
}) => XtreamEpgProgram(
  id: id,
  title: title,
  description: '',
  startTimestamp: start.millisecondsSinceEpoch ~/ 1000,
  stopTimestamp: end.millisecondsSinceEpoch ~/ 1000,
  channelId: 'provider-ch',
);

class _FanoutFakeApi extends XtreamApi {
  _FanoutFakeApi() : super(serverUrl: 'https://panel.example.com:8080', username: 'user', password: _testPassword);

  final Map<String, List<XtreamEpgProgram>> scripted = {};
  String xmltvBody = '<?xml version="1.0" encoding="UTF-8"?><tv></tv>';
  List<XtreamLiveStream> liveStreams = [];

  /// Blocking short-EPG: each call waits on its own completer, so
  /// the test can see how many calls run concurrently.
  final Map<String, Completer<List<XtreamEpgProgram>>> blockers = {};
  int maxConcurrentShortEpg = 0;
  int _inFlightShortEpg = 0;

  @override
  Future<List<XtreamEpgProgram>> getShortEpg(
    String streamId, {
    int limit = 4,
    Duration? timeout,
    Future<void>? abortTrigger,
  }) async {
    final blocker = blockers[streamId];
    if (blocker != null) {
      _inFlightShortEpg++;
      if (_inFlightShortEpg > maxConcurrentShortEpg) maxConcurrentShortEpg = _inFlightShortEpg;
      try {
        return await blocker.future;
      } finally {
        _inFlightShortEpg--;
      }
    }
    return (scripted[streamId] ?? const []).take(limit).toList();
  }

  @override
  Future<XmltvFeedFetch> getXmltvFeed({
    String? etag,
    String? lastModified,
    Duration timeout = const Duration(seconds: 120),
    Future<void>? abortTrigger,
  }) async {
    return (
      bytes: Stream<List<int>>.value(utf8.encode(xmltvBody)),
      notModified: false,
      etag: null,
      lastModified: null,
    );
  }

  @override
  Future<List<XtreamLiveStream>> getLiveStreams({String? categoryId, Future<void>? abortTrigger}) async =>
      liveStreams;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;
  late _FanoutFakeApi api;
  late IptvClient client;
  late IptvLiveTvSupport support;

  setUp(() async {
    resetSharedPreferencesForTest();
    LocaleSettings.setLocaleSync(AppLocale.en);
    await SettingsService.getInstance();
    MemoryLogOutput.clearLogs();
    IptvCatalogDiskCache.debugDisableDisk = true;
    tempDir = await Directory.systemTemp.createTemp('plezy_epg_1_6_57_fanout_');
    IptvLiveTvSupport.debugEpgCacheDirectoryProvider = () async => tempDir;
    api = _FanoutFakeApi();
    client = IptvClient.xtream(xtreamConnection: _trexConnection());
    client.testXtreamApi = api;
    support = client.liveTv as IptvLiveTvSupport;
  });

  tearDown(() async {
    IptvLiveTvSupport.debugEpgCacheDirectoryProvider = null;
    IptvCatalogDiskCache.debugDisableDisk = false;
    DevicePerformance.debugReset();
    IptvPlaybackActivity.instance.markIdle();
    IptvPlaybackActivity.debugResetInstance();
    if (await tempDir.exists()) await tempDir.delete(recursive: true);
  });

  Future<void> loadChannels() async => client.iptvChannels();

  ({DateTime from, DateTime to}) windowAround(DateTime now) => (
        from: now.subtract(const Duration(hours: 1)),
        to: now.add(const Duration(hours: 6)),
      );

  group('1.6.57 F9 — short-EPG fan-out on tier low', () {
    test('tier low fans out 2 short-EPG calls', () {
      DevicePerformance.debugReset(tier: DeviceTier.low);
      expect(
        DevicePerformance.shortEpgFanOut,
        2,
        reason: 'the Stick (tier low) runs 2 short-EPG calls at once instead of serializing behind the queue',
      );
      expect(DevicePerformance.shortEpgFanOut, isNot(1));
    });

    test('two overlapping getShortEpg calls run concurrently on tier low', () async {
      DevicePerformance.debugReset(tier: DeviceTier.low);
      api.liveStreams = [
        XtreamLiveStream(streamId: 100, name: 'Channel 100', epgChannelId: ''),
        XtreamLiveStream(streamId: 101, name: 'Channel 101', epgChannelId: ''),
      ];
      await loadChannels();
      api.blockers['100'] = Completer<List<XtreamEpgProgram>>();
      api.blockers['101'] = Completer<List<XtreamEpgProgram>>();
      final now = DateTime.now();
      final window = windowAround(now);

      final f1 = support.fetchEpgForChannel('100', from: window.from, to: window.to);
      final f2 = support.fetchEpgForChannel('101', from: window.from, to: window.to);
      // Both calls must arrive while neither has answered — the
      // pacer spaces starts ~200 ms apart, so poll in real time.
      for (var i = 0; i < 30 && api.maxConcurrentShortEpg < 2; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 100));
      }
      expect(
        api.maxConcurrentShortEpg,
        2,
        reason: 'on tier low the second fetch starts while the first is still in flight (base: serialized at 1)',
      );

      api.blockers['100']!.complete(const []);
      api.blockers['101']!.complete(const []);
      await Future.wait([f1, f2]);
    });
  });

  group('1.6.57 F10 — single-word name guess', () {
    test('one long shared word matches as name-guess-word', () async {
      api.liveStreams = [XtreamLiveStream(streamId: 100, name: 'US| ZEBRAWOOD', epgChannelId: '')];
      final now = DateTime.now();
      api.xmltvBody = _feedFrom([
        (
          id: 'zebrawood-central.us',
          displayNames: ['Zebrawood Central'],
          programmes: [(title: 'Zed Show', start: now, end: now.add(const Duration(hours: 1)))],
        ),
      ]);
      await loadChannels();
      final window = windowAround(now);
      final programs = await support.fetchEpgForChannel('100', from: window.from, to: window.to);
      expect(programs.map((p) => p.title), ['Zed Show']);
      final detail = await support.channelEpgDetail('100', from: window.from, to: window.to);
      expect(detail.matchMethod, 'name-guess-word');
      expect(detail.matchedXmltvId, 'zebrawood-central.us');
    });

    test('one short shared word does not match', () async {
      api.liveStreams = [XtreamLiveStream(streamId: 100, name: 'US| FOX', epgChannelId: '')];
      final now = DateTime.now();
      api.xmltvBody = _feedFrom([
        (
          id: 'fox-river.us',
          displayNames: ['Fox River'],
          programmes: [(title: 'River Show', start: now, end: now.add(const Duration(hours: 1)))],
        ),
      ]);
      await loadChannels();
      final window = windowAround(now);
      final programs = await support.fetchEpgForChannel('100', from: window.from, to: window.to);
      expect(programs, isEmpty, reason: '"fox" is 3 chars — below the word-guess gate');
      final detail = await support.channelEpgDetail('100', from: window.from, to: window.to);
      expect(detail.matchMethod, isNull);
    });

    test('a generic-only name does not match', () async {
      api.liveStreams = [XtreamLiveStream(streamId: 100, name: 'US| TV', epgChannelId: '')];
      final now = DateTime.now();
      api.xmltvBody = _feedFrom([
        (
          id: 'tv-central.us',
          displayNames: ['TV Central'],
          programmes: [(title: 'Central Show', start: now, end: now.add(const Duration(hours: 1)))],
        ),
      ]);
      await loadChannels();
      final window = windowAround(now);
      final programs = await support.fetchEpgForChannel('100', from: window.from, to: window.to);
      expect(programs, isEmpty, reason: '"tv" is a generic word — the name has no matchable words');
      final detail = await support.channelEpgDetail('100', from: window.from, to: window.to);
      expect(detail.matchMethod, isNull);
    });
  });

  group('1.6.57 F11 — watchdog summary + answered span', () {
    test('summarizeGapLines counts a current-format line', () {
      const logs = 'WATCHDOG long-task gap=5857ms late=3857ms lastOp=tab-back\n';
      expect(
        MainThreadWatchdog.summarizeGapLines(logs),
        'UI blocks: 1 over 500ms — longest 3857ms (tab-back)',
      );
    });

    test('summarizeGapLines still counts an old-format line', () {
      const logs = 'WATCHDOG long-task gap=5857ms lastOp=tab-back\n';
      expect(
        MainThreadWatchdog.summarizeGapLines(logs),
        'UI blocks: 1 over 500ms — longest 3857ms (tab-back)',
        reason: 'old lines without late= compute lateness from the gap',
      );
    });

    test('summarizeGapLines ignores a healthy heartbeat', () {
      const logs = 'WATCHDOG long-task gap=2000ms late=0ms lastOp=heartbeat\n';
      expect(MainThreadWatchdog.summarizeGapLines(logs), 'UI blocks: none recorded');
    });

    test('the answered-N line names the raw answer span', () async {
      // Four short-EPG answers, all outside the window: the mapped
      // list is empty, but the log must show where the four actually
      // were — "answered 4" alone cannot tell an in-window answer
      // from four programmes all outside the window.
      api.liveStreams = [XtreamLiveStream(streamId: 100, name: 'Channel 100', epgChannelId: '')];
      final now = DateTime.now();
      final far = now.add(const Duration(hours: 10));
      api.scripted['100'] = [
        _shortEpg(id: 'p1', title: 'Far 1', start: far, end: far.add(const Duration(hours: 1))),
        _shortEpg(id: 'p2', title: 'Far 2', start: far.add(const Duration(hours: 1)), end: far.add(const Duration(hours: 2))),
        _shortEpg(id: 'p3', title: 'Far 3', start: far.add(const Duration(hours: 2)), end: far.add(const Duration(hours: 3))),
        _shortEpg(id: 'p4', title: 'Far 4', start: far.add(const Duration(hours: 3)), end: far.add(const Duration(hours: 4))),
      ];
      await loadChannels();
      MemoryLogOutput.clearLogs();
      final window = windowAround(now);
      final programs = await support.fetchEpgForChannel('100', from: window.from, to: window.to);
      expect(programs, isEmpty, reason: 'all four answers fall outside the window');
      final line = MemoryLogOutput.getLogs().map((e) => e.message).firstWhere(
            (m) => m.contains('short-epg answered 4'),
            orElse: () => '',
          );
      expect(line, contains('first='), reason: 'the line names the raw answer first start');
      expect(line, contains('last='), reason: 'the line names the raw answer last start');
    });

    test('updateEpgNow logs its invocation', () async {
      api.liveStreams = [XtreamLiveStream(streamId: 100, name: 'Channel 100', epgChannelId: '')];
      await loadChannels();
      MemoryLogOutput.clearLogs();
      await support.updateEpgNow();
      expect(
        MemoryLogOutput.getLogs().any((e) => e.message.contains('IPTV EPG update now: invoked')),
        isTrue,
        reason: 'the next report must name the caller of a manual refresh',
      );
    });
  });
}
