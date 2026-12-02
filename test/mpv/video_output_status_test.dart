// 1.6.54 §9.4 — the full readiness predicate, Dart-side.
//
// The gate polls VideoOutputStatus instead of the bare boolean, so the
// fields must survive the channel (fromMap) and the blocking reason
// must name the failing clause. No player, no channels: pure values.
import 'package:flutter_test/flutter_test.dart';
import 'package:plezy/mpv/player/video_output_status.dart';

void main() {
  group('VideoOutputStatus', () {
    VideoOutputStatus settled({
      bool ready = true,
      bool hasAttachedRealSurface = true,
      int attachedSurfaceGeneration = 3,
      int currentSurfaceGeneration = 3,
      bool videoOutputRestoring = false,
      bool formatRejected = false,
      int msSinceSurfaceChange = 1200,
      bool? osdVisible,
    }) => VideoOutputStatus(
          ready: ready,
          hasAttachedRealSurface: hasAttachedRealSurface,
          attachedSurfaceGeneration: attachedSurfaceGeneration,
          currentSurfaceGeneration: currentSurfaceGeneration,
          videoOutputRestoring: videoOutputRestoring,
          formatRejected: formatRejected,
          msSinceSurfaceChange: msSinceSurfaceChange,
          osdVisible: osdVisible,
        );

    test('fromMap parses every field from the channel payload', () {
      final status = VideoOutputStatus.fromMap({
        'ready': false,
        'hasAttachedRealSurface': true,
        'attachedSurfaceGeneration': 2,
        'currentSurfaceGeneration': 3,
        'videoOutputRestoring': true,
        'formatRejected': true,
        'msSinceSurfaceChange': 100,
        'osdVisible': true,
      });

      expect(status.ready, isFalse);
      expect(status.hasAttachedRealSurface, isTrue);
      expect(status.attachedSurfaceGeneration, 2);
      expect(status.currentSurfaceGeneration, 3);
      expect(status.videoOutputRestoring, isTrue);
      expect(status.formatRejected, isTrue);
      expect(status.msSinceSurfaceChange, 100);
      expect(status.osdVisible, isTrue);
    });

    test('fromMap tolerates missing keys — the channel may omit fields', () {
      final status = VideoOutputStatus.fromMap({'ready': true});

      expect(status.ready, isTrue);
      expect(status.hasAttachedRealSurface, isFalse);
      expect(status.attachedSurfaceGeneration, -1);
      expect(status.currentSurfaceGeneration, -1);
      expect(status.videoOutputRestoring, isFalse);
      expect(status.formatRejected, isFalse);
      expect(status.msSinceSurfaceChange, -1);
      expect(status.osdVisible, isNull);
    });

    test('fromMap treats an empty payload as unknown', () {
      final status = VideoOutputStatus.fromMap(const {});

      expect(status.ready, isTrue);
      expect(status.hasAttachedRealSurface, isFalse);
      expect(status.attachedSurfaceGeneration, -1);
      expect(status.currentSurfaceGeneration, -1);
      expect(status.msSinceSurfaceChange, -1);
      expect(status.osdVisible, isNull);
      expect(status.blockingReason, isNull);
    });

    test('unknown reports ready and blocks nothing', () {
      final status = VideoOutputStatus.unknown();

      expect(status.ready, isTrue);
      expect(status.blockingReason, isNull);
    });

    test('blockingReason names the failing clause, rejection first', () {
      expect(settled().blockingReason, isNull);
      expect(settled(ready: false, formatRejected: true).blockingReason, 'format-rejected');
      expect(
        settled(ready: false, hasAttachedRealSurface: false).blockingReason,
        'no-surface',
      );
      expect(
        settled(ready: false, videoOutputRestoring: true).blockingReason,
        'restoring',
      );
      expect(
        settled(ready: false, attachedSurfaceGeneration: 2).blockingReason,
        'surface-generation',
      );
      expect(
        settled(ready: false, msSinceSurfaceChange: 100).blockingReason,
        startsWith('surface-unstable'),
      );
      expect(
        settled(ready: false, msSinceSurfaceChange: 600).blockingReason,
        isNull,
        reason: 'a surface change 600ms ago is settled',
      );
      expect(
        settled(ready: false, msSinceSurfaceChange: -1).blockingReason,
        isNull,
        reason: 'no surface change ever recorded has nothing to settle',
      );
      // Rejection wins over every other failing clause.
      expect(
        settled(
          ready: false,
          formatRejected: true,
          hasAttachedRealSurface: false,
          msSinceSurfaceChange: 0,
        ).blockingReason,
        'format-rejected',
      );
    });

    test('describe names the fields the reveal log records', () {
      final described = settled(
        attachedSurfaceGeneration: 2,
        currentSurfaceGeneration: 3,
        msSinceSurfaceChange: 100,
        osdVisible: false,
      ).describe();

      expect(described, contains('ready=true'));
      expect(described, contains('attachedGen=2 currentGen=3'));
      expect(described, contains('msSinceSurfaceChange=100'));
      expect(described, contains('osd=gone'));
    });
  });
}
