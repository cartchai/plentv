// 1.6.36 (issue #13): removing a Trex-scale connection sat silent for
// ~8 s on the user's phone. The cause is `IptvSearchIndex.deleteConnection`:
// seconds of synchronous FTS5 work on the calling (UI) isolate — measured
// 5.5 s for 301,428 rows (55,205 live + 199,762 movies + 46,461 series)
// in one transaction, ~80% of it the trigram deletes. These tests seed a
// file-based index at exactly that scale and prove the removal no longer
// blocks the UI isolate: a timer scheduled while the delete runs must
// fire on time, while the delete still removes exactly what 1.6.35
// removed (same rows, same files, same prefs).
//
// Seeding is raw SQL (prepared statements, one transaction per type),
// mimicking `_insertRowsLocked` (item row + FTS row whose rowid is the
// item rowid) — the public `upsertType` path would take minutes at this
// scale. The `user_version = 3` stamp matters: `IptvSearchIndex._open`
// drops all four tables when the version is older, which would wipe a
// raw seed on open.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plezy/connection/connection.dart';
import 'package:plezy/connection/connection_registry.dart';
import 'package:plezy/database/app_database.dart';
import 'package:plezy/media/iptv_live_tv.dart';
import 'package:plezy/profiles/profile.dart';
import 'package:plezy/profiles/profile_connection.dart';
import 'package:plezy/profiles/profile_connection_cleanup.dart';
import 'package:plezy/profiles/profile_connection_registry.dart';
import 'package:plezy/profiles/profile_registry.dart';
import 'package:plezy/services/base_shared_preferences_service.dart';
import 'package:plezy/services/iptv/iptv_catalog_cache.dart';
import 'package:plezy/services/iptv/iptv_playback_activity.dart';
import 'package:plezy/services/iptv/iptv_search_index.dart';
import 'package:plezy/services/iptv/panel_reachability_store.dart';
import 'package:plezy/services/storage_service.dart';
import 'package:plezy/utils/app_logger.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqlite3/sqlite3.dart';

import '../../test_helpers/prefs.dart';

const String _removedId = 'conn-removed-55k';
const String _keptId = 'conn-kept-18k';

/// Full Trex scale for the removed connection (issue #11: 55,583 live
/// channels; the catalog totals are 55,205 live / 199,762 movies /
/// 46,461 series) and the keeper's scale from the same log.
const Map<String, int> _removedRows = {
  IptvSearchIndex.typeLive: 55205,
  IptvSearchIndex.typeMovie: 199762,
  IptvSearchIndex.typeSeries: 46461,
};
const Map<String, int> _keptRows = {
  IptvSearchIndex.typeLive: 17983,
  IptvSearchIndex.typeMovie: 2000,
  IptvSearchIndex.typeSeries: 1000,
};

String _liveName(int i) {
  const prefixes = ['EN - ', 'US - ', 'UK - ', 'CA - ', 'FR - '];
  const kinds = ['Sports', 'News', 'Movies', 'Kids', 'Music', 'Documentary'];
  return '${prefixes[i % prefixes.length]}${kinds[(i ~/ 7) % kinds.length]} Channel ${1000 + i} HD';
}

String _movieName(int i) => 'Movie Title ${1000 + i} (20${10 + (i % 15)})';

String _seriesName(int i) => 'Series Name ${1000 + i}';

