import '../services/admin_draft_store.dart';
import 'gemini_api_service.dart';
import 'gemini_action_audit_store.dart';

class AiAgentRunResult {
  const AiAgentRunResult({required this.agentName, required this.success, this.draftId, this.error, this.summary});
  final String agentName;
  final bool success;
  final String? draftId;
  final String? error;
  final String? summary;
}

class AiDraftApplyResult {
  const AiDraftApplyResult({required this.success, required this.message, this.appliedActions = const []});
  final bool success;
  final String message;
  final List<String> appliedActions;
}

class AiCommandOrchestrator {
  AiCommandOrchestrator._();
  static final AiCommandOrchestrator instance = AiCommandOrchestrator._();

  Future<AiDraftApplyResult> applyApprovedDraft(AdminDraft draft) async {
    if ((draft.agentName ?? '').startsWith('ऑफलाइन इंटेलिजेंट')) {
      return const AiDraftApplyResult(
        success: false,
        message: 'ऑफलाइन ड्राफ्ट अभी केवल स्थानीय स्थिति/योजना है। फोन में वास्तविक ऑन-डिवाइस AI मॉडल उपलब्ध और सत्यापित होने तक इसे लागू नहीं किया जा सकता। कोई बदलाव नहीं किया गया।',
      );
    }
    // Current callable Gemini tools do not expose a verified, current-product
    // mutation action for these drafts. Never report an approval as applied.
    return const AiDraftApplyResult(
      success: false,
      message: 'BLOCKED: इस प्रस्ताव को लागू करने के लिए अभी संबंधित SEVA SANGAM डेटा/सेटिंग का सुरक्षित, सत्यापित action उपलब्ध नहीं है। Accept को लाइव बदलाव नहीं माना गया; कोई डेटा या सेटिंग नहीं बदली। पहले इस काम का स्पष्ट allow-listed implementation जोड़ना होगा।',
    );
    /* final startedAt = DateTime.now();
    try {
      final prompt = '''
मालिक ने अभी इस प्रस्ताव को Accept करके सुरक्षित स्थानीय कार्रवाई की स्पष्ट अनुमति दी है।
प्रस्ताव शीर्षक: ${draft.title}
विभाग: ${draft.category}
प्रस्ताव:
${draft.details}

केवल निम्न सीमित कार्य ही लागू कर सकते हैं:
- मौजूदा मेन्यू आइटम का नाम/विवरण अपडेट करना, यदि प्रस्ताव स्पष्ट रूप से यही कहता है।
- किसी ज्ञात मेन्यू कैटेगरी को दिखाना/छिपाना, यदि प्रस्ताव स्पष्ट रूप से यही कहता है।
पहले वास्तविक रिकॉर्ड पढ़ें; ID का अनुमान न लगाएँ। केवल स्पष्ट रूप से माँगा गया बदलाव करें।
कीमत, भुगतान, स्टॉक, ग्राहक डेटा, पासवर्ड, API key, फाइल/कोड, स्क्रीन/नेविगेशन, bulk बदलाव या delete न करें।
यदि प्रस्ताव इन सीमित actions से लागू नहीं हो सकता (जैसे नया UI/design/code/feature), कोई action न चलाएँ और साफ बताएं कि इस बटन से इसे लागू करने का साधन उपलब्ध नहीं है।
हिंदी में वास्तविक परिणाम बताएं; केवल execute और सफल action को पूरा कहें।
''';
      final response = await GeminiApiService.instance.sendMessage(
        prompt,
        allowedActionNames: const {
          'get_menu_items',
          'get_category_visibility',
          'update_menu_item_content',
          'set_category_visibility',
        },
      );
      final audit = await GeminiActionAuditStore.instance.load();
      final applied = audit.where((entry) {
        final timestamp = DateTime.tryParse(entry['timestamp']?.toString() ?? '');
        final action = entry['action']?.toString() ?? '';
        return timestamp != null &&
            !timestamp.isBefore(startedAt.subtract(const Duration(seconds: 1))) &&
            entry['success'] == true &&
            (action == 'update_menu_item_content' || action == 'set_category_visibility');
      }).map((entry) => entry['action'].toString()).toSet().toList();
      if (applied.isEmpty) {
        return AiDraftApplyResult(success: false, message: 'अभी लागू नहीं हुआ: $response');
      }
      return AiDraftApplyResult(success: true, message: response, appliedActions: applied);
    } catch (error) {
      return AiDraftApplyResult(success: false, message: 'लागू नहीं हो सका: $error');
    } */
  }

  Future<List<AiAgentRunResult>> dispatch({required String commandId, required String command}) async {
    // Gemini is the only active proposal generator. Keep its proposal in the
    // existing Draft Box; no placeholder/offline or secondary AI draft is made.
    final gemini = await _createOnlineDraft(commandId: commandId, command: command);
    return [gemini];
  }

