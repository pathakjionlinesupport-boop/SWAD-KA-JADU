import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';

/// Additional verification stored on this installation, not server-verified.
class LocalSecurityService {
  LocalSecurityService._();
  static final instance = LocalSecurityService._();
  static const _store = FlutterSecureStorage();
  static final _auth = LocalAuthentication();
  static const _alphabet = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ234567';
  String _key(String scope, String part) => 'swad_local_${scope}_security_v1_$part';

  Future<bool> hasTotp(String scope) async => await _store.read(key: _key(scope, 'totp')) != null;
  Future<bool> hasBiometric(String scope) async => await _store.read(key: _key(scope, 'bio')) == 'yes';
  Future<bool> isConfigured(String scope) async => await hasTotp(scope) || await hasBiometric(scope) || await _store.read(key: _key(scope, 'recovery')) != null;
  Future<bool> canUseBiometrics() async {
    try { return await _auth.isDeviceSupported() && (await _auth.getAvailableBiometrics()).isNotEmpty; } catch (_) { return false; }
  }
  Future<bool> authenticate() async {
    try {
      if (!await canUseBiometrics()) return false;
      return await _auth.authenticate(
        localizedReason: 'SWAD KA JADU में सुरक्षित प्रवेश की पुष्टि करें',
        options: const AuthenticationOptions(biometricOnly: true, stickyAuth: true),
      );
    } catch (_) { return false; }
  }
  String newSecret() {
    final r = Random.secure();
    return _b32(List.generate(20, (_) => r.nextInt(256)));
  }
  String qrUri(String secret, String email) =>
      'otpauth://totp/${Uri.encodeComponent('SWAD KA JADU:$email')}?secret=$secret&issuer=SWAD%20KA%20JADU&algorithm=SHA1&digits=6&period=30';
  bool verifyTotp(String secret, String code) {
    final clean = code.replaceAll(RegExp(r'\s'), '');
    if (!RegExp(r'^\d{6}$').hasMatch(clean)) return false;
    final key = _b32decode(secret);
    final counter = DateTime.now().millisecondsSinceEpoch ~/ 30000;
    for (var d = -1; d <= 1; d++) {
      final msg = Uint8List(8);
      ByteData.sublistView(msg).setUint32(4, counter + d, Endian.big);
      final h = Hmac(sha1, key).convert(msg).bytes;
      final o = h.last & 15;
      final n = ((h[o] & 127) << 24) | ((h[o+1] & 255) << 16) | ((h[o+2] & 255) << 8) | (h[o+3] & 255);
      if ((n % 1000000).toString().padLeft(6, '0') == clean) return true;
    }
    return false;
  }
  Future<List<String>> save({required String scope, required bool biometric, String? secret}) async {
    if (!biometric && (secret == null || secret.isEmpty)) throw ArgumentError('कम-से-कम एक तरीका चुनें।');
    if (biometric) { await _store.write(key: _key(scope, 'bio'), value: 'yes'); } else { await _store.delete(key: _key(scope, 'bio')); }
    if (secret != null && secret.isNotEmpty) { await _store.write(key: _key(scope, 'totp'), value: secret); } else { await _store.delete(key: _key(scope, 'totp')); }
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final r = Random.secure();
    final codes = List.generate(8, (_) {
      final s = List.generate(12, (_) => chars[r.nextInt(chars.length)]).join();
      return '${s.substring(0,4)}-${s.substring(4,8)}-${s.substring(8)}';
    });
    final hashes = codes.map((c) => sha256.convert(utf8.encode(c.replaceAll('-', ''))).toString()).toList();
    await _store.write(key: _key(scope, 'recovery'), value: jsonEncode(hashes));
    return codes;
  }
  Future<String?> secret(String scope) => _store.read(key: _key(scope, 'totp'));
  Future<bool> verifyRecovery(String scope, String code) async {
    final raw = await _store.read(key: _key(scope, 'recovery'));
    if (raw == null) return false;
    final list = (jsonDecode(raw) as List).cast<String>();
    final hash = sha256.convert(utf8.encode(code.trim().toUpperCase().replaceAll('-', ''))).toString();
    final i = list.indexOf(hash);
    if (i < 0) return false;
    list.removeAt(i);
    await _store.write(key: _key(scope, 'recovery'), value: jsonEncode(list));
    return true;
  }
  Future<void> clear(String scope) async {
    for (final part in ['bio', 'totp', 'recovery']) {
      await _store.delete(key: _key(scope, part));
    }
  }
  String _b32(List<int> bytes) {
    var buffer=0, bits=0; final out=StringBuffer();
    for(final b in bytes) { buffer=(buffer<<8)|b; bits+=8; while(bits>=5){out.write(_alphabet[(buffer>>(bits-5))&31]);bits-=5;} }
    if(bits>0) out.write(_alphabet[(buffer<<(5-bits))&31]);
    return out.toString();
  }
  List<int> _b32decode(String s) {
    var buffer=0,bits=0; final out=<int>[];
    for(final c in s.replaceAll('=','').toUpperCase().split('')) {
      final v=_alphabet.indexOf(c); if(v<0) throw FormatException('Invalid secret');
      buffer=(buffer<<5)|v; bits+=5; if(bits>=8){out.add((buffer>>(bits-8))&255);bits-=8;}
    }
    return out;
  }
}
