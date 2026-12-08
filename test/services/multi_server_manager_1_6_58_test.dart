// Failing-first tests for 1.6.58 F2/F3 (issue #49, Track B) — the
// resume server-pass gate and the skip-the-race-when-answered rule.
//
// #49's resume fired ~8 triggers in one synchronized burst, each one
// re-racing all endpoints (the 54-probe Plex race failing in lockstep
// in ~2 s), while the same endpoints had answered health probes
// minutes earlier. F2 claims one server pass per 30 s resume window;
// F3 skips the race when the active endpoint answered within 10 min.
import 'dart:async';
import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:plezy/connection/connection.dart';
import 'package:plezy/database/app_database.dart';
import 'package:plezy/media/ids.dart';
import 'package:plezy/models/plex/plex_config.dart';
import 'package:plezy/services/iptv/xtream_api.dart';
import 'package:plezy/services/multi_server_manager.dart';
import 'package:plezy/services/plex_api_cache.dart';
import 'package:plezy/services/plex_auth_service.dart';
import 'package:plezy/services/plex_client.dart';
import 'package:plezy/services/storage_service.dart';
import 'package:plezy/utils/app_logger.dart';
import 'package:plezy/utils/active_client_scope.dart';
import 'package:plezy/utils/device_identity.dart';

import '../test_helpers/prefs.dart';

PlexConnection _plexRemoteEndpoint(String label) => PlexConnection(
  protocol: 'https',
  address: '$label.invalid',
  port: 32400,
  uri: 'https://$label.invalid:32400',
  local: false,
  relay: false,
  ipv6: false,
);

PlexConnection _plexLocalEndpoint(String label) => PlexConnection(
  protocol: 'https',
  address: '$label.invalid',
  port: 32400,
  uri: 'https://$label.invalid:32400',
  local: true,
  relay: false,
  ipv6: false,
);

class _ControlledPlexServer extends PlexServer {
  _ControlledPlexServer({
    required String serverId,
    required List<PlexConnection> endpoints,
    required this.discoveryStreams,
  }) : super(name: serverId, clientIdentifier: serverId, accessToken: 'redacted', connections: endpoints, owned: true);

  final List<Stream<PlexConnection> Function()> discoveryStreams;
  int discoveryCalls = 0;

  @override
  Stream<PlexConnection> findBestWorkingConnection({
    String? preferredUri,
    String? clientIdentifier,
    void Function(bool)? onTranscoderCapability,
  }) {
    onTranscoderCapability?.call(true);
    final index = discoveryCalls++;
    if (discoveryStreams.isEmpty) return const Stream.empty();
    return discoveryStreams[index.clamp(0, discoveryStreams.length - 1)]();
  }
}

class _RecordingPlexFactory {
  final clients = <String, PlexClient>{};

  Future<PlexClient> create(
    PlexConfig config, {
    required ServerId serverId,
    required PlexProfileScopeId profileScopeId,
    String? serverName,
    List<String>? prioritizedEndpoints,
    Future<void> Function(String newBaseUrl)? onEndpointChanged,
    void Function()? onAllEndpointsExhausted,
    bool? seedTranscoderVideoSupport,
  }) async {
    final client = PlexClient.forTesting(
      config: config,
      serverId: serverId,
      profileScopeId: profileScopeId,
      serverName: serverName,
      prioritizedEndpoints: prioritizedEndpoints,
      httpClient: MockClient((request) async {
        final body = request.url.path == '/'
            ? {
                'MediaContainer': {'machineIdentifier': serverId},
              }
            : <String, dynamic>{};
        return http.Response(jsonEncode(body), 200, headers: const {'content-type': 'application/json'});
      }),
    );
    clients[serverId] = client;
    return client;
  }
}

PlexAccountConnection _plexAccount(String accountId, List<PlexServer> servers) => PlexAccountConnection(
  id: accountId,
  accountToken: 'redacted',
  clientIdentifier: 'test-client',
  accountLabel: accountId,
  servers: servers,
  createdAt: DateTime.fromMillisecondsSinceEpoch(0),
);

Future<StorageService> _prepareFreshPlexManagerTest() async {
  PackageInfo.setMockInitialValues(
    appName: 'PlezTV',
    packageName: 'com.example.plezy',
    version: '1.0.0',
    buildNumber: '1',
    buildSignature: '',
  );
  DeviceIdentityService.debugOverride(const DeviceIdentity(platform: 'Test'));
  addTearDown(() => DeviceIdentityService.debugOverride(null));
  final db = AppDatabase.forTesting(NativeDatabase.memory());
  PlexApiCache.initialize(db);
  addTearDown(db.close);
  return StorageService.getInstance();
}