  Future<AiAgentRunResult> _createOnlineDraft({required String commandId, required String command}) async {
    const agentName = 'Gemini';
    try {
      final answer = await GeminiApiService.instance.sendTextOnlyMessage('''
आप SEVA SANGAM के Admin Intelligent सहायक हैं। मालिक का यह आदेश 271903 कोड के साथ आया है।
आपका काम केवल स्वतंत्र, विस्तृत प्रस्ताव बनाना है। कोई ऐप बदलाव, डेटा बदलाव, कोड कमिट या लाइव कार्रवाई न करें।
मूल आदेश:
$command

मौजूदा सुविधाएँ, भुगतान, ग्राहक डेटा, सुरक्षा और नेविगेशन सुरक्षित रखें।
मुफ्त/open-source समाधान को प्राथमिकता दें; कोई अनिवार्य भुगतान सेवा न सुझाएँ।
हिंदी में स्पष्ट Draft दें। अनिवार्य खंड: क्या बनाया/बदला जा रहा है; क्यों जरूरी है और उपलब्ध प्रमाण; Accept करने पर वास्तव में क्या होगा; प्रभावित स्क्रीन/डेटा/सेटिंग; जोखिम व privacy; क्या इस काम को लागू करने का वास्तविक app action मौजूद है; यदि नहीं तो exact BLOCKED कारण; परीक्षण और rollback योजना। कोई सुविधा या सफलता न गढ़ें।
जहाँ वास्तविक क्षमता या जानकारी उपलब्ध नहीं है, उसे साफ लिखें।
''');
      final id = '${commandId}_online';
      await AdminDraftStore.instance.add(AdminDraft(
        id: id, title: 'Gemini — ${_titleFrom(command)}',
        details: answer, category: 'AI प्रस्ताव', cost: '0', costType: 'मुफ्त',
        createdAt: DateTime.now(), sourceCommandId: commandId, agentName: agentName,
      ));
      return AiAgentRunResult(agentName: agentName, success: true, draftId: id, summary: answer);
    } catch (error) {
      final id = '${commandId}_online';
      await AdminDraftStore.instance.add(AdminDraft(
        id: id, title: 'Gemini — ${_titleFrom(command)}',
        details: 'ऑनलाइन ड्राफ्ट तैयार नहीं हो सका।\nकारण: $error\nस्थिति: असफल; कोई बदलाव लागू नहीं हुआ।',
        category: 'AI प्रस्ताव', cost: '0', costType: 'मुफ्त',
        createdAt: DateTime.now(), sourceCommandId: commandId, agentName: agentName,
      ));
      return AiAgentRunResult(agentName: agentName, success: false, draftId: id, error: error.toString());
    }
  }

  Future<AiAgentRunResult> createAlternative(AdminDraft original) async {
    final agentName = original.agentName ?? 'AI स्वतंत्र विकल्प';
    try {
      final prompt = '''
मालिक के उसी मूल कमांड के लिए एक बिल्कुल नया वैकल्पिक प्रस्ताव बनाओ।
मूल कमांड ID: ${original.sourceCommandId ?? original.title}
पहले ड्राफ्ट का विषय/सार: ${original.details}

कठोर मौलिकता नियम:
- पहले ड्राफ्ट की भाषा, संरचना, रंग, layout, components या design की नकल मत करो।
- UI/design शामिल है तो नया color palette (नए HEX codes), नया layout, नया visual style, अलग typography और अलग component arrangement अनिवार्य है।
- UI/design शामिल नहीं है तो समाधान का तरीका, workflow, संरचना और उदाहरण पूरी तरह नया रखो।
- केवल शब्द बदलकर पुराना प्रस्ताव दोहराना स्वीकार्य नहीं।
- पुराने ड्राफ्ट से स्पष्ट रूप से अलग होने का कारण बताओ।
- मौजूदा ऐप की स्क्रीन/फीचर हटाना नहीं; मुफ्त और open-source नीति का पालन करो।
हिंदी में स्वतंत्र, लागू करने योग्य नया Draft दो। शीर्षक, मुख्य विचार, पूरा प्रस्ताव, लाभ, जोखिम और जाँच योजना शामिल करो।
''';
      final answer = await GeminiApiService.instance.sendTextOnlyMessage(prompt);
      final id = DateTime.now().microsecondsSinceEpoch.toString();
      await AdminDraftStore.instance.add(AdminDraft(
        id: id,
        title: 'Gemini का नया विकल्प — ${original.title}',
        details: answer,
        category: original.category,
        cost: '0',
        costType: 'मुफ्त',
        createdAt: DateTime.now(),
        sourceCommandId: original.sourceCommandId,
        agentName: '$agentName · नया विकल्प',
        variantOfDraftId: original.id,
      ));
      return AiAgentRunResult(agentName: agentName, success: true, draftId: id, summary: answer);
    } catch (error) {
      return AiAgentRunResult(agentName: agentName, success: false, error: error.toString());
    }
  }

  String _titleFrom(String command) {
    final clean = command.replaceAll(RegExp(r'\s+'), ' ').trim();
    return clean.length <= 42 ? clean : '${clean.substring(0, 39)}...';
  }
}
