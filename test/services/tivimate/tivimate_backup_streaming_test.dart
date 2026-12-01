import 'dart:io';
import 'dart:isolate';

import 'package:archive/archive.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pointycastle/export.dart';
import 'package:plezy/services/tivimate/tivimate_backup.dart';
import 'package:plezy/services/tivimate/tmb_codec.dart';
import 'package:plezy/services/tivimate/zip_stream_extract.dart';
import 'package:sqlite3/sqlite3.dart';

/// Streaming import tests (1.6.50, issue #32).
///
/// The 87 MB backup OOMs the 32-bit Streamer because the old path held
/// the file in memory several times over (main-isolate `readAsBytes`
/// copy + isolate-message copy + ciphertext + HMAC copy + decrypted
/// ZIP + unzipped database + a second copy of the database). The new
/// path streams the decrypt and the unzip to temp files, so peak
/// memory is a few MB whatever the backup's size.
///
/// The proof is a real RSS measurement, not a tautology: a synthetic
/// backup whose database is ~120 MB uncompressed (highly compressible,
/// so the `.tmb` itself stays small) is decoded twice through the same
/// harness — once through the new file path, once through a local
/// reimplementation of the pre-1.6.50 in-memory steps — while a sampler
/// isolate polls the process RSS every 5 ms. The new path must stay
/// under the bound; the old steps must blow past it on the same
/// fixture, proving the harness discriminates.
///
/// Synthetic data only — fake host (`example.invalid`), fake
/// credentials, never a real backup.
void main() {
  late Directory tempDir;
  late String largeTmbPath;
  late Uint8List largeTmbBytes;

  /// Builds a `.tmb` envelope around [zipBytes] with the same
  /// constants as the codec (fixed salt/counter, so the build is
  /// reproducible). Mirrors `test/fixtures/tivimate/
  /// generate_fake_backup.py::build_envelope`.
  Uint8List buildEnvelope(Uint8List zipBytes) {
    final salt = Uint8List.fromList(List.generate(16, (i) => i + 1));
    final counter = Uint8List.fromList(List.generate(16, (i) => 0xA0 + i));
    final key = TmbCodec.deriveKey(salt);
    final cipher = CTRStreamCipher(AESEngine())
      ..init(true, ParametersWithIV(KeyParameter(key), counter));
    final encrypted = Uint8List(zipBytes.length);
    cipher.processBytes(zipBytes, 0, zipBytes.length, encrypted, 0);
    final header = Uint8List(37)
      ..[0] = 1
      ..setRange(1, 17, salt)
      ..[17] = 0
      ..[18] = 1
      ..[19] = 0x86
      ..[20] = 0xA0
      ..setRange(21, 37, counter);
    final body = Uint8List.fromList([...header, ...encrypted]);
    final hmac = HMac(SHA256Digest(), 64)..init(KeyParameter(key));
    hmac.update(body, 0, body.length);
    final trailer = Uint8List(32);
    hmac.doFinal(trailer, 0);
    return Uint8List.fromList([...body, ...trailer]);
  }

  /// Builds the large synthetic backup: a schema-60 database with one
  /// Xtream playlist and 1,200 favourite rows (~120 MB uncompressed,
  /// a few hundred KB compressed). The bulk sits in the `logo` column,
  /// which the importer never selects — the parsed result stays small,
  /// so any RSS spike is the decode's own doing, not the result.
  /// Favourite names stay short on purpose: a 120 MB result would
  /// swamp the measurement for both paths. 120 MB is also the ceiling
  /// the harness allows: the test VM's /tmp is a 512 MB tmpfs shared
  /// with the flutter tool's own temp dir (~335 MB mid-run), so the
  /// fixture and the decode scratch live under build/ instead (see
  /// setUpAll) — 180 MB ENOSPCs the decode when they sit in /tmp
  /// (writeFrom failed, errno 28).
  String buildLargeBackup(Directory dir) {
    final dbPath = '${dir.path}/TvPlayer.db';
    final db = sqlite3.open(dbPath);
    try {
      db.execute('PRAGMA user_version = 60');
      db.execute(
        'CREATE TABLE playlists (id INTEGER PRIMARY KEY, name TEXT, url TEXT, '
        'is_enabled INTEGER, is_vod INTEGER, include_tv_channels INTEGER, '
        'include_vod INTEGER, channel_count INTEGER, movie_count INTEGER, '
        'series_count INTEGER, is_visible_in_all_channels INTEGER, '
        'is_visible_in_all_favorites INTEGER, expiration_date TEXT, '
        'max_connections INTEGER, stalker_token TEXT)',
      );
      db.execute(
        'CREATE TABLE channels (id INTEGER PRIMARY KEY, playlist_id INTEGER, '
        'xc_id INTEGER, stalker_id TEXT, name TEXT, custom_name TEXT, '
        'url TEXT, logo TEXT, original_group_id INTEGER, tvg_id TEXT, '
        'tvg_name TEXT, position_in_playlist INTEGER, '
        'position_in_group INTEGER, is_visible INTEGER, is_blocked INTEGER, '
        'is_favorite INTEGER)',
      );
      final xcUrl =
          'xc:{"h":"https://panel.example.invalid:8080","u":"testuser","p":"fakepassword","o":"ts"}';
      db.execute(
        'INSERT INTO playlists VALUES (1, \'Big\', ?, 1, 0, 1, 0, 1200, 0, 0, 1, 1, NULL, NULL, NULL)',
        [xcUrl],
      );
      final bigLogo = 'A' * 100000;
      db.execute('BEGIN');
      final stmt = db.prepare(
        'INSERT INTO channels VALUES (?, 1, ?, NULL, ?, NULL, ?, ?, 10, ?, ?, ?, ?, 1, 0, 1)',
      );
      for (var i = 0; i < 1200; i++) {
        stmt.execute([
          i + 1,
          1000 + i,
          'Big $i',
          'https://panel.example.invalid:8080/live/testuser/fakepassword/${1000 + i}.ts',
          bigLogo,
          'big$i',
          'Big $i',
          i,
          i,
        ]);
      }
      stmt.close();
      db.execute('COMMIT');
    } finally {
      db.close();
    }
    final dbBytes = File(dbPath).readAsBytesSync();
    expect(dbBytes.length, greaterThan(100 * 1024 * 1024));
    final archive = Archive()..addFile(ArchiveFile('TvPlayer.db', dbBytes.length, dbBytes));
    final zipBytes = Uint8List.fromList(ZipEncoder().encode(archive));
    final tmbPath = '${dir.path}/large_backup.tmb';
    File(tmbPath).writeAsBytesSync(buildEnvelope(zipBytes));
    return tmbPath;
  }

  setUpAll(() {
    // Scratch lives under build/ (gitignored, 49 GB free), NOT /tmp:
    // the test VM's /tmp is a 512 MB tmpfs shared with the flutter
    // tool's own temp dir (~335 MB mid-run), so the 120 MB fixture
    // plus the 120 MB decoded DB ENOSPC the decode there. The decode
    // seam ([debugTivimateTempRoot]) routes the production temp dirs
    // to the same root.
    final scratchRoot = '${Directory.current.path}/build/test-tmp/tivimate-streaming';
    debugTivimateTempRoot = scratchRoot;
    tempDir = Directory('$scratchRoot/fixture')..createSync(recursive: true);
    largeTmbPath = buildLargeBackup(tempDir);
    largeTmbBytes = File(largeTmbPath).readAsBytesSync();
  });

  tearDownAll(() {
    debugTivimateTempRoot = null;
    final scratchRoot = Directory('${Directory.current.path}/build/test-tmp/tivimate-streaming');
    if (scratchRoot.existsSync()) scratchRoot.deleteSync(recursive: true);
  });

  test('decodeToFile round-trips the small fixture byte-for-byte, even in tiny chunks', () {
    final bytes = File('test/fixtures/tivimate/fake_backup.tmb').readAsBytesSync();
    final expected = TmbCodec.decode(bytes);
    final inPath = '${tempDir.path}/small.tmb';
    final outPath = '${tempDir.path}/small.zip';
    File(inPath).writeAsBytesSync(bytes);
    // 64-byte chunks: every chunk boundary in the file is crossed many
    // times over, so a state bug in the streaming cipher or HMAC shows.
    TmbCodec.decodeToFile(inputPath: inPath, outputPath: outPath, chunkSize: 64);
    expect(File(outPath).readAsBytesSync(), expected);
  });

  test('decodeToFile rejects a tampered trailer (HMAC mismatch)', () {
    final bytes = File('test/fixtures/tivimate/fake_backup.tmb').readAsBytesSync();
    final tampered = Uint8List.fromList(bytes)..[bytes.length - 1] ^= 0x01;
    final inPath = '${tempDir.path}/tampered.tmb';
    final outPath = '${tempDir.path}/tampered.zip';
    File(inPath).writeAsBytesSync(tampered);
    expect(
      () => TmbCodec.decodeToFile(inputPath: inPath, outputPath: outPath),
      throwsA(isA<TmbDecodeException>().having((e) => e.message, 'message', contains('integrity'))),
    );
  });

  test('file path parses the data-descriptor fixture (real TiviMate ZIP shape)', () {
    final parsed = decodeAndParseTivimateBackupFromFile('test/fixtures/tivimate/fake_backup_data_descriptors.tmb');
    expect(parsed.sources.length, 4);
    expect(parsed.sources[0].favorites.length, 3);
  });

  test('file path parses a backup with no TvPlayer.db as a typed error', () {
    expect(
      () => decodeAndParseTivimateBackupFromFile('test/fixtures/tivimate/fake_backup_no_db.tmb'),
      throwsA(isA<TivimateParseException>()),
    );
  });

  test('streaming extractor pulls only TvPlayer.db out of a multi-file ZIP', () {
    final zipPath = '${tempDir.path}/multi.zip';
    final prefs = Uint8List.fromList('prefs'.codeUnits);
    final db = Uint8List.fromList('not-a-real-db'.codeUnits);
    final archive = Archive()
      ..addFile(ArchiveFile('prefs1.xml', prefs.length, prefs))
      ..addFile(ArchiveFile('TvPlayer.db', db.length, db))
      ..addFile(ArchiveFile('prefs2.xml', prefs.length, prefs));
    File(zipPath).writeAsBytesSync(ZipEncoder().encode(archive));
    final outPath = '${tempDir.path}/extracted.db';
    extractZipEntryToFile(
      zipPath: zipPath,
      matches: (name) => name == 'TvPlayer.db' || name.endsWith('/TvPlayer.db'),
      outputPath: outPath,
    );
    expect(File(outPath).readAsBytesSync(), db);
    expect(
      () => extractZipEntryToFile(
        zipPath: zipPath,
        matches: (name) => name == 'missing.db',
        outputPath: '${tempDir.path}/missing.db',
      ),
      throwsA(isA<TivimateParseException>()),
    );
  });

  group('peak memory on a ~120 MB database (issue #32)', () {
    /// Polls this process's RSS every 5 ms from a second isolate
    /// (the decoding isolate is blocked in synchronous work, so no
    /// sampler on the same isolate could run) and reports the peak
    /// observed while [run] executes.
    Future<int> peakRssDuring(void Function() run) async {
      final receive = ReceivePort();
      final sampler = await Isolate.spawn(_rssSampler, receive.sendPort);
      final samples = <int>[];
      SendPort? stop;
      final subscription = receive.listen((message) {
        if (message is SendPort) {
          stop = message;
        } else if (message is int) {
          samples.add(message);
        }
      });
      // Let the sampler collect a baseline before the run starts.
      await Future<void>.delayed(const Duration(milliseconds: 100));
      final baseline = ProcessInfo.currentRss;
      run();
      // Drain the queued samples, then stop the sampler.
      await Future<void>.delayed(const Duration(milliseconds: 200));
      stop?.send(null);
      await Future<void>.delayed(const Duration(milliseconds: 100));
      await subscription.cancel();
      sampler.kill(priority: Isolate.immediate);
      receive.close();
      final peak = samples.isEmpty ? baseline : samples.reduce((a, b) => a > b ? a : b);
      return peak - baseline;
    }

    test('new file path peaks far below the old in-memory path', () async {
      // The new path first: it must parse the big backup correctly
      // AND stay under the bound.
      TivimateBackup? parsed;
      final newSpike = await peakRssDuring(() {
        parsed = decodeAndParseTivimateBackupFromFile(largeTmbPath);
      });
      expect(parsed, isNotNull);
      expect(parsed!.sources.length, 1);
      expect(parsed!.sources[0].favorites.length, 1200);
      expect(parsed!.sources[0].favorites[0].displayName, 'Big 0');
      // Evidence for the report: the numbers, not just the verdict.
      debugPrint('new-path RSS spike: ${newSpike ~/ (1024 * 1024)} MB');
      expect(
        newSpike,
        lessThan(80 * 1024 * 1024),
        reason: 'streaming decode spiked RSS by ${newSpike ~/ (1024 * 1024)} MB — '
            'the full database must never sit in memory',
      );

      // Control — the pre-1.6.50 steps on the same fixture bytes
      // (in-memory decrypt + ZipDecoder + a second copy of the
      // database). Same harness, same fixture: it must blow past the
      // bound, proving the measurement discriminates and the new
      // path's pass is real, not a tautology.
      final oldSpike = await peakRssDuring(() {
        final zipBytes = TmbCodec.decode(largeTmbBytes);
        final archive = ZipDecoder().decodeBytes(zipBytes);
        final dbFile = archive.files.firstWhere((f) => f.name == 'TvPlayer.db');
        final dbBytes = Uint8List.fromList(dbFile.content as List<int>);
        expect(dbBytes.length, greaterThan(100 * 1024 * 1024));
      });
      expect(
        oldSpike,
        greaterThan(100 * 1024 * 1024),
        reason: 'old in-memory steps spiked RSS by only ${oldSpike ~/ (1024 * 1024)} MB — '
            'the fixture no longer discriminates old from new',
      );
      debugPrint('old-path RSS spike: ${oldSpike ~/ (1024 * 1024)} MB');
    }, timeout: const Timeout(Duration(minutes: 3)));
  });
}

/// RSS sampler isolate entry point: sends its stop [SendPort] first,
/// then this process's current RSS every 5 ms until told to stop.
void _rssSampler(SendPort port) async {
  final stopPort = ReceivePort();
  port.send(stopPort.sendPort);
  var stopped = false;
  stopPort.listen((_) {
    stopped = true;
  });
  while (!stopped) {
    port.send(ProcessInfo.currentRss);
    await Future<void>.delayed(const Duration(milliseconds: 5));
  }
  stopPort.close();
}
