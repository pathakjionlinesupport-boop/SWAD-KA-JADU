import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'owner_pin_policy.dart';

class OwnerSecurityService {
  OwnerSecurityService._();
  static final OwnerSecurityService instance = OwnerSecurityService._();
  static const FlutterSecureStorage _storage = FlutterSecureStorage();
  static const String _pinKey = 'swad_owner_pin_v1';
  static const String _failedAttemptsKey = 'swad_owner_failed_attempts_v1';
  static const String _lockedUntilKey = 'swad_owner_locked_until_v1';
  static const String _bootstrapCode = '271903';
  static const int _maximumAttempts = 5;
  static const Duration _lockDuration = Duration(minutes: 1);

  Future<bool> get isConfigured async =>
      (await _storage.read(key: _pinKey)) != null;

  Future<bool> verify(String pin) async {
    if (await isAttemptLocked() || !OwnerPinPolicy.isValid(pin)) {
      return false;
    }
    final saved = await _storage.read(key: _pinKey);
    return saved == null ? pin == _bootstrapCode : saved == pin;
  }

  Future<bool> isAttemptLocked() async {
    final value = await _storage.read(key: _lockedUntilKey);
    if (value == null) return false;
    final lockedUntil = DateTime.tryParse(value);
    if (lockedUntil == null || !DateTime.now().isBefore(lockedUntil)) {
      await clearFailedAttempts();
      return false;
    }
    return true;
  }

  Future<bool> recordFailedPinAttempt() async {
    if (await isAttemptLocked()) return true;
    final stored = await _storage.read(key: _failedAttemptsKey);
    final attempts = (int.tryParse(stored ?? '') ?? 0) + 1;
    if (attempts >= _maximumAttempts) {
      final until = DateTime.now().add(_lockDuration);
      await _storage.write(key: _failedAttemptsKey, value: '0');
      await _storage.write(key: _lockedUntilKey, value: until.toIso8601String());
      return true;
    }
    await _storage.write(key: _failedAttemptsKey, value: attempts.toString());
    return false;
  }

  Future<void> clearFailedAttempts() async {
    await _storage.delete(key: _failedAttemptsKey);
    await _storage.delete(key: _lockedUntilKey);
  }

  Future<void> setPin(String pin) async {
    if (!OwnerPinPolicy.isValid(pin)) {
      throw ArgumentError('मास्टर कोड ठीक 6 अंकों का होना चाहिए।');
    }
    await _storage.write(key: _pinKey, value: pin);
    await clearFailedAttempts();
  }
}
