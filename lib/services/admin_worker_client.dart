import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

/// The Worker URL is a non-secret deployment setting injected at build time.
/// No Gemini key, GitHub token, or PIN is embedded in the APK.
class AdminWorkerClient {
  AdminWorkerClient._();
  static final instance = AdminWorkerClient._();
  static const String _baseUrl = String.fromEnvironment('SEVA_ADMIN_WORKER_URL');

  bool get isConfigured {
    final uri = Uri.tryParse(_baseUrl);
    return uri != null && uri.scheme == 'https' && uri.host.isNotEmpty;
  }

  Future<Map<String, dynamic>> get(String path) async {
    if (!isConfigured) throw StateError('Cloudflare Worker URL अभी Build में सेट नहीं है।');
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || user.emailVerified != true) throw StateError('सत्यापित Admin Firebase सत्र जरूरी है।');
    final token = await user.getIdToken(true);
    if (token == null || token.isEmpty) throw StateError('Firebase token नहीं मिला।');
    final response = await http.get(Uri.parse('$_baseUrl$path'),
      headers: {'authorization': 'Bearer $token'}).timeout(const Duration(seconds: 30));
    Map<String, dynamic> data;
    try { final decoded = jsonDecode(response.body); data = decoded is Map ? Map<String, dynamic>.from(decoded) : <String, dynamic>{}; }
    catch (_) { data = <String, dynamic>{}; }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw AdminWorkerException(response.statusCode, data,
        (data['error'] ?? 'Worker अनुरोध विफल हुआ (' + response.statusCode.toString() + ')').toString());
    }
    return data;
  }

  /// Customer-support route: accepts a verified customer Firebase session but
  /// cannot access Admin-only endpoints or pass Admin credentials.
  Future<Map<String, dynamic>> postCustomer(String path, Map<String, dynamic> body) async {
    if (!isConfigured) throw StateError('ग्राहक सहायता सर्वर अभी उपलब्ध नहीं है।');
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || user.emailVerified != true) throw StateError('ग्राहक का सत्यापित लॉगिन जरूरी है।');
    final token = await user.getIdToken(true);
    if (token == null || token.isEmpty) throw StateError('ग्राहक सत्र सत्यापित नहीं हुआ।');
    final response = await http.post(Uri.parse('$_baseUrl$path'),
      headers: {'content-type': 'application/json', 'authorization': 'Bearer $token'},
      body: jsonEncode(body)).timeout(const Duration(seconds: 25));
    Map<String, dynamic> data;
    try { final decoded = jsonDecode(response.body); data = decoded is Map ? Map<String, dynamic>.from(decoded) : <String, dynamic>{}; }
    catch (_) { data = <String, dynamic>{}; }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw AdminWorkerException(response.statusCode, data,
        (data['error'] ?? 'ग्राहक सहायता अनुरोध विफल हुआ (' + response.statusCode.toString() + ')').toString());
    }
    return data;
  }

  Future<Map<String, dynamic>> post(String path, Map<String, dynamic> body) async {
    if (!isConfigured) {
      throw StateError('Cloudflare Worker URL अभी Build में सेट नहीं है। Worker deploy होने के बाद GitHub Variable SEVA_ADMIN_WORKER_URL भरना होगा।');
    }
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || user.emailVerified != true) {
      throw StateError('सत्यापित Admin Firebase सत्र जरूरी है।');
    }
    final token = await user.getIdToken(true);
    if (token == null || token.isEmpty) throw StateError('Firebase token नहीं मिला।');
    final response = await http.post(
      Uri.parse('$_baseUrl$path'),
      headers: {'content-type': 'application/json', 'authorization': 'Bearer $token'},
      body: jsonEncode(body),
    ).timeout(const Duration(seconds: 30));
    Map<String, dynamic> data;
    try {
      final decoded = jsonDecode(response.body);
      data = decoded is Map ? Map<String, dynamic>.from(decoded) : <String, dynamic>{};
    } catch (_) {
      data = <String, dynamic>{};
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final message = (data['error'] ?? data['message'] ?? 'Worker अनुरोध विफल हुआ (' + response.statusCode.toString() + ')').toString();
      throw AdminWorkerException(response.statusCode, data, message);
    }
    return data;
  }
}

class AdminWorkerException implements Exception {
  const AdminWorkerException(this.statusCode, this.data, this.message);
  final int statusCode;
  final Map<String, dynamic> data;
  final String message;
  @override
  String toString() => message;
}
