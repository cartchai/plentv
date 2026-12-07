import 'dart:async';

import '../media/ids.dart';

import 'package:clock/clock.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

import '../connection/connection.dart';
import '../i18n/app_locale_utils.dart';
import '../media/media_server_client.dart';
import '../exceptions/media_server_exceptions.dart';

import 'connectivity_probe.dart';
import 'jellyfin_client.dart';
import 'jellyfin_endpoint_discovery.dart';
import '../media/iptv_client.dart';
import 'plex_client.dart';
import '../models/plex/plex_config.dart';
import '../utils/app_logger.dart';
import '../utils/media_server_timeouts.dart';
import '../utils/active_client_scope.dart';
import '../utils/future_extensions.dart';
import 'device_performance.dart';


import 'plex_auth_service.dart';
import 'settings_service.dart';
import 'storage_service.dart';

typedef PlexClientFactory =
    Future<PlexClient> Function(
      PlexConfig config, {
      required ServerId serverId,
      required PlexProfileScopeId profileScopeId,
      String? serverName,
      List<String>? prioritizedEndpoints,
      Future<void> Function(String newBaseUrl)? onEndpointChanged,
      VoidCallback? onAllEndpointsExhausted,
      bool? seedTranscoderVideoSupport,
    });

/// The refusal a failed connect or token rotation reports, or null when the
/// server did not answer with one: a rejected token (401, or a rejected
/// sign-in) needs a new sign-in; a 403 is the server refusing an account it
/// knows, which a new sign-in does not change.
HealthStatus? _refusalFor(Object error) => switch (error) {
  MediaServerAuthException() => HealthStatus.authError,
  MediaServerHttpException(statusCode: 401) => HealthStatus.authError,
  MediaServerHttpException(statusCode: 403) => HealthStatus.accessDenied,
  _ => null,
};

/// Manages multiple media-server connections simultaneously.
///
/// The internal map and public accessors are typed against the
/// [MediaServerClient] interface so consumers don't depend on the concrete
/// backend. Onboarding helpers branch on backend (Plex `PlexServer`,
/// MediaBrowser `JellyfinConnection`) and instantiate the matching client.
class MultiServerManager {
  MultiServerManager({
    PlexClientFactory plexClientFactory = PlexClient.create,
    Stream<List<ConnectivityResult>> Function()? connectivityChanges,
    Duration connectivityDebounceDuration = const Duration(seconds: 2),
  }) : this._(plexClientFactory, connectivityChanges ?? _defaultConnectivityChanges, connectivityDebounceDuration);

  MultiServerManager._(this._plexClientFactory, this._connectivityChanges, this._connectivityDebounceDuration);

  static Stream<List<ConnectivityResult>> _defaultConnectivityChanges() => ConnectivityProbe.changes;

  final PlexClientFactory _plexClientFactory;
  final Stream<List<ConnectivityResult>> Function() _connectivityChanges;
  final Duration _connectivityDebounceDuration;
  FutureOr<void> Function(JellyfinConnection connection)? onJellyfinConnectionUpdated;

  final Map<String, MediaServerClient> _clients = {};

  final Map<String, PlexServer> _plexServers = {};

  final Map<String, bool> _serverStatus = {};

  /// Servers whose last probe was answered with a refusal, and which one:
  /// [HealthStatus.authError] (HTTP 401 — the token is expired or revoked, and
  /// a new sign-in fixes it) or [HealthStatus.accessDenied] (HTTP 403 — the
  /// server knows the account and refuses it, and a new sign-in does not).
  /// Holds no other status. These rows also have `_serverStatus[serverId] ==
  /// false` — a refusal is a *kind* of offline.
  final Map<String, HealthStatus> _refusedServers = {};

  final _statusController = StreamController<Map<String, bool>>.broadcast();

  Stream<Map<String, bool>> get statusStream => _statusController.stream;

  /// Publish a snapshot of the per-server online map — subscribers must never
  /// receive the live [_serverStatus] instance. A no-op once [shutdown] or
  /// [dispose] closed the controller, so a health probe or reconnect landing
  /// mid-exit cannot throw into a closed stream.
  void _emitStatus() {
    if (_statusController.isClosed) return;
    _statusController.add(Map.from(_serverStatus));
  }

  /// Per-server connect progress during a bind. Unlike [statusStream] — whose
  /// first emission means "the binder's first connect pass finished" and which
  /// triggers libraries/live-tv work per emission — this fires as each
  /// individual server lands so the startup splash can flip its checkmarks
  /// incrementally without disturbing those contracts.
  final _connectProgressController = StreamController<({String serverId, bool online})>.broadcast();

  Stream<({String serverId, bool online})> get connectProgressStream => _connectProgressController.stream;

  /// Servers whose token was rejected (HTTP 401). A re-auth flow should be
  /// offered for these — they remain "offline" until the user signs in again.
  /// Cleared once a probe succeeds.
  Set<String> get authErrorServerIds => _refusedServerIdsOf(HealthStatus.authError);

  /// Servers that know this account and refuse it (HTTP 403), such as a
  /// Jellyfin user denied remote access or outside their parental schedule. A
  /// new sign-in cannot help; the server owner or the network the device is on
  /// can. Cleared once a probe succeeds.
  Set<String> get accessDeniedServerIds => _refusedServerIdsOf(HealthStatus.accessDenied);

  /// Servers that answered and refuse this account, for either reason:
  /// reachable, so never a connectivity failure, and unusable until the
  /// refusal clears.
  Set<String> get refusedServerIds => Set.unmodifiable(_refusedServers.keys.toSet());

  Set<String> _refusedServerIdsOf(HealthStatus kind) => Set.unmodifiable({
    for (final MapEntry(:key, :value) in _refusedServers.entries)
      if (value == kind) key,
  });

  /// Connectivity subscription for network monitoring
  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;

  /// Map of serverId to active optimization futures
  final Map<String, Future<void>> _activeOptimizations = {};

  /// 1.6.58 F2 (#49): the last time a full server pass ran — one pass
  /// per resume window. A resume fires ~8 triggers at once (connectivity
  /// event, resume probe, reconnect, re-optimization); without this, each
  /// one re-races all 54 endpoints and the platform thread starves
  /// behind the lockstep probes. A pass is claimed once per window; the
  /// health check still runs on every trigger.
  DateTime? _lastServerPassAt;

  /// 1.6.58 F2: the window a claimed server pass covers.
  static const Duration _resumeServerPassWindow = Duration(seconds: 30);

  /// 1.6.58 F3 (#49): when each server's active endpoint last answered a
  /// health probe ([PlexClient.checkHealth] online), keyed by serverId.
  /// A race that just proved its endpoint alive is pure waste — the
  /// #49 resume ran the 54-probe race minutes after the same endpoints
  /// answered.
  final Map<String, DateTime> _lastEndpointAnsweredAt = {};

  /// 1.6.58 F3: how recently an endpoint must have answered for the race
  /// to be skipped.
  static const Duration _endpointAnsweredWindow = Duration(minutes: 10);

  /// Per-server clientIdentifier. Plex servers added via
  /// [refreshTokensForProfile] register their owning account's
  /// clientIdentifier here so reconnects + endpoint optimization use the
  /// right identity (each account has its own device row on plex.tv).
  final Map<String, String> _clientIdByServer = {};
  final Map<String, PlexProfileScopeId> _plexScopeByServer = {};

  /// Per-server owning [PlexAccountConnection]: its id and plex.tv token. The
  /// clientIdentifier above is device-wide, so the id is what tells two
  /// accounts' servers apart (see [PlexClient.plexAccountId]).
  final Map<String, ({String id, String token})> _plexAccountByServer = {};

  String? _resolveClientIdentifier(ServerId serverId) => _clientIdByServer[serverId];

  /// Record the Plex identity a server is bound under — the single writer for
  /// all three per-server Plex registrations. A null [scope] (only
  /// [markPlexConnectionAuthError], which has no connected client to scope)
  /// leaves any previously recorded scope in place.
  void _registerPlexServer(
    String serverId,
    PlexServer server, {
    required String clientIdentifier,
    required String accountId,
    required String accountToken,
    PlexProfileScopeId? scope,
  }) {
    _clientIdByServer[serverId] = clientIdentifier;
    _plexAccountByServer[serverId] = (id: accountId, token: accountToken);
    _plexServers[serverId] = server;
    if (scope != null) _plexScopeByServer[serverId] = scope;
    final client = _clients[serverId];
    if (client is PlexClient) {
      client
        ..plexAccountId = accountId
        ..plexAccountToken = accountToken;
    }
  }

  /// Whether [compoundId] is still the client bound as the active user for
  /// [machineId]. Async MediaBrowser work must re-check this before publishing
  /// a result — a profile switch can rebind the machine mid-probe.
  bool _isActiveJellyfin(String machineId, String compoundId) => _activeJellyfinMachine[machineId] == compoundId;

  /// All MediaBrowser clients ever added, keyed by the compound connection id
  /// (`{serverMachineId}/{userId}`). This lets users and dialects coexist
  /// without tearing down another connection's in-flight operations. [_clients]
  /// holds the currently "active" entry per machineId for consumers that pass
  /// the public machine id as the server id.
  ///
  /// These private members retain their Jellyfin-era names because one
  /// [JellyfinClient] implements both the Jellyfin and Emby dialects.
  final Map<String, JellyfinClient> _jellyfinByCompoundId = {};
  final Map<String, String> _activeJellyfinMachine = {};
  final Map<String, HealthStatus> _jellyfinHealthByCompoundId = {};

  /// Live IPTV clients by connection id. An IPTV client's serverId IS its
  /// connection id, so — unlike Jellyfin's compound ids — one map suffices.
  final Map<String, IptvClient> _iptvByConnectionId = {};
  final Map<String, HealthStatus> _iptvHealthByConnectionId = {};

  /// IPTV catalog bind chains currently in flight, by connection id
  /// (1.2.9, auto-dump): `_bindIptvCatalogs` is fire-and-forget inside
  /// `addIptvConnection`, so the profile binder settles before the Trex
  /// load finishes — the good-start marker waits on these futures
  /// instead (see [awaitIptvCatalogBinds]). A replace overwrites the
  /// entry; the old chain's completion only removes it when it is still
  /// the registered one, so a newer bind is never dropped by an older
  /// chain finishing.
  final Map<String, Future<void>> _iptvCatalogBindFutures = {};

  /// Debounce timers for endpoint-exhaustion-triggered reconnection (per server)
  final Map<String, Timer> _reconnectDebounce = {};

  /// Servers whose endpoint-exhaustion signal is being confirmed by an
  /// auth-required health probe. Exhaustion callbacks raised by that probe
  /// are ignored so a failed confirmation cannot recursively schedule itself.
  final Set<String> _endpointHealthChecks = {};

  /// Coalescing guard for checkServerHealth — prevents concurrent health checks
  Future<void>? _activeHealthCheck;

  /// Coalescing guard for reconnectOfflineServers — prevents concurrent reconnect sweeps
  Future<void>? _activeReconnect;
  int _profileRefreshEpoch = 0;
  final Map<String, int> _profileRefreshGenerations = {};

  /// Re-fetches one Plex account's server list (connection URIs and
  /// per-server tokens) from plex.tv and applies it through
  /// [refreshTokensForProfile]. Installed by `ActiveProfileBinder`, which
  /// holds the token the account was bound with.
  Future<void> Function(String plexAccountId)? plexServerListRefresher;

  /// In-flight [plexServerListRefresher] calls and their start times, per
  /// Plex account id. A reconnect sweep fails every server of an account at
  /// once, and the resume, connectivity and endpoint-exhaustion triggers can
  /// land close together; one plex.tv round trip serves them all.
  final Map<String, Future<void>> _plexServerListRefreshes = {};
  final Map<String, DateTime> _plexServerListRefreshStartedAt = {};
  static const _plexServerListRefreshInterval = Duration(seconds: 30);

