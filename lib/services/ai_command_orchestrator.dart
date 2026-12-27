import 'dart:convert';
import '../services/admin_draft_store.dart';
import 'admin_draft_action_service.dart';
import 'gemini_api_service.dart';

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
        message: 'BLOCKED: इस प्रस्ताव में कोई सत्यापित समर्थित Action नहीं है। कोई बदलाव लागू नहीं हुआ। अभी केवल मौजूदा कैटलॉग उत्पाद का विवरण/कीमत/उपलब्धता/छूट बदलने वाला Action समर्थित है।',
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
      return AiDraftApplyResult(success: false, message: 'कार्रवाई लागू/सत्यापित नहीं हुई: $error');
    }
  }

  Future<List<AiAgentRunResult>> dispatch({required String commandId, required String command}) async {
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
        // Text-only proposals remain possible, but no executable action is attached.
      }
      final answer = await GeminiApiService.instance.sendTextOnlyMessage('''
आप SEVA SANGAM के Admin Intelligent सहायक हैं। यह मालिक का अधिकृत आदेश है।
मूल आदेश:
$command

मौजूदा Firestore उत्पाद कैटलॉग (केवल exact IDs पर प्रस्ताव बनाएँ):
${catalogue.take(120).toList()}

केवल यह सीमित Action अनुमत है:
- मौजूदा उत्पाद का price, available, discountPercent, name, description या categoryId बदलना।
- productId ऊपर दी गई सूची की exact id होनी चाहिए।
- price > 0, discountPercent 0..100, available boolean।
- नया उत्पाद न बनाएँ, उत्पाद delete न करें, imageUrl न बदलें।
- payment, payment verification, booking acceptance, matching, contact disclosure, security, customer deletion, poster publishing, app-wide settings या कोई अन्य action कभी न बनाएँ।
- आदेश इस सीमा में न हो या जानकारी अधूरी हो तो {"type":"none"} लिखें।
- अंत में एक पंक्ति अनिवार्य: ACTION_JSON: {"type":"update_product","productId":"exact-id","price":123,"available":true,"discountPercent":0}
- पहले आसान हिंदी में Draft दें: क्या, क्यों, Accept पर वास्तविक असर, जोखिम, जाँच और rollback।
- अभी कोई live कार्रवाई न करें और सफलता का दावा न करें।
''');
      final actionPayload = _extractActionPayload(answer);
      final details = answer.replaceFirst(
        RegExp(r'\n?ACTION_JSON:\s*\{.*\}\s*$', dotAll: true),
        '',
      ).trim();
      final id = '${commandId}_online';
      await AdminDraftStore.instance.add(AdminDraft(
        id: id,
        title: 'Gemini — ${_titleFrom(command)}',
        details: details,
        category: 'AI प्रस्ताव',
        cost: '0',
        costType: 'मुफ्त',
        createdAt: DateTime.now(),
        sourceCommandId: commandId,
        agentName: agentName,
        actionPayload: actionPayload,
      ));
      return AiAgentRunResult(agentName: agentName, success: true, draftId: id, summary: details);
    } catch (error) {
      final id = '${commandId}_online';
      await AdminDraftStore.instance.add(AdminDraft(
        id: id,
        title: 'Gemini — ${_titleFrom(command)}',
        details: 'ऑनलाइन ड्राफ्ट तैयार नहीं हो सका।\nकारण: $error\nस्थिति: असफल; कोई बदलाव लागू नहीं हुआ।',
        category: 'AI प्रस्ताव',
        cost: '0',
        costType: 'मुफ्त',
        createdAt: DateTime.now(),
        sourceCommandId: commandId,
        agentName: agentName,
      ));
      return AiAgentRunResult(agentName: agentName, success: false, draftId: id, error: error.toString());
    }
  }

  Map<String, dynamic>? _extractActionPayload(String answer) {
    final match = RegExp(r'ACTION_JSON:\s*(\{.*\})', dotAll: true).firstMatch(answer);
    if (match == null) return null;
    try {
      final decoded = jsonDecode(match.group(1)!);
      if (decoded is! Map) return null;
      final payload = Map<String, dynamic>.from(decoded);
      if (payload['type'] != 'update_product') return null;
      final id = payload['productId'];
      if (id is! String || !id.startsWith('SKJ-PRD-')) return null;
      const allowed = {'type', 'productId', 'price', 'available', 'discountPercent', 'name', 'description', 'categoryId'};
      if (payload.keys.any((key) => !allowed.contains(key))) return null;
      if (payload['price'] != null &&
          (payload['price'] is! num || !(payload['price'] as num).isFinite || (payload['price'] as num) <= 0)) return null;
      if (payload['available'] != null && payload['available'] is! bool) return null;
      if (payload['discountPercent'] != null &&
          (payload['discountPercent'] is! num || (payload['discountPercent'] as num) < 0 || (payload['discountPercent'] as num) > 100)) return null;
      return payload;
    } catch (_) {
      return null;
    }
  }

  Future<AiAgentRunResult> createAlternative(AdminDraft original) async {
    final agentName = original.agentName ?? 'AI स्वतंत्र विकल्प';
    try {
      final prompt = '''
मालिक के उसी मूल कमांड के लिए बिल्कुल नया वैकल्पिक प्रस्ताव बनाओ।
मूल कमांड ID: ${original.sourceCommandId ?? original.title}
पहले ड्राफ्ट का विषय/सार: ${original.details}
पहले Draft की भाषा/संरचना/रंग/layout की नकल न करें। केवल शब्द बदलकर पुराना प्रस्ताव न दोहराएँ।
मौजूदा सुविधाएँ, सुरक्षा और ग्राहक डेटा सुरक्षित रखें। आसान हिंदी में शीर्षक, क्या, क्यों, लाभ, जोखिम, परीक्षण और rollback लिखें।
यह केवल नया Draft है; कोई Action JSON या live बदलाव न बनाएँ।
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
