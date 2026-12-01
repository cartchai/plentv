import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:flutter/foundation.dart';
import 'package:sqlite3/sqlite3.dart';

import '../../connection/connection.dart';
import '../../models/livetv_channel.dart';
import '../../utils/url_utils.dart';
import 'tmb_codec.dart';
import 'zip_stream_extract.dart';

/// Parse a decoded TiviMate backup and match its favourites against
/// PlenTV connections and catalogs.
///
/// LIVE TV ONLY (v1): only `channels.is_favorite = 1` rows are read.
/// Movies, series, named favourite groups, hidden/blocked state,
/// history, resume, recordings and playback settings are never read —
/// the parser selects favourite live rows and playlist rows, nothing
/// else. The decrypted database is written to a temp file, read
/// read-only, and deleted before this returns.
///
/// Privacy: the backup contains the user's provider login. The Xtream
/// password is parsed only to discard it — it is never stored, never
/// logged, never transmitted. Matching runs against the already-synced
/// catalog only; the panel is never contacted.

/// What kind of TiviMate source a playlist row is.
enum TivimateSourceKind { xtream, m3u, stalker, unknown }

/// One playlist (source) listed in the backup.
class TivimateSource {
  /// The playlist row id — the picker key (names can duplicate).
  final int playlistId;

  /// The name the user gave the playlist in TiviMate.
  final String name;

  final TivimateSourceKind kind;

  /// Xtream host / M3U playlist URL / Stalker portal address.
  /// Display only — host, never username/password.
  final String host;

  /// Xtream username, for matching only. Never shown with the host,
  /// never logged, never stored.
  final String? username;

  final int liveChannelCount;
  final int movieCount;
  final int seriesCount;
  final bool enabled;

  /// The favourite live channels of this source, in TiviMate order.
  final List<TivimateFavorite> favorites;

  const TivimateSource({
    required this.playlistId,
    required this.name,
    required this.kind,
    required this.host,
    this.username,
    required this.liveChannelCount,
    required this.movieCount,
    required this.seriesCount,
    required this.enabled,
    required this.favorites,
  });

  /// Whether this source can be imported at all (Stalker and unknown
  /// kinds cannot — PlenTV has no Stalker support).
  bool get importable => kind == TivimateSourceKind.xtream || kind == TivimateSourceKind.m3u;

  /// Plain reason shown greyed out when [importable] is false.
  String get notImportableReason => switch (kind) {
    TivimateSourceKind.stalker => 'Stalker portal — not supported by PlenTV',
    TivimateSourceKind.unknown => 'Unknown source type — not supported',
    _ => '',
  };
}

/// One favourite live channel from the backup.
class TivimateFavorite {
  final int playlistId;

  /// Display name: `custom_name ?? name`.
  final String displayName;

  /// Xtream stream id; null for M3U/Stalker rows.
  final int? xcId;

  /// Full stream URL (M3U rows; Xtream rows carry it too when set).
  final String? streamUrl;

  /// The channel's guide id, when TiviMate knows one.
  final String? tvgId;

  /// The provider group this channel sat in (`original_group_id`).
  final String? groupId;

  /// TiviMate order inside the playlist (then inside the group).
  final int positionInPlaylist;
  final int positionInGroup;

  const TivimateFavorite({
    required this.playlistId,
    required this.displayName,
    this.xcId,
    this.streamUrl,
    this.tvgId,
    this.groupId,
    required this.positionInPlaylist,
    required this.positionInGroup,
  });
}

/// A fully parsed backup: every source with its favourites.
class TivimateBackup {
  final List<TivimateSource> sources;

  const TivimateBackup({required this.sources});

  List<TivimateFavorite> favoritesFor(TivimateSource source) => source.favorites;
}

/// The backup is not a supported TiviMate backup (wrong schema, no
/// `TvPlayer.db`, unreadable tables). Plain language, safe to show.
class TivimateParseException implements Exception {
  final String message;
  const TivimateParseException(this.message);
  @override
  String toString() => 'TivimateParseException: $message';
}

/// `user_version` of the `TvPlayer.db` schema this importer understands
/// (TiviMate 5.3.3).
const int kTivimateSupportedUserVersion = 60;

/// Test seam (the `AutoDumpService.debugExternalDirectoryOverride`
/// pattern): when set, the decode's temp dirs are created under this
/// root instead of [Directory.systemTemp]. The test VM's /tmp is a
/// 512 MB tmpfs shared with the flutter tool's own temp dir (~335 MB
/// while a test run is compiling), so a 120 MB decode ENOSPCs there
/// under parallel runs; the app's own cache dir — what systemTemp is
/// on-device — has no such cap. Production never sets this.
@visibleForTesting
String? debugTivimateTempRoot;