void main() {
  setUp(() {
    resetSharedPreferencesForTest();
    MemoryLogOutput.clearLogs();
  });
  tearDown(() {
    MemoryLogOutput.clearLogs();
  });

  group('1.6.58 F2 — one server pass per resume window', () {
    test('the first claim wins and the second claim inside 30 s loses', () {
      final manager = MultiServerManager();
      addTearDown(manager.dispose);

      expect(manager.claimServerPass('resume'), isTrue);
      expect(manager.claimServerPass('connectivity'), isFalse);
      expect(
        MemoryLogOutput.getLogs().any((e) => e.message.contains('Skipping server pass')),
        isTrue,
        reason: 'the skipped pass must be visible in the log',
      );
    });

    test('resetting the pass lets the next trigger claim it again', () {
      final manager = MultiServerManager();
      addTearDown(manager.dispose);

      expect(manager.claimServerPass('resume'), isTrue);
      expect(manager.claimServerPass('resume'), isFalse);
      manager.debugResetServerPassForTesting();
      expect(manager.claimServerPass('resume'), isTrue);
    });
  });

  group('1.6.58 F3 — skip the race when the endpoint just answered', () {
    test('a health probe that answers records the endpoint as answered', () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      PlexApiCache.initialize(db);
      addTearDown(db.close);

      final manager = MultiServerManager();
      addTearDown(manager.dispose);

      final client = PlexClient.forTesting(
        config: PlexConfig(
          baseUrl: 'https://plex.example',
          token: 'token',
          clientIdentifier: 'client-id',
          product: 'PlezTV',
          version: '1.0.0',
        ),
        serverId: ServerId('server-1'),
        profileScopeId: buildPlexProfileScopeId(serverId: ServerId('server-1'), profileId: 'profile-1'),
        serverName: 'Plex',
        httpClient: MockClient(
          (request) async => http.Response(
            jsonEncode({
              'MediaContainer': {'machineIdentifier': 'server-1'},
            }),
            200,
            headers: const {'content-type': 'application/json'},
          ),
        ),
      );
      manager.debugRegisterClientForTesting(client, online: true);

      expect(manager.debugLastEndpointAnsweredForTesting(ServerId('server-1')), isNull);
      await manager.checkServerHealth();
      expect(
        manager.debugLastEndpointAnsweredForTesting(ServerId('server-1')),
        isNotNull,
        reason: 'an online health verdict must record when the endpoint answered',
      );
    });

    test('a demoted server whose endpoint just answered is not re-raced', () async {
      // The #49 shape: the server sits on a remote endpoint while a
      // local one is published (the failover walked it off-LAN), and
      // its endpoint answered a health probe moments ago. The resume
      // re-optimization must skip the race entirely — the endpoint is
      // proven alive — instead of re-running the 54-probe lockstep.
      await _prepareFreshPlexManagerTest();
      final remote = _plexRemoteEndpoint('remote');
      final local = _plexLocalEndpoint('local');
      final discoveries = StreamController<PlexConnection>(sync: true);
      final server = _ControlledPlexServer(
        serverId: 'demoted-server',
        endpoints: [remote, local],
        discoveryStreams: [() => discoveries.stream],
      );
      final factory = _RecordingPlexFactory();
      final manager = MultiServerManager(
        plexClientFactory: factory.create,
        connectivityChanges: () => const Stream.empty(),
      );
      addTearDown(manager.dispose);
      addTearDown(discoveries.close);

      // Bind: the first discovery is the remote endpoint, so the
      // client lands on remote while local is published — demoted.
      final refresh = manager.refreshTokensForProfile(_plexAccount('demoted-account', [server]), profileId: 'profile-a');
      await pumpEventQueue();
      discoveries.add(remote);
      final bound = await refresh;
      await pumpEventQueue();
      expect(bound, {'demoted-server'});
      expect(manager.isServerOnline(ServerId('demoted-server')), isTrue);
      final callsAfterBind = server.discoveryCalls;

      // The endpoint answers a health probe now.
      await manager.checkServerHealth();
      expect(manager.debugLastEndpointAnsweredForTesting(ServerId('demoted-server')), isNotNull);

      await manager.reoptimizeDemotedServers(reason: 'resume');
      await pumpEventQueue();

      expect(
        server.discoveryCalls,
        callsAfterBind,
        reason: 'a just-answered endpoint must not be re-raced — the race is pure waste',
      );
      expect(
        MemoryLogOutput.getLogs().any((e) => e.message.contains('Skipping endpoint race')),
        isTrue,
        reason: 'the skip must be visible in the log',
      );
    });
  });
}