  /// Debounce timer for connectivity events — collapses rapid network flapping
  Timer? _connectivityDebounce;

  /// Per-server relay-escape probe timers and attempt counts
  /// (see [_syncRelayEscape]).
  final Map<String, Timer> _relayEscapeTimers = {};
  final Map<String, int> _relayEscapeAttempts = {};
  static const _relayEscapeBaseDelay = Duration(seconds: 30);

  /// Get all registered server IDs (Plex + MediaBrowser).
  ///
  /// Sourced from [_clients] rather than [_plexServers] because
  /// [_plexServers] only holds the Plex-specific [PlexServer] structs
  /// (host/port metadata used for connection-racing). MediaBrowser connections
  /// are registered as clients only — falling back to [_plexServers] would
  /// silently exclude them and callers (the active-profile binder, library
  /// refresh gates) would behave as if the manager were empty for
  /// MediaBrowser-only profiles.
  List<String> get serverIds => _clients.keys.toList();

  /// Every server id the manager holds state for: live clients plus
  /// client-less registrations (a Plex server whose connect failed, or one
  /// marked auth-rejected before a client existed). A reconnect sweep can
  /// bring any of these back online, so profile clean-up must walk this set
  /// rather than [serverIds].
  List<String> get registeredServerIds => {..._clients.keys, ..._plexServers.keys, ..._serverStatus.keys}.toList();

  /// Whether anything registered under [serverId] was made for a profile
  /// other than [profileId]: a live Plex client, or the Plex identity a
  /// reconnect would rebuild one with, scoped to another profile, or a live
  /// MediaBrowser client that is not one of [jellyfinConnectionIds]. Such a
  /// registration still carries the other profile's token. A registration
  /// with no identity (an auth-error marker for a server that never had a
  /// client, which a reconnect refuses to rebuild) belongs to no profile.
  bool isRegisteredForOtherProfile(
    ServerId serverId, {
    required String profileId,
    Set<String> jellyfinConnectionIds = const {},
  }) {
    final client = _clients[serverId];
    if (client is JellyfinClient && !jellyfinConnectionIds.contains(client.connection.id)) return true;
    if (client is PlexClient && client.profileScopeId.profileId != profileId) return true;
    final scope = _plexScopeByServer[serverId];
    return scope != null && scope.profileId != profileId;
  }

  List<String> get onlineServerIds => _serverStatus.entries.where((e) => e.value).map((e) => e.key).toList();

  List<String> get offlineServerIds => _serverStatus.entries.where((e) => !e.value).map((e) => e.key).toList();

  MediaServerClient? getClient(ServerId serverId) => _clients[serverId];

  /// Resolve an exact private client namespace without falling back to a
  /// different active user on the same public server.
  MediaServerClient? getClientByScope(String clientScopeId) {
    final jellyfin = getJellyfinClientByCompoundId(clientScopeId);
    if (jellyfin != null) return jellyfin;
    final plexScope = PlexProfileScopeId.tryParse(clientScopeId);
    if (plexScope == null || _plexScopeByServer[plexScope.publicServerId] != plexScope) return null;
    final client = _clients[plexScope.publicServerId];
    return client is PlexClient && client.profileScopeId == plexScope ? client : null;
  }

  /// Server ids visible to the active profile; `null` means no restriction.
  /// Owned here rather than on `MultiServerProvider` so non-UI consumers
  /// (the download client resolver) apply the same filter the UI does —
  /// the provider delegates its filter state to this field.
  Set<String>? _visibleServerIds;

  Set<String>? get visibleServerIds => _visibleServerIds;

  final _visibilityController = StreamController<void>.broadcast();

  /// Fires when [visibleServerIds] changes. Kept off [statusStream], whose
  /// emissions mean "a connect pass settled" to the startup splash and the
  /// offline-mode detector.
  Stream<void> get visibilityChanges => _visibilityController.stream;

  void setVisibleServerIds(Set<String>? ids) {
    if (setEquals(_visibleServerIds, ids)) return;
    _visibleServerIds = ids;
    if (!_visibilityController.isClosed) _visibilityController.add(null);
  }

  bool isServerVisible(ServerId serverId) => _visibleServerIds?.contains(serverId) ?? true;

  /// Resolve the client for a queued download. A supplied private namespace
  /// must match exactly; falling back to another active user would run work
  /// under the wrong authenticated identity.
  MediaServerClient? resolveDownloadClient(ServerId serverId, {String? clientScopeId}) {
    if (!isServerVisible(serverId)) return null;
    if (clientScopeId != null && clientScopeId.isNotEmpty) {
      final scoped = getClientByScope(clientScopeId);
      return scoped?.serverId == serverId ? scoped : null;
    }
    return getClient(serverId);
  }

  /// Get the [PlexClient] for a server, or `null` if the server uses the
  /// MediaBrowser API (or is not registered). Use for Plex-only flows that
  /// don't yet have a backend-neutral equivalent on [MediaServerClient].
  PlexClient? getPlexClient(ServerId serverId) {
    final client = _clients[serverId];
    return client is PlexClient ? client : null;
  }

  void updatePlexLanguage(String languageCode) {
    for (final client in _clients.values) {
      if (client is PlexClient) {
        client.applyLanguageUpdate(languageCode);
      }
    }
  }

  String? get _currentPlexLanguageCode =>
      SettingsService.instanceOrNull?.read(SettingsService.appLocale).plexLanguageCode;

  @visibleForTesting
  void debugRegisterJellyfinClientForTesting(JellyfinClient client, {bool online = true}) {
    _wireJellyfinConnectionUpdates(client);
    final compoundId = client.connection.id;
    final machineId = client.connection.serverMachineId;
    _jellyfinByCompoundId[compoundId] = client;
    _jellyfinHealthByCompoundId[compoundId] = online ? HealthStatus.online : HealthStatus.offline;
    _clients[machineId] = client;
    _activeJellyfinMachine[machineId] = compoundId;
    _serverStatus[machineId] = online;
  }

  @visibleForTesting
  void debugRegisterClientForTesting(MediaServerClient client, {bool online = true}) {
    _clients[client.serverId] = client;
    _serverStatus[client.serverId] = online;
    if (client is PlexClient) _plexScopeByServer[client.serverId] = client.profileScopeId;
  }

  /// Test-only IPTV registration (build v1.0.13, R4): mirrors
  /// [debugRegisterClientForTesting] and also files the client under
  /// its connection id, so [ensureIptvSearchIndexesSynced] can find it.
  @visibleForTesting
  void debugRegisterIptvClientForTesting(IptvClient client, {bool online = true}) {
    _iptvByConnectionId[client.connection.id] = client;
    _clients[client.serverId] = client;
    _serverStatus[client.serverId] = online;
  }

  /// Test-only read of the per-connection IPTV health map (1.6.25 Q-5):
  /// the map is what the filter-only rebind reads, so a health verdict
  /// that never lands here leaves the rebind reading stale.
  @visibleForTesting
  Map<String, HealthStatus> get iptvHealthByConnectionId => Map.unmodifiable(_iptvHealthByConnectionId);

  /// Resume-time due-check (build v1.0.13, R4.2): after the app was
  /// backgrounded, each bound IPTV client's catalog may be due for its
  /// interval sync — run the existing coalesced
  /// [IptvClient.ensureSearchIndexSynced] for each, which fetches only
  /// due types (0 requests when up-to-date) and yields when the
  /// background job is already syncing (D5). Fire-and-forget from the
  /// resume handler; the awaitable future is returned for tests.
  /// Deliberately NOT run at startup (the startup rule: the app opens
  /// from the local file) — only on a resume that follows a background
  /// trip.
  Future<void> ensureIptvSearchIndexesSynced() async {
    await Future.wait(
      _iptvByConnectionId.values.map(
        (client) => client.ensureSearchIndexSynced().catchError((Object e) {
          // A failed due-check must not throw into the resume handler
          // (or stop the other connections' checks) — the next bind /
          // manual refresh is the retry.
          appLogger.w('IPTV: resume sync failed for ${client.connection.id}', error: e);
        }),
      ),
    );
  }

  @visibleForTesting
  void debugMarkAuthErrorForTesting(ServerId serverId) {
    _serverStatus[serverId] = false;
    _refusedServers[serverId] = HealthStatus.authError;
    _emitStatus();
  }

  @visibleForTesting
  void debugMarkAccessDeniedForTesting(ServerId serverId) {
    _serverStatus[serverId] = false;
    _refusedServers[serverId] = HealthStatus.accessDenied;
    _emitStatus();
  }

  /// Re-publish the current status snapshot so tests can drive
  /// [statusStream]-reactive services after `debugRegister*ForTesting`.
  @visibleForTesting
  void debugEmitStatusForTesting() => _emitStatus();

  /// Mark every cached Plex server on [connection] as auth-rejected without
  /// requiring a live client. Startup auth failures happen before a client can
  /// exist, but the UI still needs a server id/name for the re-auth banner.
  ///
  /// A registration another profile left for one of these servers is dropped
  /// first: the marker makes the server visible to [profileId], and a health
  /// probe or reconnect would otherwise bring it back with that profile's
  /// token.
  void markPlexConnectionAuthError(PlexAccountConnection connection, {required String profileId}) {
    for (final server in connection.servers) {
      final id = server.clientIdentifier;
      if (isRegisteredForOtherProfile(ServerId(id), profileId: profileId)) {
        final stale = _forgetServer(id);
        if (stale != null) unawaited(_closeClientGracefully(stale));
      }
      _registerPlexServer(
        id,
        server,
        clientIdentifier: connection.clientIdentifier,
        accountId: connection.id,
        accountToken: connection.accountToken,
      );
      _serverStatus[id] = false;
      _refusedServers[id] = HealthStatus.authError;
    }
    _emitStatus();
  }

  String serverDisplayName(ServerId serverId) =>
      _clients[serverId]?.serverName ?? _plexServers[serverId]?.name ?? serverId;

  /// Backend-neutral "is this user an owner/admin on [serverId]?" probe used
  /// by UI gates that hide destructive admin entries (delete, edit metadata,
  /// match/unmatch). Returns:
  ///   - Plex: `PlexServer.owned` for the server (the matching profile-level
  ///     `plexAdmin` check stays at the call site so it can fold in
  ///     `ActiveProfileProvider`).
  ///   - Jellyfin: `JellyfinConnection.isAdministrator` captured at sign-in.
  ///   - Unknown server: `false`.
  bool isOwnerOrAdmin(ServerId serverId) {
    final client = _clients[serverId];
    if (client is PlexClient) {
      return _plexServers[serverId]?.owned == true;
    }
    if (client is JellyfinClient) {
      return client.connection.isAdministrator;
    }
    return false;
  }

  Map<String, MediaServerClient> get onlineClients {
    final result = <String, MediaServerClient>{};
    for (final serverId in onlineServerIds) {
      final client = _clients[serverId];
      if (client != null) {
        result[serverId] = client;
      }
    }
    return result;
  }

  /// [onlineClients] restricted to the active profile's visibility filter —
  /// what cross-server readers (hubs, search, push channels, shelves) fan out
  /// to, so a registration the profile does not own is never queried.
  Map<String, MediaServerClient> get visibleOnlineClients => {
    for (final entry in onlineClients.entries)
      if (isServerVisible(ServerId(entry.key))) entry.key: entry.value,
  };

  bool isServerOnline(ServerId serverId) => _serverStatus[serverId] ?? false;

  /// Check whether the active or exact scoped client for [serverId] is online.
  bool isClientOnline(ServerId serverId, {String? clientScopeId}) {
    if (clientScopeId != null && clientScopeId.isNotEmpty) {
      final client = getClientByScope(clientScopeId);
      if (client == null || client.serverId != serverId) return false;
      if (client is JellyfinClient) {
        return _jellyfinHealthByCompoundId[clientScopeId] == HealthStatus.online;
      }
    }
    return isServerOnline(serverId);
  }

