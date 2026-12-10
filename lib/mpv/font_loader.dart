import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';

import '../utils/app_logger.dart';

/// One bundled subtitle font: its asset, the file name libass sees, and the
/// asset's byte length, which is what decides whether an extracted copy is
/// current. The cache directory outlives app updates, so "the file exists"
/// says nothing about which build wrote it; the length does, at the cost of
/// one stat. Every [SubtitleFontLoader.fonts] length is pinned to the real
/// asset by `test/mpv/font_loader_test.dart`, so regenerating a font without
/// updating its length fails the test instead of shipping the stale copy.
class SubtitleFont {
  const SubtitleFont({required this.asset, required this.fileName, required this.length});

  final String asset;
  final String fileName;
  final int length;
}

/// Extracts the subtitle font from Flutter assets to the cache directory
/// for libass subtitles.
///
/// 1.6.60 size slim-down: the font is a Latin subset of GoNotoCurrent
/// (satbyy/go-noto-universal v7.0) — Basic Latin, Latin-1 Supplement,
/// Latin Extended A/B, IPA, Greek, Cyrillic, general punctuation,
/// currency and letterlike symbols — 167 KB instead of the full
/// 14.7 MB CJK font. CJK ideographs and Hangul syllables have NO
/// candidate any more, so subtitles in Chinese, Japanese or Korean
/// render as missing glyphs: that is the explicit trade for ~8.3 MB
/// of APK room (stored bytes — the font is deflate-compressed in the
/// APK, so the 16.5 MB of uncompressed font removed saves 8.27 MB on
/// disk: primary 7,570,512 → 96,194 stored, companion 793,828 → 0),
/// decided so the fvp mini-player engine fits under the 160 MB cap.
/// It does NOT by itself save x86_64 (see the 1.6.60 release notes):
/// that ABI still breaches by ~5–6 MB and needs the MASQUE tunnel
/// lever or a coordinator decision.
/// The Android libmpv build has no fontconfig/system-font fallback, so
/// libass can only find glyphs in this directory; it only considers
/// fonts whose name-table family equals the requested `sub-font`
/// ([fontName]) and then picks, per codepoint, the candidate that has
/// the glyph. The subset keeps the upstream family name, so it still
/// resolves exactly as before for the scripts it covers.
class SubtitleFontLoader {
  static const String _fontName = 'Go Noto Current-Regular';

  /// Font files extracted to the subtitle fonts directory. A single
  /// file since 1.6.60: the Hangul companion
  /// (assets/go-noto-kurrent-hangul.ttf, 1,976,696 bytes) was removed
  /// with the slim-down — see the class docs for the trade-off. The
  /// generator script `scripts/codegen/generate_hangul_subtitle_font.py`
  /// is orphaned by that removal; it is not deleted here so the
  /// companion can be rebuilt if the trade-off is ever reversed.
  static const List<SubtitleFont> fonts = [
    SubtitleFont(
      asset: 'assets/go-noto-current-regular.ttf',
      fileName: 'go-noto-current-regular.ttf',
      length: 167024,
    ),
  ];

  /// Suffix of a copy still being written; a leftover one is stale by definition.
  static const String _partialSuffix = '.partial';

  /// In-memory cache of the resolved font directory. The filesystem work
  /// (temp dir lookup, length checks, asset extraction) is idempotent per
  /// process — caching the result skips ~20ms on every subsequent Player
  /// instantiation.
  static Future<String?>? _cachedFontDir;

  static Future<String?> loadSubtitleFont() {
    return _cachedFontDir ??= _loadSubtitleFontOnce();
  }

  /// Forget the resolved directory so the next [loadSubtitleFont] re-runs the
  /// extraction against the current temp directory.
  @visibleForTesting
  static void resetForTesting() {
    _cachedFontDir = null;
  }

  static Future<String?> _loadSubtitleFontOnce() async {
    try {
      final cacheDir = await getTemporaryDirectory();
      final fontDir = Directory(path.join(cacheDir.path, 'subtitle_fonts'));
      await fontDir.create(recursive: true);

      // libass loads every file in the directory, so anything that is not a
      // current copy of a bundled font has to go: an earlier build's version
      // of the same file name, a copy truncated by a crash, an interrupted
      // write. Length is the currency check; a file of the right name and
      // length is a copy of the asset this build ships.
      final expected = {for (final font in fonts) font.fileName: font.length};
      final current = <String>{};
      await for (final entry in fontDir.list(followLinks: false)) {
        final name = path.basename(entry.path);
        if (entry is File && expected[name] == await entry.length()) {
          current.add(name);
        } else {
          await entry.delete(recursive: true);
        }
      }

      for (final font in fonts) {
        if (current.contains(font.fileName)) continue;
        final data = await rootBundle.load(font.asset);
        final partial = File(path.join(fontDir.path, font.fileName + _partialSuffix));
        await partial.writeAsBytes(data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes), flush: true);
        await partial.rename(path.join(fontDir.path, font.fileName));
      }

      return fontDir.path;
    } catch (e, st) {
      appLogger.w('Failed to load subtitle font', error: e, stackTrace: st);
      return null;
    }
  }

  static String get fontName => _fontName;
}
