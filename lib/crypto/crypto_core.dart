import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

/// Binary / text format constants (must match the Telegram bot exactly).
const int kHeaderLength = 32;
const int kTagLength = 16;
const int kSaltLength = 16;
const int kNoncePrefixLength = 8;
const int kDefaultChunkExp = 16;
const int kMinChunkExp = 10;
const int kMaxChunkExp = 20;
const int kPbkdf2Iterations = 100000;
const int kMaxPlaintextBytes = 5 * 1024 * 1024;
const String kTextPrefix = 'TGCB1.';
const String _kHkdfInfo = 'tg-crypto-bot/v1/aes-256-gcm';
const List<int> _kMagic = [84, 71, 67, 66]; // "TGCB"

final RegExp _keyPattern = RegExp(r'^[0-9]{1,256}$');
final RegExp _base64UrlPattern = RegExp(r'^[A-Za-z0-9_-]*$');

/// Kinds of failures reported by the crypto layer.
enum CryptoErrorKind {
  invalidKey,
  emptyInput,
  tooLarge,
  unsupportedFormat,
  corrupted,
  internal,
}

/// Exception thrown by encrypt/decrypt functions.
class CryptoException implements Exception {
  final CryptoErrorKind kind;
  final String message;
  const CryptoException(this.kind, [this.message = '']);

  @override
  String toString() => 'CryptoException($kind): $message';
}

/// Returns true when [key] is a valid digits-only key (1..256 digits).
bool isValidKey(String key) => _keyPattern.hasMatch(key);

/// Derives the AES-256 key: PBKDF2-HMAC-SHA256 followed by HKDF-SHA256.
Future<SecretKey> deriveAesKey(Uint8List keyBytes, Uint8List salt) async {
  final pbkdf2 = Pbkdf2(
    macAlgorithm: Hmac.sha256(),
    iterations: kPbkdf2Iterations,
    bits: 256,
  );
  final stretched = await pbkdf2.deriveKey(
    secretKey: SecretKey(keyBytes),
    nonce: salt,
  );
  final hkdf = Hkdf(hmac: Hmac.sha256(), outputLength: 32);
  return hkdf.deriveKey(
    secretKey: stretched,
    nonce: salt,
    info: utf8.encode(_kHkdfInfo),
  );
}

Uint8List _randomBytes(Random rng, int length) {
  final out = Uint8List(length);
  for (var i = 0; i < length; i++) {
    out[i] = rng.nextInt(256);
  }
  return out;
}

Uint8List _u32(int value) {
  final b = ByteData(4)..setUint32(0, value, Endian.big);
  return b.buffer.asUint8List();
}

/// IV = noncePrefix (8 bytes) || uint32 BE chunk index.
Uint8List _buildIv(Uint8List header, int index) {
  final iv = Uint8List(12);
  iv.setRange(0, 8, header, 24);
  iv.setRange(8, 12, _u32(index));
  return iv;
}

/// AAD = header (32 bytes) || uint32 BE index || last-chunk flag byte.
Uint8List _buildAad(Uint8List header, int index, bool isLast) {
  final aad = Uint8List(kHeaderLength + 5);
  aad.setRange(0, kHeaderLength, header);
  aad.setRange(kHeaderLength, kHeaderLength + 4, _u32(index));
  aad[kHeaderLength + 4] = isLast ? 1 : 0;
  return aad;
}

/// Encrypts [plaintext] with the digits-only [key] and returns "TGCB1.<b64url>".
Future<String> encryptToText(String plaintext, String key) async {
  if (!isValidKey(key)) {
    throw const CryptoException(CryptoErrorKind.invalidKey);
  }
  final plain = Uint8List.fromList(utf8.encode(plaintext));
  if (plain.isEmpty) {
    throw const CryptoException(CryptoErrorKind.emptyInput);
  }
  if (plain.length > kMaxPlaintextBytes) {
    throw const CryptoException(CryptoErrorKind.tooLarge);
  }

  final rng = Random.secure();
  final salt = _randomBytes(rng, kSaltLength);
  final noncePrefix = _randomBytes(rng, kNoncePrefixLength);

  final header = Uint8List(kHeaderLength);
  header.setRange(0, 4, _kMagic);
  header[4] = 1; // version
  header[5] = 1; // algorithm: AES-256-GCM
  header[6] = 1; // KDF: PBKDF2 + HKDF
  header[7] = kDefaultChunkExp;
  header.setRange(8, 24, salt);
  header.setRange(24, 32, noncePrefix);

  final keyBytes = Uint8List.fromList(utf8.encode(key));
  final aesKey = await deriveAesKey(keyBytes, salt);
  keyBytes.fillRange(0, keyBytes.length, 0);

  final aes = AesGcm.with256bits();
  final chunkSize = 1 << kDefaultChunkExp;
  final chunkCount = (plain.length + chunkSize - 1) ~/ chunkSize;
  final out = BytesBuilder(copy: false)..add(header);

  for (var i = 0; i < chunkCount; i++) {
    final start = i * chunkSize;
    final end = min(start + chunkSize, plain.length);
    final box = await aes.encrypt(
      Uint8List.sublistView(plain, start, end),
      secretKey: aesKey,
      nonce: _buildIv(header, i),
      aad: _buildAad(header, i, i == chunkCount - 1),
    );
    out.add(_u32(box.cipherText.length + box.mac.bytes.length));
    out.add(box.cipherText);
    out.add(box.mac.bytes);
  }

  plain.fillRange(0, plain.length, 0);
  final encoded = base64Url.encode(out.takeBytes()).replaceAll('=', '');
  return '$kTextPrefix$encoded';
}

