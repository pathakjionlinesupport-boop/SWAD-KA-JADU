import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';
import 'admin_worker_client.dart';

class OwnerSecurityService {
  OwnerSecurityService._();
  static final OwnerSecurityService instance = OwnerSecurityService._();
  static const FlutterSecureStorage _storage = FlutterSecureStorage();
  static const String _pinKey = 'swad_owner_pin_v1';
  static const String _failedAttemptsKey = 'swad_owner_failed_attempts_v1';
  static const String _lockedUntilKey = 'swad_owner_locked_until_v1';
  static const String _unlockEmailKey = 'seva_owner_unlock_email_v1';
  static const String _unlockNonceKey = 'seva_owner_unlock_nonce_v1';
  static const String _pendingEmailKey = 'swad_customer_pending_email_v1';
  final LocalAuthentication _localAuth = LocalAuthentication();
  static const MethodChannel _deviceChannel = MethodChannel('seva_sangam/admin_biometric');

  Future<void> purgeLegacyLocalPin() async {
    await _storage.delete(key: _pinKey);
    await _storage.delete(key: _failedAttemptsKey);
    await _storage.delete(key: _lockedUntilKey);
  }

  Future<bool> get isConfigured async => AdminWorkerClient.instance.isConfigured;

  Future<void> _requireBiometric() async {
    final supported = await _localAuth.isDeviceSupported();
    final available = await _localAuth.getAvailableBiometrics();
    if (!supported || available.isEmpty) {
      throw StateError('इस डिवाइस पर फिंगरप्रिंट/बायोमेट्रिक उपलब्ध नहीं है। संवेदनशील Admin काम बंद रहेगा।');
    }
    final passed = await _localAuth.authenticate(
      localizedReason: 'SEVA SANGAM Admin की सुरक्षित कार्रवाई की पुष्टि करें',
      options: const AuthenticationOptions(biometricOnly: true, stickyAuth: true),
    );
    if (!passed) throw StateError('फिंगरप्रिंट सत्यापन पूरा नहीं हुआ। कोई कार्रवाई नहीं हुई।');
  }

  Future<Map<String, dynamic>> _deviceProof({bool includePublicKey = false}) async {
    final keyInfo = await _deviceChannel.invokeMapMethod<String, dynamic>('getOrCreateKey');
    if (keyInfo == null || keyInfo['secureHardware'] != true ||
        keyInfo['publicKeySpki'] is! String || (keyInfo['publicKeySpki'] as String).isEmpty) {
      throw StateError('Hardware-backed Android Keystore key उपलब्ध नहीं है; Admin कार्रवाई बंद है।');
    }
    final challenge = await AdminWorkerClient.instance.post('/device/challenge', const {});
    final challengeId = challenge['challengeId']?.toString() ?? '';
    final value = challenge['challenge']?.toString() ?? '';
    if (challengeId.isEmpty || value.isEmpty) throw StateError('सुरक्षा challenge नहीं मिला।');
    await _requireBiometric();
    final signature = await _deviceChannel.invokeMethod<String>('signChallenge', {'challenge': value});
    if (signature == null || signature.isEmpty) throw StateError('Fingerprint-bound device signature नहीं बन सका।');
    return <String, dynamic>{
      'challengeId': challengeId,
      'challenge': value,
      'signature': signature,
      if (includePublicKey) 'publicKeySpki': keyInfo['publicKeySpki'],
    };
  }

