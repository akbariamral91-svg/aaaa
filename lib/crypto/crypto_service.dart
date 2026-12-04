import 'package:flutter/foundation.dart';

import 'crypto_core.dart';

/// Result of an encrypt/decrypt operation run in a background isolate.
class CryptoOutcome {
  final bool ok;
  final String data;
  final CryptoErrorKind? error;
  const CryptoOutcome.success(this.data)
      : ok = true,
        error = null;
  const CryptoOutcome.failure(this.error)
      : ok = false,
        data = '';
}

List<String> _fail(Object e) {
  if (e is CryptoException) return [e.kind.name, ''];
  return [CryptoErrorKind.internal.name, ''];
}

// Top-level isolate entry points (compute needs top-level functions).
Future<List<String>> _encryptTask(List<String> args) async {
  try {
    return ['ok', await encryptToText(args[0], args[1])];
  } catch (e) {
    return _fail(e);
  }
}

Future<List<String>> _decryptTask(List<String> args) async {
  try {
    return ['ok', await decryptFromText(args[0], args[1])];
  } catch (e) {
    return _fail(e);
  }
}

CryptoOutcome _toOutcome(List<String> r) {
  if (r[0] == 'ok') return CryptoOutcome.success(r[1]);
  final kind = CryptoErrorKind.values.firstWhere(
    (k) => k.name == r[0],
    orElse: () => CryptoErrorKind.internal,
  );
  return CryptoOutcome.failure(kind);
}

/// Runs the heavy crypto work off the UI isolate.
class CryptoService {
  static Future<CryptoOutcome> encrypt(String text, String key) async =>
      _toOutcome(await compute(_encryptTask, <String>[text, key]));

  static Future<CryptoOutcome> decrypt(String text, String key) async =>
      _toOutcome(await compute(_decryptTask, <String>[text, key]));
}
