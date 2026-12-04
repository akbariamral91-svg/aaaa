import 'package:flutter/services.dart';

/// Toggles Android FLAG_SECURE through a platform channel (see MainActivity).
class SecureScreen {
  static const MethodChannel _channel =
      MethodChannel('com.example.cryptobox/secure');

  static Future<void> enable() => _set(true);
  static Future<void> disable() => _set(false);

  static Future<void> _set(bool on) async {
    try {
      await _channel.invokeMethod<void>(on ? 'enable' : 'disable');
    } catch (_) {
      // Best effort: ignore on platforms without the channel (tests).
    }
  }
}