  /// Creates and initializes a PlexClient for a given server
  ///
  /// Handles finding working connection, loading cached endpoint,
  /// creating config, and building client with failover support.
  Future<PlexClient> _createClientForServer({
    required PlexServer server,
    required String clientIdentifier,
    required PlexProfileScopeId profileScopeId,
  }) async {
    final serverId = server.clientIdentifier;
    final stopwatch = Stopwatch()..start();

    // Get storage and load cached endpoint for this server
    final storage = await StorageService.getInstance();
    final cachedEndpoint = storage.getServerEndpoint(ServerId(serverId));

    // The connection race already hits `/` on the winning endpoint — capture
    // `transcoderVideo` from that response so PlexClient.create can skip the
    // redundant warm-up probe.
    bool? observedTranscoderVideo;

    // Find best working connection, passing cached endpoint for fast-path
    final streamIterator = StreamIterator(
      server.findBestWorkingConnection(
        preferredUri: cachedEndpoint,
        clientIdentifier: clientIdentifier,
        onTranscoderCapability: (b) => observedTranscoderVideo = b,
      ),
    );

    if (!await streamIterator.moveNext()) {
      throw Exception('No working connection found');
    }

    final workingConnection = streamIterator.current;
    final baseUrl = workingConnection.uri;
    final firstConnectionMs = stopwatch.elapsedMilliseconds;

    // Create PlexClient with failover support
    final prioritizedEndpoints = server.prioritizedEndpointUrls(preferredFirst: baseUrl);
    final config = await PlexConfig.create(
      baseUrl: baseUrl,
      token: server.accessToken,
      clientIdentifier: clientIdentifier,
      languageCode: _currentPlexLanguageCode,
    );

    final client = await _plexClientFactory(
      config,
      serverId: ServerId(serverId),
      profileScopeId: profileScopeId,
      serverName: server.name,
      prioritizedEndpoints: prioritizedEndpoints,
      onEndpointChanged: (newUrl) async {
        appLogger.i('Endpoint changed for ${server.name} after failover: $newUrl');
        await _savePreferredEndpoint(ServerId(serverId), storage, newUrl, capturedServer: server);
        _syncRelayEscape(ServerId(serverId));
      },
      onAllEndpointsExhausted: () => _onServerEndpointsExhausted(ServerId(serverId)),
      seedTranscoderVideoSupport: observedTranscoderVideo,
    );
    final account = _plexAccountByServer[serverId];
    client
      ..plexAccountId = account?.id
      ..plexAccountToken = account?.token;

    // Save the initial endpoint (relay is refused — see _savePreferredEndpoint)
    await _savePreferredEndpoint(ServerId(serverId), storage, baseUrl, capturedServer: server);

    appLogger.i(
      'Connected ${server.name}',
      error: {
        'uri': baseUrl,
        'hadCachedEndpoint': cachedEndpoint != null,
        'firstConnectionMs': firstConnectionMs,
        'totalMs': stopwatch.elapsedMilliseconds,
      },
    );

    // Drain remaining stream values in background to apply better connections
    _drainOptimizationStream(streamIterator, client: client, server: server, storage: storage);

    return client;
  }

  /// Persist [url] as [serverId]'s preferred endpoint unless it is a relay.
  ///
  /// The preferred endpoint gets a deterministic head start at the next bind,
  /// so persisting a relay URL would pin future sessions to plex.tv's
  /// bandwidth-capped relay even after direct connectivity returns (#1974).
  /// The client may still *use* a relay endpoint — only persistence is
  /// refused; [_syncRelayEscape] owns getting off it. Classified against both
  /// the live registered server and the connect-time [capturedServer]: after
  /// a profile refresh rotates relay URIs only one of the two may still list
  /// the URL, and a URL absent from a server's connection list falls through
  /// to the custom-hostname classifier, which cannot recognize relays.
  Future<void> _savePreferredEndpoint(
    ServerId serverId,
    StorageService storage,
    String url, {
    PlexServer? capturedServer,
  }) async {
    bool isRelay(PlexServer? server) => server?.networkClassForUrl(url) == PlexNetworkClass.relay;
    if (isRelay(_plexServers[serverId]) || isRelay(capturedServer)) {
      appLogger.d('Refusing to persist relay endpoint as preferred for $serverId');
      return;
    }
    await storage.saveServerEndpoint(serverId, url);
  }

  /// Persists a new endpoint, rebuilds the failover list, and switches the
  /// client only while it is still the registered client for this server.
  Future<bool> _promoteEndpoint({
    required PlexClient client,
    required PlexServer server,
    required StorageService storage,
    required String newUrl,
  }) async {
    final serverId = ServerId(server.clientIdentifier);
    bool isCurrent() {
      final registered = _clients[serverId];
      return identical(_plexServers[serverId], server) && (registered == null || identical(registered, client));
    }

    if (!isCurrent()) return false;
    await _savePreferredEndpoint(serverId, storage, newUrl, capturedServer: server);
    if (!isCurrent()) return false;
    final newEndpoints = server.prioritizedEndpointUrls(preferredFirst: newUrl);
    await client.updateEndpointPreferences(newEndpoints, switchToFirst: true);
    final current = isCurrent();
    if (current) _syncRelayEscape(serverId);
    return current;
  }

  /// Continues draining the connection optimization stream in the background,
  /// switching the client to any better endpoint found.
  void _drainOptimizationStream(
    StreamIterator<PlexConnection> streamIterator, {
    required PlexClient client,
    required PlexServer server,
    required StorageService storage,
  }) {
    () async {
      try {
        while (await streamIterator.moveNext()) {
          final serverId = ServerId(server.clientIdentifier);
          final registered = _clients[serverId];
          if (!identical(_plexServers[serverId], server) || (registered != null && !identical(registered, client))) {
            appLogger.d('Stopping stale endpoint optimization for ${server.name}');
            break;
          }
          final connection = streamIterator.current;
          final newUrl = connection.uri;

          if (newUrl == client.config.baseUrl) {
            appLogger.d('Background optimization confirmed current endpoint for ${server.name}');
            continue;
          }

          appLogger.i(
            'Background optimization found better endpoint for ${server.name}',
            error: {'from': client.config.baseUrl, 'to': newUrl, 'type': connection.displayType},
          );

          await _promoteEndpoint(client: client, server: server, storage: storage, newUrl: newUrl);
        }
      } catch (e, stackTrace) {
        appLogger.w('Background connection optimization failed for ${server.name}', error: e, stackTrace: stackTrace);
      } finally {
        await streamIterator.cancel();
      }
    }();
  }

  void removeServer(ServerId serverId) {
    final jellyfinCompoundIds = _jellyfinByCompoundId.entries
        .where((entry) => entry.value.connection.serverMachineId == serverId)
        .map((entry) => entry.key)
        .toList();
    final iptvClient = _iptvByConnectionId.remove(serverId);
    _iptvHealthByConnectionId.remove(serverId);
    final activeClient = _forgetServer(serverId);
    if (jellyfinCompoundIds.isNotEmpty) {
      final closed = <JellyfinClient>{};
      for (final compoundId in jellyfinCompoundIds) {
        final client = _jellyfinByCompoundId.remove(compoundId);
        _jellyfinHealthByCompoundId.remove(compoundId);
        if (client != null && closed.add(client)) {
          unawaited(_closeClientGracefully(client));
        }
      }
    } else if (activeClient != null) {
      // Jellyfin's clients were all closed above.
      unawaited(_closeClientGracefully(activeClient));
    }
    if (iptvClient != null && !identical(iptvClient, activeClient)) {
      unawaited(_closeClientGracefully(iptvClient));
    }
    _emitStatus();
    appLogger.i('Removed server: $serverId');
  }

  /// Drop every registration keyed by [serverId], cancel its pending exhaustion
  /// retry, and return the client that was bound (the caller closes it). The
  /// single teardown for both removal paths, so they cannot drift apart again.
  /// The in-flight guards ([_activeOptimizations], [_endpointHealthChecks]) are
  /// deliberately left alone — they are owned by the futures that set them.
  MediaServerClient? _forgetServer(String serverId) {
    _reconnectDebounce.remove(serverId)?.cancel();
    _stopRelayEscape(serverId);
    final client = _clients.remove(serverId);
    _activeJellyfinMachine.remove(serverId);
    _plexServers.remove(serverId);
    _clientIdByServer.remove(serverId);
    _plexAccountByServer.remove(serverId);
    _plexScopeByServer.remove(serverId);
    _serverStatus.remove(serverId);
    _refusedServers.remove(serverId);
    return client;
  }

  /// Close [client], draining in-flight requests when it supports it. Callers
  /// that do not need to wait wrap the call in `unawaited(...)`.
  Future<void> _closeClientGracefully(
    MediaServerClient client, {
    Duration drainTimeout = const Duration(seconds: 2),
  }) async {
    if (client case final GracefullyCloseable graceful) {
      await graceful.closeGracefully(drainTimeout: drainTimeout);
    } else {
      client.close();
    }
  }

  /// Apply a freshly-fetched [PlexAccountConnection] to the manager,
  /// rotating per-server access tokens in place when possible.
  ///
  /// Used by [ActiveProfileBinder] on profile switch: after Plex hands us
  /// the new home-user-scoped per-server tokens, we swap the [PlexConfig]
  /// on existing healthy [PlexClient]s instead of tearing them down and
  /// reconnecting. Auth-error clients can also be reused because the failure
  /// was the old token; other offline servers fall through to the standard
  /// [_createClientForServer] path so they get a fresh handshake.
  ///
  /// Returns the [clientIdentifier]s that ended up actually bound (token
  /// reused or freshly connected). Failed servers are excluded so the
  /// caller's visibility filter doesn't surface unreachable servers.
  Future<Set<String>> refreshTokensForProfile(
    PlexAccountConnection connection, {
    required String profileId,
    Duration timeout = MediaServerTimeouts.perServerConnect,
  }) async {
    final accountId = connection.id;
    final epoch = _profileRefreshEpoch;
    final generation = (_profileRefreshGenerations[accountId] ?? 0) + 1;
    _profileRefreshGenerations[accountId] = generation;
    bool isStale() => epoch != _profileRefreshEpoch || _profileRefreshGenerations[accountId] != generation;
    if (connection.servers.isEmpty) {
      if (!isStale()) _profileRefreshGenerations.remove(accountId);
      return const {};
    }
    final bound = <String>{};
    final futures = connection.servers.map((server) async {
      final serverId = server.clientIdentifier;
      final profileScopeId = buildPlexProfileScopeId(serverId: ServerId(serverId), profileId: profileId);
      final existing = _clients[serverId];
      if (existing is PlexClient && ((_serverStatus[serverId] ?? false) || _refusedServers.containsKey(serverId))) {
        try {
          final applied = await existing.applyProfileUpdate(
            newToken: server.accessToken,
            newProfileScopeId: profileScopeId,
          );
          if (!applied || isStale() || !identical(_clients[serverId], existing)) return;

          _registerPlexServer(
            serverId,
            server,
            clientIdentifier: connection.clientIdentifier,
            accountId: connection.id,
            accountToken: connection.accountToken,
            scope: profileScopeId,
          );
          _refusedServers.remove(serverId);
          _serverStatus[serverId] = true;
          bound.add(serverId);
          _connectProgressController.add((serverId: serverId, online: true));
        } catch (e, stackTrace) {
          if (isStale() || !identical(_clients[serverId], existing)) return;
          appLogger.e('refreshTokensForProfile: failed to refresh ${server.name}', error: e, stackTrace: stackTrace);
          _serverStatus[serverId] = false;
          _markRefusal(serverId, e);
          _connectProgressController.add((serverId: serverId, online: false));
        }
        return;
      }

      // An offline client another profile left here still carries that
      // profile's token. Drop it now rather than keep it as the fallback
      // while this profile connects: if the connect fails, the server stays
      // registered for this profile, and a health probe must not find the
      // old client reachable and publish it as this profile's.
      if (existing is PlexClient && existing.profileScopeId != profileScopeId) {
        final stale = _forgetServer(serverId);
        if (stale != null) unawaited(_closeClientGracefully(stale));
      }
      _registerPlexServer(
        serverId,
        server,
        clientIdentifier: connection.clientIdentifier,
        accountId: connection.id,
        accountToken: connection.accountToken,
        scope: profileScopeId,
      );
      try {
        final client =
            await _createClientForServer(
              server: server,
              clientIdentifier: connection.clientIdentifier,
              profileScopeId: profileScopeId,
            ).timeoutReleasingLate(
              timeout,
              operation: 'connect to ${server.name}',
              // A connect that lands after the budget is not registered by
              // anyone; close it instead of leaking its sockets and its
              // background endpoint optimization.
              releaseLate: _closeClientGracefully,
            );
        if (isStale() || !identical(_plexServers[serverId], server)) {
          unawaited(_closeClientGracefully(client));
          return;
        }
        final oldClient = _clients[serverId];
        if (oldClient != null) unawaited(_closeClientGracefully(oldClient));
        _clients[serverId] = client;
        _serverStatus[serverId] = true;
        _refusedServers.remove(serverId);
        bound.add(serverId);
        _syncRelayEscape(ServerId(serverId));
        _connectProgressController.add((serverId: serverId, online: true));
      } catch (e, stackTrace) {
        if (isStale() || !identical(_plexServers[serverId], server)) return;
        appLogger.e('refreshTokensForProfile: failed to connect ${server.name}', error: e, stackTrace: stackTrace);
        _serverStatus[serverId] = false;
        _markRefusal(serverId, e);
        _connectProgressController.add((serverId: serverId, online: false));
      }
    });
    await Future.wait(futures);
    if (isStale()) return const {};
    _emitStatus();
    if (bound.isNotEmpty && _connectivitySubscription == null) {
      _startNetworkMonitoring();
    }
    _profileRefreshGenerations.remove(accountId);
    return bound;
  }

