// Failing-first tests for 1.6.58 F9 — negative caching for dead
// artwork URLs.
//
// #50's dead logo host cost 8 failed loads of the same image, every
// one a 10 s connect timeout. A URL that fails is now remembered for
// 10 minutes in-session: the tile renders its error UI immediately
// instead of burning another timeout per row visit. This stops wasted
// requests — it does NOT fix logos; a dead host stays dead.
//
// The first load is driven inside [tester.runAsync] with a fake path
// provider (the tester file's shape): the cache manager does real
// async disk/network I/O, which never completes in the testWidgets
// fake-async zone — without `runAsync` the first load's error never
// fires and `errors` stays empty.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:plezy/utils/media_image_helper.dart';
import 'package:plezy/widgets/optimized_media_image.dart';

import '../test_helpers/io_fakes.dart';

void main() {
  late Directory tmpRoot;
  late PathProviderPlatform previousPathProvider;

  setUp(() {
    tmpRoot = Directory.systemTemp.createTempSync('omi_1_6_58_programmer_');
    previousPathProvider = PathProviderPlatform.instance;
    PathProviderPlatform.instance = FakePathProvider(tmpRoot);
    OptimizedMediaImage.debugResetFailedArtworkUrlsForTesting();
  });
  tearDown(() {
    OptimizedMediaImage.debugResetFailedArtworkUrlsForTesting();
    PathProviderPlatform.instance = previousPathProvider;
    if (tmpRoot.existsSync()) tmpRoot.deleteSync(recursive: true);
  });

  testWidgets('a failed URL renders the cached failure without a second network attempt', (tester) async {
    const deadUrl = 'https://example.invalid/f9-dead-logo.png';
    final errors = <dynamic>[];
    Widget buildTile() => MaterialApp(
      home: SizedBox(
        width: 160,
        height: 90,
        child: OptimizedMediaImage.thumb(
          imagePath: deadUrl,
          width: 160,
          height: 90,
          errorWidget: (context, url, error) {
            errors.add(error);
            return const Text('error-tile', textDirection: TextDirection.ltr);
          },
        ),
      ),
    );

    // First load: the network attempt fails, the error tile renders.
    // Real async I/O: drive it in runAsync so the failure lands.
    await tester.runAsync(() async {
      await tester.pumpWidget(buildTile());
      await Future<void>.delayed(const Duration(seconds: 3));
      await tester.pump();
      await Future<void>.delayed(const Duration(seconds: 2));
      await tester.pump();
    });
    expect(errors, isNotEmpty, reason: 'the first load must attempt the network and fail');
    expect(errors.last, isNot(isA<NegativeCachedImageUrl>()));
    expect(find.text('error-tile'), findsOneWidget);

    // Second build of the SAME url: the negative cache short-circuits
    // — the error tile renders synchronously, with the cached-failure
    // error, and no Image widget (no network attempt) is built.
    errors.clear();
    await tester.pumpWidget(buildTile());
    await tester.pump();

    expect(
      errors,
      hasLength(1),
      reason: 'the cached failure must render the error tile synchronously, without waiting on a network attempt',
    );
    expect(errors.single, isA<NegativeCachedImageUrl>());
    expect(find.byType(Image), findsNothing, reason: 'no Image widget means no network attempt was started');
    expect(find.text('error-tile'), findsOneWidget);
  });

  testWidgets('clearing the cache retries the URL', (tester) async {
    const deadUrl = 'https://example.invalid/f9-dead-logo-retry.png';
    final errors = <dynamic>[];
    Widget buildTile() => MaterialApp(
      home: SizedBox(
        width: 160,
        height: 90,
        child: OptimizedMediaImage.thumb(
          imagePath: deadUrl,
          width: 160,
          height: 90,
          errorWidget: (context, url, error) {
            errors.add(error);
            return const Text('error-tile', textDirection: TextDirection.ltr);
          },
        ),
      ),
    );

    await tester.runAsync(() async {
      await tester.pumpWidget(buildTile());
      await Future<void>.delayed(const Duration(seconds: 3));
      await tester.pump();
      await Future<void>.delayed(const Duration(seconds: 2));
      await tester.pump();
    });
    expect(errors, isNotEmpty);

    // Reset (as a fresh session would): the next build attempts the
    // network again instead of serving the cached failure.
    OptimizedMediaImage.debugResetFailedArtworkUrlsForTesting();
    errors.clear();
    await tester.pumpWidget(buildTile());
    await tester.pump();

    // The retried attempt fails fast in the harness (a real DNS/proxy
    // 400 lands within one pump), so `errors` may already hold the
    // fresh failure — the distinguishing check is that it is NOT the
    // cached-failure marker: a served cached failure reports
    // NegativeCachedImageUrl, a fresh network attempt reports the
    // real HttpException.
    expect(
      errors,
      everyElement(isNot(isA<NegativeCachedImageUrl>())),
      reason: 'after a reset the tile must attempt the network again, not serve the cached failure',
    );
    expect(find.byType(Image), findsWidgets, reason: 'a retried URL builds its Image again');
  });
}
