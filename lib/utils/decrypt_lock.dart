import 'package:shared_preferences/shared_preferences.dart';

/// Local brute-force protection: 5 failures lock decryption for 15 minutes.
/// Only counters and a timestamp are stored - never the key or the data.
class DecryptLock {
  static const int maxFailures = 5;
  static const Duration lockDuration = Duration(minutes: 15);
  static const String _kUntil = 'decrypt_lock_until_ms';
  static const String _kFails = 'decrypt_failed_attempts';

  /// Remaining lock time, or null when decrypting is allowed.
  Future<Duration?> remaining() async {
    final prefs = await SharedPreferences.getInstance();
    final until = prefs.getInt(_kUntil);
    if (until == null) return null;
    final left = until - DateTime.now().millisecondsSinceEpoch;
    if (left <= 0) {
      await prefs.remove(_kUntil);
      await prefs.setInt(_kFails, 0);
      return null;
    }
    return Duration(milliseconds: left);
  }

  /// Records a failed attempt; returns the lock duration if now locked.
  Future<Duration?> recordFailure() async {
    final prefs = await SharedPreferences.getInstance();
    final fails = (prefs.getInt(_kFails) ?? 0) + 1;
    if (fails >= maxFailures) {
      final until =
          DateTime.now().add(lockDuration).millisecondsSinceEpoch;
      await prefs.setInt(_kUntil, until);
      await prefs.setInt(_kFails, 0);
      return lockDuration;
    }
    await prefs.setInt(_kFails, fails);
    return null;
  }

  /// Number of attempts left before a lock.
  Future<int> attemptsLeft() async {
    final prefs = await SharedPreferences.getInstance();
    return maxFailures - (prefs.getInt(_kFails) ?? 0);
  }

  Future<void> reset() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kFails, 0);
    await prefs.remove(_kUntil);
  }
}
