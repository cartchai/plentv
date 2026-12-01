import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:pointycastle/export.dart';

/// Decode a TiviMate `.tmb` backup envelope (v1) into the inner ZIP bytes.
///
/// Envelope layout (tidyTIVI, MIT — ported from `tmb_codec.py`,
/// `derive_seed` / `decode_native`; the encode / seed machinery is NOT
/// ported — PlenTV only ever reads backups):
///
///   byte 0: version `01`
///   bytes 1–16: 16-byte salt
///   bytes 17–20: big-endian iteration count (must be 100000)
///   bytes 21–36: 16-byte AES-CTR initial counter
///   bytes 37..len-32: AES-256-CTR encrypted ZIP
///   last 32 bytes: HMAC-SHA256 of all preceding bytes, same key as AES
///
/// Key derivation: PBKDF2-HMAC-SHA256, 100,000 iterations, 32 output
/// bytes; salt = header salt + a fixed 16-byte suffix; password = a
/// fixed app-format constant. It is NOT a user password or token —
/// TiviMate backups are not user-encrypted, and there is nothing here
/// to keep secret beyond the backup file itself (which contains the
/// user's provider login and is treated as sensitive by the importer).
///
/// Every failure is a [TmbDecodeException] with a plain-language message
/// — never a crash, never a log of file bytes.
class TmbDecodeException implements Exception {
  /// Plain-language reason, safe to show the user.
  final String message;

  const TmbDecodeException(this.message);

  @override
  String toString() => 'TmbDecodeException: $message';
}

class TmbCodec {
  /// Supported envelope version (byte 0).
  static const int supportedVersion = 1;

  /// PBKDF2 iteration count the header must carry (bytes 17–20).
  static const int expectedIterations = 100000;

  /// Fixed 16-byte suffix appended to the header salt before PBKDF2
  /// (hex `6b39486d3478527051326e5662543777`, ASCII `k9Hm4xRpQ2nVbT7w`).
  static const String _saltSuffixHex = '6b39486d3478527051326e5662543777';

  /// Fixed app-format password, UTF-16LE, 27 code units. Decoded to a
  /// string and UTF-8 encoded for PBKDF2, exactly as tidyTIVI's
  /// `derive_seed` does. All code units are below 0x80, so the UTF-8
  /// form is the low byte of each unit.
  static const String _passwordUtf16LeHex =
      '020030006200300060000d001600190037002a002f00020062000600040001001c000d00020001004000020004006c00040037000600';

  static Uint8List _hexToBytes(String hex) {
    final out = Uint8List(hex.length ~/ 2);
    for (var i = 0; i < out.length; i++) {
      out[i] = int.parse(hex.substring(i * 2, i * 2 + 2), radix: 16);
    }
    return out;
  }

  /// The PBKDF2 password bytes (UTF-8 of the decoded UTF-16LE constant).
  @visibleForTesting
  static Uint8List get passwordBytes {
    final utf16 = _hexToBytes(_passwordUtf16LeHex);
    final units = Uint16List.view(utf16.buffer);
    return Uint8List.fromList(utf8.encode(String.fromCharCodes(units)));
  }

  /// Derive the 32-byte envelope key from a 16-byte header salt.
  @visibleForTesting
  static Uint8List deriveKey(Uint8List salt) {
    final fullSalt = Uint8List.fromList([...salt, ..._hexToBytes(_saltSuffixHex)]);
    final derivator = PBKDF2KeyDerivator(HMac(SHA256Digest(), 64));
    derivator.init(Pbkdf2Parameters(fullSalt, expectedIterations, 32));
    final key = Uint8List(32);
    derivator.deriveKey(passwordBytes, 0, key, 0);
    return key;
  }

  /// Decode [bytes] (the whole `.tmb` file) into the inner ZIP bytes.
  ///
  /// Throws [TmbDecodeException] when the envelope is not a v1
  /// TiviMate backup, the iteration count differs, the HMAC does not
  /// verify, or the file is truncated.
  static Uint8List decode(Uint8List bytes) {
    // Header (37) + HMAC trailer (32) + at least 1 byte of payload.
    if (bytes.length < 70) {
      throw const TmbDecodeException(
        "That doesn't look like a TiviMate backup — the file is too short.",
      );
    }
    if (bytes[0] != supportedVersion) {
      throw const TmbDecodeException(
        "That doesn't look like a TiviMate backup — unsupported backup version.",
      );
    }
    final salt = bytes.sublist(1, 17);
    final iterations =
        (bytes[17] << 24) | (bytes[18] << 16) | (bytes[19] << 8) | bytes[20];
    if (iterations != expectedIterations) {
      throw const TmbDecodeException(
        'Unsupported TiviMate backup version — unexpected key settings.',
      );
    }
    final counter = bytes.sublist(21, 37);
    final encrypted = bytes.sublist(37, bytes.length - 32);
    final trailer = bytes.sublist(bytes.length - 32);

    final key = deriveKey(salt);

    final hmac = HMac(SHA256Digest(), 64)..init(KeyParameter(key));
    final computed = hmac.process(bytes.sublist(0, bytes.length - 32));
    var match = computed.length == trailer.length;
    for (var i = 0; i < computed.length && i < trailer.length; i++) {
      if (computed[i] != trailer[i]) match = false;
    }
    if (!match) {
      throw const TmbDecodeException(
        "That doesn't look like a TiviMate backup — the file failed its integrity check.",
      );
    }

    final cipher = CTRStreamCipher(AESEngine())
      // CTR encryption and decryption are the same operation; the
      // direction flag only selects the keystream, which is identical.
      ..init(true, ParametersWithIV(KeyParameter(key), counter));
    final zip = Uint8List(encrypted.length);
    cipher.processBytes(encrypted, 0, encrypted.length, zip, 0);
    return zip;
  }