/// Seed [db] with [counts] rows per type for [connectionId], mimicking
/// `_insertRowsLocked` (item row + FTS row whose rowid is the item rowid).
void _seedRaw(Database db, String connectionId, Map<String, int> counts) {
  final itemStmt = db.prepare(
    'INSERT INTO iptv_search_item (connection_id, type, stream_id, category_id, name, name_norm, thumb, rating, container_ext, summary, epg_channel_id, has_archive, archive_duration, added, release_date, seq) '
    'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
  );
  final ftsStmt = db.prepare(
    'INSERT INTO iptv_search_fts (rowid, name_norm, conn, type, id) VALUES (?, ?, ?, ?, ?)',
  );
  try {
    for (final entry in counts.entries) {
      final type = entry.key;
      final n = entry.value;
      db.execute('BEGIN IMMEDIATE;');
      try {
        for (var i = 0; i < n; i++) {
          final name = switch (type) {
            IptvSearchIndex.typeLive => _liveName(i),
            IptvSearchIndex.typeMovie => _movieName(i),
            _ => _seriesName(i),
          };
          itemStmt.execute([
            connectionId,
            type,
            100000 + i,
            'cat-${i % 50}',
            name,
            name.toLowerCase(),
            null,
            null,
            null,
            null,
            null,
            0,
            0,
            null,
            null,
            i,
          ]);
          ftsStmt.execute([db.lastInsertRowId, name.toLowerCase(), connectionId, type, 100000 + i]);
        }
        db.execute('COMMIT;');
      } catch (_) {
        db.execute('ROLLBACK;');
        rethrow;
      }
    }
  } finally {
    itemStmt.close();
    ftsStmt.close();
  }
}

String _fileSafe(String value) => base64Url.encode(utf8.encode(value)).replaceAll('=', '');

XtreamConnection _xtream({required String id, String name = 'trex'}) => XtreamConnection(
  id: id,
  name: name,
  serverUrl: 'https://panel.example.com:8080',
  username: 'user-$id',
  password: 'test-password-$id',
  createdAt: DateTime.fromMillisecondsSinceEpoch(1_000_000),
);