Directory _createImportTempDir() {
  final root = debugTivimateTempRoot;
  if (root == null) return Directory.systemTemp.createTempSync('tivimate-import-');
  Directory(root).createSync(recursive: true);
  return Directory(root).createTempSync('tivimate-import-');
}

/// Decode + parse a `.tmb` backup on a background isolate, from its
/// file path — never from its bytes.
///
/// 1.6.50 (issue #32): this used to take the whole file as a
/// [Uint8List], which meant the main isolate held the 87 MB file
/// (from `readAsBytes`), held a second copy while serializing it into
/// the isolate message, and the worker isolate then held the
/// ciphertext, the HMAC copy, the decrypted ZIP, the unzipped database
/// and a second copy of the database — around 700 MB of copies for one
/// 87 MB backup, which OOMs the 32-bit Streamer. A path is a short
/// string across the isolate boundary, and the worker streams the
/// decrypt and the unzip to temp files (see [TmbCodec.decodeToFile]
/// and [extractZipEntryToFile]), so peak memory is a few MB.
///
/// This MUST stay a top-level function taking the path as its only
/// argument — never a closure made inside the import screen. A closure
/// created in `_TivimateImportScreenState._pickFile` shares a context
/// with the `setState` closures there, so it carries the whole widget
/// tree (and its unsendable `_AsyncCompleter`) into the isolate
/// message and `Isolate.run` throws before the file is even looked at
/// (issue #27, 1.6.47: "object is unsendable"). A top-level function's
/// context holds only its parameter — the path — which is sendable.
Future<TivimateBackup> decodeTivimateBackupInIsolate(String tmbPath) =>
    Isolate.run(() => decodeAndParseTivimateBackupFromFile(tmbPath));

/// Decode a `.tmb` file and parse it into a [TivimateBackup].
///
/// Top-level so the UI can run it in an isolate (PBKDF2 100k is real
/// work) — see [decodeTivimateBackupInIsolate]. The decrypted ZIP and
/// database live in a temp dir, read from disk, and are deleted before
/// returning; on any failure the temp files are deleted too and a
/// plain-language exception is thrown ([TmbDecodeException] /
/// [TivimateParseException]).
TivimateBackup decodeAndParseTivimateBackupFromFile(String tmbPath) {
  Directory? tmpDir;
  try {
    tmpDir = _createImportTempDir();
    final zipPath = '${tmpDir.path}/backup.zip';
    final dbPath = '${tmpDir.path}/TvPlayer.db';
    try {
      TmbCodec.decodeToFile(inputPath: tmbPath, outputPath: zipPath);
    } on TmbDecodeException {
      rethrow;
    } on FileSystemException {
      throw const TivimateParseException(
        "That doesn't look like a TiviMate backup — the channel database couldn't be read.",
      );
    }
    try {
      extractZipEntryToFile(
        zipPath: zipPath,
        matches: (name) => name == 'TvPlayer.db' || name.endsWith('/TvPlayer.db'),
        outputPath: dbPath,
      );
    } on TivimateParseException {
      rethrow;
    } on FileSystemException {
      throw const TivimateParseException(
        "That doesn't look like a TiviMate backup — the file inside couldn't be opened.",
      );
    }
    return _parseDatabase(dbPath);
  } finally {
    // The decrypted ZIP and database never outlive the import.
    try {
      tmpDir?.deleteSync(recursive: true);
    } catch (_) {
      // A leftover temp dir is untidy, never fatal.
    }
  }
}

/// Decode a `.tmb` file held in memory and parse it into a
/// [TivimateBackup].
///
/// Kept for the small synthetic fixtures in tests (and any caller that
/// already holds bytes): the bytes are spilled to a temp file and the
/// file path runs — the in-memory decode no longer exists, so even
/// this entry point never inflates the database in memory. Production
/// callers pass a path to [decodeTivimateBackupInIsolate] instead.
TivimateBackup decodeAndParseTivimateBackup(Uint8List tmbBytes) {
  Directory? tmpDir;
  try {
    tmpDir = _createImportTempDir();
    final tmbPath = '${tmpDir.path}/backup.tmb';
    File(tmbPath).writeAsBytesSync(tmbBytes);
    return decodeAndParseTivimateBackupFromFile(tmbPath);
  } finally {
    try {
      tmpDir?.deleteSync(recursive: true);
    } catch (_) {
      // A leftover temp dir is untidy, never fatal.
    }
  }
}

