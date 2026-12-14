import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Device-bound owner credential storage. The bootstrap code is temporary
/// onboarding only; production-grade remote identity/recovery needs a backend.
class OwnerSecurityService {
  OwnerSecurityService._();
  static final OwnerSecurityService instance = OwnerSecurityService._();
  static const _storage = FlutterSecureStorage();
  static const _pinKey = 'swad_owner_pin_v1';
  static const _bootstrapCode = '271903';

  Future<bool> get isConfigured async =>
      (await _storage.read(key: _pinKey)) != null;

  Future<bool> verify(String pin) async {
    final saved = await _storage.read(key: _pinKey);
    if (saved == null) return pin == _bootstrapCode;
    return saved == pin;
  }

  Future<void> setPin(String pin) async {
    if (!RegExp(r'^\d{6}).hasMatch(pin)) {
      throw ArgumentError('मास्टर कोड ठीक 6 अंकों का होना चाहिए।');
    }
    await _storage.write(key: _pinKey, value: pin);
  }

  Future<void> clearForRecovery() async {
    // Deliberately not exposed outside the authenticated admin flow.
    await _storage.delete(key: _pinKey);
  }
}
).hasMatch(pin)) {
      throw ArgumentError('मास्टर कोड ठीक 6 अंकों का होना चाहिए।');
    }
    await _storage.write(key: _pinKey, value: pin);
  }

  Future<void> clearForRecovery() async {
    // Deliberately not exposed outside the authenticated admin flow.
    await _storage.delete(key: _pinKey);
  }
}