void main() {
  group('IPTV connection removal at Trex scale (1.6.36, issue #13)', () {
    late Directory tempDir;
    late IptvSearchIndex index;

    /// Seeds the file-based index at full scale (both connections) via
    /// raw SQL, then opens it through the production path.
    Future<void> seedAndOpenIndex() async {
      final path = await IptvSearchIndex.dbFilePath();
      final file = File(path);
      if (await file.exists()) await file.delete();
      await Directory(path).parent.create(recursive: true);
      final raw = sqlite3.open(path);
      IptvSearchIndex.createSchema(raw);
      raw.execute('PRAGMA user_version = 3;');
      raw.execute('PRAGMA journal_mode=WAL;');
      _seedRaw(raw, _removedId, _removedRows);
      _seedRaw(raw, _keptId, _keptRows);
      raw.close();
      index = await IptvSearchIndex.open();
    }

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('iptv-remove-lag-test-');
      IptvSearchIndex.debugDirectoryProvider = () async => tempDir;
      IptvCatalogDiskCache.debugDirectoryProvider = () async => tempDir;
      IptvLiveTvSupport.debugEpgCacheDirectoryProvider = () async => tempDir;
    });

    tearDown(() async {
      index.close();
      IptvSearchIndex.debugDirectoryProvider = null;
      IptvCatalogDiskCache.debugDirectoryProvider = null;
      IptvLiveTvSupport.debugEpgCacheDirectoryProvider = null;
      if (IptvPlaybackActivity.instance.isPlaying) IptvPlaybackActivity.instance.markIdle();
      IptvPlaybackActivity.debugResetInstance();
      if (await tempDir.exists()) await tempDir.delete(recursive: true);
    });

    test(
      'deleteConnection does not block the UI isolate at Trex scale',
      () async {
        await seedAndOpenIndex();
        expect(index.countByCategory(_removedId, 'live'), 55205);
        expect(index.countByCategory(_keptId, 'live'), 17983);

        // A timer scheduled while the delete runs: on the old
        // synchronous delete it fires only after the ~5 s block; with
        // the worker-isolate delete it fires on time (~100 ms).
        final scheduledAt = DateTime.now();
        DateTime? timerFiredAt;
        Timer(const Duration(milliseconds: 100), () {
          timerFiredAt = DateTime.now();
        });
        final deleteSw = Stopwatch()..start();
        await index.deleteConnection(_removedId);
        deleteSw.stop();
        // Let a timer that was due during the delete run before reading
        // it: the await continuation is a microtask and would otherwise
        // run before the pending timer event.
        await Future<void>.delayed(const Duration(milliseconds: 10));
        final timerDelayMs = timerFiredAt!.difference(scheduledAt).inMilliseconds;
        expect(timerDelayMs, lessThan(1000),
            reason: 'the event loop must stay responsive while the delete runs');
        expect(timerDelayMs, lessThan(deleteSw.elapsedMilliseconds),
            reason: 'the timer must fire before the delete finishes');
        // The delete still removes exactly the removed connection's rows.
        expect(index.countByCategory(_removedId, 'live'), 0);
        expect(index.countByCategory(_removedId, 'movie'), 0);
        expect(index.countByCategory(_removedId, 'series'), 0);
        expect(index.countByCategory(_keptId, 'live'), 17983);
        expect(index.countByCategory(_keptId, 'movie'), 2000);
        expect(index.countByCategory(_keptId, 'series'), 1000);
      },
      timeout: const Timeout(Duration(minutes: 5)),
    );

    test(
      'removeIptvConnectionEverywhere at Trex scale stays responsive, deletes everything, and logs per-step timings',
      () async {
        resetSharedPreferencesForTest();
        final db = AppDatabase.forTesting(NativeDatabase.memory());
        addTearDown(() async => db.close());
        final connections = ConnectionRegistry(db);
        final profileConnections = ProfileConnectionRegistry(db);
        final storage = await StorageService.getInstance();
        final profileRegistry = ProfileRegistry(db);
        await seedAndOpenIndex();

        final removed = _xtream(id: _removedId);
        final kept = _xtream(id: _keptId);
        await connections.upsert(removed);
        await connections.upsert(kept);
        const profileId = 'local-1';
        await profileRegistry.upsert(
          Profile.local(
            id: profileId,
            displayName: profileId,
            createdAt: DateTime.fromMillisecondsSinceEpoch(1_000_000),
          ),
        );
        await profileConnections.upsert(
          ProfileConnection(profileId: profileId, connectionId: removed.id, userToken: 't', userIdentifier: 'user'),
        );
        await profileConnections.upsert(
          ProfileConnection(profileId: profileId, connectionId: kept.id, userToken: 't', userIdentifier: 'user'),
        );

        // Derived data for both connections (same shape as the 1.6.35
        // cleanup tests): catalog cache file, persisted EPG dir,
        // favorites prefs, EPG-source keys, reachability verdict.
        Future<void> seedDerived(XtreamConnection conn) async {
          await const IptvCatalogDiskCache().write(conn.id, IptvCatalogDiskCache.liveCategoriesDataset, '[]');
          final epgDir = Directory('${tempDir.path}/iptv_epg/${_fileSafe(conn.id)}');
          await epgDir.create(recursive: true);
          await File('${epgDir.path}/channel.json').writeAsString('{}');
          final prefs = await BaseSharedPreferencesService.sharedCache();
          await prefs.setString('iptv_fav_channels:${conn.id}', '[]');
          await prefs.setString('iptv_fav_items:${conn.id}', '{}');
          final legacy = await SharedPreferences.getInstance();
          for (final prefix in [
            'iptv_epg_sources:',
            'iptv_epg_added_sources_first:',
            'iptv_epg_mapping:',
            'iptv_epg_source_status:',
            'iptv_epg_channel_fingerprint_v2:',
            'iptv_epg_channel_fingerprint:',
          ]) {
            await legacy.setString('$prefix${conn.id}', 'x');
          }
          await legacy.setString('iptv_panel_unreachable_v1:${conn.id}', '{"networkId":"wifi"}');
        }

        Future<bool> hasDerived(XtreamConnection conn) async {
          final catalogDir = Directory('${tempDir.path}/iptv_catalog/${_fileSafe(conn.id)}');
          if (await catalogDir.exists()) return true;
          final epgDir = Directory('${tempDir.path}/iptv_epg/${_fileSafe(conn.id)}');
          if (await epgDir.exists()) return true;
          final prefs = await BaseSharedPreferencesService.sharedCache();
          if (prefs.getString('iptv_fav_channels:${conn.id}') != null) return true;
          if (prefs.getString('iptv_fav_items:${conn.id}') != null) return true;
          final legacy = await SharedPreferences.getInstance();
          for (final prefix in [
            'iptv_epg_sources:',
            'iptv_epg_added_sources_first:',
            'iptv_epg_mapping:',
            'iptv_epg_source_status:',
            'iptv_epg_channel_fingerprint_v2:',
            'iptv_epg_channel_fingerprint:',
          ]) {
            if (legacy.getString('$prefix${conn.id}') != null) return true;
          }
          if (await PanelReachabilityStore.readVerdict(connectionId: conn.id) != null) return true;
          return false;
        }

        await seedDerived(removed);
        await seedDerived(kept);
        expect(await hasDerived(removed), isTrue);
        expect(await hasDerived(kept), isTrue);

        final released = <(String, Set<String>)>[];
        final cleanup = ProfileConnectionCleanup(
          profileConnections: profileConnections,
          connections: connections,
          storage: storage,
          profileRegistry: profileRegistry,
          releaseDownloadsForServers: (pid, serverIds) async {
            released.add((pid, serverIds));
          },
          searchIndex: index,
        );

        MemoryLogOutput.clearLogs();
        final steps = <IptvRemovalStep>[];
        // The timer is scheduled the moment the slow search-index phase
        // starts, so it can only fire on time if that phase does not
        // block the event loop.
        DateTime? timerScheduledAt;
        DateTime? timerFiredAt;
        final routineSw = Stopwatch()..start();
        final result = await cleanup.removeIptvConnectionEverywhere(
          removed,
          onStep: (step) {
            steps.add(step);
            if (step == IptvRemovalStep.clearingSearch) {
              timerScheduledAt = DateTime.now();
              Timer(const Duration(milliseconds: 100), () {
                timerFiredAt = DateTime.now();
              });
            }
          },
        );
        routineSw.stop();

        // Let a timer that was due during the routine run before reading
        // it: the await continuation is a microtask and would otherwise
        // run before the pending timer event.
        await Future<void>.delayed(const Duration(milliseconds: 10));
        expect(result, IptvConnectionRemoval.removed);
        expect(steps, [
          IptvRemovalStep.stoppingService,
          IptvRemovalStep.removingConnection,
          IptvRemovalStep.clearingSearch,
          IptvRemovalStep.clearingCatalog,
          IptvRemovalStep.clearingGuide,
          IptvRemovalStep.clearingFavorites,
          IptvRemovalStep.releasingDownloads,
        ]);
        final timerDelayMs = timerFiredAt!.difference(timerScheduledAt!).inMilliseconds;
        expect(timerDelayMs, lessThan(1000),
            reason: 'the event loop must stay responsive during the search-index delete');
        expect(timerDelayMs, lessThan(routineSw.elapsedMilliseconds),
            reason: 'the timer must fire before the routine finishes');

        // The removal deletes exactly what 1.6.35 deleted — and nothing
        // belonging to the kept connection.
        expect(index.countByCategory(_removedId, 'live'), 0);
        expect(index.countByCategory(_removedId, 'movie'), 0);
        expect(index.countByCategory(_removedId, 'series'), 0);
        expect(index.countByCategory(_keptId, 'live'), 17983);
        expect(await hasDerived(removed), isFalse);
        expect(await hasDerived(kept), isTrue);
        expect((await connections.list()).map((c) => c.id), [_keptId]);
        expect(released, isNotEmpty);

        // Per-step timing logs (P-05 style) name each phase with its ms.
        final logs = MemoryLogOutput.getLogs().map((e) => e.message).toList();
        expect(logs.any((m) => m.contains('IPTV connection removal: clearingSearch')), isTrue);
        expect(logs.any((m) => m.contains('IPTV connection removal: finished $_removedId in')), isTrue);
        expect(logs.any((m) => m.contains('IPTV connection removal: clearingCatalog')), isTrue);
      },
      timeout: const Timeout(Duration(minutes: 5)),
    );
  });
}