/// Read an INTEGER column leniently (1.6.47, issue #26): an `int` passes
/// through, a numeric TEXT value ('101') parses — an older TiviMate can
/// store ids and counts as TEXT — and anything else is a corrupt
/// database, a typed parse error instead of a TypeError escaping to the
/// generic "Couldn't open that file."
int? _asInt(Object? value) {
  if (value == null) return null;
  if (value is int) return value;
  if (value is String) {
    final parsed = int.tryParse(value.trim());
    if (parsed != null) return parsed;
  }
  throw const TivimateParseException(
    "That doesn't look like a TiviMate backup — the channel database couldn't be read.",
  );
}

/// Read a TEXT column leniently: a `String` passes through, anything
/// else stored in the column is a corrupt database, a typed parse error
/// instead of a TypeError.
String? _asString(Object? value) {
  if (value == null) return null;
  if (value is String) return value;
  throw const TivimateParseException(
    "That doesn't look like a TiviMate backup — the channel database couldn't be read.",
  );
}

TivimateBackup _parseDatabase(String dbPath) {
  // 1.6.47 (issue #26): the open used to sit OUTSIDE the try below, so
  // a SqliteException from the open itself escaped untyped. It opens
  // here, inside its own guard, and the row parsing below has the same
  // typed guard as a backstop for any cast the helpers miss.
  late final Database db;
  try {
    db = sqlite3.open(dbPath, mode: OpenMode.readOnly);
  } on SqliteException {
    throw const TivimateParseException(
      "That doesn't look like a TiviMate backup — the channel database couldn't be read.",
    );
  }
  try {
    final versionRows = db.select('PRAGMA user_version');
    final userVersion = versionRows.isEmpty ? 0 : (_asInt(versionRows.first['user_version']) ?? 0);
    if (userVersion != kTivimateSupportedUserVersion) {
      throw const TivimateParseException(
        'Unsupported TiviMate backup version — the channel database is a newer or older format than this importer understands.',
      );
    }

    // Favourite live rows only. Hidden/blocked state is never read —
    // a favourite is a favourite; PlenTV's own hidden-category rules
    // apply separately. VOD rows are never selected.
    final favoriteRows = db.select(
      'SELECT playlist_id, xc_id, name, custom_name, url, tvg_id, '
      'original_group_id, position_in_playlist, position_in_group '
      'FROM channels WHERE is_favorite = 1 '
      'ORDER BY playlist_id, position_in_playlist, position_in_group',
    );
    final favoritesByPlaylist = <int, List<TivimateFavorite>>{};
    for (final row in favoriteRows) {
      final playlistId = _asInt(row['playlist_id']) ?? 0;
      final name = _asString(row['name']) ?? '';
      final customName = _asString(row['custom_name']);
      final displayName = (customName != null && customName.isNotEmpty) ? customName : name;
      final favorite = TivimateFavorite(
        playlistId: playlistId,
        displayName: displayName,
        xcId: _asInt(row['xc_id']),
        streamUrl: _asString(row['url']),
        tvgId: _asString(row['tvg_id']),
        groupId: (row['original_group_id'] as Object?)?.toString(),
        positionInPlaylist: _asInt(row['position_in_playlist']) ?? 0,
        positionInGroup: _asInt(row['position_in_group']) ?? 0,
      );
      favoritesByPlaylist.putIfAbsent(playlistId, () => []).add(favorite);
    }

    final playlistRows = db.select(
      'SELECT id, name, url, is_enabled, channel_count, movie_count, '
      'series_count, stalker_token FROM playlists ORDER BY id',
    );
    final sources = <TivimateSource>[];
    for (final row in playlistRows) {
      final id = _asInt(row['id']) ?? 0;
      final url = _asString(row['url']) ?? '';
      final stalkerToken = _asString(row['stalker_token']);
      final kind = _classifySource(url, stalkerToken);
      String host = url;
      String? username;
      if (kind == TivimateSourceKind.xtream) {
        // Xtream url is `xc:{"h":...,"u":...,"p":...,"o":"ts"}` — parse
        // host + username and DISCARD the password immediately: it is
        // never assigned to a variable that outlives this block.
        try {
          final parsed = jsonDecode(url.substring(3)) as Map<String, dynamic>;
          host = parsed['h'] as String? ?? '';
          username = parsed['u'] as String?;
        } catch (_) {
          host = '';
        }
      }
      sources.add(
        TivimateSource(
          playlistId: id,
          name: _asString(row['name']) ?? '',
          kind: kind,
          host: host,
          username: username,
          liveChannelCount: _asInt(row['channel_count']) ?? 0,
          movieCount: _asInt(row['movie_count']) ?? 0,
          seriesCount: _asInt(row['series_count']) ?? 0,
          enabled: (_asInt(row['is_enabled']) ?? 1) != 0,
          favorites: favoritesByPlaylist[id] ?? const [],
        ),
      );
    }
    return TivimateBackup(sources: sources);
  } on TivimateParseException {
    rethrow;
  } on SqliteException {
    throw const TivimateParseException(
      "That doesn't look like a TiviMate backup — the channel database couldn't be read.",
    );
  } on TypeError {
    throw const TivimateParseException(
      "That doesn't look like a TiviMate backup — the channel database couldn't be read.",
    );
  } on ArgumentError {
    throw const TivimateParseException(
      "That doesn't look like a TiviMate backup — the channel database couldn't be read.",
    );
  } finally {
    db.close();
  }
}

