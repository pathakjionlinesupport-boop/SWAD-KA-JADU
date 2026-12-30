import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'owner_pin_policy.dart';

class OwnerSecurityService {
  OwnerSecurityService._();
  static final OwnerSecurityService instance = OwnerSecurityService._();
  static const FlutterSecureStorage _storage = FlutterSecureStorage();
  static const String _pinKey = 'swad_owner_pin_v1';
  static const String _failedAttemptsKey = 'swad_owner_failed_attempts_v1';
  static const String _lockedUntilKey = 'swad_owner_locked_until_v1';
  static const int _maximumAttempts = 5;
  static const Duration _lockDuration = Duration(minutes: 1);

  /// Remove the retired device-local PIN and its temporary lock metadata.
  /// PIN verification is server-only; this legacy service cannot store a PIN.
  Future<void> purgeLegacyLocalPin() async {
    await _storage.delete(key: _pinKey);
    await _storage.delete(key: _failedAttemptsKey);
    await _storage.delete(key: _lockedUntilKey);
  }

  Future<bool> get isConfigured async {
    await purgeLegacyLocalPin();
    return false;
  }

  Future<bool> verify(String pin) async {
    await purgeLegacyLocalPin();
    return false;
  }

  Future<bool> isAttemptLocked() async {
    await purgeLegacyLocalPin();
    return false;
  }

  Future<bool> recordFailedPinAttempt() async {
    await purgeLegacyLocalPin();
    return false;
  }

  Future<void> clearFailedAttempts() async => purgeLegacyLocalPin();

  Future<void> setPin(String pin) async {
    await purgeLegacyLocalPin();
    throw StateError('PIN केवल सुरक्षित सर्वर पर सेट होगा; फोन में PIN सेव नहीं किया जाता।');
  }
}
