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

  // Work-allocation targets: 95% routine work across the first three roles; 5% supervisory review.
  // These are task-allocation targets, not measured time or separate model-provider shares.
  static const List<Map<String, String>> _workers = [
    {'name': 'सामान्य संचालन एजेंट · 45%', 'focus': 'रोजमर्रा के गैर-संवेदनशील संचालन, कैटेगरी/मेन्यू निरीक्षण, नियमित रिपोर्ट और कार्य सूची।', 'style': 'पहले सामान्य संचालन के काम करो: स्पष्ट checklist, पूरा/बाकी काम, निर्भरताएँ और वास्तविक सीमाएँ लिखो। केवल उपलब्ध टूल से ही बदलाव का दावा करो।'},
    {'name': 'कैटलॉग एवं सामग्री एजेंट · 30%', 'focus': 'डिश कैटलॉग, नाम/विवरण, कैटेगरी मिलान, फोटो उपलब्धता और सामग्री गुणवत्ता।', 'style': 'कैटलॉग और सामग्री की जाँच/सुधार योजना बनाओ। मौजूदा डिश, कीमत या फोटो बदलने का दावा बिना वास्तविक टूल के मत करो।'},
    {'name': 'UI/UX एवं प्रोडक्ट एजेंट · 20%', 'focus': 'ग्राहक/एडमिन उपयोग प्रवाह, स्क्रीन लेआउट, पठनीयता और सुविधा उपयोगिता।', 'style': 'प्रोडक्ट और UX के नियमित कार्यों पर स्पष्ट, लागू करने योग्य प्रस्ताव और acceptance criteria दो। मौजूदा फीचर हटाने का सुझाव मत दो।'},
    {'name': 'तकनीकी गुणवत्ता एवं सुरक्षा सुपरवाइजर · 5%', 'focus': 'तकनीकी व्यवहार्यता, जोखिम, सुरक्षा, परीक्षण और अन्य भूमिकाओं के परिणाम की समीक्षा।', 'style': 'सुपरवाइजर की तरह परिणाम जाँचो; त्रुटि, अधूरापन, सुरक्षा जोखिम और आवश्यक सुधार बताओ। सामान्य छोटे काम स्वयं करने के बजाय जिम्मेदार भूमिका को सुधार निर्देश दो।'},
  ];


  Future<AiDraftApplyResult> applyApprovedDraft(AdminDraft draft) async {
    final startedAt = DateTime.now();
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
    }
  }

  Future<List<AiAgentRunResult>> dispatch({required String commandId, required String command}) async {
    final draftsToSave = <AdminDraft>[];
    final runs = await Future.wait(_workers.map((worker) async {
      final agentName = worker['name']!;
      try {
        final prompt = _buildPrompt(command: command, agentName: agentName, focus: worker['focus']!, style: worker['style']!);
        final answer = await GeminiApiService.instance.sendMessage(prompt);
        final draftId = '${commandId}_${agentName.hashCode}';
        draftsToSave.add(AdminDraft(
          id: draftId,
          title: '$agentName — ${_titleFrom(command)}',
          details: answer,
          category: 'AI सेवा',
          cost: '0',
          costType: 'मुफ्त',
          createdAt: DateTime.now(),
          sourceCommandId: commandId,
          agentName: agentName,
        ));
        return AiAgentRunResult(agentName: agentName, success: true, draftId: draftId, summary: answer);
      } catch (error) {
        return AiAgentRunResult(agentName: agentName, success: false, error: error.toString());
      }
    }));
    for (final draft in draftsToSave) {
      await AdminDraftStore.instance.add(draft);
    }
    if (draftsToSave.length > 1) {
      try {
        final comparison = draftsToSave.map((draft) =>
          'AGENT: ${draft.agentName}\nDRAFT: ${draft.details}'
        ).join('\n\n--- अलग प्रस्ताव ---\n\n');
        final verdict = await GeminiApiService.instance.sendMessage('''
आप स्वतंत्र निर्णायक हैं। मालिक का मूल कमांड:
$command

नीचे चार स्वतंत्र ड्राफ्ट हैं। इनका निष्पक्ष मूल्यांकन करें:
$comparison

मूल्यांकन: कमांड से मेल, मौलिकता, पूर्णता, व्यवहारिकता, मुफ्त/open-source नीति, सुरक्षा और मौजूदा स्क्रीन/फीचर सुरक्षित रखना।
केवल एक सर्वश्रेष्ठ ड्राफ्ट चुनें। पहली पंक्ति बिल्कुल इस रूप में हो:
WINNER_AGENT: <सूची में से हूबहू एक एजेंट नाम>
इसके बाद 3-5 पंक्तियों में चयन का कारण और बाकी प्रस्तावों की मुख्य कमी लिखें।
किसी ड्राफ्ट को केवल भाषा या लंबाई के कारण न चुनें।
''');
        final winnerLine = verdict.split('\n').firstWhere(
          (line) => line.trim().startsWith('WINNER_AGENT:'),
          orElse: () => '',
        );
        final winnerName = winnerLine.replaceFirst('WINNER_AGENT:', '').trim();
        AdminDraft? winner;
        for (final draft in draftsToSave) {
          if (draft.agentName == winnerName) {
            winner = draft;
            break;
          }
        }
        if (winner != null) {
          for (final draft in draftsToSave) {
            await AdminDraftStore.instance.update(draft.copyWith(
              status: draft.id == winner.id ? 'selected' : 'rejected',
            ));
          }
        }
      } catch (_) {
        // If judging fails, preserve all saved drafts as pending for owner review.
      }
    }
    return runs;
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
      final answer = await GeminiApiService.instance.sendMessage(prompt);
      final id = DateTime.now().microsecondsSinceEpoch.toString();
      await AdminDraftStore.instance.add(AdminDraft(
        id: id,
        title: 'नया विकल्प — ${original.title}',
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

  String _buildPrompt({required String command, required String agentName, required String focus, required String style}) => '''
आप SWAD KA JADU के लिए एक निर्धारित जिम्मेदारी वाली AI टीम भूमिका हैं।
भूमिका: $agentName
विशेष कार्यक्षेत्र: $focus
भूमिका निर्देश: $style

मालिक का मूल कमांड:
$command

स्वतंत्रता के नियम:
- दूसरे AI कार्यकर्ताओं के ड्राफ्ट नहीं देखें; अपने ज्ञान से स्वतंत्र प्रस्ताव बनाइए।
- किसी दूसरे प्रस्ताव की नकल/कॉपी नहीं करनी है।
- UI/design शामिल है तो अपना अलग रंग-संयोजन, layout, typography, spacing और visual identity दें। केवल रंग बदलना पर्याप्त नहीं।
- डिजाइन शामिल नहीं है तो अपने क्षेत्र के अनुरूप स्वतंत्र समाधान दें।
- ऐप की मौजूदा स्क्रीन और सुविधाएँ हटाने का सुझाव न दें।
- केवल मुफ्त और open-source समाधान सुझाएँ; कोई paid API, subscription या paid tool नहीं।
- जो capability वास्तव में कनेक्ट नहीं है उसे उपलब्ध बताकर दावा न करें।
- प्रस्ताव को Draft Manager में रखने योग्य, स्पष्ट और विस्तृत हिंदी में लिखें।
आउटपुट: प्रस्ताव शीर्षक, स्वतंत्र विचार, पूरा समाधान, उपयोगकर्ता लाभ, जोखिम/सीमाएँ, प्रभावित हिस्से और जाँच/स्वीकृति मानदंड।
''';

  String _titleFrom(String command) {
    final clean = command.replaceAll(RegExp(r'\s+'), ' ').trim();
    return clean.length <= 42 ? clean : '${clean.substring(0, 39)}...';
  }
}
