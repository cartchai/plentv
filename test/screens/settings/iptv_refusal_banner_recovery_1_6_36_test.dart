// Failing-first tests for PlenTV 1.6.36 (stale refusal banner).
//
// The user's phone showed the red "trex refused access for this account"
// banner still up above Discover AFTER the refusals screen's Test probe
// answered and the green toast said "Panel answered — the block has
// lifted". The banner is driven by the manager's refusal state, and the
// probe that proved the panel answers never told the manager — nor did
// it update the client's cached health verdict, so the next health
// sweep inside the 5-minute refusal backoff re-applied the stale
// accessDenied verdict and the banner would have popped back up even
// if cleared once.
//
// Rules under test:
//   * a successful force probe after a refusal clears the banner state
//     (the manager's access-denied entry) at once, while the refusals
//     log entry stays as history;
//   * a successful force probe publishes the recovery into the client's
//     cached verdict, so the next backoff-guarded health check returns
//     online without firing a new panel call.
// No live panel: fakes only. Credentials below are fake.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:intl/date_symbol_data_local.dart';
import 'package:plezy/connection/connection.dart';
import 'package:plezy/i18n/strings.g.dart';
import 'package:plezy/media/ids.dart';
import 'package:plezy/media/iptv_client.dart';
import 'package:plezy/media/media_server_client.dart';
import 'package:plezy/providers/multi_server_provider.dart';
import 'package:plezy/screens/settings/iptv_refusals_screen.dart';
import 'package:plezy/services/base_shared_preferences_service.dart';
import 'package:plezy/services/iptv/iptv_refusal_log.dart';
import 'package:plezy/services/iptv/xtream_api.dart';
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
  password: 'test-password',
  createdAt: DateTime.utc(2026, 11, 6),
);

/// Fake panel API whose force probe always answers: the panel lifted
/// the block. Only the probe is faked — the screen and the client run
/// their real recovery paths.
class _OkProbeXtreamApi extends XtreamApi {
  _OkProbeXtreamApi()
    : super(serverUrl: 'https://panel.example.com:8080', username: 'user', password: 'test-password');

  @override
  Future<({bool ok, int? statusCode, String? message})> forceProbeAccess() async =>
      (ok: true, statusCode: null, message: null);
}

IptvClient _trexClient() {
  final client = IptvClient.xtream(xtreamConnection: _trexConnection());
  client.testXtreamApi = _OkProbeXtreamApi();
  return client;
}

IptvRefusalEntry _entry({required String connectionId}) {
  return IptvRefusalEntry(
    timestamp: DateTime.utc(2026, 11, 28, 7, 54),
    connectionId: connectionId,
    connectionName: 'Trex',
    action: 'player_api.php',
    statusCode: 403,
    failureKind: 'http',
    headers: const {'cf-ray': 'abc123', 'server': 'cloudflare'},
    bodySnippet: 'Forbidden',
    userAgent: 'VLC',
    network: 'wifi',
  );
}

/// A panel that refuses user_info while [refuse] is true, then answers
/// it. Counts every user_info call so the test can prove the recovery
/// verdict came from the probe, not a fresh health call.
class _FlippablePanel extends http.BaseClient {
  var refuse = true;
  var userInfoRequests = 0;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final action = request.url.queryParameters['action'];
    if (action == null) userInfoRequests++;
    final body = refuse
        ? '{"error": "blocked"}'
        : jsonEncode({
            'user_info': {'username': 'user', 'status': 'Active'},
          });
    return http.StreamedResponse(
      Stream.value(utf8.encode(body)),
      refuse ? 403 : 200,
      request: request,
      headers: {'content-type': 'application/json'},
    );
  }
}

IptvClient _clientWith(_FlippablePanel panel) {
  final connection = XtreamConnection(
    id: 'conn-xt-1',
    name: 'Trex',
    serverUrl: 'https://panel.example.com:8080',
    username: 'user',
    password: 'test-password',
    createdAt: DateTime.utc(2026, 11, 5),
  );
  final client = IptvClient.forConnection(connection);
  client.testXtreamApi = XtreamApi(
    serverUrl: 'https://panel.example.com:8080',
    username: 'user',
    password: 'test-password',
    httpClient: panel,
  );
  addTearDown(client.close);
  return client;
}