  /// Add a MediaBrowser server backed by an authenticated
  /// [JellyfinConnection]. Returns true on success.
  ///
  /// When a live client already exists for the same compound id and the
  /// connection is equivalent (see [canReuseJellyfinClient]), that client is
  /// reused instead of recreated — profile rebinds re-add unchanged
  /// connections routinely, and tearing the client down would abort its
  /// in-flight requests. A material change (dialect, token, deviceId, URL set)
  /// still replaces the client. This mirrors the Plex rebind path, where
  /// [refreshTokensForProfile] reuses the online client via an in-place
  /// token update.
  ///
  /// MediaBrowser clients use the shared endpoint-racing flow when multiple
  /// URLs are configured, then instantiate the client against the
  /// lowest-latency reachable URL.
  ///
  /// Two users on the same MediaBrowser server are tracked separately in
  /// [_jellyfinByCompoundId]; only one is "active" per machineId at a time.
  /// Adding the second user's connection doesn't close the first user's
  /// client (preserves any in-flight operations on the prior profile).
  Future<bool> addJellyfinConnection(JellyfinConnection connection) async {
    try {
      // Every close path detaches the client from [_jellyfinByCompoundId]
      // before closing it, so a client found here is never mid-close.
      final existing = _jellyfinByCompoundId[connection.id];
      if (existing != null && canReuseJellyfinClient(live: existing.connection, incoming: connection)) {
        return await _reuseJellyfinClient(existing);
      }

      var resolvedConnection = connection;
      var endpointSelectionValidated = false;
      if (connection.baseUrls.length > 1) {
        try {
          final endpoint = await JellyfinEndpointDiscovery(dialect: connection.dialect).raceEndpoints(
            connection.baseUrls,
            preferredUrl: connection.baseUrl,
            expectedMachineId: connection.serverMachineId,
            // Historic alternates are independent retry candidates, not one
            // atomic user-entered group. Reconcile each probe outcome below
            // instead of rejecting the whole stored connection.
            baseUrlsToValidate: const [],
          );
          resolvedConnection = connection.copyWith(
            baseUrl: endpoint.activeBaseUrl,
            baseUrls: endpoint.reconcilePreviouslyStoredBaseUrls(connection.baseUrls),
            serverName: endpoint.serverInfo.serverName,
          );
          endpointSelectionValidated = true;
        } catch (e, st) {
          appLogger.w(
            '${connection.dialect.productName} endpoint race failed; using only the stored active endpoint',
            error: e.runtimeType,
            stackTrace: st,
          );
          resolvedConnection = connection.copyWith(baseUrl: connection.baseUrl, baseUrls: [connection.baseUrl]);
        }
      }

      final exhaustedMachineId = resolvedConnection.serverMachineId;
      final exhaustedCompoundId = resolvedConnection.id;
      final client = await JellyfinClient.create(
        resolvedConnection,
        onAllEndpointsExhausted: () => _onJellyfinEndpointsExhausted(exhaustedMachineId, exhaustedCompoundId),
      );
      // Admin status can change server-side; re-broadcast and persist so
      // admin-gated UI survives app restarts without requiring re-auth.
      _wireJellyfinConnectionUpdates(
        client,
        baseUrlsForPersistence: endpointSelectionValidated ? null : connection.baseUrls,
      );
      if (endpointSelectionValidated &&
          (resolvedConnection.baseUrl != connection.baseUrl ||
              !listEquals(resolvedConnection.baseUrls, connection.baseUrls))) {
        try {
          await onJellyfinConnectionUpdated?.call(resolvedConnection);
        } catch (e, st) {
          // Persistence failure does not alter the already-reconciled
          // in-memory client.
          appLogger.w('Failed to persist reconciled Jellyfin endpoints', error: e.runtimeType, stackTrace: st);
        }
      }
      final compoundId = resolvedConnection.id;
      final machineId = resolvedConnection.serverMachineId;

      // Replace the prior client for this compound id — reaching here means
      // the connection materially changed (token refresh, URL-set edit); an
      // unchanged re-add was already handled by the reuse branch above.
      final oldClient = _jellyfinByCompoundId[compoundId];
      if (oldClient != null) unawaited(_closeClientGracefully(oldClient));
      _jellyfinByCompoundId[compoundId] = client;

      // Bind this user as the active client for its machine. A previously
      // active client for a *different* compound id stays alive in
      // [_jellyfinByCompoundId] so a future profile switch can re-bind it.
      _clients[machineId] = client;
      _activeJellyfinMachine[machineId] = compoundId;

      final health = await client.checkHealth();
      final healthy = health == HealthStatus.online;
      _jellyfinHealthByCompoundId[compoundId] = health;
      _applyHealth(ServerId(machineId), health);

      appLogger.i(
        'Added ${resolvedConnection.dialect.productName} server: '
        '${resolvedConnection.serverName}${healthy ? '' : ' (unhealthy)'}',
      );
      return healthy;
    } catch (e, stackTrace) {
      appLogger.e(
        'Failed to add ${connection.dialect.productName} server ${connection.serverName}',
        error: e,
        stackTrace: stackTrace,
      );
      return false;
    }
  }

  /// The bind catalog chain (1.2.6, catalog memory, item 3): the
  /// sequential warm-up, then the FTS seed + sync — one chain, never
  /// concurrent. A warm-up failure still reaches the sync (the seed is
  /// what makes search work when the memos are cold).
  Future<void> _bindIptvCatalogs(IptvClient client) async {
    try {
      await client.warmUpCatalogsSequentially();
    } catch (e) {
      appLogger.w('IPTV: bind warm-up chain failed, continuing to index sync', error: e);
    }
    await client.ensureSearchIndexSynced();
  }

  /// Drop a finished bind chain from [_iptvCatalogBindFutures] (1.2.9).
  /// The chain logs its own failures; a failure still ends the chain, so
  /// the wait only cares that it ended. Only removes the entry when it
  /// still holds THIS chain — a replace starts a newer bind for the same
  /// connection, and the older chain finishing must not drop it.
  /// Never throws.
  Future<void> _trackIptvCatalogBind(String connectionId, Future<void> bind) async {
    try {
      await bind;
    } catch (_) {
      // The chain logs its own failures; the marker only cares that it ended.
    }
    _iptvCatalogBindFutures.removeWhere((key, value) => key == connectionId && value == bind);
  }

  /// Completes when every IPTV catalog bind chain in flight RIGHT NOW
  /// has finished — success or failure. Returns immediately when no bind
  /// is in flight (no IPTV connections, or the binds already settled).
  /// The snapshot is deliberate: a bind that starts while waiting belongs
  /// to a later cycle (a profile switch or a connection change), not to
  /// the startup load this waits for. Never throws.
  Future<void> awaitIptvCatalogBinds() {
    final pending = _iptvCatalogBindFutures.values.toList();
    if (pending.isEmpty) return Future.value();
    return Future.wait(
      pending.map((future) => future.then<void>((_) {}, onError: (_) {})),
    ).then<void>((_) {});
  }

  /// Add an IPTV connection (M3U playlist or Xtream Codes account) backed
  /// by an [IptvClient]. Returns true when the health probe reports online.
  ///
  /// Unlike Jellyfin there is no endpoint race and no per-user compound id:
  /// the client's serverId IS the connection id, and construction is cheap
  /// and stateless (lazy in-memory catalog caches), so a re-add always
  /// replaces the live client instead of reusing it. Replacing is safe —
  /// the client holds no transcode session and never opens a stream itself.
  Future<bool> addIptvConnection(Connection connection) async {
    if (connection is! M3uConnection && connection is! XtreamConnection) {
      throw ArgumentError(
        'addIptvConnection requires an M3U or Xtream connection, got ${connection.runtimeType}',
      );
    }
    try {
      final oldClient = _iptvByConnectionId[connection.id];
      if (oldClient != null) {
        bool filterOnlyChange = false;
        try {
          oldClient.updateConnection(connection);
          filterOnlyChange = true;
        } on ArgumentError {
          // Data source changed — fall through to the full replace below.
        }
        if (filterOnlyChange) {
          // Filter-only (or display-only) change (build #17): the warm
          // catalogs stay — no re-warm, no health probe. The toggle
          // changed a filter, not the network; the connection was healthy
          // a second ago. The rebind notification still fires so the
          // tabs and the guide re-filter promptly, bypassing the pacer
          // cooldown. The last known health stands in for the probe.
          oldClient.notifyCatalogRefreshed(userInitiated: true);
          appLogger.i('Updated IPTV server filters: ${oldClient.serverName ?? connection.id}');
          return _iptvHealthByConnectionId[connection.id] == HealthStatus.online;
        }
      }
      if (oldClient != null) unawaited(_closeClientGracefully(oldClient));
      final client = IptvClient.forConnection(connection);
      // Build #21: a health probe requested while a search is in flight is
      // deferred, not dropped — the client calls this once, coalesced, when
      // the search ends, so the probe costs one request for however many
      // triggers fired mid-search.
      client.onDeferredHealthProbe = (c) {
        unawaited(_probeIptvHealth(connection.id, c));
      };
      _iptvByConnectionId[connection.id] = client;
      _clients[connection.id] = client;

      // 1.6.30 (P0.9/F8, Q-3): start connectivity monitoring from the
      // IPTV bind. An IPTV-only profile whose server is down at launch
      // otherwise never recovers except by backgrounding and
      // re-opening the app — monitoring only started when a server
      // was online. Self-guards against double-start, so profiles
      // with a server online are unchanged.
      _startNetworkMonitoring();

      // Build #23: a replace is a data-source change (new server URL /
      // credentials — the filter-only path returned early above), so the
      // old source's cached catalog must not serve the new client. Clear
      // the disk + index for this connection and await it, so the new
      // client starts cold and the background sync fetches the new
      // source. (A first bind has no old client, so nothing is cleared
      // — the previous session's cache is valid for the same URL.)
      if (oldClient != null) {
        await client.clearCatalogForNewDataSource();
      }

      // 1.2.6 (catalog memory, item 3): the bind work is SERIALIZED
      // and deferred — live warms first, then the first frame, then
      // VOD/series (skipped when RSS is already high), then the FTS
      // seed + sync. The old shape fired the three warm-ups + the
      // seed concurrently at startup (four isolates, whole-body
      // copies), spiking RSS ~279MB at Trex scale (M2 probe). One
      // fire-and-forget chain now; binding still never waits for the
      // 46k/199k/55k-row loads. M3U connections return immediately
      // from the warm-ups and the sync (no VOD/series catalog to
      // index). Started BEFORE the health probe so the probe's round
      // trip doesn't delay the warm-up.
      //
      // 1.2.9 (auto-dump): the chain is still fire-and-forget for the
      // bind, but its future is tracked so the good-start marker can
      // wait for the Trex load to actually end.
      final bindFuture = _bindIptvCatalogs(client);
      _iptvCatalogBindFutures[connection.id] = bindFuture;
      unawaited(_trackIptvCatalogBind(connection.id, bindFuture));

      final health = await client.checkHealth();
      final healthy = health == HealthStatus.online;
      _iptvHealthByConnectionId[connection.id] = health;
      _applyHealth(ServerId(connection.id), health);

      // A replacement (filter toggle, edit save) must tell the library
      // tabs and the guide to reload (build #13): the rebind swaps the
      // client underneath them, but nothing else fires — the library
      // epoch only bumps on server pushes and the guide only reloads
      // when the server-id set changes — so without this the toggled
      // categories stay visible until a restart. A first bind needs no
      // notification: the status emission drives the initial load.
      // The rebind is the user's own action (build #14): the refresh
      // bypasses the pacer cooldown so the toggle shows promptly.
      if (oldClient != null) client.notifyCatalogRefreshed(userInitiated: true);

      appLogger.i(
        'Added IPTV server: ${client.serverName ?? connection.id}${healthy ? '' : ' (unhealthy)'}',
      );
      return healthy;
    } catch (e, stackTrace) {
      // 1.6.30 (P0.17/F5): a throwing probe must still leave a health
      // verdict in the map — the client is registered in `_clients`
      // and the filter-only path reads this map, so a missing entry
      // (`null == online` is false) would report the server offline
      // for a merely-unknown probe outcome. Offline is the honest
      // verdict for a probe that never answered. Only when the client
      // was actually registered (a non-IPTV connection rejected at
      // the top never reaches here, and must not gain a map entry).
      if (_iptvByConnectionId.containsKey(connection.id)) {
        _iptvHealthByConnectionId[connection.id] = HealthStatus.offline;
      }
      appLogger.e('Failed to add IPTV server ${connection.displayName}', error: e, stackTrace: stackTrace);
      return false;
    }
  }

