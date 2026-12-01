import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:plezy/connection/connection.dart';
import 'package:plezy/models/livetv_channel.dart';
import 'package:plezy/services/tivimate/tivimate_backup.dart';

/// Parse + matching + import tests against the synthetic fixture built by
/// `test/fixtures/tivimate/generate_fake_backup.py` (fake data only —
/// `example.invalid` hosts, `testuser`, the literal `fakepassword`).
void main() {
  late TivimateBackup backup;

  setUpAll(() {
    final bytes = File('test/fixtures/tivimate/fake_backup.tmb').readAsBytesSync();
    backup = decodeAndParseTivimateBackup(bytes);
  });

  test('parse lists all four sources with kind, counts and favourites', () {
    expect(backup.sources.length, 4);

    final trex = backup.sources[0];
    expect(trex.name, 'Trex');
    expect(trex.kind, TivimateSourceKind.xtream);
    expect(trex.host, 'https://panel.example.invalid:8080');
    expect(trex.enabled, isTrue);
    expect(trex.liveChannelCount, 4);
    expect(trex.movieCount, 2);
    expect(trex.seriesCount, 1);
    // 3 favourite rows; the non-favourite "Movie Channel" is excluded.
    expect(trex.favorites.length, 3);
    expect(trex.favorites.map((f) => f.displayName), [
      'News Channel',
      // custom_name wins over name for display.
      'My Sports',
      'Gone Channel',
    ]);
    expect(trex.favorites[0].xcId, 101);
    expect(trex.favorites[0].tvgId, 'news1');

    final second = backup.sources[1];
    expect(second.name, 'Second');
    expect(second.kind, TivimateSourceKind.m3u);
    expect(second.favorites.length, 3);

    final stalker = backup.sources[2];
    expect(stalker.kind, TivimateSourceKind.stalker);
    expect(stalker.importable, isFalse);
    expect(stalker.notImportableReason, contains('Stalker'));

    final old = backup.sources[3];
    expect(old.name, 'Old List');
    expect(old.enabled, isFalse);
    // Disabled in TiviMate but still selectable.
    expect(old.importable, isTrue);
    expect(old.favorites.length, 1);
  });

  test('parse rejects a ZIP without TvPlayer.db', () {
    final bytes = File('test/fixtures/tivimate/fake_backup_no_db.tmb').readAsBytesSync();
    expect(() => decodeAndParseTivimateBackup(bytes), throwsA(isA<TivimateParseException>()));
  });

  test('parse rejects an unsupported schema version', () {
    final bytes = File('test/fixtures/tivimate/fake_backup_old_schema.tmb').readAsBytesSync();
    expect(
      () => decodeAndParseTivimateBackup(bytes),
      throwsA(
        isA<TivimateParseException>().having(
          (e) => e.message,
          'message',
          contains('Unsupported TiviMate backup version'),
        ),
      ),
    );
  });

  test('source matching: Xtream by host + username, M3U by playlist URL', () {
    final connections = <Connection>[
      XtreamConnection(
        id: 'trex',
        name: 'Trex',
        serverUrl: 'https://panel.example.invalid:8080/',
        username: 'testuser',
        password: 'not-the-real-one',
        createdAt: DateTime(2026, 1, 1),
      ),
      M3uConnection(
        id: 'second',
        name: 'Second',
        playlistUrl: 'https://example.invalid/playlists/second.m3u',
        createdAt: DateTime(2026, 1, 1),
      ),
    ];
    // Trailing slash on the stored URL must not break the match
    // (canonical host comparison).
    expect(matchTivimateSource(backup.sources[0], connections)?.id, 'trex');
    expect(matchTivimateSource(backup.sources[1], connections)?.id, 'second');
    // Stalker never matches.
    expect(matchTivimateSource(backup.sources[2], connections), isNull);
    // Same host, different username: no match, never by name alone.
    final wrongUser = <Connection>[
      XtreamConnection(
        id: 'other',
        name: 'Trex',
        serverUrl: 'https://panel.example.invalid:8080',
        username: 'someoneelse',
        password: 'x',
        createdAt: DateTime(2026, 1, 1),
      ),
    ];
    expect(matchTivimateSource(backup.sources[0], wrongUser), isNull);
    expect(matchTivimateSource(backup.sources[0], []), isNull);
  });

  // The target connection's already-synced catalog. URLs are the fake
  // stream URLs the client would build for each key.
  List<LiveTvChannel> trexCatalog() => [
    LiveTvChannel(key: '101', title: 'News Channel', identifier: 'news1', categoryId: '10'),
    LiveTvChannel(key: '102', title: 'Sports One', identifier: 'sports1', categoryId: '11'),
  ];

  List<LiveTvChannel> secondCatalog() => [
    LiveTvChannel(key: '201', title: 'Local News', identifier: 'local.news', categoryId: '20'),
    LiveTvChannel(key: '202', title: 'Twin Channel', categoryId: '21'),
    // Both twins sit in the favourite's group (21), so the name rung
    // sees two and must call it ambiguous, never guess.
    LiveTvChannel(key: '203', title: 'Twin Channel', categoryId: '21'),
    LiveTvChannel(key: '204', title: 'Only By Name', categoryId: '22'),
  ];

  TivimateChannelIndex trexIndex() => TivimateChannelIndex.fromCatalog(
    trexCatalog(),
    (ch) => 'https://panel.example.invalid:8080/live/testuser/fakepassword/${ch.key}.ts',
  );

  TivimateChannelIndex secondIndex() => TivimateChannelIndex.fromCatalog(
    secondCatalog(),
    (ch) => switch (ch.key) {
      '201' => 'https://example.invalid/streams/local-news.m3u8',
      // The twin's catalog URL deliberately differs from the backup's,
      // so the URL rung misses and the name rung must call it ambiguous.
      '202' => 'https://example.invalid/streams/twin-b.m3u8',
      '203' => 'https://example.invalid/streams/twin-c.m3u8',
      _ => throw UnsupportedError('no URL for ${ch.key}'),
    },
  );

  test('channel ladder: xc_id, then URL, then tvg_id, then unique name', () {
    final trex = trexIndex();
    final trexFavs = backup.sources[0].favorites;
    expect(matchTivimateFavorite(trexFavs[0], trex, isXtream: true).channel?.key, '101');
    // Custom name 'My Sports' never matches the catalog title — the
    // xc_id rung wins first.
    expect(matchTivimateFavorite(trexFavs[1], trex, isXtream: true).channel?.key, '102');
    // No catalog channel: unmatched, never imported as a broken row.
    final gone = matchTivimateFavorite(trexFavs[2], trex, isXtream: true);
    expect(gone.channel, isNull);
    expect(gone.reason, 'not-found');

    final second = secondIndex();
    final secondFavs = backup.sources[1].favorites;
    expect(matchTivimateFavorite(secondFavs[0], second, isXtream: false).channel?.key, '201');
    // Two "Twin Channel" rows in the catalog: ambiguous, never guessed.
    final twin = matchTivimateFavorite(secondFavs[1], second, isXtream: false);
    expect(twin.channel, isNull);
    expect(twin.reason, 'ambiguous');
    expect(twin.ambiguousCount, 2);
    // No URL, no tvg-id, unique name: matches.
    expect(matchTivimateFavorite(secondFavs[2], second, isXtream: false).channel?.key, '204');
  });

  test('channel ladder: tvg_id rung when URL misses', () {
    final catalog = [
      LiveTvChannel(key: '301', title: 'Something Else', identifier: 'local.news', categoryId: '20'),
    ];
    final index = TivimateChannelIndex.fromCatalog(
      catalog,
      (_) => throw UnsupportedError('no URL'),
    );
    // 'Local News' favourite: URL rung throws/skips, tvg_id hits.
    final fav = backup.sources[1].favorites[0];
    expect(matchTivimateFavorite(fav, index, isXtream: false).channel?.key, '301');
  });

  test('channel ladder: name match stays inside the provider group', () {
    final catalog = [
      LiveTvChannel(key: '401', title: 'Only By Name', categoryId: '99'),
    ];
    final index = TivimateChannelIndex.fromCatalog(catalog, (_) => throw UnsupportedError('no URL'));
    // The favourite sits in group 22; the only same-named catalog
    // channel is in group 99 — no match, not a cross-group guess.
    final fav = backup.sources[1].favorites[2];
    expect(fav.groupId, '22');
    expect(matchTivimateFavorite(fav, index, isXtream: false).channel, isNull);
  });

  test('security: the Xtream password is parsed only to be discarded', () {
    // The fixture's xc JSON contains the literal 'fakepassword'. After
    // parsing, no object the importer keeps may hold it: the source
    // keeps host + username only, favourites keep no credentials.
    // (A favourite's transient streamUrl may embed it — that is rung
    // 2's match input, in memory only, never stored or logged — so the
    // assertion below covers the kept structures, not the URL.)
    final trex = backup.sources[0];
    expect(trex.host, isNot(contains('fakepassword')));
    expect(trex.username, 'testuser');
    for (final fav in trex.favorites) {
      expect(fav.displayName, isNot(contains('fakepassword')));
    }
    // And the parsed backup, serialised, contains no password either.
    final asText = backup.sources
        .map((s) => '${s.name}|${s.host}|${s.username}|${s.favorites.map((f) => f.displayName).join(',')}')
        .join('\n');
    expect(asText, isNot(contains('fakepassword')));
  });

  test('security: the decrypted database is deleted after parsing', () {
    final leftovers = Directory.systemTemp
        .listSync()
        .where((e) => e.path.contains('tivimate-import-'))
        .toList();
    expect(leftovers, isEmpty);
  });

  test('import: merge appends in TiviMate order, re-import is a no-op', () {
    const targetSource = 'server://trex/iptv';
    final matched = trexCatalog();
    final report = buildTivimateImport(
      matched: matched,
      skipped: [
        (favorite: backup.sources[0].favorites[2], reason: 'not-found'),
      ],
      targetSource: targetSource,
      existing: const [],
    );
    expect(report.imported, 2);
    expect(report.alreadyPresent, 0);
    expect(report.skipped.length, 1);
    expect(report.skipped.first.reason, 'not-found');
    expect(report.resulting.map((f) => f.id), ['101', '102']);
    expect(report.resulting.map((f) => f.source), [targetSource, targetSource]);

    // Re-import the same list over the result: nothing new is added.
    final again = buildTivimateImport(
      matched: matched,
      skipped: const [],
      targetSource: targetSource,
      existing: report.resulting,
    );
    expect(again.imported, 0);
    expect(again.alreadyPresent, 2);
    expect(again.resulting.length, 2);
  });

  test('import: merge keeps existing favourites first', () {
    const targetSource = 'server://trex/iptv';
    final existing = [
      FavoriteChannel(source: targetSource, id: '77', title: 'Kept'),
    ];
    final report = buildTivimateImport(
      matched: trexCatalog(),
      skipped: const [],
      targetSource: targetSource,
      existing: existing,
    );
    expect(report.resulting.map((f) => f.id), ['77', '101', '102']);
  });

  test('import: replace writes only the imported favourites', () {
    const targetSource = 'server://trex/iptv';
    final existing = [
      FavoriteChannel(source: targetSource, id: '77', title: 'Kept'),
      FavoriteChannel(source: targetSource, id: '101', title: 'News Channel'),
    ];
    final report = buildTivimateImport(
      matched: trexCatalog(),
      skipped: const [],
      targetSource: targetSource,
      existing: existing,
      replace: true,
    );
    // Both matched channels are written — including 101, which was
    // already a favourite (replace must not drop it).
    expect(report.resulting.map((f) => f.id), ['101', '102']);
    expect(report.imported, 2);
  });

  // 1.6.47 (issue #26): the 1.6.46 phone failure showed the generic
  // "Couldn't open that file." with nothing in the debug log — the
  // picker had handed a file over fine, so the failure was inside
  // decode/parse, in throws that escaped as untyped errors. Every
  // failure class below must surface as a typed parse error with its
  // own message, never the generic one — and the shapes a real
  // TiviMate backup takes must parse at all.

  test('parse reads a Java-style ZIP with data descriptors', () {
    // Real TiviMate backups are written by Java's ZipOutputStream:
    // flag bit 3 set, CRC/sizes in a data descriptor after each entry.
    // The 1.6.46 fixtures were Python-built without descriptors, so
    // this shape was never exercised.
    final bytes = File('test/fixtures/tivimate/fake_backup_data_descriptors.tmb').readAsBytesSync();
    final parsed = decodeAndParseTivimateBackup(bytes);
    expect(parsed.sources.length, 4);
    expect(parsed.sources[0].favorites[0].xcId, 101);
  });

  test('parse reads TEXT-typed ids as numbers', () {
    // An older TiviMate that kept xc_id / channel_count as TEXT stores
    // '101' / '4' — the importer reads them as numbers instead of
    // dying on the cast.
    final bytes = File('test/fixtures/tivimate/fake_backup_text_ids.tmb').readAsBytesSync();
    final parsed = decodeAndParseTivimateBackup(bytes);
    expect(parsed.sources[0].favorites[0].xcId, 101);
    expect(parsed.sources[0].liveChannelCount, 4);
  });

  test('parse rejects a non-numeric TEXT id with a typed error', () {
    // A value that is TEXT and not a number at all is a corrupt
    // database, not a crash: typed parse error, never TypeError.
    final bytes = File('test/fixtures/tivimate/fake_backup_bad_id.tmb').readAsBytesSync();
    expect(
      () => decodeAndParseTivimateBackup(bytes),
      throwsA(
        isA<TivimateParseException>().having(
          (e) => e.message,
          'message',
          contains("channel database couldn't be read"),
        ),
      ),
    );
  });

  test('parse rejects garbage inside the envelope with a typed error', () {
    // Valid envelope, garbage where the ZIP should be: the ZIP decoder
    // throws ArchiveException — wrapped into a typed parse error.
    final bytes = File('test/fixtures/tivimate/fake_backup_bad_zip.tmb').readAsBytesSync();
    expect(
      () => decodeAndParseTivimateBackup(bytes),
      throwsA(isA<TivimateParseException>()),
    );
  });
}
