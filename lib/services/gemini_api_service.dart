import 'admin_worker_client.dart';
import 'app_settings.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

/// Gemini credentials stay in Cloudflare Worker Secrets, never in the APK.
class GeminiApiService {
  GeminiApiService._();
  static final GeminiApiService instance = GeminiApiService._();

  Future<bool> hasApiKey() async => AdminWorkerClient.instance.isConfigured;

  Future<void> saveApiKey(String key) async {
    final message = AppSettings.instance.language.value == 'en'
        ? 'The Gemini API key cannot be stored in the mobile app. Store it as a Cloudflare Worker secret.'
        : 'Gemini API Key मोबाइल ऐप में सेव नहीं होगी। इसे Cloudflare Worker Secret में रखें।';
    throw StateError(message);
  }

  Future<void> deleteApiKey() async {}

  /// Customer chat uses a separate verified-customer endpoint and no Admin context.
  Future<String> sendCustomerMessage(String prompt, {List<Map<String, String>> history = const []}) async {
    final english = AppSettings.instance.language.value == 'en';
    final transcript = history.map((entry) =>
      (entry['role'] == 'model' ? (english ? 'Assistant: ' : 'सहायता: ') : (english ? 'Customer: ' : 'ग्राहक: ')) + (entry['text'] ?? '')).join('\n');
    final combined = transcript.isEmpty ? prompt : (english
        ? 'Customer support conversation:\n$transcript\nNew question:\n$prompt'
        : 'ग्राहक सहायता बातचीत:\n$transcript\nनया सवाल:\n$prompt');
    final result = await AdminWorkerClient.instance.postCustomer('/customer-chat', {'prompt': combined, 'language': english ? 'en' : 'hi'});
    final answer = result['answer'];
    if (answer is! String || answer.trim().isEmpty) {
      throw StateError(english ? 'The customer support server did not return a response.' : 'ग्राहक सहायता सर्वर से जवाब नहीं मिला।');
    }
    return answer.trim();
  }

  Future<String> sendTextOnlyMessage(String prompt, {List<Map<String, String>> history = const [], int maxOutputTokens = 2400, bool includeGovernanceProof = false}) async {
    final english = AppSettings.instance.language.value == 'en';
    final governance = await FirebaseFirestore.instance.collection('adminAiGovernance').doc('current').get();
    final storedRules = governance.data()?['rulesText'];
    final storedVersion = (governance.data()?['version'] as num?)?.toInt() ?? 0;
    final validStoredRules = storedRules is String && storedRules.trim().length >= 100 && storedVersion >= 1;
    if (!validStoredRules) {
      throw StateError(english
        ? 'The saved Admin rulebook is missing or still version 0. Open Rulebook in Admin and save its verified version before using Admin Intelligence.'
        : 'सुरक्षित Admin नियम किताब उपलब्ध नहीं है या उसका संस्करण शून्य है। Admin में नियम किताब खोलकर सत्यापित संस्करण सेव करें, उसके बाद ही Intelligent चलेगी।');
    }
    final rules = (storedRules as String).trim();
    final version = storedVersion;
    final transcript = history.map((entry) =>
      (entry['role'] == 'model' ? (english ? 'Assistant: ' : 'सहायक: ') : (english ? 'User: ' : 'उपयोगकर्ता: ')) + (entry['text'] ?? '')).join('\n');
    final fullPrompt = transcript.isEmpty ? prompt : (english
        ? 'Previous conversation:\n$transcript\n\nNew question:\n$prompt'
        : 'पिछली बातचीत:\n$transcript\n\nनया सवाल:\n$prompt');
    final result = await AdminWorkerClient.instance.post('/chat', {
      'prompt': fullPrompt,
      'rulesText': rules,
      'rulesVersion': version,
      'readyMessage': 'RULEBOOK_VERSION_READ',
    });
    final answer = result['answer'];
    final readVersion = (result['rulesVersionRead'] as num?)?.toInt() ?? 0;
    final evidence = result['readinessEvidence'];
    final readinessRecordId = (result['readinessRecordId'] as num?)?.toInt() ?? 0;
    final expectedEvidence = '[[RULEBOOK_VERSION_READ:$version]]';
    if (answer is! String || answer.trim().isEmpty ||
        readVersion != version ||
        result['readinessRecordCreated'] != true ||
        readinessRecordId < 1 ||
        evidence != expectedEvidence) {
      throw StateError(english
        ? 'Gemini did not provide verified proof that it read Admin rulebook version $version.'
        : 'Gemini ने Admin नियम किताब का संस्करण $version पढ़ने का सत्यापित प्रमाण नहीं दिया।');
    }
    if (!includeGovernanceProof) return answer.trim();
    final proof = english
      ? 'Admin rulebook version $version was read and recorded.'
      : 'Admin नियम किताब का संस्करण $version पढ़ा और सुरक्षित दर्ज किया गया।';
    return proof + '\n' + answer.trim();
  }

  Future<String> sendMessage(String prompt, {List<Map<String, String>> history = const [], Set<String>? allowedActionNames}) async {
    return sendTextOnlyMessage(prompt, history: history);
  }

  Future<String> generateWithKey(String key, String prompt, {List<Map<String, String>> history = const [], Set<String>? allowedActionNames}) async {
    return sendTextOnlyMessage(prompt, history: history);
  }
}
