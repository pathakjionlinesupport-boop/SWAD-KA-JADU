import 'dart:convert';
import '../services/admin_draft_store.dart';
import 'admin_draft_action_service.dart';
import 'intelligent_diary_service.dart';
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
        message: 'BLOCKED: इस प्रस्ताव में कोई सत्यापित समर्थित Action नहीं है। कोई बदलाव लागू नहीं हुआ। समर्थित Actions: मौजूदा उत्पाद बदलाव, Category visibility, ग्राहक contact settings और आकार-सीमा के भीतर poster publish।',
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
        // Catalogue access is optional for a text-only response.
      }
      final answer = await GeminiApiService.instance.sendTextOnlyMessage('''
आप SEVA SANGAM के Admin Intelligent सहायक हैं। यह मालिक का PIN + device authorization के बाद अधिकृत कमांड है।
आदेश:
$command

मौजूदा उत्पाद कैटलॉग:
${catalogue.take(120).toList()}

स्पष्ट, सीमित और कम-जोखिम वाले काम सीधे करने के लिए केवल ये Action बनाएं:
1) update_product: ऊपर दिए गए exact productId पर price (>0), available (boolean), discountPercent (0..100 integer), name, description या categoryId बदलें। categoryId केवल breakfast, indian, fast_food, chinese, south_indian, snacks, chaat_street_food, paratha_kulcha में हो।
2) set_category_visibility: exact categoryId और visible true/false।
3) update_global_settings: केवल customer contact settings के title, message, phone, whatsapp, email, website, facebook, instagram, youtube, telegram, other और show* fields।
4) publish_poster: title, headline, message और theme food/temple/festival/service।
इन चार में कमांड स्पष्ट हो तो एक सही ACTION_JSON दें। PIN + device authorization पहले हो चुका है; app allow-list validate करके action सीधे apply और read-back verify करेगी। इस स्थिति में Draft नहीं बनाना।

Code change, नई सुविधा/स्क्रीन, GitHub patch या बड़ा जोखिम वाला बदलाव हो तो github_patch JSON बनाएं। files में path और पूरा content दें; केवल lib/, test/, assets/, docs/, pubspec.yaml या README.md। Secret, login, payment methods, Firestore data, Firebase rules, सात सेवाओं के मूल व्यवहार या security bypass न बदलें।
Payment/UTR verification, booking accept/reject, provider assignment, matching approval, contact disclosure, security, customer deletion या अन्य high-risk काम सीधे न करें। ऐसे काम के लिए बताएं कि Admin को Smart Order Box या Manual Setting में निर्णय करना होगा।
अस्पष्ट, अधूरी या allow-list से बाहर कमांड पर ACTION_JSON: {"type":"none"} दें और कोई Draft न बनाएं।
उत्तर आसान हिंदी में दें। सीधा action हो तो बदलाव और verification बताएँ। github_patch हो तो प्रस्ताव, असर, जोखिम, परीक्षण और rollback बताएँ।
अंत में केवल एक ACTION_JSON line दें: direct action का सही JSON, code change के लिए github_patch JSON, अन्यथा {"type":"none"}।
''');
      final actionPayload = _extractActionPayload(answer);
      final details = answer.replaceFirst(
        RegExp(r'\n?ACTION_JSON:\s*\{.*\}\s*$', dotAll: true),
        '',
      ).trim();

      if (actionPayload != null && actionPayload['type'] != 'github_patch') {
        final applied = await AdminDraftActionService.instance.apply(actionPayload);
        final summary = 'सीधा सुरक्षित बदलाव पूरा और दोबारा पढ़कर सत्यापित: ${applied.join(', ')}';
        await IntelligentDiaryService.instance.record(
          action: 'Admin Chat direct action',
          how: 'PIN + device authorization → allow-list validation → Firestore apply → read-back verification',
          why: 'मालिक ने अधिकृत सुरक्षित बदलाव कमांड दिया',
          result: summary,
          status: 'success',
          workDone: applied.length,
          workRemaining: 0,
          safeDetails: {'actionType': actionPayload['type']},
        );
        return AiAgentRunResult(agentName: agentName, success: true, summary: summary);
      }

      if (actionPayload == null) {
        final summary = details.isEmpty
            ? 'यह कमांड सुरक्षित सीधे-कार्रवाई सूची में नहीं है। कोई बदलाव नहीं किया गया। आवश्यक निर्णय Smart Order Box या Manual Setting में Admin करेगा।'
            : details;
        await IntelligentDiaryService.instance.record(
          action: 'Admin Chat command reviewed',
          how: 'PIN authorization → AI classification; no allow-listed live action found',
          why: 'मालिक की कमांड का सुरक्षित वर्गीकरण',
          result: summary,
          status: 'pending',
          workDone: 0,
          workRemaining: 1,
        );
        return AiAgentRunResult(agentName: agentName, success: true, summary: summary);
      }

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
      await IntelligentDiaryService.instance.record(
        action: 'Admin Chat created approval Draft',
        how: 'PIN authorization → bounded GitHub patch proposal → local Draft Store',
        why: 'Code change के लिए मालिक की अलग मंजूरी आवश्यक है',
        result: 'Draft तैयार है; कोई live code change लागू नहीं हुआ।',
        status: 'pending',
        workDone: 0,
        workRemaining: 1,
        safeDetails: {'draftId': id},
      );
      return AiAgentRunResult(agentName: agentName, success: true, draftId: id, summary: details);
    } catch (error) {
      try {
        await IntelligentDiaryService.instance.record(
          action: 'Admin Chat command failed',
          how: 'PIN authorization → Intelligent command classification / safe action attempt',
          why: 'अधिकृत कमांड पूरी नहीं हो सकी',
          result: error.toString(),
          status: 'failed',
          workDone: 0,
          workRemaining: 1,
        );
      } catch (_) {}
      return AiAgentRunResult(agentName: agentName, success: false, error: error.toString());
    }
  }

  Map<String, dynamic>? _extractActionPayload(String answer) {
    final match = RegExp(r'ACTION_JSON:\s*(\{.*\})', dotAll: true).firstMatch(answer);
    if (match == null) return null;
    try {
      final decoded = jsonDecode(match.group(1)!);
      if (decoded is! Map) return null;
      final payload = Map<String, dynamic>.from(decoded);
      switch (payload['type']) {
        case 'update_product':
          final id = payload['productId'];
          const allowed = {'type','productId','price','available','discountPercent','name','description','categoryId'};
          if (id is! String || !id.startsWith('SKJ-PRD-') || payload.keys.any((k) => !allowed.contains(k))) return null;
          if (payload['price'] != null && (payload['price'] is! num || !(payload['price'] as num).isFinite || (payload['price'] as num) <= 0)) return null;
          if (payload['available'] != null && payload['available'] is! bool) return null;
          if (payload['discountPercent'] != null && (payload['discountPercent'] is! num || (payload['discountPercent'] as num) < 0 || (payload['discountPercent'] as num) > 100 || (payload['discountPercent'] as num) != (payload['discountPercent'] as num).round())) return null;
          if (payload['categoryId'] != null && !AdminDraftActionService.categoryIds.contains(payload['categoryId'])) return null;
          for (final key in ['name','description']) {
            if (payload[key] != null && (payload[key] is! String || (payload[key] as String).trim().isEmpty)) return null;
          }
          return payload;
        case 'set_category_visibility':
          if (payload.keys.any((k) => !{'type','categoryId','visible'}.contains(k)) ||
              !AdminDraftActionService.categoryIds.contains(payload['categoryId']) ||
              payload['visible'] is! bool) return null;
          return payload;
        case 'update_global_settings':
          const fields = {'type','title','message','phone','whatsapp','email','website','facebook','instagram','youtube','telegram','other','showPhone','showWhatsapp','showEmail','showWebsite','showFacebook','showInstagram','showYoutube','showTelegram','showOther'};
          if (payload.keys.any((k) => !fields.contains(k)) || payload.length < 2) return null;
          return payload;
        case 'github_patch':
          if (payload.keys.any((k) => !{'type','files'}.contains(k))) return null;
          final files = payload['files'];
          if (files is! List || files.isEmpty || files.length > 12) return null;
          final clean = <Map<String, dynamic>>[];
          for (final item in files) {
            if (item is! Map) return null;
            final path = item['path'], content = item['content'];
            const protectedPaths = {'lib/screens/customer_flow.dart', 'lib/screens/customer_services_screen.dart', 'lib/screens/restaurant_marketplace_screen.dart', 'lib/screens/catering_booking_screen.dart', 'lib/services/owner_security_service.dart', 'lib/services/admin_worker_client.dart', 'lib/screens/admin_gemini_chat_screen.dart', 'lib/services/customer_order_submission_service.dart'};
            if (path is! String || content is! String || content.isEmpty || content.length > 180000 ||
                protectedPaths.contains(path) || path.contains('..') || path.startsWith('/') ||
                !(path == 'pubspec.yaml' || path == 'README.md' || path.startsWith('lib/') ||
                  path.startsWith('test/') || path.startsWith('assets/') || path.startsWith('docs/'))) return null;
            if (RegExp(r'(AIza[0-9A-Za-z_-]{20,}|-----BEGIN [A-Z ]*PRIVATE KEY-----|PIN_PEPPER|GITHUB_TOKEN|ADMIN_BOOTSTRAP_SECRET)', caseSensitive: false).hasMatch(content)) return null;
            clean.add({'path': path, 'content': content});
          }
          return {'type': 'github_patch', 'files': clean};
        case 'publish_poster':
          if (payload.keys.any((k) => !{'type','title','headline','message','theme'}.contains(k))) return null;
          if ([payload['title'],payload['headline'],payload['message']].any((v) => v is! String || v.trim().isEmpty)) return null;
          if (!{'food','temple','festival','service'}.contains(payload['theme'])) return null;
          return payload;
        default:
          return null;
      }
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
, dotAll: true),
        '',
      ).trim();

      // Only narrow allow-listed routine settings execute directly after owner authorization.
      if (actionPayload != null && actionPayload['type'] != 'github_patch') {
        final applied = await AdminDraftActionService.instance.apply(actionPayload);
        final summary = 'सीधा सुरक्षित बदलाव पूरा और दोबारा पढ़कर सत्यापित: ${applied.join(', ')}';
        await IntelligentDiaryService.instance.record(
          action: 'Admin Chat direct action',
          how: 'PIN + device authorization → allow-list validation → Firestore apply → read-back verification',
          why: command,
          result: summary,
          status: 'success',
          workDone: applied.length,
          workRemaining: 0,
          safeDetails: {'actionType': actionPayload['type']},
        );
        return AiAgentRunResult(agentName: agentName, success: true, summary: summary);
      }

      // A non-action / unsupported request is answered without manufacturing a Draft.
      if (actionPayload == null) {
        final summary = details.isEmpty ? 'यह कमांड सुरक्षित सीधे-कार्रवाई सूची में नहीं है। कोई बदलाव नहीं किया गया। यदि यह मंजूरी वाला काम है तो Smart Order Box / Manual Setting में Admin निर्णय लें।' : details;
        await IntelligentDiaryService.instance.record(
          action: 'Admin Chat command reviewed',
          how: 'PIN authorization → AI classification; no allow-listed live action found',
          why: command,
          result: summary,
          status: 'pending',
          workDone: 0,
          workRemaining: 1,
        );
        return AiAgentRunResult(agentName: agentName, success: true, summary: summary);
      }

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
      switch (payload['type']) {
        case 'update_product':
          final id = payload['productId'];
          const allowed = {'type','productId','price','available','discountPercent','name','description','categoryId'};
          if (id is! String || !id.startsWith('SKJ-PRD-') || payload.keys.any((k) => !allowed.contains(k))) return null;
          if (payload['price'] != null && (payload['price'] is! num || !(payload['price'] as num).isFinite || (payload['price'] as num) <= 0)) return null;
          if (payload['available'] != null && payload['available'] is! bool) return null;
          if (payload['discountPercent'] != null && (payload['discountPercent'] is! num || (payload['discountPercent'] as num) < 0 || (payload['discountPercent'] as num) > 100 || (payload['discountPercent'] as num) != (payload['discountPercent'] as num).round())) return null;
          if (payload['categoryId'] != null && !AdminDraftActionService.categoryIds.contains(payload['categoryId'])) return null;
          for (final key in ['name','description']) {
            if (payload[key] != null && (payload[key] is! String || (payload[key] as String).trim().isEmpty)) return null;
          }
          return payload;
        case 'set_category_visibility':
          if (payload.keys.any((k) => !{'type','categoryId','visible'}.contains(k)) ||
              !AdminDraftActionService.categoryIds.contains(payload['categoryId']) ||
              payload['visible'] is! bool) return null;
          return payload;
        case 'update_global_settings':
          const fields = {'type','title','message','phone','whatsapp','email','website','facebook','instagram','youtube','telegram','other','showPhone','showWhatsapp','showEmail','showWebsite','showFacebook','showInstagram','showYoutube','showTelegram','showOther'};
          if (payload.keys.any((k) => !fields.contains(k)) || payload.length < 2) return null;
          return payload;
        case 'github_patch':
          if (payload.keys.any((k) => !{'type','files'}.contains(k))) return null;
          final files = payload['files'];
          if (files is! List || files.isEmpty || files.length > 12) return null;
          final clean = <Map<String, dynamic>>[];
          for (final item in files) {
            if (item is! Map) return null;
            final path = item['path'], content = item['content'];
            const protectedPaths = {'lib/screens/customer_flow.dart', 'lib/screens/customer_services_screen.dart', 'lib/screens/restaurant_marketplace_screen.dart', 'lib/screens/catering_booking_screen.dart', 'lib/services/owner_security_service.dart', 'lib/services/admin_worker_client.dart', 'lib/screens/admin_gemini_chat_screen.dart', 'lib/services/customer_order_submission_service.dart'};
            if (path is! String || content is! String || content.isEmpty || content.length > 180000 ||
                protectedPaths.contains(path) || path.contains('..') || path.startsWith('/') ||
                !(path == 'pubspec.yaml' || path == 'README.md' || path.startsWith('lib/') ||
                  path.startsWith('test/') || path.startsWith('assets/') || path.startsWith('docs/'))) return null;
            if (RegExp(r'(AIza[0-9A-Za-z_-]{20,}|-----BEGIN [A-Z ]*PRIVATE KEY-----|PIN_PEPPER|GITHUB_TOKEN|ADMIN_BOOTSTRAP_SECRET)', caseSensitive: false).hasMatch(content)) return null;
            clean.add({'path': path, 'content': content});
          }
          return {'type': 'github_patch', 'files': clean};
        case 'publish_poster':
          if (payload.keys.any((k) => !{'type','title','headline','message','theme'}.contains(k))) return null;
          if ([payload['title'],payload['headline'],payload['message']].any((v) => v is! String || v.trim().isEmpty)) return null;
          if (!{'food','temple','festival','service'}.contains(payload['theme'])) return null;
          return payload;
        default:
          return null;
      }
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
