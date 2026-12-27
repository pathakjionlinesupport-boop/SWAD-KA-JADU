import 'dart:convert';
import '../services/admin_draft_store.dart';
import 'gemini_api_service.dart';
import 'admin_draft_action_service.dart';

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
    final payload = draft.actionPayload;
    if (payload == null || payload.isEmpty) {
      return const AiDraftApplyResult(
        success: false,
        message: 'BLOCKED: इस प्रस्ताव में कोई सत्यापित, समर्थित Action संलग्न नहीं है। Accept से कोई बदलाव नहीं हुआ। मेन्यू/पोस्टर/ऐप सेटिंग के अन्य बदलाव अभी इस सुरक्षित Action सूची में उपलब्ध नहीं हैं।',
      );
    }
    try {
      final actions = await AdminDraftActionService.instance.apply(payload);
      return AiDraftApplyResult(
        success: true,
        message: 'बदलाव लागू हुआ और Firestore से दोबारा पढ़कर सत्यापित किया गया।',
        appliedActions: actions,
      );
    } catch (error) {
      return AiDraftApplyResult(
        success: false,
        message: 'कार्रवाई लागू/सत्यापित नहीं हुई: $error',
      );
    }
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
      List<Map<String, dynamic>> catalogue = [];
      try {
        catalogue = await AdminDraftActionService.instance.readCatalogueForAdmin();
      } catch (_) {
        // A proposal can still be prepared, but it will carry no executable action.
      }
      final answer = await GeminiApiService.instance.sendTextOnlyMessage('''
आप SEVA SANGAM के Admin Intelligent सहायक हैं। मालिक का यह आदेश 271903 कोड के साथ आया है।
आपका काम प्रस्ताव बनाना है। कोई live कार्रवाई अभी न करें।
मूल आदेश:
$command

वर्तमान Firestore उत्पाद कैटलॉग (केवल exact IDs पर प्रस्ताव बनाएँ):
${catalogue.take(120).toList()}

सुरक्षा:
- केवल मौजूदा उत्पाद के लिए reversible price/name/description/categoryId/available/discountPercent update का ACTION_JSON बना सकते हैं।
- productId कैटलॉग में मौजूद exact id होनी चाहिए। price > 0, discountPercent 0..100, available boolean।
- नया product न बनाएँ, product delete न करें, imageUrl न बदलें।
- payment, payment verification, booking acceptance, matching, contact disclosure, security, customer data deletion, poster publishing, app-wide settings या कोई अन्य action कभी न बनाएँ।
- यदि कमांड इन सीमित उत्पाद बदलावों में नहीं आता या पर्याप्त exact जानकारी नहीं है, ACTION_JSON में {"type":"none"} दें।
- ACTION_JSON को अंत में एक ही पंक्ति में लिखें: ACTION_JSON: {"type":"update_product","productId":"...","price":123,"available":true,"discountPercent":0}
- पहले हिंदी Draft लिखें: क्या, क्यों, Accept पर असल असर, जोखिम, जाँच और rollback।
- कोई सुविधा या सफलता न गढ़ें। मौजूदा भुगतान, ग्राहक डेटा, सुरक्षा और नेविगेशन सुरक्षित रखें।
''');
      final actionPayload = _extractActionPayload(answer);
      final details = answer.replaceFirst(RegExp(r'\n?ACTION_JSON:\s*\{.*\}\s*
      await AdminDraftStore.instance.add(AdminDraft(
        id: id, title: 'Gemini — ${_titleFrom(command)}',
        details: details, category: 'AI प्रस्ताव', cost: '0', costType: 'मुफ्त',
        createdAt: DateTime.now(), sourceCommandId: commandId, agentName: agentName,
        actionPayload: actionPayload,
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

  Map<String, dynamic>? _extractActionPayload(String answer) {
    final match = RegExp(r'ACTION_JSON:\\s*(\\{.*\\})', dotAll: true).firstMatch(answer);
    if (match == null) return null;
    try {
      final decoded = jsonDecode(match.group(1)!);
      if (decoded is! Map) return null;
      final payload = Map<String, dynamic>.from(decoded);
      if (payload['type'] != 'update_product') return null;
      final id = payload['productId'];
      if (id is! String || !id.startsWith('SKJ-PRD-')) return null;
      final allowed = {'type', 'productId', 'price', 'available', 'discountPercent', 'name', 'description', 'categoryId'};
      if (payload.keys.any((key) => !allowed.contains(key))) return null;
      if (payload['price'] != null && (payload['price'] is! num || !(payload['price'] as num).isFinite || (payload['price'] as num) <= 0)) return null;
      if (payload['available'] != null && payload['available'] is! bool) return null;
      if (payload['discountPercent'] != null && (payload['discountPercent'] is! num || (payload['discountPercent'] as num) < 0 || (payload['discountPercent'] as num) > 100)) return null;
      return payload;
    } catch (_) {
      return null;
    }
  }

  String _titleFrom(String command) {
    final clean = command.replaceAll(RegExp(r'\s+'), ' ').trim();
    return clean.length <= 42 ? clean : '${clean.substring(0, 39)}...';
  }
}
, dotAll: true), '').trim();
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
