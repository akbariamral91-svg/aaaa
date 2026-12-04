import 'package:crypto_box/crypto/crypto_core.dart';
import 'package:crypto_box/crypto/key_generator.dart';
import 'package:flutter_test/flutter_test.dart';

const _key = '123456789012345678901234567890';

void main() {
  group('round trip', () {
    test('short text', () async {
      final enc = await encryptToText('hello world', _key);
      expect(enc.startsWith('TGCB1.'), isTrue);
      expect(await decryptFromText(enc, _key), 'hello world');
    });

    test('Persian text', () async {
      const text = 'سلام دنیا! این یک متن آزمایشی فارسی است ۱۲۳';
      final enc = await encryptToText(text, _key);
      expect(await decryptFromText(enc, _key), text);
    });

    test('text bigger than 3 chunks', () async {
      final text = List.generate(30000, (i) => 'line $i ی').join('\n');
      expect(text.length, greaterThan(200 * 1024));
      final enc = await encryptToText(text, _key);
      expect(await decryptFromText(enc, _key), text);
    });

    test('whitespace in payload is ignored', () async {
      final enc = await encryptToText('spaced', _key);
      final spaced = '${enc.substring(0, 20)}\n ${enc.substring(20)}';
      expect(await decryptFromText(spaced, _key), 'spaced');
    });
  });

  group('failures', () {
    test('wrong key fails', () async {
      final enc = await encryptToText('secret', _key);
      expect(
        () => decryptFromText(enc, '999999999999'),
        throwsA(isA<CryptoException>()),
      );
    });

    test('tampered ciphertext fails', () async {
      final enc = await encryptToText('secret message', _key);
      final body = enc.substring(kTextPrefix.length);
      final pos = body.length - 6;
      final flipped = body[pos] == 'A' ? 'B' : 'A';
      final bad = '$kTextPrefix${body.substring(0, pos)}$flipped${body.substring(pos + 1)}';
      expect(() => decryptFromText(bad, _key), throwsA(isA<CryptoException>()));
    });

    test('unsupported format is rejected', () {
      expect(
        () => decryptFromText('hello', _key),
        throwsA(isA<CryptoException>()),
      );
    });

    test('empty plaintext is rejected', () {
      expect(() => encryptToText('', _key), throwsA(isA<CryptoException>()));
    });
  });

  group('key generator', () {
    test('returns only digits with requested length', () {
      for (final len in [12, 30, 77, 100]) {
        final k = generateNumericKey(len);
        expect(k.length, len);
        expect(RegExp(r'^[0-9]+$').hasMatch(k), isTrue);
      }
    });
  });
}
