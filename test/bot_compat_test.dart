import 'package:crypto_box/crypto/crypto_core.dart';
import 'package:flutter_test/flutter_test.dart';

/// Paste a real string produced by the Telegram bot and its key here.
/// While both are empty the test is skipped (never fails CI).
const String botEncryptedText = '';
const String botKey = '';

void main() {
  final missing = botEncryptedText.isEmpty || botKey.isEmpty;

  test(
    'decrypts a string produced by the Telegram bot',
    () async {
      final plain = await decryptFromText(botEncryptedText, botKey);
      expect(plain, isNotEmpty);
    },
    skip: missing ? 'botEncryptedText / botKey are empty placeholders' : false,
  );
}