TivimateSourceKind _classifySource(String url, String? stalkerToken) {
  if (stalkerToken != null && stalkerToken.isNotEmpty) return TivimateSourceKind.stalker;
  if (url.startsWith('xc:')) return TivimateSourceKind.xtream;
  if (url.startsWith('http://') || url.startsWith('https://') || url.startsWith('file://')) {
    return TivimateSourceKind.m3u;
  }
  return TivimateSourceKind.unknown;
}

/// Match a TiviMate source to a PlenTV connection, reusing the
/// duplicate-connection rules (1.6.35): Xtream by canonical host +
/// exact username, M3U by trimmed playlist URL. Never by name alone.
/// Returns null when nothing matches (or the source is not importable).
Connection? matchTivimateSource(TivimateSource source, List<Connection> connections) {
  if (!source.importable) return null;
  for (final connection in connections) {
    if (source.kind == TivimateSourceKind.xtream && connection is XtreamConnection) {
      if (canonicalizeBaseUrl(connection.serverUrl) == canonicalizeBaseUrl(source.host) &&
          source.username != null &&
          connection.username == source.username) {
        return connection;
      }
    } else if (source.kind == TivimateSourceKind.m3u && connection is M3uConnection) {
      if (connection.playlistUrl.trim() == source.host.trim()) return connection;
    }
  }
  return null;
}

/// How one favourite matched (or did not) against the target
/// connection's already-synced catalog.
class TivimateChannelMatch {
  /// The catalog channel, when a rung hit.
  final LiveTvChannel? channel;

  /// Why there is no channel, when [channel] is null: `'ambiguous'`
  /// (the name hit more than one channel in the group — never guessed)
  /// or `'not-found'`.
  final String? reason;

  /// How many channels the ambiguous name hit, when [reason] is
  /// `'ambiguous'`.
  final int ambiguousCount;

  const TivimateChannelMatch.matched(this.channel) : reason = null, ambiguousCount = 0;
  const TivimateChannelMatch.notFound()
    : channel = null,
      reason = 'not-found',
      ambiguousCount = 0;
  const TivimateChannelMatch.ambiguous(this.ambiguousCount)
    : channel = null,
      reason = 'ambiguous';
}

/// Index over one connection's already-synced catalog, for the
/// matching ladder. Built once per import, not once per favourite.
class TivimateChannelIndex {
  final Map<String, LiveTvChannel> byKey;
  final Map<String, LiveTvChannel> byStreamUrl;
  final Map<String, LiveTvChannel> byTvgId;
  final Map<String, List<LiveTvChannel>> byName;

  TivimateChannelIndex({
    required this.byKey,
    required this.byStreamUrl,
    required this.byTvgId,
    required this.byName,
  });

  /// Build from the catalog. [streamUrlFor] maps a catalog channel to
  /// its stream URL (the client's `liveUrlForChannelKey`); it may
  /// throw for a channel whose URL cannot be built — that channel
  /// simply skips the URL rung.
  factory TivimateChannelIndex.fromCatalog(
    List<LiveTvChannel> catalog,
    String Function(LiveTvChannel channel) streamUrlFor,
  ) {
    final byKey = <String, LiveTvChannel>{};
    final byStreamUrl = <String, LiveTvChannel>{};
    final byTvgId = <String, LiveTvChannel>{};
    final byName = <String, List<LiveTvChannel>>{};
    for (final channel in catalog) {
      byKey.putIfAbsent(channel.key, () => channel);
      final identifier = channel.identifier;
      if (identifier != null && identifier.isNotEmpty) {
        byTvgId.putIfAbsent(identifier, () => channel);
      }
      try {
        final url = streamUrlFor(channel);
        if (url.isNotEmpty) byStreamUrl.putIfAbsent(url, () => channel);
      } catch (_) {
        // No URL for this channel — it skips the URL rung.
      }
      final title = channel.title ?? channel.callSign;
      if (title != null && title.isNotEmpty) {
        byName.putIfAbsent(_normalizeName(title), () => []).add(channel);
      }
    }
    return TivimateChannelIndex(
      byKey: byKey,
      byStreamUrl: byStreamUrl,
      byTvgId: byTvgId,
      byName: byName,
    );
  }