/// Decodes the text form ("TGCB<digits>.<b64url>") into raw bytes.
Uint8List _decodeText(String text) {
  final trimmed = text.trim();
  if (!RegExp(r'^TGCB\d+\.').hasMatch(trimmed)) {
    throw const CryptoException(CryptoErrorKind.unsupportedFormat);
  }
  final payload =
      trimmed.substring(trimmed.indexOf('.') + 1).replaceAll(RegExp(r'\s+'), '');
  if (!_base64UrlPattern.hasMatch(payload) || payload.length % 4 == 1) {
    throw const CryptoException(CryptoErrorKind.corrupted);
  }
  final padded = payload.padRight((payload.length + 3) ~/ 4 * 4, '=');
  try {
    return Uint8List.fromList(base64Url.decode(padded));
  } on FormatException {
    throw const CryptoException(CryptoErrorKind.corrupted);
  }
}

/// Decrypts text produced by [encryptToText] (or by the Telegram bot).
Future<String> decryptFromText(String text, String key) async {
  if (!isValidKey(key)) {
    throw const CryptoException(CryptoErrorKind.invalidKey);
  }
  final data = _decodeText(text);
  const corrupted = CryptoException(CryptoErrorKind.corrupted);

  if (data.length < kHeaderLength + 4 + kTagLength + 1) throw corrupted;
  for (var i = 0; i < 4; i++) {
    if (data[i] != _kMagic[i]) throw corrupted;
  }
  if (data[4] != 1 || data[5] != 1 || data[6] != 1) throw corrupted;
  final chunkExp = data[7];
  if (chunkExp < kMinChunkExp || chunkExp > kMaxChunkExp) throw corrupted;
  final chunkSize = 1 << chunkExp;

  final header = Uint8List.fromList(data.sublist(0, kHeaderLength));
  final salt = Uint8List.fromList(data.sublist(8, 24));

  final keyBytes = Uint8List.fromList(utf8.encode(key));
  final aesKey = await deriveAesKey(keyBytes, salt);
  keyBytes.fillRange(0, keyBytes.length, 0);

  final aes = AesGcm.with256bits();
  final view = ByteData.sublistView(data);
  final out = BytesBuilder(copy: false);
  var offset = kHeaderLength;
  var index = 0;

  try {
    while (offset < data.length) {
      if (offset + 4 > data.length) throw corrupted;
      final chunkLen = view.getUint32(offset, Endian.big);
      offset += 4;
      if (chunkLen < kTagLength + 1 ||
          chunkLen > chunkSize + kTagLength ||
          offset + chunkLen > data.length) {
        throw corrupted;
      }
      final isLast = offset + chunkLen == data.length;
      if (!isLast && chunkLen != chunkSize + kTagLength) throw corrupted;

      final cipherEnd = offset + chunkLen - kTagLength;
      final box = SecretBox(
        data.sublist(offset, cipherEnd),
        nonce: _buildIv(header, index),
        mac: Mac(data.sublist(cipherEnd, offset + chunkLen)),
      );
      final clear = await aes.decrypt(
        box,
        secretKey: aesKey,
        aad: _buildAad(header, index, isLast),
      );
      out.add(clear);
      if (out.length > kMaxPlaintextBytes) {
        throw const CryptoException(CryptoErrorKind.tooLarge);
      }
      offset += chunkLen;
      index++;
    }
  } on SecretBoxAuthenticationError {
    throw corrupted;
  }

  final plain = out.takeBytes();
  try {
    return utf8.decode(plain, allowMalformed: false);
  } on FormatException {
    throw corrupted;
  } finally {
    plain.fillRange(0, plain.length, 0);
  }
}
