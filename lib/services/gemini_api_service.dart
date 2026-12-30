import 'admin_worker_client.dart';

/// Gemini credentials stay in Cloudflare Worker Secrets, never in the APK.
class GeminiApiService {
  GeminiApiService._();
  static final GeminiApiService instance = GeminiApiService._();

  Future<bool> hasApiKey() async => AdminWorkerClient.instance.isConfigured;

  Future<void> saveApiKey(String key) async {
    throw StateError('Gemini API Key मोबाइल ऐप में सेव नहीं होगी। इसे Cloudflare Worker Secret में रखें।');
  }

  Future<void> deleteApiKey() async {}

  Future<String> sendCustomerMessage(String prompt, {List<Map<String, String>> history = const []}) async {
    return sendTextOnlyMessage(prompt, history: history);
  }

  Future<String> sendTextOnlyMessage(String prompt, {List<Map<String, String>> history = const [], int maxOutputTokens = 2400}) async {
    final transcript = history.map((entry) =>
      (entry['role'] ?? 'user') + ': ' + (entry['text'] ?? '')).join('\n');
    final fullPrompt = transcript.isEmpty ? prompt : 'पिछली बातचीत:\n$transcript\n\nनया सवाल:\n$prompt';
    final result = await AdminWorkerClient.instance.post('/chat', {'prompt': fullPrompt});
    final answer = result['answer'];
    if (answer is! String || answer.trim().isEmpty) {
      throw StateError('Cloudflare Worker से Gemini का जवाब नहीं मिला।');
    }
    return answer.trim();
  }

  Future<String> sendMessage(String prompt, {List<Map<String, String>> history = const [], Set<String>? allowedActionNames}) async {
    return sendTextOnlyMessage(prompt, history: history);
  }

  Future<String> generateWithKey(String key, String prompt, {List<Map<String, String>> history = const [], Set<String>? allowedActionNames}) async {
    return sendTextOnlyMessage(prompt, history: history);
  }
}