IptvRefusalLog _log() {
  return IptvRefusalLog(
    prefsProvider: BaseSharedPreferencesService.sharedCache,
    networkTypeProvider: () async => 'wifi',
  );
}

IptvRefusalEntry _refusal() {
  return IptvRefusalEntry(
    timestamp: DateTime.now(),
    connectionId: 'conn-xt-1',
    connectionName: 'Trex',
    action: 'player_api.php?action=get_live_categories',
    statusCode: 403,
    failureKind: 'http',
    headers: const {'cf-ray': 'abc123'},
    bodySnippet: 'Forbidden',
    userAgent: 'VLC',
    network: 'wifi',
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() => initializeDateFormatting('en'));

  group('1.6.36 stale refusal banner: a successful probe clears it', () {
    late MultiServerManager manager;
    late MultiServerProvider provider;

    setUp(() {
      resetSharedPreferencesForTest();
      IptvRefusalLog.debugResetInstance();
      LocaleSettings.setLocaleSync(AppLocale.en);
      manager = MultiServerManager();
      provider = testMultiServerProvider(manager);
    });

    tearDown(() {
      IptvRefusalLog.debugResetInstance();
      provider.dispose();
      manager.dispose();
    });

    testWidgets('the refusals-screen Test clears the banner and keeps the history', (tester) async {
      final client = _trexClient();
      addTearDown(client.close);
      manager.debugRegisterClientForTesting(client);
      manager.debugMarkAccessDeniedForTesting(ServerId('trex'));
      await tester.runAsync(() => IptvRefusalLog.instance.record(_entry(connectionId: 'trex')));

      await tester.pumpWidget(
        ChangeNotifierProvider<MultiServerProvider>.value(
          value: provider,
          child: MaterialApp(theme: monoTheme(MonoPalette.dark), home: const IptvRefusalsScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(provider.accessDeniedServerIds, contains('trex'));
      expect(find.text(t.iptv.refusalsTestOk), findsNothing);

      await tester.tap(find.byTooltip(t.iptv.refusalsTest));
      await tester.pumpAndSettle();

      // The toast the user saw — and the banner state behind it.
      expect(find.text(t.iptv.refusalsTestOk), findsOneWidget);
      expect(provider.accessDeniedServerIds, isEmpty,
          reason: 'the probe proved the panel answers, so the banner must clear now, not at the next sweep');
      // The refusals list itself is history: the 403 entry stays.
      expect(IptvRefusalLog.instance.entriesNotifier.value.where((e) => e.statusCode == 403), isNotEmpty);
    });

    test('a successful force probe publishes online, so the next backoff-guarded check returns online', () async {
      final panel = _FlippablePanel()..refuse = true;
      final client = _clientWith(panel);
      final log = _log();
      client.testRefusalLog = log;

      // The refusal: the health probe publishes accessDenied.
      expect(await client.checkHealth(), HealthStatus.accessDenied);
      expect(panel.userInfoRequests, 1);
      // The recent 403 in the log opens the backoff: later health
      // checks return the cached verdict with no panel call.
      await log.record(_refusal());
      expect(await client.checkHealth(), HealthStatus.accessDenied);
      expect(panel.userInfoRequests, 1, reason: 'backoff — no new panel call');

      // The recovery the toast reports: one real probe past the breaker.
      panel.refuse = false;
      final probe = await client.forceProbeAccess();
      expect(probe.ok, isTrue);

      // Still inside the backoff, still no new panel call — but the
      // verdict must now say online, from the probe's recovery.
      expect(await client.checkHealth(), HealthStatus.online,
          reason: 'the probe proved the panel answers; the cached verdict must not stay accessDenied');
      expect(panel.userInfoRequests, 2, reason: 'the recovery came from the probe, not a fresh health call');
    });
  });
}
