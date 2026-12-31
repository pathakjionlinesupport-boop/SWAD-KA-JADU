import 'admin_worker_client.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

/// Gemini credentials stay in Cloudflare Worker Secrets, never in the APK.
class GeminiApiService {
  GeminiApiService._();
  static final GeminiApiService instance = GeminiApiService._();

  Future<bool> hasApiKey() async => AdminWorkerClient.instance.isConfigured;

  Future<void> saveApiKey(String key) async {
    throw StateError('Gemini API Key मोबाइल ऐप में सेव नहीं होगी। इसे Cloudflare Worker Secret में रखें।');
  }

  Future<void> deleteApiKey() async {}

  /// Customer chat uses a separate verified-customer endpoint and no Admin context.
  Future<String> sendCustomerMessage(String prompt, {List<Map<String, String>> history = const []}) async {
    final transcript = history.map((entry) =>
      (entry['role'] == 'model' ? 'सहायता: ' : 'ग्राहक: ') + (entry['text'] ?? '')).join('\\n');
    final combined = transcript.isEmpty ? prompt : 'ग्राहक सहायता बातचीत:\\n$transcript\\nनया सवाल:\\n$prompt';
    final result = await AdminWorkerClient.instance.postCustomer('/customer-chat', {'prompt': combined});
    final answer = result['answer'];
    if (answer is! String || answer.trim().isEmpty) throw StateError('ग्राहक सहायता सर्वर से जवाब नहीं मिला।');
    return 'I am ready\\n${answer.trim()}';
  }

  Future<String> sendTextOnlyMessage(String prompt, {List<Map<String, String>> history = const [], int maxOutputTokens = 2400}) async {
    final governance = await FirebaseFirestore.instance.collection('adminAiGovernance').doc('current').get();
    final rules = governance.data()?['rulesText'];
    final version = (governance.data()?['version'] as num?)?.toInt() ?? 0;
    if (rules is! String || rules.trim().length < 100 || version < 1) {
      throw StateError('नियम किताब उपलब्ध/पढ़ने योग्य नहीं है। Admin AI का काम सुरक्षित रूप से रोका गया। Manual Setting → AI / Diary → नियम किताब खोलें।');
    }
    final transcript = history.map((entry) =>
      (entry['role'] ?? 'user') + ': ' + (entry['text'] ?? '')).join('\\n');
    final fullPrompt = transcript.isEmpty ? prompt : 'पिछली बातचीत:\\n$transcript\\n\\nनया सवाल:\\n$prompt';
    final result = await AdminWorkerClient.instance.post('/chat', {
      'prompt': fullPrompt,
      'rulesText': rules.trim(),
      'rulesVersion': version,
      'readyMessage': 'I am ready',
    });
    final answer = result['answer'];
    if (answer is! String || answer.trim().isEmpty) {
      throw StateError('Cloudflare Worker से Gemini का जवाब नहीं मिला।');
    }
    return 'I am ready\\n${answer.trim()}';
  }

  Future<String> sendMessage(String prompt, {List<Map<String, String>> history = const [], Set<String>? allowedActionNames}) async {
    return sendTextOnlyMessage(prompt, history: history);
  }

  Future<String> generateWithKey(String key, String prompt, {List<Map<String, String>> history = const [], Set<String>? allowedActionNames}) async {
    return sendTextOnlyMessage(prompt, history: history);
  }
}
