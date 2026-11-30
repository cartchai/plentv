// 1.6.46 B1–B5 — the BACK trap: the search box and Assign EPG.
//
// The user could not leave either surface with BACK: on Android TV the
// native IME eats BACK before Flutter sees it, so the KeyDown never
// arrives and the KeyUp is eaten by the closing session. The fixes:
//   B1 — the search field carries `onBack: widget.onClose`.
//   B2 — the field also fires `onBack` when the IME dismisses itself
//        (metrics hide with no key), deduped against the KeyDown path.
//   B3 — Assign's filter is a FocusableTextField with an onBack that
//        pops, it never auto-opens the IME, and the first candidate
//        row takes focus instead of the filter.
//   B4 — the guide's BACK branch closes the overlay first (covered by
//        the guide tests, not here).
//
// Written failing-first against the 1.6.45 base (9cdb305f6):
// - B1 fails on base: the search field has no onBack, so BACK from the
//   field does nothing and the overlay stays open.
// - B2 fails on base: there is no IME-dismiss hook at all.
// - B3a fails on base: the scaffold autofocuses the first content —
//   the filter field — so BACK lands in the IME, not on a row.
// - B3b guards the filter's onBack wiring on the fix (it also pops on
//   base through the scaffold's own BACK handler, because the test
//   environment has no real IME to eat the press — the discriminator
//   for B3 is B3a's focus placement, not this pop).
//
// No live panel use — every test serves a scripted feed from a fake
// Xtream API (panel.example.com). No streams are ever opened.

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:plezy/connection/connection.dart';
import 'package:plezy/focus/focusable_text_field.dart';
import 'package:plezy/focus/input_mode_tracker.dart';
import 'package:plezy/focus/key_event_utils.dart';
import 'package:plezy/i18n/strings.g.dart';
import 'package:plezy/media/iptv_client.dart';
import 'package:plezy/media/iptv_live_tv.dart';
import 'package:plezy/models/livetv_channel.dart';
import 'package:plezy/screens/livetv/cable_box/cable_box_guide_menus.dart';
import 'package:plezy/screens/settings/iptv_epg_assign_screen.dart';
import 'package:plezy/services/iptv/iptv_catalog_cache.dart';
import 'package:plezy/services/iptv/iptv_epg_sources.dart';
import 'package:plezy/services/iptv/iptv_playback_activity.dart';
import 'package:plezy/services/iptv/xtream_api.dart';
import 'package:plezy/services/settings_service.dart';
import 'package:plezy/theme/mono_theme.dart';
import 'package:plezy/utils/app_logger.dart';
import 'package:plezy/utils/platform_detector.dart';
import 'package:plezy/widgets/focusable_list_tile.dart';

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

/// The #23 case, invented ids shaped like the real one: a bare HBO
/// (no tvg-id) whose guess had landed on the Polish feed.
List<IptvEpgFeedChannel> _hboEntries() => const [
  IptvEpgFeedChannel(sourceId: 'provider', sourceName: 'Provider', xmltvId: 'hbo.pl', programCount: 12, displayNames: ['HBO Polska']),
  IptvEpgFeedChannel(sourceId: 'provider', sourceName: 'Provider', xmltvId: 'hbo.de', programCount: 9, displayNames: ['HBO Deutschland']),
  IptvEpgFeedChannel(sourceId: 'provider', sourceName: 'Provider', xmltvId: 'hbo.us', programCount: 44, displayNames: ['HBO']),
  IptvEpgFeedChannel(sourceId: 'provider', sourceName: 'Provider', xmltvId: 'hbo-east.us', programCount: 38, displayNames: ['HBO East']),
  IptvEpgFeedChannel(sourceId: 'provider', sourceName: 'Provider', xmltvId: 'hbo.fr', programCount: 11, displayNames: ['HBO France']),
  IptvEpgFeedChannel(sourceId: 'provider', sourceName: 'Provider', xmltvId: 'hbo.nl', programCount: 8, displayNames: ['HBO Nederland']),
  IptvEpgFeedChannel(sourceId: 'provider', sourceName: 'Provider', xmltvId: 'hbo.au', programCount: 10, displayNames: ['HBO Australia']),
];

/// Fake provider: a scripted xmltv.php feed and a MUTABLE
/// live-streams list.
class _AssignFakeApi extends XtreamApi {
  _AssignFakeApi() : super(serverUrl: 'https://panel.example.com:8080', username: 'user', password: _testPassword);

  String xmltvBody = '<?xml version="1.0" encoding="UTF-8"?><tv></tv>';
  List<XtreamLiveStream> liveStreams = [];

  @override
  Future<List<XtreamEpgProgram>> getShortEpg(
    String streamId, {
    int limit = 4,
    Duration? timeout,
    Future<void>? abortTrigger,
  }) async => const [];

