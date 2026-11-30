import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:plezy/services/tivimate/tmb_codec.dart';

/// Codec tests against the synthetic fixture built by
/// `test/fixtures/tivimate/generate_fake_backup.py` (fake data only —
/// `example.invalid` hosts, `testuser`, the literal `fakepassword`).
/// The fixture is the cross-language proof: Python hashlib/hmac +
/// openssl AES-CTR on the build side, pointycastle on the Dart side.
void main() {
  Uint8List readFixture(String name) {
    return File('test/fixtures/tivimate/$name').readAsBytesSync();
  }

  test('decode returns the inner ZIP (PK header) for the synthetic backup', () {
    final zip = TmbCodec.decode(readFixture('fake_backup.tmb'));
    expect(zip.length, greaterThan(100));
    // ZIP local file header signature 'PK\x03\x04'.
    expect(zip[0], 0x50);
    expect(zip[1], 0x4B);
    expect(zip[2], 0x03);
    expect(zip[3], 0x04);
  });

  test('decode rejects a tampered trailer (HMAC mismatch)', () {
    final bytes = readFixture('fake_backup.tmb');
    final tampered = Uint8List.fromList(bytes)..[bytes.length - 1] ^= 0x01;
    expect(
      () => TmbCodec.decode(tampered),
      throwsA(isA<TmbDecodeException>().having((e) => e.message, 'message', contains('integrity'))),
    );
  });

  test('decode rejects a tampered payload (HMAC mismatch)', () {
    final bytes = readFixture('fake_backup.tmb');
    final tampered = Uint8List.fromList(bytes)..[100] ^= 0x01;
    expect(() => TmbCodec.decode(tampered), throwsA(isA<TmbDecodeException>()));
  });

  test('decode rejects a wrong envelope version', () {
    final bytes = readFixture('fake_backup.tmb');
    final tampered = Uint8List.fromList(bytes)..[0] = 0x02;
    expect(
      () => TmbCodec.decode(tampered),
      throwsA(isA<TmbDecodeException>().having((e) => e.message, 'message', contains('version'))),
    );
  });

  test('decode rejects a wrong iteration count', () {
    final bytes = readFixture('fake_backup.tmb');
    final tampered = Uint8List.fromList(bytes);
    tampered[17] = 0;
    tampered[18] = 1;
    tampered[19] = 0x86;
    tampered[20] = 0x9F; // 99999, not 100000
    expect(() => TmbCodec.decode(tampered), throwsA(isA<TmbDecodeException>()));
  });

  test('decode rejects a truncated file', () {
    final bytes = readFixture('fake_backup.tmb');
    expect(
      () => TmbCodec.decode(bytes.sublist(0, 40)),
      throwsA(isA<TmbDecodeException>()),
    );
    expect(() => TmbCodec.decode(Uint8List(0)), throwsA(isA<TmbDecodeException>()));
  });

  test('deriveKey is deterministic and 32 bytes', () {
    final salt = Uint8List.fromList(List.generate(16, (i) => i));
    final a = TmbCodec.deriveKey(salt);
    final b = TmbCodec.deriveKey(salt);
    expect(a.length, 32);
    expect(a, b);
    final other = TmbCodec.deriveKey(Uint8List.fromList(List.generate(16, (i) => i + 1)));
    expect(other, isNot(a));
  });
}
