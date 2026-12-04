import 'dart:math';

/// Generates an unbiased numeric key of [length] digits.
///
/// Random bytes >= 250 are rejected so that `byte % 10` is uniform.
String generateNumericKey(int length, {Random? random}) {
  final rng = random ?? Random.secure();
  final sb = StringBuffer();
  var count = 0;
  while (count < length) {
    final batch = (length - count) + 8;
    for (var i = 0; i < batch && count < length; i++) {
      final byte = rng.nextInt(256);
      if (byte >= 250) continue;
      sb.write(byte % 10);
      count++;
    }
  }
  return sb.toString();
}