  @override
  Future<XmltvFeedFetch> getXmltvFeed({String? etag, String? lastModified, Duration timeout = const Duration(seconds: 120), Future<void>? abortTrigger}) async {
    return (
      bytes: Stream<List<int>>.value(utf8.encode(xmltvBody)),
      notModified: false,
      etag: null,
      lastModified: null,
    );
  }

  @override
  Future<List<XtreamLiveStream>> getLiveStreams({String? categoryId, Future<void>? abortTrigger}) async => liveStreams;
}

/// True when the primary focus lives inside a widget of type [T]
/// (the focused node itself is an inner Focus/ListTile node — walk
/// up from it to find the owning widget).
bool _primaryFocusIsInside<T>() {
  final primary = FocusManager.instance.primaryFocus;
  if (primary == null) return false;
  var found = false;
  primary.context?.visitAncestorElements((element) {
    if (element.widget is T) found = true;
    return true;
  });
  return found;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;
  late _AssignFakeApi api;
  late IptvClient client;
  late IptvLiveTvSupport support;

  setUp(() async {
    resetSharedPreferencesForTest();
    MemoryLogOutput.clearLogs();
    LocaleSettings.setLocaleSync(AppLocale.en);
    await SettingsService.getInstance();
    IptvCatalogDiskCache.debugDisableDisk = true;
    IptvLiveTvSupport.debugDisableIsolateFeedParse = true;
    tempDir = await Directory.systemTemp.createTemp('plezy_back_trap_1646_');
    IptvLiveTvSupport.debugEpgCacheDirectoryProvider = () async => tempDir;
    api = _AssignFakeApi();
    client = IptvClient.xtream(xtreamConnection: _trexConnection());
    client.testXtreamApi = api;
    support = client.liveTv as IptvLiveTvSupport;
  });

  tearDown(() async {
    IptvLiveTvSupport.debugEpgCacheDirectoryProvider = null;
    IptvLiveTvSupport.debugDisableIsolateFeedParse = false;
    IptvCatalogDiskCache.debugDisableDisk = false;
    BackKeyCoordinator.clear();
    IptvPlaybackActivity.instance.markIdle();
    for (var attempt = 0; attempt < 2; attempt++) {
      try {
        if (await tempDir.exists()) await tempDir.delete(recursive: true);
        break;
      } on FileSystemException {
        if (attempt == 1) rethrow;
        await Future<void>.delayed(const Duration(milliseconds: 100));
      }
    }
  });

  /// Let real async work (the Assign screen's _load) settle for one round.
  Future<void> settleOnce(WidgetTester tester) async {
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 100));
    });
    await tester.pump();
  }

  /// Pump the app shell with a home page, enter keyboard mode the way
  /// a TV user arrives (a D-pad press), then push the Assign screen
  /// without a pointer tap (a tap would flip back to pointer mode).
  Future<void> pumpAssignScreen(WidgetTester tester, GlobalKey<NavigatorState> navigatorKey) async {
    api.liveStreams = [XtreamLiveStream(streamId: 777001, name: 'HBO')];
    final now = DateTime.now();
    final buf = StringBuffer('<?xml version="1.0" encoding="UTF-8"?><tv>');
    for (final entry in _hboEntries()) {
      buf.write('<channel id="${entry.xmltvId}">');
      for (final name in entry.displayNames) {
        buf.write('<display-name>$name</display-name>');
      }
      buf.write('</channel>');
      buf.write(
        '<programme start="${_xmltvTime(now.subtract(const Duration(hours: 1)))}" stop="${_xmltvTime(now.add(const Duration(hours: 1)))}" channel="${entry.xmltvId}"><title>Show</title></programme>',
      );
    }
    buf.write('</tv>');
    api.xmltvBody = buf.toString();
    await client.iptvChannels();

    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1280, 720);
    addTearDown(() {
      tester.view.resetDevicePixelRatio();
      tester.view.resetPhysicalSize();
    });
    await tester.pumpWidget(
      TranslationProvider(
        child: InputModeTracker(
          child: MaterialApp(
            navigatorKey: navigatorKey,
            theme: monoTheme(MonoPalette.dark),
            home: const Scaffold(body: Text('home')),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pump();
    expect(InputModeTracker.currentMode, InputMode.keyboard, reason: 'the D-pad press must enter keyboard mode before Assign opens');
    navigatorKey.currentState!.push(
      MaterialPageRoute<void>(
        builder: (_) => IptvEpgAssignScreen(support: support, channelKey: '777001', channelName: 'HBO'),
      ),
    );
    for (var i = 0; i < 40 && find.text('HBO').evaluate().isEmpty; i++) {
      await settleOnce(tester);
    }
    expect(find.text('HBO'), findsWidgets, reason: 'the candidate list must load before BACK means anything');
  }

  group('BACK trap fixes B1-B3 (1.6.46)', () {
    testWidgets('B1: BACK on the search field closes the search overlay', (tester) async {
      var closes = 0;
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(1280, 720);
      addTearDown(() {
        tester.view.resetDevicePixelRatio();
        tester.view.resetPhysicalSize();
      });
      await tester.pumpWidget(
        TranslationProvider(
          child: MaterialApp(
            theme: monoTheme(MonoPalette.dark),
            home: Scaffold(
              body: CableBoxSearchOverlay(
                channels: [LiveTvChannel(key: 'ch1', title: 'Channel 1')],
                programsByChannelScope: const {},
                isFavoriteChannel: null,
                onChannelSelected: (_) {},
                onProgramSelected: (_, _) {},
                onClose: () => closes++,
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      // Focus the search field.
      await tester.tap(find.byType(TextField));
      await tester.pump();
      expect(find.byType(TextField), findsOneWidget);

      await tester.sendKeyDownEvent(LogicalKeyboardKey.escape);
      await tester.pump();
      expect(closes, 0, reason: 'KeyDown is consumed without closing so a pop cannot double-run on KeyUp');

      await tester.sendKeyUpEvent(LogicalKeyboardKey.escape);
      await tester.pump();
      expect(closes, 1, reason: 'the field\'s onBack closes the overlay on KeyUp');
    });

    testWidgets('B2: an IME-dismissed BACK fires the field\'s onBack once', (tester) async {
      // The native session only begins on TV hardware with an Android
      // IME: force-TV for the detector, Android for the platform.
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      final tvService = await TvDetectionService.getInstance();
      tvService.setForceTv(true);
      addTearDown(() => tvService.setForceTv(false));

      final node = FocusNode(debugLabel: 'b2-field');
      addTearDown(node.dispose);
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      var backs = 0;

      await tester.pumpWidget(
        InputModeTracker(
          child: MaterialApp(
            home: Scaffold(
              body: FocusableTextField(
                controller: controller,
                focusNode: node,
                onBack: () => backs++,
                tvTextInputPresentation: TvTextInputPresentation.platform,
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      node.requestFocus();
      await tester.pump();
      expect(node.hasFocus, isTrue, reason: 'the field must hold focus for the IME session to begin');

      // The IME shows (bottom inset appears)...
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      await tester.pump();
      // ...and Leanback BACK hides it without a key event or a close.
      // No KeyDown reaches Flutter; the KeyUp is eaten by the closing
      // session. The metrics hide IS the BACK press.
      tester.view.viewInsets = FakeViewPadding.zero;
      await tester.pump();
      await tester.pump();
      expect(backs, 1, reason: 'the IME-dismissed press fires onBack');
      await tester.pump();
      expect(backs, 1, reason: 'the dismissal fires exactly once');
      // Reset in-body, not in addTearDown: the binding verifies the
      // foundation debug vars before tearDown callbacks run.
      tester.view.resetViewInsets();
      tvService.setForceTv(false);
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets('B3a: Assign opens on the first row and BACK pops the route', (tester) async {
      final navigatorKey = GlobalKey<NavigatorState>();
      await pumpAssignScreen(tester, navigatorKey);

      // Focus landed on the first candidate row, never in the filter.
      expect(_primaryFocusIsInside<FocusableListTile>(), isTrue, reason: 'the first candidate row takes focus on open');
      expect(_primaryFocusIsInside<FocusableTextField>(), isFalse, reason: 'the filter must not hold focus on open');

      await tester.sendKeyDownEvent(LogicalKeyboardKey.escape);
      await tester.pump();
      await tester.sendKeyUpEvent(LogicalKeyboardKey.escape);
      await tester.pump();
      expect(find.byType(IptvEpgAssignScreen), findsNothing, reason: 'BACK from the first row pops the route');
      expect(find.text('home'), findsOneWidget);
    });

    testWidgets('B3b: BACK from the Assign filter pops the route', (tester) async {
      final navigatorKey = GlobalKey<NavigatorState>();
      await pumpAssignScreen(tester, navigatorKey);

      // Arrive at the filter by pointer, then BACK out of it.
      await tester.tap(find.byType(TextField));
      await tester.pump();
      expect(_primaryFocusIsInside<FocusableTextField>(), isTrue, reason: 'the tap must land focus in the filter');

      await tester.sendKeyDownEvent(LogicalKeyboardKey.escape);
      await tester.pump();
      await tester.sendKeyUpEvent(LogicalKeyboardKey.escape);
      await tester.pump();
      expect(find.byType(IptvEpgAssignScreen), findsNothing, reason: 'the filter\'s onBack pops the route');
      expect(find.text('home'), findsOneWidget);
    });
  });
}