  void _validatePin(String pin) {
    if (!RegExp(r'^\d{6,12}.hasMatch(pin)) {
      throw ArgumentError('PIN 6 से 12 अंकों का होना चाहिए।');
    }
  }

  Future<void> confirmSensitiveAction() async {\n    final proof = await _deviceProof();\n    await AdminWorkerClient.instance.post('/device/verify', proof);\n  }

  Future<void> setupFirstPin(String pin) async {
    _validatePin(pin);
    final proof = await _deviceProof(includePublicKey: true);
    await AdminWorkerClient.instance.post('/pin/bootstrap', {'pin': pin, ...proof});
  }

  Future<void> _handleLockedResponse(AdminWorkerException error) async {
    final nonce = error.data['unlockNonce'];
    if (error.statusCode == 423 && nonce is String && nonce.isNotEmpty) {
      await _sendFirebaseUnlockLink(nonce);
      throw StateError('तीन गलत प्रयास हुए। Firebase Email Link भेजने का अनुरोध किया गया है। लिंक खोलकर ऐप में लौटें।');
    }
    rethrow;
  }

  Future<void> verifyPin(String pin) async {
    _validatePin(pin);
    try {
      await AdminWorkerClient.instance.post('/pin/verify', {'pin': pin});
    } on AdminWorkerException catch (error) {
      await _handleLockedResponse(error);
    }
  }

  Future<void> authorizeCommand(String pin, String command) async {
    _validatePin(pin);
    if (command.trim().isEmpty || command.length > 12000) throw ArgumentError('कमांड खाली या बहुत लंबा है।');
    final proof = await _deviceProof();
    try {
      await AdminWorkerClient.instance.post('/pin/command', {
        'pin': pin,
        'command': command.trim(),
        ...proof,
      });
    } on AdminWorkerException catch (error) {
      await _handleLockedResponse(error);
    }
  }

  Future<void> changePin(String oldPin, String newPin) async {
    _validatePin(oldPin);
    _validatePin(newPin);
    if (oldPin == newPin) throw ArgumentError('नया PIN पुराने PIN से अलग होना चाहिए।');
    final proof = await _deviceProof();
    try {
      await AdminWorkerClient.instance.post('/pin/change', {
        'oldPin': oldPin,
        'newPin': newPin,
        ...proof,
      });
    } on AdminWorkerException catch (error) {
      await _handleLockedResponse(error);
    }
  }

  Future<void> _sendFirebaseUnlockLink(String nonce) async {
    final user = FirebaseAuth.instance.currentUser;
    final email = user?.email?.trim().toLowerCase() ?? '';
    if (user == null || email.isEmpty || user.emailVerified != true) {
      throw StateError('सत्यापित Admin Gmail सत्र नहीं मिला; Firebase Email Link नहीं भेजी जा सकी।');
    }
    await _storage.write(key: _unlockEmailKey, value: email);
    await _storage.write(key: _pendingEmailKey, value: email);
    await _storage.write(key: _unlockNonceKey, value: nonce);
    await FirebaseAuth.instance.sendSignInLinkToEmail(
      email: email,
      actionCodeSettings: ActionCodeSettings(
        url: 'https://swad-ka-jadu.firebaseapp.com',
        handleCodeInApp: true,
        androidPackageName: 'com.swadkajadu.swad_ka_jadu',
        androidInstallApp: true,
        androidMinimumVersion: '23',
      ),
    );
  }

  Future<bool> completeUnlockEmailLink(Uri link) async {
    final auth = FirebaseAuth.instance;
    final emailLink = link.toString();
    if (!auth.isSignInWithEmailLink(emailLink)) return false;
    final email = (await _storage.read(key: _unlockEmailKey) ?? '').trim().toLowerCase();
    final nonce = await _storage.read(key: _unlockNonceKey);
    if (email.isEmpty || nonce == null || nonce.isEmpty) {
      throw StateError('PIN unlock का अनुरोध इस डिवाइस पर नहीं मिला।');
    }
    final credential = await auth.signInWithEmailLink(email: email, emailLink: emailLink);
    final user = credential.user;
    if (user == null || user.emailVerified != true) {
      throw StateError('Firebase ने Admin ईमेल सत्यापित नहीं किया।');
    }
    await user.reload();
    final token = await user.getIdToken(true);
    if (token == null || token.isEmpty) throw StateError('Firebase सत्यापन token नहीं मिला।');
    await AdminWorkerClient.instance.post('/pin/unlock', {'unlockNonce': nonce});
    await _storage.delete(key: _unlockNonceKey);
    await _storage.delete(key: _unlockEmailKey);
    return true;
  }

  Future<void> resetPinAfterEmail(String newPin) async {
    _validatePin(newPin);
    final proof = await _deviceProof(includePublicKey: true);
    await AdminWorkerClient.instance.post('/pin/reset', {
      'newPin': newPin,
      ...proof,
    });
  }

  Future<Map<String, dynamic>> acceptGithubDraft({
    required String pin,
    required String draftId,
    required String title,
    required String details,
    required List<Map<String, dynamic>> files,
  }) async {
    _validatePin(pin);
    final proof = await _deviceProof();
    return AdminWorkerClient.instance.post('/github/draft/accept', {
      'pin': pin,
      ...proof,
      'draftId': draftId,
      'title': title,
      'details': details,
      'files': files,
    });
  }

  Future<Map<String, dynamic>> fetchBuilds() =>
      AdminWorkerClient.instance.get('/github/builds');

  Future<Map<String, dynamic>> rollbackToCommit(String pin, String targetCommit) async {
    _validatePin(pin);
    if (!RegExp(r'^[0-9a-f]{40}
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
    throw StateError('PIN केवल Cloudflare Worker पर सेट होगा; फोन में PIN सेव नहीं होता।');
  }
}
).hasMatch(targetCommit)) throw ArgumentError('Build commit SHA सही नहीं है।');
    final proof = await _deviceProof();
    return AdminWorkerClient.instance.post('/github/rollback', {
      'pin': pin, 'targetCommit': targetCommit, ...proof,
    });
  }

  Future<bool> get isConfiguredLocally async {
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
    throw StateError('PIN केवल Cloudflare Worker पर सेट होगा; फोन में PIN सेव नहीं होता।');
  }
}
).hasMatch(pin)) {
      throw ArgumentError('PIN 6 से 12 अंकों का होना चाहिए।');
    }
  }

  Future<void> setupFirstPin(String pin) async {
    _validatePin(pin);
    await _requireBiometric();
    await AdminWorkerClient.instance.post('/pin/bootstrap', {'pin': pin});
  }

  Future<void> verifyPin(String pin) async {
    _validatePin(pin);
    try {
      await AdminWorkerClient.instance.post('/pin/verify', {'pin': pin});
    } on AdminWorkerException catch (error) {
      final nonce = error.data['unlockNonce'];
      if (error.statusCode == 423 && nonce is String && nonce.isNotEmpty) {
        await _sendFirebaseUnlockLink(nonce);
        throw StateError('तीन गलत प्रयास हुए। Firebase Email Link आपके सत्यापित Admin ईमेल पर भेजने का अनुरोध किया गया है। लिंक खोलकर ऐप में लौटें।');
      }
      rethrow;
    }
  }

  Future<void> authorizeCommand(String pin, String command) async {
    _validatePin(pin);
    if (command.trim().isEmpty || command.length > 12000) throw ArgumentError('कमांड खाली या बहुत लंबा है।');
    await _requireBiometric();
    await AdminWorkerClient.instance.post('/pin/command', {
      'pin': pin,
      'command': command.trim(),
      'biometricConfirmed': true,
    });
  }

  Future<void> changePin(String oldPin, String newPin) async {
    _validatePin(oldPin);
    _validatePin(newPin);
    if (oldPin == newPin) throw ArgumentError('नया PIN पुराने PIN से अलग होना चाहिए।');
    await _requireBiometric();
    await AdminWorkerClient.instance.post('/pin/change', {
      'oldPin': oldPin,
      'newPin': newPin,
      'biometricConfirmed': true,
    });
  }

  Future<void> _sendFirebaseUnlockLink(String nonce) async {
    final user = FirebaseAuth.instance.currentUser;
    final email = user?.email?.trim().toLowerCase() ?? '';
    if (user == null || email.isEmpty || user.emailVerified != true) {
      throw StateError('सत्यापित Admin Gmail सत्र नहीं मिला; Firebase Email Link नहीं भेजी जा सकी।');
    }
    await _storage.write(key: _unlockEmailKey, value: email);
    await _storage.write(key: _pendingEmailKey, value: email);
    await _storage.write(key: _unlockNonceKey, value: nonce);
    await FirebaseAuth.instance.sendSignInLinkToEmail(
      email: email,
      actionCodeSettings: ActionCodeSettings(
        url: 'https://swad-ka-jadu.firebaseapp.com',
        handleCodeInApp: true,
        androidPackageName: 'com.swadkajadu.swad_ka_jadu',
        androidInstallApp: true,
        androidMinimumVersion: '23',
      ),
    );
  }

  Future<bool> completeUnlockEmailLink(Uri link) async {
    final auth = FirebaseAuth.instance;
    final emailLink = link.toString();
    if (!auth.isSignInWithEmailLink(emailLink)) return false;
    final email = (await _storage.read(key: _unlockEmailKey) ?? '').trim().toLowerCase();
    final nonce = await _storage.read(key: _unlockNonceKey);
    if (email.isEmpty || nonce == null || nonce.isEmpty) {
      throw StateError('PIN unlock का अनुरोध इस डिवाइस पर नहीं मिला।');
    }
    final credential = await auth.signInWithEmailLink(email: email, emailLink: emailLink);
    final user = credential.user;
    if (user == null || user.emailVerified != true) {
      throw StateError('Firebase ने Admin ईमेल सत्यापित नहीं किया।');
    }
    await user.reload();
    final token = await user.getIdToken(true);
    if (token == null || token.isEmpty) throw StateError('Firebase सत्यापन token नहीं मिला।');
    await AdminWorkerClient.instance.post('/pin/unlock', {'unlockNonce': nonce});
    await _storage.delete(key: _unlockNonceKey);
    await _storage.delete(key: _unlockEmailKey);
    return true;
  }

  Future<void> resetPinAfterEmail(String newPin) async {
    _validatePin(newPin);
    await _requireBiometric();
    await AdminWorkerClient.instance.post('/pin/reset', {
      'newPin': newPin,
      'biometricConfirmed': true,
    });
  }

  Future<Map<String, dynamic>> acceptGithubDraft({
    required String pin,
    required String draftId,
    required String title,
    required String details,
    required List<Map<String, dynamic>> files,
  }) async {
    _validatePin(pin);
    await _requireBiometric();
    return AdminWorkerClient.instance.post('/github/draft/accept', {
      'pin': pin,
      'biometricConfirmed': true,
      'draftId': draftId,
      'title': title,
      'details': details,
      'files': files,
    });
  }

  Future<Map<String, dynamic>> fetchBuilds() =>
      AdminWorkerClient.instance.get('/github/builds');

  Future<Map<String, dynamic>> rollbackToCommit(String pin, String targetCommit) async {
    _validatePin(pin);
    if (!RegExp(r'^[0-9a-f]{40}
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
    throw StateError('PIN केवल Cloudflare Worker पर सेट होगा; फोन में PIN सेव नहीं होता।');
  }
}
).hasMatch(targetCommit)) throw ArgumentError('Build commit SHA सही नहीं है।');
    await _requireBiometric();
    return AdminWorkerClient.instance.post('/github/rollback', {
      'pin': pin, 'targetCommit': targetCommit, 'biometricConfirmed': true,
    });
  }

  Future<bool> get isConfiguredLocally async {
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
    throw StateError('PIN केवल Cloudflare Worker पर सेट होगा; फोन में PIN सेव नहीं होता।');
  }
}
