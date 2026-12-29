import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Gemini credentials are intentionally not stored or used by the mobile app.
/// Government information collection runs in GitHub Actions using repository secrets.
class GeminiApiService {
  GeminiApiService._();
  static final GeminiApiService instance = GeminiApiService._();
  static const FlutterSecureStorage _storage = FlutterSecureStorage();
  static const String _keyName = 'swad_gemini_api_key_v1';

  Future<bool> hasApiKey() async => false;

  Future<void> saveApiKey(String key) async {
    await deleteApiKey();
    throw StateError('Gemini API Key मोबाइल ऐप में सेव नहीं की जा सकती। GitHub Actions Secret इस्तेमाल करें।');
  }

  Future<void> deleteApiKey() => _storage.delete(key: _keyName);

  Future<String> sendCustomerMessage(String prompt, {List<Map<String, String>> history = const []}) async {
    await deleteApiKey();
    throw StateError('मोबाइल ऐप से Gemini API कॉल बंद है।');
  }

  Future<String> sendTextOnlyMessage(String prompt, {List<Map<String, String>> history = const [], int maxOutputTokens = 2400}) async {
    await deleteApiKey();
    throw StateError('मोबाइल ऐप से Gemini API कॉल बंद है।');
  }

  Future<String> sendMessage(String prompt, {List<Map<String, String>> history = const [], Set<String>? allowedActionNames}) async {
    await deleteApiKey();
    throw StateError('मोबाइल ऐप से Gemini API कॉल बंद है।');
  }

  Future<String> generateWithKey(String key, String prompt, {List<Map<String, String>> history = const [], Set<String>? allowedActionNames}) async {
    await deleteApiKey();
    throw StateError('मोबाइल ऐप से Gemini API कॉल बंद है।');
  }
}