  /// Stream-decode a `.tmb` file on disk into a ZIP file on disk.
  ///
  /// 1.6.50 (issue #32): [decode] holds the whole backup in memory
  /// several times over — the ciphertext, the HMAC input copy, the
  /// decrypted ZIP — and the caller held the file bytes too, plus the
  /// isolate-message copy. On the 32-bit Streamer that OOMs an 87 MB
  /// backup (the failing thread was the UI isolate, which held the
  /// `readAsBytes` copy and the isolate-message copy while the EPG
  /// sweep ran). This path never holds more than [chunkSize] bytes of
  /// file data in memory at once: the HMAC is computed incrementally
  /// over the file in chunks, then the ciphertext is decrypted chunk
  /// by chunk (AES-CTR state carries across chunks) straight into the
  /// output file. Same checks as [decode] — version, iteration count,
  /// HMAC, truncation — all as [TmbDecodeException].
  static void decodeToFile({
    required String inputPath,
    required String outputPath,
    int chunkSize = 1024 * 1024,
  }) {
    if (chunkSize < 1) throw ArgumentError.value(chunkSize, 'chunkSize', 'must be positive');
    final input = File(inputPath).openSync(mode: FileMode.read);
    try {
      final fileLength = input.lengthSync();
      // Header (37) + HMAC trailer (32) + at least 1 byte of payload.
      if (fileLength < 70) {
        throw const TmbDecodeException(
          "That doesn't look like a TiviMate backup — the file is too short.",
        );
      }
      final header = input.readSync(37);
      if (header[0] != supportedVersion) {
        throw const TmbDecodeException(
          "That doesn't look like a TiviMate backup — unsupported backup version.",
        );
      }
      final salt = Uint8List.fromList(header.sublist(1, 17));
      final iterations = (header[17] << 24) | (header[18] << 16) | (header[19] << 8) | header[20];
      if (iterations != expectedIterations) {
        throw const TmbDecodeException(
          'Unsupported TiviMate backup version — unexpected key settings.',
        );
      }
      final counter = Uint8List.fromList(header.sublist(21, 37));
      final key = deriveKey(salt);

      // Pass 1 — HMAC over bytes [0, fileLength - 32), in chunks.
      // The trailer is the last 32 bytes; nothing past it is hashed.
      final hmac = HMac(SHA256Digest(), 64)..init(KeyParameter(key));
      final chunk = Uint8List(chunkSize);
      input.setPositionSync(0);
      var remaining = fileLength - 32;
      while (remaining > 0) {
        final toRead = remaining < chunkSize ? remaining : chunkSize;
        final read = input.readIntoSync(chunk, 0, toRead);
        if (read == 0) break; // File shrank under us — the length check below catches it.
        hmac.update(chunk, 0, read);
        remaining -= read;
      }
      if (remaining != 0) {
        throw const TmbDecodeException(
          "That doesn't look like a TiviMate backup — the file is truncated.",
        );
      }
      final computed = Uint8List(32);
      hmac.doFinal(computed, 0);
      input.setPositionSync(fileLength - 32);
      final trailer = input.readSync(32);
      var match = computed.length == trailer.length;
      for (var i = 0; i < computed.length && i < trailer.length; i++) {
        if (computed[i] != trailer[i]) match = false;
      }
      if (!match) {
        throw const TmbDecodeException(
          "That doesn't look like a TiviMate backup — the file failed its integrity check.",
        );
      }

      // Pass 2 — decrypt bytes [37, fileLength - 32) chunk by chunk
      // into the output file. CTR state carries across processBytes
      // calls, so chunk boundaries are invisible to the cipher.
      final cipher = CTRStreamCipher(AESEngine())
        ..init(true, ParametersWithIV(KeyParameter(key), counter));
      final out = File(outputPath).openSync(mode: FileMode.write);
      try {
        input.setPositionSync(37);
        var cipherRemaining = fileLength - 32 - 37;
        final plain = Uint8List(chunkSize);
        while (cipherRemaining > 0) {
          final toRead = cipherRemaining < chunkSize ? cipherRemaining : chunkSize;
          final read = input.readIntoSync(chunk, 0, toRead);
          if (read == 0) break;
          // CTR output is exactly as long as its input; processBytes
          // returns void, so the input length is the written length.
          cipher.processBytes(chunk, 0, read, plain, 0);
          out.writeFromSync(plain, 0, read);
          cipherRemaining -= read;
        }
        if (cipherRemaining != 0) {
          throw const TmbDecodeException(
            "That doesn't look like a TiviMate backup — the file is truncated.",
          );
        }
      } finally {
        out.closeSync();
      }
    } finally {
      input.closeSync();
    }
  }
}