  /// Whether the live client bound to [live] can serve [incoming] without
  /// being recreated. Recreation is required when a field baked into the
  /// client at construction time changes:
  /// - `dialect` controls route and capability behavior;
  /// - `accessToken` / `deviceId` are embedded in the auth headers when the
  ///   HTTP client is built;
  /// - `baseUrls` fixes the failover candidate set. Compared as a set: both
  ///   the client and the add-path endpoint race reorder the list as
  ///   endpoints are promoted, so ordering drifts on an unchanged server.
  ///
  /// Everything else is deliberately ignored: the active `baseUrl` drifts as
  /// the client rotates endpoints, `isAdministrator` self-refreshes on health
  /// checks, and the remaining fields are display metadata. `userId` and
  /// `serverMachineId` equality is implied by the compound-id lookup that
  /// precedes this check.
  @visibleForTesting
  static bool canReuseJellyfinClient({required JellyfinConnection live, required JellyfinConnection incoming}) {
    return live.dialect == incoming.dialect &&
        live.accessToken == incoming.accessToken &&
        live.deviceId == incoming.deviceId &&
        setEquals(live.baseUrls.toSet(), incoming.baseUrls.toSet());
  }

  /// Re-add of an unchanged connection: keep the live client (preserving its
  /// in-flight requests and settled endpoint choice), re-bind it as the
  /// machine's active user, and run a fresh health probe so callers still
  /// get a current result. Skips the endpoint race ([JellyfinClient] has
  /// per-request failover plus exhaustion-triggered reconnect), the
  /// connection-update wiring (already attached when the client was first
  /// added), and the connection persist (the client persists its own
  /// endpoint rotations).
  Future<bool> _reuseJellyfinClient(JellyfinClient client) async {
    final compoundId = client.connection.id;
    final machineId = client.connection.serverMachineId;
    final rebound = !_isActiveJellyfin(machineId, compoundId);
    _clients[machineId] = client;
    _activeJellyfinMachine[machineId] = compoundId;

    final health = await client.checkHealth();
    _jellyfinHealthByCompoundId[compoundId] = health;
    if (!_isActiveJellyfin(machineId, compoundId)) {
      // A concurrent remove/re-add won while the probe was in flight.
      appLogger.d('Ignoring stale Jellyfin reuse result for ${client.connection.serverName}');
      return health == HealthStatus.online;
    }
    _applyHealth(ServerId(machineId), health);
    if (rebound) {
      // The machine's active user changed even if its online status didn't;
      // client-map consumers need to observe the swap.
      _emitStatus();
    }
    final healthy = health == HealthStatus.online;
    appLogger.i(
      'Reusing existing Jellyfin client for ${client.connection.serverName}'
      '${healthy ? '' : ' (unhealthy)'} (connection unchanged)',
    );
    return healthy;
  }

  void _wireJellyfinConnectionUpdates(JellyfinClient client, {List<String>? baseUrlsForPersistence}) {
    client.onConnectionUpdated = (updated) async {
      if (_jellyfinByCompoundId[updated.id] != client) {
        appLogger.d('Ignoring stale Jellyfin connection update for ${updated.serverName}');
        return;
      }
      final persist = onJellyfinConnectionUpdated;
      if (persist != null) {
        try {
          final connectionToPersist = baseUrlsForPersistence == null
              ? updated
              : updated.copyWith(baseUrls: baseUrlsForPersistence);
          await Future.sync(() => persist(connectionToPersist));
        } catch (e, st) {
          appLogger.w('Failed to persist Jellyfin connection update', error: e, stackTrace: st);
        }
      }
      _emitStatus();
    };
  }

  /// Look up a tracked Jellyfin client by its compound id
  /// (`{serverMachineId}/{userId}`). Returns `null` if no Jellyfin
  /// connection with that id has been added. Useful for callers that need
  /// the *specific* user's client, not whichever is currently active for
  /// the machine.
  JellyfinClient? getJellyfinClientByCompoundId(String compoundId) => _jellyfinByCompoundId[compoundId];

  /// Tear down a specific Jellyfin user's client. If it was the active one
  /// for its machine, the machine slot is cleared.
  void removeJellyfinConnection(JellyfinConnection connection) {
    final compoundId = connection.id;
    final machineId = connection.serverMachineId;
    final client = _jellyfinByCompoundId.remove(compoundId);
    _jellyfinHealthByCompoundId.remove(compoundId);
    if (client != null) unawaited(_closeClientGracefully(client));
    if (_isActiveJellyfin(machineId, compoundId)) {
      _forgetServer(machineId);
      _emitStatus();
    }
  }

  /// Look up a tracked IPTV client by its connection id. Returns `null`
  /// if no IPTV connection with that id has been added.
  IptvClient? getIptvClientByConnectionId(String connectionId) => _iptvByConnectionId[connectionId];

  /// Tear down a specific IPTV connection's client. The client's serverId
  /// is the connection id, so removing it also clears the shared slot.
  void removeIptvConnection(Connection connection) {
    final id = connection.id;
    final client = _iptvByConnectionId.remove(id);
    _iptvHealthByConnectionId.remove(id);
    if (client != null) unawaited(_closeClientGracefully(client));
    if (identical(_clients[id], client)) {
      _forgetServer(id);
      _emitStatus();
    }
  }

  /// Update server status (used for health monitoring).
  ///
  /// Clears the auth-error flag — callers that observed an auth failure
  /// should use [_applyHealth] instead.
  void updateServerStatus(ServerId serverId, bool isOnline) =>
      _applyHealth(serverId, isOnline ? HealthStatus.online : HealthStatus.offline);

  /// Apply a health-probe outcome to both online state and auth-error
  /// tracking. Used by the manager's own health checks; external callers
  /// without an auth-distinct signal should use [updateServerStatus].
  void _applyHealth(ServerId serverId, HealthStatus status) {
    final isOnline = status == HealthStatus.online;
    final refusal = status == HealthStatus.authError || status == HealthStatus.accessDenied ? status : null;
    final prevOnline = _serverStatus[serverId];
    final prevRefusal = _refusedServers[serverId];

    _serverStatus[serverId] = isOnline;
    if (refusal != null) {
      _refusedServers[serverId] = refusal;
    } else {
      _refusedServers.remove(serverId);
    }

    final changed = prevOnline != isOnline || prevRefusal != refusal;
    if (changed) {
      _emitStatus();
      switch (refusal) {
        case HealthStatus.authError:
          appLogger.w('Server $serverId auth rejected — token expired or revoked');
        case HealthStatus.accessDenied:
          appLogger.w('Server $serverId refused this account (HTTP 403)');
        case _:
          appLogger.d('Server $serverId status changed to: $isOnline');
      }
    }

    // The offline verdict rests on connectivity changes re-probing every
    // server, so monitoring must run whenever a server is online — including
    // one that came online through a reconnect or health probe after a
    // session that started with everything unreachable (#2505).
    if (isOnline && _connectivitySubscription == null && _clients.containsKey(serverId)) {
      _startNetworkMonitoring();
    }
  }

  /// Record the refusal a failed connect or token rotation carried, if any.
  /// Any other failure leaves the server's refusal state alone.
  void _markRefusal(String serverId, Object error) {
    final refusal = _refusalFor(error);
    if (refusal != null) _refusedServers[serverId] = refusal;
  }

  /// Test connection health for all servers. The probe is backend-defined:
  /// Plex hits `/identity`; MediaBrowser uses the dialect's current-user route.
  /// Both are auth-required so a revoked token is reported as offline.
  Future<void> checkServerHealth() async {
    // Coalesce concurrent calls — return the in-flight future if one exists
    if (_activeHealthCheck != null) return _activeHealthCheck!;

    _activeHealthCheck = _doCheckServerHealth();
    try {
      await _activeHealthCheck;
    } finally {
      _activeHealthCheck = null;
    }
  }

  Future<void> _doCheckServerHealth() async {
    appLogger.d('Checking health for ${_clients.length} servers');

    final healthChecks = _clients.entries.map((entry) async {
      final serverId = entry.key;
      final client = entry.value;
      final expectedJellyfinCompoundId = client is JellyfinClient ? client.connection.id : null;

      final status = await client.checkHealth();
      if (client is JellyfinClient) {
        final compoundId = expectedJellyfinCompoundId ?? client.connection.id;
        _jellyfinHealthByCompoundId[compoundId] = status;
        if (!_isActiveJellyfin(serverId, compoundId)) {
          appLogger.d('Ignoring stale Jellyfin health result for ${client.connection.serverName}');
          return;
        }
      }
      // A profile switch or reconnect can replace (or remove) the client
      // while its probe is in flight; the old client's verdict says nothing
      // about the new one, which may run under a different token.
      if (!identical(_clients[serverId], client)) {
        appLogger.d('Ignoring stale health result for $serverId');
        return;
      }
      // 1.6.25 Q-5: the bind and the deferred probe both file the
      // verdict here, but this path never did — so a health flip the
      // manager itself measured never reached the map the filter-only
      // rebind reads, and the rebind kept answering from stale state.
      if (client is IptvClient) {
        _iptvHealthByConnectionId[serverId] = status;
      }
      // 1.6.58 F3: the endpoint just answered — record it, so a race
      // minutes later can skip re-probing a proven-alive endpoint
      // instead of re-running the 54-probe lockstep of #49. Only Plex
      // clients race endpoints; only a current (non-stale) verdict
      // counts, so this sits behind the stale guard above.
      if (client is PlexClient && status == HealthStatus.online) {
        _lastEndpointAnsweredAt[serverId] = clock.now();
      }
      _applyHealth(ServerId(serverId), status);
      if (status != HealthStatus.online) {
        appLogger.w('Server $serverId health check failed: ${status.name}');
      }
    });

    await Future.wait(healthChecks);
  }