  static String _normalizeName(String name) {
    return name.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
  }
}

/// Match one favourite against the catalog, first hit wins:
/// (1) Xtream `xc_id` == catalog key (the stream id);
/// (2) stream URL exact match;
/// (3) `tvg_id` == catalog identifier;
/// (4) display name, within the provider group when the favourite
/// carries one, only when unique — ambiguous is reported, never
/// guessed; (5) no hit — unmatched, listed by name in the report.
TivimateChannelMatch matchTivimateFavorite(
  TivimateFavorite favorite,
  TivimateChannelIndex index, {
  required bool isXtream,
}) {
  if (isXtream && favorite.xcId != null) {
    final byId = index.byKey['${favorite.xcId}'];
    if (byId != null) return TivimateChannelMatch.matched(byId);
  }
  final streamUrl = favorite.streamUrl;
  if (streamUrl != null && streamUrl.isNotEmpty) {
    final byUrl = index.byStreamUrl[streamUrl];
    if (byUrl != null) return TivimateChannelMatch.matched(byUrl);
  }
  final tvgId = favorite.tvgId;
  if (tvgId != null && tvgId.isNotEmpty) {
    final byTvg = index.byTvgId[tvgId];
    if (byTvg != null) return TivimateChannelMatch.matched(byTvg);
  }
  final candidates =
      index.byName[TivimateChannelIndex._normalizeName(favorite.displayName)] ?? const [];
  final inGroup = favorite.groupId == null
      ? candidates
      : candidates.where((c) => c.categoryId == favorite.groupId).toList();
  if (inGroup.length == 1) return TivimateChannelMatch.matched(inGroup.single);
  if (inGroup.length > 1) return TivimateChannelMatch.ambiguous(inGroup.length);
  return const TivimateChannelMatch.notFound();
}

/// What one import run did, for the report shown afterwards.
class TivimateImportReport {
  /// The favourite rows that matched, in TiviMate order.
  final List<LiveTvChannel> matched;

  /// The favourite rows that did not match, with the reason each.
  final List<({TivimateFavorite favorite, String reason})> skipped;

  /// The full favourite list to write to the target connection.
  final List<FavoriteChannel> resulting;

  /// How many of [matched] were newly added (merge mode); in replace
  /// mode this is [matched]'s length.
  final int imported;

  /// How many of [matched] were already favourites (merge mode only —
  /// re-import is a no-op for them).
  final int alreadyPresent;

  const TivimateImportReport({
    required this.matched,
    required this.skipped,
    required this.resulting,
    required this.imported,
    required this.alreadyPresent,
  });
}

/// Build the import result for one source into one connection, from
/// already-matched channels. Pure: the caller reads the existing
/// favourites and writes [TivimateImportReport.resulting].
///
/// [targetSource] is the favourite source URI for the target
/// connection (`server://<connectionId>/iptv`). Merge is the default:
/// new favourites append to the existing list, in TiviMate order;
/// [replace] writes only the imported ones. Re-import is a no-op —
/// dedup is by stable key.
TivimateImportReport buildTivimateImport({
  required List<LiveTvChannel> matched,
  required List<({TivimateFavorite favorite, String reason})> skipped,
  required String targetSource,
  required List<FavoriteChannel> existing,
  bool replace = false,
}) {
  final existingKeys = {for (final f in existing) f.stableKey};
  final fresh = <FavoriteChannel>[];
  final replaced = <FavoriteChannel>[];
  final seenKeys = <String>{};
  var alreadyPresent = 0;
  for (final channel in matched) {
    final favorite = FavoriteChannel.fromLiveTvChannel(channel, targetSource);
    // A channel listed twice in the backup imports once.
    if (!seenKeys.add(favorite.stableKey)) continue;
    replaced.add(favorite);
    if (existingKeys.contains(favorite.stableKey)) {
      alreadyPresent++;
    } else {
      fresh.add(favorite);
    }
  }
  // Replace writes every matched favourite (including ones that were
  // already favourites); merge appends only the new ones.
  final resulting = replace ? replaced : [...existing, ...fresh];
  return TivimateImportReport(
    matched: matched,
    skipped: skipped,
    resulting: resulting,
    imported: replace ? replaced.length : fresh.length,
    alreadyPresent: replace ? 0 : alreadyPresent,
  );
}
