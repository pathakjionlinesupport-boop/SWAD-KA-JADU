import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import '../ai/ai_provider_defaults.dart';

class GeminiApiService {
  GeminiApiService._();
  static final GeminiApiService instance = GeminiApiService._();
  static const FlutterSecureStorage _storage = FlutterSecureStorage();
  static const String _keyName = 'swad_gemini_api_key_v1';

  Future<bool> hasApiKey() async {
    final key = await _storage.read(key: _keyName);
    return key != null && key.trim().isNotEmpty;
  }

  Future<void> saveApiKey(String key) async {
    if (key.trim().isEmpty) throw ArgumentError('API Key खाली नहीं हो सकती।');
    await _storage.write(key: _keyName, value: key.trim());
  }

  Future<void> deleteApiKey() => _storage.delete(key: _keyName);

  Future<String> sendMessage(String prompt, {List<Map<String, String>> history = const []}) async {
    final key = await _storage.read(key: _keyName);
    if (key == null || key.trim().isEmpty) throw Exception('पहले Gemini API Settings में API Key सेव करें।');
    return generateWithKey(key, prompt, history: history);
  }

  Future<String> generateWithKey(String key, String prompt, {List<Map<String, String>> history = const []}) async {
    final contents = <Map<String, dynamic>>[];
    for (final item in history) {
      final role = item['role'];
      final value = item['text'];
      if ((role == 'user' || role == 'model') && value != null && value.isNotEmpty) {
        contents.add({'role': role, 'parts': [{'text': value}]});
      }
    }
    contents.add({'role': 'user', 'parts': [{'text': prompt}]});
    final path = '/v1beta/models/' + Uri.encodeComponent(AiProviderDefaults.requestedDefaultModelId) + ':generateContent';
    final response = await http.post(
      Uri.https('generativelanguage.googleapis.com', path),
      headers: {'Content-Type': 'application/json', 'x-goog-api-key': key.trim()},
      body: jsonEncode({
        'systemInstruction': {'parts': [{'text': 'आप SWAD KA JADU ऐप के मालिक के AI सहायक हैं। हिंदी में सीधे और उपयोगी उत्तर दें। ऐप में कोई बदलाव अपने-आप लागू करने का दावा न करें। बदलाव के लिए प्रस्ताव, प्रभावित फाइलें और जोखिम स्पष्ट करें। मालिक की मंजूरी अनिवार्य है।'}]},
        'contents': contents,
        'generationConfig': {'temperature': 0.35, 'maxOutputTokens': 4096},
      }),
    ).timeout(const Duration(seconds: 45));
    dynamic decoded;
    try {
      decoded = jsonDecode(response.body);
    } catch (_) {
      throw Exception('Gemini से पढ़ने योग्य जवाब नहीं मिला। HTTP ' + response.statusCode.toString());
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final error = decoded is Map ? decoded['error'] : null;
      final message = error is Map ? error['message']?.toString() : null;
      throw Exception(message ?? 'Gemini API Error: HTTP ' + response.statusCode.toString());
    }
    final candidates = decoded is Map ? decoded['candidates'] : null;
    if (candidates is! List || candidates.isEmpty) throw Exception('Gemini ने कोई जवाब नहीं लौटाया।');
    final parts = candidates.first['content']?['parts'];
    if (parts is! List) throw Exception('Gemini का जवाब खाली है।');
    final answer = parts.where((p) => p is Map && p['text'] is String).map((p) => p['text'] as String).join('\n').trim();
    if (answer.isEmpty) throw Exception('Gemini का जवाब खाली है।');
    return answer;
  }
}