  /// Start monitoring network connectivity for all servers
  void _startNetworkMonitoring() {
    if (_connectivitySubscription != null) {
      appLogger.d('Network monitoring already active');
      return;
    }

    appLogger.i('Starting network monitoring for all servers');
    try {
      _connectivitySubscription = _connectivityChanges().listen(
        (results) {
          final status = results.isNotEmpty ? results.first : ConnectivityResult.none;

          // `none` re-probes like any other change instead of pausing: it means
          // "no internet-capable adapter", not "no route to the server". The
          // health check drops servers that really became unreachable (the
          // offline verdict rests on exactly that) and keeps loopback or
          // LAN-without-WAN servers online (#2505).
          // Debounce rapid connectivity events (e.g. WiFi flapping) into a single trigger
          _connectivityDebounce?.cancel();
          _connectivityDebounce = Timer(_connectivityDebounceDuration, () async {
            _connectivityDebounce = null;

            appLogger.d(
              'Connectivity change detected, re-optimizing all servers',
              error: {
                'status': status.name,
                'interfaces': results.map((r) => r.name).toList(),
                'serverCount': _plexServers.length,
              },
            );

            // 1.6.58 F3: health first — the probe records which endpoints
            // just answered, so the re-optimization below can skip racing
            // a proven-alive endpoint instead of re-running the race on
            // a stale picture. The F6 callback in main.dart already
            // orders health first; this is the same order here.
            await checkServerHealth();
            _reoptimizeAllServers(reason: 'connectivity:${status.name}');
          });
        },
        onError: (error, stackTrace) {
          appLogger.w('Connectivity listener error', error: error, stackTrace: stackTrace);
        },
      );
    } catch (e) {
      appLogger.w('Connectivity monitoring unavailable', error: e);
    }
  }

  /// Stop monitoring network connectivity
  void _stopNetworkMonitoring() {
    _connectivitySubscription?.cancel();
    _connectivitySubscription = null;
    _connectivityDebounce?.cancel();
    _connectivityDebounce = null;
    appLogger.i('Stopped network monitoring');
  }

  /// Run [taskBuilder] as the single in-flight optimize/reconnect task for
  /// [serverId] — the sole owner of the [_activeOptimizations] invariant.
  ///
  /// While an entry exists the builder is never invoked and a completed future
  /// is returned, so a caller awaiting a batch never waits on work it did not
  /// start. The registered future always clears its own entry. [timeout] bounds
  /// the task, logging `<timeoutLabel> timed out for <serverId>` when it fires.
  Future<void> _runServerTask(
    String serverId,
    Future<void> Function() taskBuilder, {
    Duration? timeout,
    String? timeoutLabel,
  }) {
    if (_activeOptimizations.containsKey(serverId)) return Future<void>.value();

    var task = taskBuilder();
    if (timeout != null) {
      task = task.timeout(timeout, onTimeout: () => appLogger.d('$timeoutLabel timed out for $serverId'));
    }
    // Must not *return* the removed entry — whenComplete would then await this very future.
    final registered = task.whenComplete(() {
      _activeOptimizations.remove(serverId);
    });
    _activeOptimizations[serverId] = registered;
    return registered;
  }

  /// Re-optimize all connected servers and attempt reconnection for offline ones
  void _reoptimizeAllServers({required String reason}) {
    // 1.6.58 F2: one server pass per resume window — a resume fires ~8
    // triggers at once, and each one re-racing all endpoints is what
    // starved the platform thread in #49. The health check still runs
    // on every trigger (see the connectivity handler).
    if (!claimServerPass(reason)) return;
    for (final entry in _plexServers.entries) {
      final serverId = entry.key;
      final server = entry.value;

      // Skip if optimization/reconnection already running for this server
      if (_activeOptimizations.containsKey(serverId)) {
        appLogger.d('Optimization already running for ${server.name}, skipping', error: {'reason': reason});
        continue;
      }

      // Online servers get their endpoints re-raced; offline ones a full reconnect.
      unawaited(
        _runServerTask(
          serverId,
          () => isServerOnline(ServerId(serverId))
              ? _reoptimizeServer(serverId: ServerId(serverId), server: server, reason: reason)
              : _reconnectServer(ServerId(serverId), server),
        ),
      );
    }

    // Jellyfin re-probes offline servers here. Online clients keep their current
    // endpoint and can still fail over per request through JellyfinClient.
    for (final entry in _activeJellyfinMachine.entries) {
      final serverId = entry.key;
      if (isServerOnline(ServerId(serverId))) continue;

      final client = _jellyfinByCompoundId[entry.value];
      if (client == null) continue;

      unawaited(_runServerTask(serverId, () => _reconnectJellyfinServer(serverId, client)));
    }
  }

  /// 1.6.58 F2: claim the one server pass for this resume window. Returns
  /// true when no pass ran inside [_resumeServerPassWindow] (and records
  /// this one); false when a pass already ran — the caller skips its race
  /// and lets the health check carry the trigger.
  bool claimServerPass(String reason) {
    final last = _lastServerPassAt;
    if (last != null) {
      final since = clock.now().difference(last);
      if (since < _resumeServerPassWindow) {
        appLogger.d(
          'Skipping server pass: one already ran ${since.inSeconds}s ago',
          error: {'reason': reason},
        );
        return false;
      }
    }
    _lastServerPassAt = clock.now();
    return true;
  }

  @visibleForTesting
  void debugResetServerPassForTesting() {
    _lastServerPassAt = null;
    _lastEndpointAnsweredAt.clear();
  }

  /// 1.6.58 F3: when [serverId]'s endpoint last answered a health probe.
  @visibleForTesting
  DateTime? debugLastEndpointAnsweredForTesting(ServerId serverId) => _lastEndpointAnsweredAt[serverId.value];

  /// Re-optimize connection for a specific server.
  ///
  /// Today this only runs against Plex servers — the connection-racing logic
  /// is built around [PlexServer.findBestWorkingConnection]. Non-Plex
  /// clients short-circuit until a backend-agnostic equivalent lands.
  Future<void> _reoptimizeServer({
    required ServerId serverId,
    required PlexServer server,
    required String reason,
  }) async {
    final storage = await StorageService.getInstance();
    final raw = _clients[serverId];
    final client = raw is PlexClient ? raw : null;
    if (raw != null && client == null) {
      // Non-Plex client registered for this serverId — no Plex-style optimizer to run.
      return;
    }
    final cachedEndpoint = storage.getServerEndpoint(serverId);

    // 1.6.58 F3: the active endpoint answered a health probe within the
    // last 10 minutes — re-racing it now is pure waste (the #49 resume
    // ran the full 54-endpoint race minutes after the same endpoints
    // answered). Skip the race; the endpoint is proven alive, and a
    // genuinely dead one (no recent answer) still races.
    final answeredAt = _lastEndpointAnsweredAt[serverId.value];
    if (answeredAt != null && clock.now().difference(answeredAt) < _endpointAnsweredWindow) {
      appLogger.d(
        'Skipping endpoint race for ${server.name}: active endpoint answered '
        '${clock.now().difference(answeredAt).inSeconds}s ago',
        error: {'reason': reason},
      );
      return;
    }

    try {
      appLogger.d('Starting connection optimization for ${server.name}', error: {'reason': reason});

      await for (final connection in server.findBestWorkingConnection(
        preferredUri: cachedEndpoint,
        clientIdentifier: _resolveClientIdentifier(serverId),
      )) {
        final newUrl = connection.uri;

        // Check if this is actually a better connection than current
        if (client != null && client.config.baseUrl == newUrl) {
          appLogger.d('Already using optimal endpoint for ${server.name}: $newUrl');
          continue;
        }

        if (client != null) {
          final promoted = await _promoteEndpoint(client: client, server: server, storage: storage, newUrl: newUrl);
          if (!promoted) return;
          appLogger.i('Switched ${server.name} to better endpoint: $newUrl', error: {'type': connection.displayType});
        } else {
          if (_plexServers[serverId] != server) return;
          await _savePreferredEndpoint(serverId, storage, newUrl, capturedServer: server);
          if (_plexServers[serverId] != server) return;
          appLogger.i('Updated optimal endpoint for ${server.name}: $newUrl', error: {'type': connection.displayType});
        }
      }
    } catch (e, stackTrace) {
      appLogger.w('Connection optimization failed for ${server.name}', error: e, stackTrace: stackTrace);
    }
  }

  /// Whether [serverId]'s registered client is currently talking to a Plex
  /// relay endpoint.
  bool _isOnRelay(ServerId serverId) {
    final client = _clients[serverId];
    final server = _plexServers[serverId];
    return client is PlexClient &&
        server != null &&
        server.networkClassForUrl(client.config.baseUrl) == PlexNetworkClass.relay;
  }

  /// Re-race endpoints for every online Plex server whose active endpoint is
  /// remote or relay while the server also publishes a local connection.
  ///
  /// The failover cascade can walk a LAN session onto the remote endpoint
  /// (a dead pooled socket after a device sleep looks like a dead endpoint),
  /// and the only automatic way back is a connectivity event — which a
  /// same-interface sleep/wake never produces. Called from the app's resume
  /// probe (#2056). Servers already where the selector would put them are
  /// skipped, so a genuinely off-LAN session costs nothing here.
  Future<void> reoptimizeDemotedServers({required String reason}) {
    // 1.6.58 F2: one server pass per resume window — the resume probe and
    // the connectivity handler both land here, and each one re-racing is
    // the #49 pile-up. The health check already ran (see main.dart's
    // resume probe, which orders health first).
    if (!claimServerPass(reason)) return Future.value();
    final futures = <Future<void>>[];
    for (final entry in _plexServers.entries) {
      final serverId = ServerId(entry.key);
      final server = entry.value;
      final client = _clients[serverId];
      if (client is! PlexClient || !isServerOnline(serverId)) continue;
      if (_activeOptimizations.containsKey(serverId)) continue;
      final activeClass = server.networkClassForUrl(client.config.baseUrl);
      if (activeClass != PlexNetworkClass.remote && activeClass != PlexNetworkClass.relay) continue;
      if (!server.connections.any((c) => c.local && !c.relay)) continue;

      appLogger.i(
        'Re-optimizing ${server.name}: on ${activeClass.name} endpoint while a local one is published',
        error: {'reason': reason},
      );
      futures.add(
        _runServerTask(serverId, () => _reoptimizeServer(serverId: serverId, server: server, reason: reason)),
      );
    }
    return Future.wait(futures);
  }

  /// Reconcile the relay-escape prober with [serverId]'s current endpoint.
  ///
  /// A session can land on relay legitimately (direct connectivity was down
  /// at connect time) or transiently (a failover walked onto it). plex.tv
  /// caps relay bandwidth, and the only other re-optimization trigger is a
  /// connectivity event — which never fires on a stable network — so a relay
  /// session would otherwise stay capped until restart. While the active
  /// endpoint classifies as relay, re-race the candidates on a bounded
  /// backoff; the phase-2 selector prefers any working direct endpoint, so
  /// the first successful direct probe promotes away and stops the prober.
  void _syncRelayEscape(ServerId serverId) {
    if (!_isOnRelay(serverId)) {
      _stopRelayEscape(serverId);
      return;
    }
    if (_relayEscapeTimers.containsKey(serverId)) return;
    final attempt = _relayEscapeAttempts[serverId] ?? 0;
    final delay = _relayEscapeDelay(attempt);
    appLogger.i(
      'Connected via relay, scheduling direct-endpoint re-probe',
      error: {'serverId': serverId, 'attempt': attempt, 'delaySeconds': delay.inSeconds},
    );
    _relayEscapeTimers[serverId] = Timer(delay, () {
      _relayEscapeTimers.remove(serverId);
      unawaited(_runRelayEscape(serverId));
    });
  }

