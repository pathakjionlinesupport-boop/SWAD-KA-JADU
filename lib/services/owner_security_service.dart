import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'owner_pin_policy.dart';

class OwnerSecurityService {
  OwnerSecurityService._();
  static final OwnerSecurityService instance = OwnerSecurityService._();
  static const FlutterSecureStorage _storage = FlutterSecureStorage();
  static const String _pinKey = 'swad_owner_pin_v1';
  static const String _bootstrapCode = '271903';

  Future<bool> get isConfigured async =>
      (await _storage.read(key: _pinKey)) != null;

  Future<bool> verify(String pin) async {
    final saved = await _storage.read(key: _pinKey);
    return saved == null ? pin == _bootstrapCode : saved == pin;
  }

  Future<void> setPin(String pin) async {
    if (!OwnerPinPolicy.isValid(pin)) {
      throw ArgumentError('मास्टर कोड ठीक 6 अंकों का होना चाहिए।');
    }
    await _storage.write(key: _pinKey, value: pin);
  }
}
