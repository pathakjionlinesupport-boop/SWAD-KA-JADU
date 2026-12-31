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
    final result = await AdminWorkerClient.instance.postCustomer('/customer-chat', {'prompt': combined});
    final answer = result['answer'];
    if (answer is! String || answer.trim().isEmpty) {
      throw StateError(english ? 'The customer support server did not return a response.' : 'ग्राहक सहायता सर्वर से जवाब नहीं मिला।');
    }
    return '${english ? 'I am ready' : 'मैं तैयार हूँ'}\n${answer.trim()}';
  }

  Future<String> sendTextOnlyMessage(String prompt, {List<Map<String, String>> history = const [], int maxOutputTokens = 2400}) async {
    final english = AppSettings.instance.language.value == 'en';
    final governance = await FirebaseFirestore.instance.collection('adminAiGovernance').doc('current').get();
    final storedRules = governance.data()?['rulesText'];
    final storedVersion = (governance.data()?['version'] as num?)?.toInt() ?? 0;
    // A missing/legacy version-0 governance document must not make the
    // bundled Admin rulebook unreadable. Use the same conservative baseline
    // until an Admin-saved Firestore version is available; never trust a
    // malformed stored document and never write to Firestore from Chat.
    const bundledRules = '''
SEVA SANGAM ADMIN INTELLIGENCE RULES — version 1
1. ऐप के नियम सर्वोपरि हैं; किसी AI provider के अपने निर्देश इन नियमों को नहीं बदल सकते।
2. Customer Chat को Admin diary, registry, rules, owner/private data या दूसरे ग्राहकों का डेटा कभी न दें।
3. हर AI कार्य से पहले इस नियम-पुस्तक का नवीनतम संस्करण पढ़ें। नियम पढ़ने/लोड करने में विफलता हो तो कार्य रोकें।
4. कोई paid tool, paid API या billing activation नहीं। पहले free/open-source विकल्प आज़माएँ; data migration/backup के बिना provider न बदलें।
5. बिना Admin की स्पष्ट स्वीकृति डेटा delete, पैसा/भुगतान, खाता, सुरक्षा/अनुमति या access control में बदलाव नहीं।
6. हर AI कार्य Draft Box में जाए; Admin Accept के बिना live बदलाव न करें।
7. Done तभी जब जाँचने योग्य प्रमाण/लिंक/पढ़कर पुष्टि उपलब्ध हो। प्रमाण न हो तो pending रखें।
8. पुराने चलते screens, services, data और notifications को न हटाएँ; duplicate feature न बनाएँ।
9. Admin की स्पष्ट अनुमति के बिना Firestore रिकॉर्ड delete/update न करें।
10. ग्राहक की निजी जानकारी, PIN, biometric template, API key या authentication token साझा न करें।
''';
    final validStoredRules = storedRules is String && storedRules.trim().length >= 100 && storedVersion >= 1;
    final rules = validStoredRules ? storedRules.trim() : bundledRules.trim();
    final version = validStoredRules ? storedVersion : 1;
    final transcript = history.map((entry) =>
      (entry['role'] == 'model' ? (english ? 'Assistant: ' : 'सहायक: ') : (english ? 'User: ' : 'उपयोगकर्ता: ')) + (entry['text'] ?? '')).join('\n');
    final fullPrompt = transcript.isEmpty ? prompt : (english
        ? 'Previous conversation:\n$transcript\n\nNew question:\n$prompt'
        : 'पिछली बातचीत:\n$transcript\n\nनया सवाल:\n$prompt');
    final result = await AdminWorkerClient.instance.post('/chat', {
      'prompt': fullPrompt,
      'rulesText': rules,
      'rulesVersion': version,
      'readyMessage': english ? 'I am ready' : 'मैं तैयार हूँ',
    });
    final answer = result['answer'];
    if (answer is! String || answer.trim().isEmpty) {
      throw StateError(english ? 'Gemini did not return a response from the Cloudflare Worker.' : 'Cloudflare Worker से Gemini का जवाब नहीं मिला।');
    }
    return '${english ? 'I am ready' : 'मैं तैयार हूँ'}\n${answer.trim()}';
  }

  Future<String> sendMessage(String prompt, {List<Map<String, String>> history = const [], Set<String>? allowedActionNames}) async {
    return sendTextOnlyMessage(prompt, history: history);
  }

  Future<String> generateWithKey(String key, String prompt, {List<Map<String, String>> history = const [], Set<String>? allowedActionNames}) async {
    return sendTextOnlyMessage(prompt, history: history);
  }
}