  void _stopRelayEscape(String serverId) {
    _relayEscapeTimers.remove(serverId)?.cancel();
    _relayEscapeAttempts.remove(serverId);
  }

  /// 30s, 60s, then every 120s — a returning direct endpoint is picked up
  /// quickly without re-racing a genuinely relay-only server forever at a
  /// tight cadence.
  Duration _relayEscapeDelay(int attempt) => _relayEscapeBaseDelay * (1 << attempt.clamp(0, 2));

  /// Whether a relay-escape re-probe is scheduled for [serverId].
  @visibleForTesting
  bool debugHasPendingRelayEscapeForTesting(ServerId serverId) => _relayEscapeTimers.containsKey(serverId);

  /// Fire [serverId]'s pending relay-escape probe immediately instead of
  /// waiting out its backoff — timers armed during a real-async bind are
  /// unreachable from a test's fakeAsync zone.
  @visibleForTesting
  Future<void> debugFireRelayEscapeForTesting(ServerId serverId) {
    _relayEscapeTimers.remove(serverId)?.cancel();
    return _runRelayEscape(serverId);
  }

  Future<void> _runRelayEscape(ServerId serverId) async {
    final server = _plexServers[serverId];
    if (server == null || !_isOnRelay(serverId) || !isServerOnline(serverId)) {
      // Gone, promoted away, or offline (the reconnect path owns offline
      // servers and re-syncs on success).
      _stopRelayEscape(serverId);
      return;
    }
    _relayEscapeAttempts[serverId] = (_relayEscapeAttempts[serverId] ?? 0) + 1;
    await _runServerTask(serverId, () => _reoptimizeServer(serverId: serverId, server: server, reason: 'relay-escape'));
    // Still on relay (or the optimize slot was busy): keep probing.
    _syncRelayEscape(serverId);
  }

  /// Attempt full reconnection for a single offline server
  Future<void> _reconnectServer(ServerId serverId, PlexServer server) async {
    final clientId = _resolveClientIdentifier(serverId);
    if (clientId == null) {
      appLogger.w('Cannot reconnect ${server.name}: no client identifier cached');
      return;
    }
    final profileScopeId = _plexScopeByServer[serverId];
    if (profileScopeId == null) {
      appLogger.w('Cannot reconnect ${server.name}: no Plex profile scope cached');
      return;
    }

    try {
      appLogger.d('Attempting reconnection for ${server.name}');
      final client = await _createClientForServer(
        server: server,
        clientIdentifier: clientId,
        profileScopeId: profileScopeId,
      );
      if (!identical(_plexServers[serverId], server) ||
          _resolveClientIdentifier(serverId) != clientId ||
          _plexScopeByServer[serverId] != profileScopeId) {
        unawaited(_closeClientGracefully(client));
        appLogger.d('Ignoring stale reconnection result for ${server.name}');
        return;
      }

      final oldClient = _clients[serverId];
      if (oldClient != null) unawaited(_closeClientGracefully(oldClient));
      _clients[serverId] = client;
      _syncRelayEscape(serverId);
      updateServerStatus(serverId, true);
      appLogger.i('Successfully reconnected to ${server.name}');
    } catch (e) {
      appLogger.d('Reconnection failed for ${server.name}: $e');
      // Leave status as offline — will retry on next trigger. The endpoints
      // just tried are from the last bind, and a server that restarted can
      // come back on a new LAN address or remote-access port (#2616).
      if (identical(_plexServers[serverId], server)) await _refreshPlexServerList(serverId);
    }
  }

  /// Run [plexServerListRefresher] for the account that owns [serverId],
  /// joining a call already in flight and skipping one started less than
  /// [_plexServerListRefreshInterval] ago. Never completes with an error.
  Future<void> _refreshPlexServerList(ServerId serverId) {
    final refresher = plexServerListRefresher;
    final accountId = _plexAccountByServer[serverId]?.id;
    if (refresher == null || accountId == null) return Future<void>.value();
    final inFlight = _plexServerListRefreshes[accountId];
    if (inFlight != null) return inFlight;
    final now = clock.now();
    final startedAt = _plexServerListRefreshStartedAt[accountId];
    if (startedAt != null && now.difference(startedAt) < _plexServerListRefreshInterval) {
      return Future<void>.value();
    }
    _plexServerListRefreshStartedAt[accountId] = now;
    final refresh = Future<void>.sync(() => refresher(accountId))
        .catchError((Object error, StackTrace stackTrace) {
          appLogger.w('Plex server list refresh failed for $serverId', error: error, stackTrace: stackTrace);
        })
        // Must not *return* the removed entry — whenComplete would then await this very future.
        .whenComplete(() {
          _plexServerListRefreshes.remove(accountId);
        });
    _plexServerListRefreshes[accountId] = refresh;
    return refresh;
  }

  /// Attempt reconnection for a single offline MediaBrowser server.
  ///
  /// Reuse the existing [JellyfinClient], whose request-level failover owns its
  /// endpoint set, and perform an authenticated health round-trip. On success,
  /// flip the machine slot back to online so MediaServer-aware UI un-greys the
  /// entry.
  Future<void> _reconnectJellyfinServer(String machineId, JellyfinClient client) async {
    final expectedCompoundId = client.connection.id;
    try {
      appLogger.d(
        'Attempting reconnection for ${client.connection.dialect.productName} server '
        '${client.connection.serverName}',
      );
      final status = await client.checkHealth();
      _jellyfinHealthByCompoundId[expectedCompoundId] = status;
      if (!_isActiveJellyfin(machineId, expectedCompoundId)) {
        appLogger.d('Ignoring stale Jellyfin reconnection result for ${client.connection.serverName}');
        return;
      }
      _applyHealth(ServerId(machineId), status);
      if (status == HealthStatus.online) {
        appLogger.i('Successfully reconnected to ${client.connection.serverName}');
      } else {
        appLogger.d('Reconnection probe for ${client.connection.serverName} returned ${status.name}');
      }
    } catch (e) {
      appLogger.d('Reconnection failed for ${client.connection.serverName}: $e');
      // Leave status as offline — will retry on next trigger
    }
  }

  /// Attempt reconnection for a single offline IPTV connection (build #21).
  ///
  /// Mirrors [_reconnectJellyfinServer]: run the authenticated health probe
  /// ([IptvClient.checkHealth] hits player_api.php with no action) and apply
  /// the verdict, ignoring a stale result if the client was replaced while
  /// the probe was in flight. On success the connection flips back online
  /// so the library tabs and guide reload. Without this branch a flipped
  /// Trex stayed offline until a manual reconnect or resume; the resume
  /// path calls [reconnectOfflineServers], so Trex now recovers on its own.
  Future<void> _reconnectIptvServer(String connectionId, IptvClient client) async {
    try {
      appLogger.d('Attempting reconnection for IPTV server ${client.serverName ?? connectionId}');
      await _probeIptvHealth(connectionId, client);
      final status = _iptvHealthByConnectionId[connectionId];
      if (status == HealthStatus.online) {
        appLogger.i('Successfully reconnected to ${client.serverName ?? connectionId}');
      } else {
        appLogger.d('Reconnection probe for ${client.serverName ?? connectionId} returned ${status?.name}');
      }
    } catch (e) {
      appLogger.d('Reconnection failed for ${client.serverName ?? connectionId}: $e');
      // Leave status as offline — will retry on next trigger.
    }
  }

  /// Cancel every IPTV search currently in flight on every connection
  /// (build #21, close-after-use — the owner: "should the connection have a
  /// close function so it stops talking after?"). Each client aborts its
  /// in-flight sections' controllers, which hard-cancels their requests
  /// (the sockets close) so no further panel traffic is generated for a
  /// search the user has walked away from. Called when the app
  /// backgrounds (main.dart, `paused`/`detached`). Safe with no search
  /// in flight (no-op). The connections stay usable afterwards — only
  /// the in-flight searches are cancelled, not the connections.
  void cancelActiveIptvSearches() {
    for (final client in _iptvByConnectionId.values) {
      client.cancelActiveSearches();
    }
  }

  /// Stop background IPTV panel work on every connection (build #28):
  /// the weekly index sync, the stale-disk catalog refreshes, and the
  /// in-flight EPG fetches. Called when the app backgrounds (main.dart,
  /// `paused`/`detached`, next to [cancelActiveIptvSearches]). Safe with
  /// nothing in flight (no-op). The connections stay usable afterwards
  /// — only the in-flight background jobs are cancelled, not the
  /// connections.
  void cancelActiveIptvBackgroundWork() {
    for (final client in _iptvByConnectionId.values) {
      client.cancelBackgroundWork();
    }
  }

  /// Trim the image cache + the oldest half of the short-EPG cache
  /// on every connection when RSS is hot (1.2.18 S-10): the
  /// playback-start trim, called before the player opens so the
  /// demuxer fill starts with headroom instead of overlapping the
  /// unshed browse heap. Same "when hot" policy as the heavy-job
  /// trim — a no-op when RSS is comfortable — and gentler than
  /// [dropIptvCachesFromMemory]: nothing is dropped outright, so
  /// browse keeps working from memory after playback.
  void trimIptvCachesIfHot() {
    for (final client in _iptvByConnectionId.values) {
      client.trimCachesIfHot('playback start');
    }
  }

  /// Drop the browsing state on playback start (1.4, P1): on the
  /// reduced tiers (T0–T2 — the same gate as the background shed,
  /// [DevicePerformance.shedCachesOnBackground]) the player opens
  /// into a low heap — the catalog memos, the EPG guide and the image
  /// cache go UNCONDITIONALLY, so the demuxer fill starts with
  /// headroom instead of overlapping the unshed browse heap (~65–100
  /// MB on a Trex-scale catalog). The next browse/search/guide
  /// re-reads from disk/index (no network). On T3+ the old hot-gated
  /// trim runs instead: nothing is dropped outright, so browse keeps
  /// working from memory after playback. The weekly sync already
  /// waits for idle while a stream is playing (build #28), so no
  /// sync work starts under the player either.
  void dropIptvBrowsingStateForPlayback() {
    if (DevicePerformance.shedCachesOnBackground) {
      PaintingBinding.instance.imageCache.clear();
      PaintingBinding.instance.imageCache.clearLiveImages();
      dropIptvCachesFromMemory();
      appLogger.i(
        'IPTV: playback-start drop on ${DevicePerformance.currentTier} (memos + guide + images dropped)',
      );
      return;
    }
    trimIptvCachesIfHot();
  }

  /// Register an IPTV client directly (tests only): the playback-drop
  /// harness needs a client with warm memos without paying for a full
  /// bind (health probe + bind chain). Production always goes through
  /// [addIptvConnection].
  @visibleForTesting
  void debugRegisterIptvClient(IptvClient client) {
    _iptvByConnectionId[client.connection.id] = client;
    _clients[client.connection.id] = client;
  }

  /// Drop the in-memory IPTV catalogs + EPG guides on every connection
  /// (1.2.4, item 1): the relief valve under memory pressure — the
  /// memo heap (visible rows only now, still tens of MB) and the guide
  /// are shed, and the next browse/search/guide re-reads from disk (no
  /// network). Called from [didHaveMemoryPressure] and the RSS watchdog
  /// (main.dart). Safe with nothing loaded (no-op). The connections
  /// stay usable afterwards — only the in-memory copies are dropped,
  /// never the disk catalog, the index, or the persisted EPG.
  void dropIptvCachesFromMemory() {
    for (final client in _iptvByConnectionId.values) {
      client.dropCatalogFromMemory();
      client.dropEpgFromMemory();
    }
  }

