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
    if ((draft.agentName ?? '').startsWith('ऑफलाइन इंटेलिजेंट')) {
      return const AiDraftApplyResult(
        success: false,
        message: 'ऑफलाइन ड्राफ्ट अभी केवल स्थानीय स्थिति/योजना है। फोन में वास्तविक ऑन-डिवाइस AI मॉडल उपलब्ध और सत्यापित होने तक इसे लागू नहीं किया जा सकता। कोई बदलाव नहीं किया गया।',
      );
    }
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
    // Collect both contributors, then store their complete answers in one card.
    final results = await Future.wait<AiAgentRunResult>([
      _createOnlineDraft(commandId: commandId, command: command),
      _createOfflineDraft(commandId: commandId, command: command),
    ]);
    final drafts = await AdminDraftStore.instance.load();
    final online = drafts.where((d) => d.id == '${commandId}_online').firstOrNull;
    final offline = drafts.where((d) => d.id == '${commandId}_offline').firstOrNull;
    final combinedId = commandId;
    final combinedDetails = '''
मूल कमांड:
$command

════════════════════════════
ऑनलाइन इंटेलिजेंट · Gemini
स्थिति: ${online == null ? 'रिकॉर्ड नहीं मिला' : 'पूरा जवाब दर्ज'}
पूरा जवाब:
${online?.details ?? 'ऑनलाइन जवाब उपलब्ध नहीं।'}

════════════════════════════
ऑफलाइन इंटेलिजेंट · स्थानीय सहायक
स्थिति: ${offline == null ? 'रिकॉर्ड नहीं मिला' : 'स्थानीय रिपोर्ट दर्ज'}
पूरा जवाब/रिपोर्ट:
${offline?.details ?? 'ऑफलाइन रिपोर्ट उपलब्ध नहीं।'}

════════════════════════════
दोनों के काम का संयुक्त रिकॉर्ड:
दोनों योगदानकर्ता इसी एक कार्ड में अलग-अलग नाम और पूरे जवाब के साथ दर्ज हैं। इस कमांड के दौरान कोई बदलाव लागू नहीं हुआ। मालिक की ACCEPT मंजूरी के बिना कोई बदलाव नहीं होगा।
''';
    if (online != null) await AdminDraftStore.instance.delete(online.id);
    if (offline != null) await AdminDraftStore.instance.delete(offline.id);
    await AdminDraftStore.instance.add(AdminDraft(
      id: combinedId,
      title: 'दो इंटेलिजेंट की संयुक्त रिपोर्ट — ${_titleFrom(command)}',
      details: combinedDetails,
      category: 'AI संयुक्त प्रस्ताव',
      cost: '0',
      costType: 'मुफ्त',
      createdAt: DateTime.now(),
      sourceCommandId: commandId,
      agentName: 'ऑनलाइन + ऑफलाइन इंटेलिजेंट',
    ));
    return results.map((r) => AiAgentRunResult(
      agentName: r.agentName,
      success: r.success,
      draftId: combinedId,
      error: r.error,
      summary: r.summary,
    )).toList();
  }

  Future<AiAgentRunResult> _createOnlineDraft({required String commandId, required String command}) async {
    const agentName = 'ऑनलाइन इंटेलिजेंट · Gemini';
    try {
      final answer = await GeminiApiService.instance.sendMessage('''
आप SWAD KA JADU के ऑनलाइन इंटेलिजेंट हैं। मालिक का यह आदेश 271903 कोड के साथ आया है।
आपका काम केवल स्वतंत्र, विस्तृत प्रस्ताव बनाना है। कोई ऐप बदलाव, डेटा बदलाव, कोड कमिट या लाइव कार्रवाई न करें।
मूल आदेश:
$command

मौजूदा सुविधाएँ, भुगतान, ग्राहक डेटा, सुरक्षा और नेविगेशन सुरक्षित रखें।
मुफ्त/open-source समाधान को प्राथमिकता दें; कोई अनिवार्य भुगतान सेवा न सुझाएँ।
हिंदी में अलग और पूर्ण ड्राफ्ट दें: शीर्षक, उद्देश्य, प्रस्तावित बदलाव, प्रभावित स्क्रीन/फाइलें (यदि ज्ञात हों), चरण, जोखिम, परीक्षण और सफलता मानदंड।
जहाँ वास्तविक क्षमता या जानकारी उपलब्ध नहीं है, उसे साफ लिखें।
''');
      final id = '${commandId}_online';
      await AdminDraftStore.instance.add(AdminDraft(
        id: id, title: 'ऑनलाइन इंटेलिजेंट — ${_titleFrom(command)}',
        details: answer, category: 'AI प्रस्ताव', cost: '0', costType: 'मुफ्त',
        createdAt: DateTime.now(), sourceCommandId: commandId, agentName: agentName,
      ));
      return AiAgentRunResult(agentName: agentName, success: true, draftId: id, summary: answer);
    } catch (error) {
      final id = '${commandId}_online';
      await AdminDraftStore.instance.add(AdminDraft(
        id: id, title: 'ऑनलाइन इंटेलिजेंट — ${_titleFrom(command)}',
        details: 'ऑनलाइन ड्राफ्ट तैयार नहीं हो सका।\nकारण: $error\nस्थिति: असफल; कोई बदलाव लागू नहीं हुआ।',
        category: 'AI प्रस्ताव', cost: '0', costType: 'मुफ्त',
        createdAt: DateTime.now(), sourceCommandId: commandId, agentName: agentName,
      ));
      return AiAgentRunResult(agentName: agentName, success: false, draftId: id, error: error.toString());
    }
  }

  Future<AiAgentRunResult> _createOfflineDraft({required String commandId, required String command}) async {
    const agentName = 'ऑफलाइन इंटेलिजेंट · स्थानीय सहायक';
    // The current Android app has no bundled on-device language model. Do not
    // pretend a cloud model or template is an independent offline LLM. Save a
    // clearly labelled local feasibility draft so every coded command receives
    // two separately accountable draft records until a tested on-device model
    // can be integrated on supported phones.
    final clean = command.replaceFirst(RegExp(r'\\s*271903\\s*$'), '').trim();
    final lower = clean.toLowerCase();
    final domain = lower.contains('डिजाइन') || lower.contains('design') || lower.contains('बैनर')
        ? 'डिजाइन एवं स्क्रीन'
        : lower.contains('डिश') || lower.contains('मेन्यू') || lower.contains('खाना')
            ? 'कैटलॉग एवं सामग्री'
            : lower.contains('पेमेंट') || lower.contains('भुगतान') || lower.contains('बिल')
                ? 'भुगतान एवं बिलिंग'
                : lower.contains('कोड') || lower.contains('बग') || lower.contains('फीचर')
                    ? 'तकनीकी कार्य'
                    : 'सामान्य ऐप कार्य';
    final details = '''
ऑफलाइन सहायक की स्थानीय जाँच रिपोर्ट

मूल आदेश:
$clean

पहचाना गया कार्यक्षेत्र: $domain

वर्तमान वास्तविक स्थिति:
इस ऐप बिल्ड में Qwen या कोई दूसरा ऑन-डिवाइस भाषा मॉडल शामिल और सत्यापित नहीं है। इसलिए यह रिकॉर्ड किसी स्वतंत्र AI मॉडल द्वारा बनाया गया उत्तर नहीं है। यह स्थानीय नियम-आधारित प्रारंभिक कार्य-पत्र है।

स्थानीय प्रारंभिक जाँच:
• आदेश को Draft Box में अलग ऑफलाइन रिकॉर्ड के रूप में सुरक्षित किया गया।
• कोई नेटवर्क अनुरोध नहीं किया गया।
• कोई ऐप डेटा, कोड, भुगतान, सुरक्षा या ग्राहक रिकॉर्ड नहीं बदला गया।
• वास्तविक ऑफलाइन AI ड्राफ्ट के लिए मोबाइल पर समर्थित छोटा GGUF मॉडल और Android inference runtime जोड़कर उसी डिवाइस पर प्रदर्शन/मेमोरी परीक्षण जरूरी है।

आवश्यक अगला काम:
1. पुराने Android फोन की RAM, Android संस्करण और उपलब्ध स्टोरेज के अनुकूल मॉडल चुनना।
2. मॉडल और inference runtime को ऐप में सुरक्षित तरीके से जोड़ना।
3. नेटवर्क बंद करके वास्तविक स्वतंत्र उत्तर का परीक्षण करना।
4. परीक्षण सफल होने के बाद ही इस स्थानीय सहायक को सक्रिय AI ड्राफ्ट जनरेटर घोषित करना।

स्थिति: सीमित स्थानीय रिकॉर्ड तैयार; वास्तविक ऑफलाइन AI मॉडल अभी उपलब्ध नहीं।
मालिक की मंजूरी के बिना कोई बदलाव लागू नहीं होगा।
''';
    final id = '${commandId}_offline';
    await AdminDraftStore.instance.add(AdminDraft(
      id: id, title: 'ऑफलाइन इंटेलिजेंट — ${_titleFrom(clean)}',
      details: details, category: 'AI प्रस्ताव', cost: '0', costType: 'मुफ्त',
      createdAt: DateTime.now(), sourceCommandId: commandId, agentName: agentName,
    ));
    return AiAgentRunResult(
      agentName: agentName, success: false, draftId: id,
      error: 'वास्तविक ऑन-डिवाइस AI मॉडल अभी ऐप में शामिल/सत्यापित नहीं है।',
      summary: details,
    );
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
