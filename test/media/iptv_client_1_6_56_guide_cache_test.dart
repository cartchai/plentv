import 'package:flutter_test/flutter_test.dart';
import 'package:plezy/connection/connection.dart';
import 'package:plezy/media/iptv_client.dart';
import 'package:plezy/services/iptv/iptv_search_index.dart';
import 'package:plezy/services/iptv/xtream_api.dart';
import 'package:plezy/services/settings_service.dart';

import '../test_helpers/prefs.dart';

/// PlenTV 1.6.56 — guide-materialize chunking + relief-valve thrash.
///
/// #45: guide-materialize 19x over threshold (worst 35,573 ms) while the
/// relief valve tripped 9x and freed ~0 MB. The loop: the valve's
/// `dropCatalogFromMemory` invalidated the guide channel cache, so the
/// next guide access re-materialized the whole 17k-channel guide
/// (isolate spawn + 35k-object round-trip + UI-thread cache build),
/// RSS went high again, and the valve tripped again.
///
/// The fix has two halves, both proven here through the real
/// `iptvChannels()` path over a seeded in-memory index:
/// (a) the post-isolate cache build yields to the event loop every N
///     rows (the chunk seam counts the yields);
/// (b) the relief drop keeps the guide channel list + the by-key map
///     (the VOD/series memos — the actual heap — still drop), so a
///     trip no longer forces a re-materialize.
///
/// Failing-first: on base the chunk seam statics do not exist (compile
/// failure) and the drop invalidates the cache (identical() fails).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    resetSharedPreferencesForTest();
    await SettingsService.getInstance();
    IptvClient.debugGuideCacheChunkSize = 2000;
    IptvClient.debugGuideCacheChunkYields = 0;
  });

  tearDown(() {
    IptvClient.debugGuideCacheChunkSize = 2000;
    IptvClient.debugGuideCacheChunkYields = 0;
  });

  Future<IptvClient> clientWithSeededIndex({int rowCount = 25}) async {
    final index = IptvSearchIndex.memory();
    final rows = List.generate(
      rowCount,
      (i) => XtreamLiveStream(streamId: 100 + i, name: 'Channel ${100 + i}', categoryId: '1', epgChannelId: 'ch${100 + i}'),
    );
    index.replaceType(
      connectionId: 'trex',
      type: IptvSearchIndex.typeLive,
      rows: rows.map(IptvSearchIndexRow.fromLive).toList(),
      categories: const {'1': 'General'},
      // Fresh stamp: no background catalog sync is due during the load.
      syncStampMs: DateTime.now().millisecondsSinceEpoch,
    );
    addTearDown(index.close);
    final client = IptvClient.xtream(xtreamConnection: _trexConnection());
    client.testSearchIndex = index;
    addTearDown(client.close);
    return client;
  }

  test('guide cache build yields every chunk while materializing', () async {
    IptvClient.debugGuideCacheChunkSize = 10;
    final client = await clientWithSeededIndex(rowCount: 25);
    final channels = await client.iptvChannels();
    expect(channels.length, 25);
    // 25 rows at 10/ chunk: the stream-map fill yields twice (rows 10
    // and 20) and the key→index build yields twice more.
    expect(IptvClient.debugGuideCacheChunkYields, greaterThanOrEqualTo(2));
  });

  test('relief drop keeps the guide channel list (no re-materialize)', () async {
    final client = await clientWithSeededIndex(rowCount: 25);
    final first = await client.iptvChannels();
    expect(first.length, 25);
    expect(client.epgChannelIdForChannelKey('100'), 'ch100');

    client.dropCatalogFromMemory();

    // The cached list serves again — the identical object, not a fresh
    // materialization — and the by-key map still resolves EPG ids.
    final second = await client.iptvChannels();
    expect(identical(first, second), isTrue);
    expect(client.epgChannelIdForChannelKey('100'), 'ch100');
  });

}

XtreamConnection _trexConnection() => XtreamConnection(
  id: 'trex',
  name: 'Trex',
  serverUrl: 'https://panel.example.com:8080',
  username: 'user',
  password: 'pass',
  createdAt: DateTime.utc(2026, 11, 6),
);