  /// Drop the in-memory IPTV catalogs but KEEP the EPG guides
  /// (1.3.24 §67 F4): the level-20 (UI-hidden) trim on a full-tier
  /// device with comfortable RSS. The catalogs re-read from disk on
  /// return; the guide stays in memory, so the next guide open does
  /// not re-download the feed. Images are still evicted by the caller.
  void dropIptvCachesFromMemoryKeepEpg() {
    for (final client in _iptvByConnectionId.values) {
      client.dropCatalogFromMemory();
    }
  }

  /// Aggregate IPTV memory stats across connections (1.2.18 S-4c),
  /// for the pressure breadcrumb + RSS watchdog telemetry: which
  /// memos are resident + the guide's retained programmes and
  /// short-EPG entries, so the next dump proves what the valve shed.
  Map<String, Object> iptvMemoryStats() {
    var epgCacheEntries = 0;
    var retainedFeedPrograms = 0;
    var liveMemoLoaded = false;
    var vodMemoLoaded = false;
    var seriesMemoLoaded = false;
    for (final client in _iptvByConnectionId.values) {
      final stats = client.memoryStats;
      epgCacheEntries += stats.epgCacheEntries;
      retainedFeedPrograms += stats.retainedFeedPrograms;
      liveMemoLoaded = liveMemoLoaded || stats.liveMemoLoaded;
      vodMemoLoaded = vodMemoLoaded || stats.vodMemoLoaded;
      seriesMemoLoaded = seriesMemoLoaded || stats.seriesMemoLoaded;
    }
    return {
      'epgCacheEntries': epgCacheEntries,
      'retainedFeedPrograms': retainedFeedPrograms,
      'liveMemoLoaded': liveMemoLoaded,
      'vodMemoLoaded': vodMemoLoaded,
      'seriesMemoLoaded': seriesMemoLoaded,
    };
  }

  /// Re-probe one IPTV connection's health and apply the verdict (build
  /// #21). Used by [_reconnectIptvServer] and by the deferred probe a
  /// search defers: the client fires its [IptvClient.onDeferredHealthProbe]
  /// once, coalesced, when the search ends, and this runs the single
  /// deferred probe instead of re-probing every server. A stale result
  /// (client replaced mid-probe) is ignored, like the other health paths.
  Future<void> _probeIptvHealth(String connectionId, IptvClient client) async {
    try {
      final status = await client.checkHealth();
      if (!identical(_clients[connectionId], client)) {
        appLogger.d('Ignoring stale IPTV health result for $connectionId');
        return;
      }
      _iptvHealthByConnectionId[connectionId] = status;
      _applyHealth(ServerId(connectionId), status);
    } catch (e) {
      appLogger.d('IPTV health probe failed for $connectionId: $e');
      // Leave status as-is — will retry on next trigger.
    }
  }

  /// Attempt reconnection for all offline servers.
  ///
  /// When [forceRediscovery] is true, the cached endpoint is cleared before
  /// reconnecting so the fast-path is skipped and a full candidate race runs,
  /// and a Plex server that still fails gets its server list re-fetched from
  /// plex.tv even when an automatic re-fetch ran moments ago. Used by the
  /// manual reconnect button when the cached URL may be stale (e.g. after a
  /// network change while the app was backgrounded).
  Future<void> reconnectOfflineServers({bool forceRediscovery = false}) async {
    // Coalesce concurrent calls — return the in-flight future if one exists
    if (_activeReconnect != null) return _activeReconnect!;

    _activeReconnect = _doReconnectOfflineServers(forceRediscovery: forceRediscovery);
    try {
      await _activeReconnect;
    } finally {
      _activeReconnect = null;
    }
  }

  Future<void> _doReconnectOfflineServers({required bool forceRediscovery}) async {
    final offline = offlineServerIds;
    if (offline.isEmpty) return;

    appLogger.d('Attempting reconnection for ${offline.length} offline servers');
    if (forceRediscovery) {
      final storage = await StorageService.getInstance();
      await Future.wait(offline.map((id) => storage.clearServerEndpoint(ServerId(id))));
      // The press can come right after an automatic re-fetch that ran while
      // the server was still booting and had not published its new address.
      _plexServerListRefreshStartedAt.clear();
    }

    final futures = offline.map((serverId) {
      final server = _plexServers[serverId];
      if (server != null) {
        return _runServerTask(
          serverId,
          () => _reconnectServer(ServerId(serverId), server),
          timeout: const Duration(seconds: 15),
          timeoutLabel: 'Reconnection',
        );
      }

      // Jellyfin offline path — no `_plexServers` entry, but the active
      // [JellyfinClient] is keyed by machineId in `_clients` and tracked in
      // `_activeJellyfinMachine`. Run the same auth probe used at add time.
      final activeCompoundId = _activeJellyfinMachine[serverId];
      final jellyfinClient = activeCompoundId != null ? _jellyfinByCompoundId[activeCompoundId] : null;
      if (jellyfinClient != null) {
        return _runServerTask(
          serverId,
          () => _reconnectJellyfinServer(serverId, jellyfinClient),
          timeout: const Duration(seconds: 15),
          timeoutLabel: 'Jellyfin reconnection',
        );
      }

      // IPTV offline path (build #21) — no `_plexServers` entry and no
      // Jellyfin compound id, but the active [IptvClient] is keyed by
      // connection id in `_clients` (its serverId IS the connection id).
      // Without this branch a flipped Trex stayed offline until a manual
      // reconnect or resume; the resume path calls this sweep, so Trex
      // now recovers on its own. Run the same auth probe used at add time.
      final iptvClient = _clients[serverId];
      if (iptvClient is IptvClient) {
        return _runServerTask(
          serverId,
          () => _reconnectIptvServer(serverId, iptvClient),
          timeout: const Duration(seconds: 15),
          timeoutLabel: 'IPTV reconnection',
        );
      }

      return Future<void>.value();
    });

    await Future.wait(futures);
  }

  /// Called when all failover endpoints are exhausted for a server.
  ///
  /// A content route timing out does not prove the server itself is offline.
  /// Debounce parallel failures, then confirm with the backend's lightweight
  /// auth-required health probe before publishing an offline transition.
  void _onServerEndpointsExhausted(ServerId serverId) {
    if (_endpointHealthChecks.contains(serverId)) return;

    _reconnectDebounce[serverId]?.cancel();
    _reconnectDebounce[serverId] = Timer(const Duration(seconds: 5), () {
      _reconnectDebounce.remove(serverId);
      unawaited(_verifyServerEndpointsExhausted(serverId));
    });
  }

  /// Fire-and-forget safe: both concrete clients' `checkHealth` implementations
  /// catch every failure and fold it into a [HealthStatus], and the scheduled
  /// reconnection guards its own errors — this future must never complete with one.
  Future<void> _verifyServerEndpointsExhausted(ServerId serverId) async {
    final client = _clients[serverId];
    if (client == null || !_endpointHealthChecks.add(serverId)) return;

    try {
      final health = await client.checkHealth();
      if (!identical(_clients[serverId], client)) return;

      if (client is JellyfinClient) {
        _jellyfinHealthByCompoundId[client.connection.id] = health;
      }

      if (health == HealthStatus.online) {
        _applyHealth(serverId, health);
        appLogger.d('Endpoint exhaustion not confirmed for $serverId; health probe succeeded');
        return;
      }

      _applyHealth(serverId, health);
      // The server answered: failing over to another endpoint gets the same refusal.
      if (health == HealthStatus.authError || health == HealthStatus.accessDenied) return;

      final plexServer = _plexServers[serverId];
      final jellyfinClient = client is JellyfinClient ? client : null;
      if (plexServer == null && jellyfinClient == null) return;

      appLogger.i('Health probe confirmed $serverId offline, triggering reconnection');

      unawaited(
        _runServerTask(
          serverId,
          () => plexServer != null
              ? _reconnectServer(serverId, plexServer)
              : _reconnectJellyfinServer(serverId, jellyfinClient!),
        ),
      );
    } finally {
      _endpointHealthChecks.remove(serverId);
    }
  }

  /// Jellyfin clients outlive their active binding (a previous profile's
  /// client stays in [_jellyfinByCompoundId]); only the currently bound
  /// client's exhaustion may verify and flip the machine's status.
  void _onJellyfinEndpointsExhausted(String machineId, String compoundId) {
    if (!_isActiveJellyfin(machineId, compoundId)) {
      appLogger.d('Ignoring endpoint exhaustion from inactive Jellyfin client', error: compoundId);
      return;
    }
    _onServerEndpointsExhausted(ServerId(machineId));
  }

  @visibleForTesting
  Future<void> debugVerifyServerEndpointsExhaustedForTesting(ServerId serverId) =>
      _verifyServerEndpointsExhausted(serverId);

  /// Entry point matching production exhaustion wiring (debounce + the
  /// in-flight-verification guard), for tests driving the full retry loop.
  @visibleForTesting
  void debugTriggerEndpointsExhaustedForTesting(ServerId serverId) => _onServerEndpointsExhausted(serverId);

  /// Disconnect all servers, fire-and-forget.
  ///
  /// Registrations are dropped synchronously ([_detachAllClients] runs before
  /// the first await); only the socket drain is left running in the background.
  void disconnectAll() {
    unawaited(disconnectAllGracefully(drainTimeout: const Duration(seconds: 2)));
  }

  Future<void> disconnectAllGracefully({Duration drainTimeout = const Duration(seconds: 5)}) async {
    appLogger.i('Gracefully disconnecting all servers');
    final clients = _detachAllClients();
    await Future.wait(
      clients.map((client) => _closeClientGracefully(client, drainTimeout: drainTimeout)),
      eagerError: false,
    );
  }

  Set<MediaServerClient> _detachAllClients() {
    ++_profileRefreshEpoch;
    _profileRefreshGenerations.clear();
    _stopNetworkMonitoring();
    for (final timer in _reconnectDebounce.values) {
      timer.cancel();
    }
    _reconnectDebounce.clear();
    for (final timer in _relayEscapeTimers.values) {
      timer.cancel();
    }
    _relayEscapeTimers.clear();
    _relayEscapeAttempts.clear();
    _activeHealthCheck = null;
    _activeReconnect = null;
    final clients = <MediaServerClient>{..._clients.values, ..._jellyfinByCompoundId.values};
    _clients.clear();
    _jellyfinByCompoundId.clear();
    _activeJellyfinMachine.clear();
    _jellyfinHealthByCompoundId.clear();
    _iptvByConnectionId.clear();
    _iptvHealthByConnectionId.clear();
    _plexServers.clear();
    _serverStatus.clear();
    _refusedServers.clear();
    _clientIdByServer.clear();
    _plexAccountByServer.clear();
    _plexScopeByServer.clear();
    _plexServerListRefreshStartedAt.clear();
    _activeOptimizations.clear();
    if (!_statusController.isClosed) {
      _statusController.add({});
    }
    return clients;
  }

  /// Terminal app-exit teardown: closes the status streams first, then drains
  /// every client connection.
  ///
  /// Unlike [disconnectAllGracefully] — whose empty snapshot profile-switch
  /// and disconnect flows must observe — exit teardown must stay invisible:
  /// the widget tree is still mounted while the exit request is serviced, and
  /// an empty snapshot reads as "all servers gone", flipping the app into
  /// offline UI and dismantling screens mid-shutdown.
  Future<void> shutdown({Duration drainTimeout = const Duration(seconds: 5)}) async {
    if (!_statusController.isClosed) unawaited(_statusController.close());
    if (!_connectProgressController.isClosed) unawaited(_connectProgressController.close());
    if (!_visibilityController.isClosed) unawaited(_visibilityController.close());
    await disconnectAllGracefully(drainTimeout: drainTimeout);
  }

  void dispose() {
    disconnectAll();
    if (!_statusController.isClosed) {
      _statusController.close();
    }
    if (!_connectProgressController.isClosed) {
      _connectProgressController.close();
    }
    if (!_visibilityController.isClosed) {
      _visibilityController.close();
    }
  }
}
