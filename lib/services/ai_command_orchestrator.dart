import 'dart:convert';
import '../services/admin_draft_store.dart';
import 'admin_draft_action_service.dart';
import 'intelligent_diary_service.dart';
import 'gemini_api_service.dart';
import 'platform_catalogue_service.dart';
import 'product_category_catalog_service.dart';
import 'daily_update_engine.dart';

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
    final intent = _approvalIntent(command);
    if (intent != null) return [await _createApprovalDraft(commandId: commandId, intent: intent)];
    final direct = await _directCommandPayload(command);
    if (direct != null) {
      try {
        final applied = await AdminDraftActionService.instance.apply(direct);
        final summary = 'सीधा बदलाव पूरा और Firestore से सत्यापित: ${applied.join(', ')}';
        await IntelligentDiaryService.instance.record(
          action: 'Admin Chat direct platform action',
          how: 'PIN + device authorization → exact ID resolution → allow-list → Firestore read-back',
          why: 'मालिक ने सेवा/कैटेगरी/विषय/पोस्टर/स्कीम नियंत्रण कमांड दिया',
          result: summary, status: 'success', workDone: applied.length, workRemaining: 0,
          actor: 'Intelligent (Admin command)', safeDetails: {'actionType': direct['type']},
        );
        return [AiAgentRunResult(agentName: 'Intelligent', success: true, summary: summary)];
      } catch (error) {
        await IntelligentDiaryService.instance.record(
          action: 'Admin Chat platform action failed',
          how: 'PIN + device authorization → validated platform action attempt',
          why: 'मालिक की कमांड', result: error.toString(), status: 'failed',
          workDone: 0, workRemaining: 1, actor: 'Intelligent',
          safeDetails: {'actionType': direct['type']},
        );
        return [AiAgentRunResult(agentName: 'Intelligent', success: false, error: error.toString())];
      }
    }
    final gemini = await _createOnlineDraft(commandId: commandId, command: command);
    return [gemini];
  }

  Future<Map<String, dynamic>?> _directCommandPayload(String command) async {
    final text = command.trim();
    final services = await PlatformCatalogueService.instance.watchServices().first;
    PlatformServiceDefinition? serviceFor(String raw) {
      final value = raw.trim().toLowerCase();
      final matches = services.where((s) => s.id.toLowerCase() == value || s.name.toLowerCase() == value).toList();
      return matches.length == 1 ? matches.single : null;
    }
    final categories = await ProductCategoryCatalogService.instance.watchCategories().first;
    ProductCategory? categoryFor(String raw) {
      final value = raw.trim().toLowerCase();
      final matches = categories.where((c) => c.id.toLowerCase() == value || c.name.toLowerCase() == value).toList();
      return matches.length == 1 ? matches.single : null;
    }
    DailyServiceItem? topicFor(String raw) {
      final value = raw.trim().toLowerCase();
      final matches = dailyServiceCatalogue.where((t) => t.id.toLowerCase() == value || t.name.toLowerCase() == value).toList();
      return matches.length == 1 ? matches.single : null;
    }
    bool enabledWord(String word) => ['چालू','दिखाओ','enable','on','show'].contains(word.toLowerCase());

    final poster = RegExp(r'^(?:पोस्टर|poster)\s+(दिखाओ|छिपाओ|चालू करो|बंद करो|show|hide)$', caseSensitive: false).firstMatch(text);
    if (poster != null) return {'type':'set_poster_visibility','visible':enabledWord(poster.group(1)!)};

    final location = RegExp(r'^देश\s+([A-Za-z]{2})\s+शहर\s+(.+?)\s+में\s+सेवा\s+(.+?)\s+(चालू करो|बंद करो|चालू|बंद)$', caseSensitive: false).firstMatch(text);
    if (location != null) {
      final service = serviceFor(location.group(3)!);
      if (service != null) return {
        'type':'set_location_service_availability',
        'countryCode':location.group(1)!.toUpperCase(),
        'countryName':location.group(1)!.toUpperCase(),
        'city':location.group(2)!.trim(),
        'serviceId':service.id,
        'enabled':enabledWord(location.group(4)!),
      };
    }

    final serviceToggle = RegExp(r'^(?:सेवा|service)\s+(.+?)\s+(चालू करो|बंद करो|चालू|बंद|enable|disable|on|off)$', caseSensitive: false).firstMatch(text);
    if (serviceToggle != null) {
      final service = serviceFor(serviceToggle.group(1)!);
      if (service != null) return {'type':'set_service_enabled','serviceId':service.id,'enabled':enabledWord(serviceToggle.group(2)!)};
    }

    final subToggle = RegExp(r'^उप-सेवा\s+(.+?)\s+(चालू करो|बंद करो|चालू|बंद)$', caseSensitive: false).firstMatch(text);
    if (subToggle != null) {
      final value = subToggle.group(1)!.trim().toLowerCase();
      final matches = <({PlatformServiceDefinition service, PlatformSubservice sub})>[];
      for (final service in services) {
        for (final sub in service.subservices.where((s) => s.id.toLowerCase() == value || s.name.toLowerCase() == value)) {
          matches.add((service:service, sub:sub));
        }
      }
      if (matches.length == 1) return {'type':'set_subservice_enabled','serviceId':matches.single.service.id,'subserviceId':matches.single.sub.id,'enabled':enabledWord(subToggle.group(2)!)};
    }

    final categoryToggle = RegExp(r'^कैटेगरी\s+(.+?)\s+(दिखाओ|छिपाओ|चालू करो|बंद करो|show|hide)$', caseSensitive: false).firstMatch(text);
    if (categoryToggle != null) {
      final category = categoryFor(categoryToggle.group(1)!);
      if (category != null) return {'type':'set_category_visibility','categoryId':category.id,'visible':enabledWord(categoryToggle.group(2)!)};
    }

    final topicToggle = RegExp(r'^विषय\s+(.+?)\s+(चालू करो|बंद करो|दिखाओ|छिपाओ)$', caseSensitive: false).firstMatch(text);
    if (topicToggle != null) {
      final topic = topicFor(topicToggle.group(1)!);
      if (topic != null) return {'type':'set_topic_enabled','topicId':topic.id,'enabled':enabledWord(topicToggle.group(2)!)};
    }

    final schemeToggle = RegExp(r'^स्कीम\s+([A-Za-z0-9_-]+)\s+(दिखाओ|छिपाओ)$', caseSensitive: false).firstMatch(text);
    if (schemeToggle != null) return {'type':'set_government_scheme_visibility','schemeId':schemeToggle.group(1),'visible':enabledWord(schemeToggle.group(2)!)};

    final addCategory = RegExp(r'^नई कैटेगरी\s+(.+?)\s+जोड़ो$').firstMatch(text);
    if (addCategory != null) return {'type':'add_product_category','name':addCategory.group(1)!.trim()};

    final addSubservice = RegExp(r'^सेवा\s+(.+?)\s+में\s+नई उप-सेवा\s+(.+?)\s+जोड़ो$').firstMatch(text);
    if (addSubservice != null) {
      final service = serviceFor(addSubservice.group(1)!);
      if (service != null) return {'type':'add_subservice','serviceId':service.id,'name':addSubservice.group(2)!.trim()};
    }

    final renameService = RegExp(r'^सेवा\s+(.+?)\s+का नाम\s+(.+?)\s+करो$').firstMatch(text);
    if (renameService != null) {
      final service = serviceFor(renameService.group(1)!);
      if (service != null) return {'type':'update_service','serviceId':service.id,'name':renameService.group(2)!.trim()};
    }

    final renameSubservice = RegExp(r'^उप-सेवा\s+(.+?)\s+का नाम\s+(.+?)\s+करो$').firstMatch(text);
    if (renameSubservice != null) {
      final value = renameSubservice.group(1)!.trim().toLowerCase();
      final matches = <({PlatformServiceDefinition service, PlatformSubservice sub})>[];
      for (final service in services) {
        for (final sub in service.subservices.where((s) => s.id.toLowerCase() == value || s.name.toLowerCase() == value)) {
          matches.add((service:service, sub:sub));
        }
      }
      if (matches.length == 1) return {'type':'update_subservice','serviceId':matches.single.service.id,'subserviceId':matches.single.sub.id,'name':renameSubservice.group(2)!.trim()};
    }

    final renameCategory = RegExp(r'^कैटेगरी\s+(.+?)\s+का नाम\s+(.+?)\s+करो$').firstMatch(text);
    if (renameCategory != null) {
      final category = categoryFor(renameCategory.group(1)!);
      if (category != null) return {'type':'update_product_category','categoryId':category.id,'name':renameCategory.group(2)!.trim()};
    }

    final topicContent = RegExp(r'^विषय\s+(.+?)\s+की सामग्री\s+(.+)$', dotAll: true).firstMatch(text);
    if (topicContent != null) {
      final topic = topicFor(topicContent.group(1)!);
      if (topic != null) return {'type':'update_topic_content','topicId':topic.id,'content':topicContent.group(2)!.trim()};
    }
    return null;
  }

  Map<String, dynamic>? _approvalIntent(String command) {
    final value = command.trim().toLowerCase();
    if (value.contains('नौकरी लाओ') || value.contains('नई नौकरी लाओ')) {
      return {'type': 'queue_government_research', 'requestType': 'jobs'};
    }
    if (value.contains('नई स्कीम लाओ') || value.contains('स्कीम लाओ')) {
      return {'type': 'queue_government_research', 'requestType': 'schemes'};
    }
    if (value.contains('विवाह मैच करो') || value.contains('शादी मैच करो')) {
      return {'type': 'run_matching', 'matchingType': 'marriage'};
    }
    if (value.contains('गाड़ी मैच करो') || value.contains('गाड़ी मैच करो') || value.contains('वाहन मैच करो')) {
      return {'type': 'run_matching', 'matchingType': 'vehicle'};
    }
    return null;
  }

  Future<AiAgentRunResult> _createApprovalDraft({
    required String commandId,
    required Map<String, dynamic> intent,
  }) async {
    final requestType = intent['requestType']?.toString();
    final matchingType = intent['matchingType']?.toString();
    final title = requestType == 'jobs' ? 'नई नौकरी के स्रोत खोजें'
        : requestType == 'schemes' ? 'नई सरकारी स्कीम के स्रोत खोजें'
        : matchingType == 'marriage' ? 'विवाह मैचिंग प्रस्ताव तैयार करें'
        : 'गाड़ी मैचिंग प्रस्ताव तैयार करें';
    final details = requestType == 'jobs'
        ? 'Accept करने पर सत्यापित सरकारी स्रोतों के लिए नौकरी अपडेट अनुरोध Worker queue में जाएगा। Worker से मिले रिकॉर्ड Smart Draft Box में जाँच के लिए आएँगे। कोई नौकरी अपने-आप प्रकाशित या किसी व्यक्ति को असाइन नहीं होगी।'
        : requestType == 'schemes'
        ? 'Accept करने पर सरकारी योजना स्रोतों के लिए अपडेट अनुरोध Worker queue में जाएगा। प्राप्त योजना Smart Draft Box में जाँच के लिए आएगी। कोई योजना बिना अलग Admin मंजूरी प्रकाशित नहीं होगी।'
        : matchingType == 'marriage'
        ? 'Accept करने पर केवल स्वीकृत विवाह प्रोफाइल से matching proposals तैयार होंगे। दोनों पक्षों की सहमति और Admin की पुष्टि के बिना कोई संपर्क या मैच confirm नहीं होगा।'
        : 'Accept करने पर pending वाहन/यात्रा अनुरोधों और approved providers के बीच प्रस्ताव बनेंगे। कोई बुकिंग अपने-आप confirm या provider को assign नहीं होगी।';
    final id = '${commandId}_approval';
    await AdminDraftStore.instance.add(AdminDraft(
      id: id, title: title, details: details,
      category: requestType == 'jobs' ? 'नौकरी' : requestType == 'schemes' ? 'सरकारी योजना' : 'Matching',
      cost: '0', costType: 'मुफ्त', createdAt: DateTime.now(),
      sourceCommandId: commandId, agentName: 'Intelligent', actionPayload: intent,
    ));
    await IntelligentDiaryService.instance.record(
      action: 'Admin command created approval Draft',
      how: 'Smart Chat Box → exact command intent → local Smart Draft Box',
      why: title, result: 'Draft तैयार; Accept से पहले कोई queue या matching काम नहीं चला।',
      status: 'pending', workDone: 0, workRemaining: 1, actor: 'Intelligent',
      safeDetails: {'draftId': id, 'actionType': intent['type']},
    );
    return AiAgentRunResult(agentName: 'Intelligent', success: true, draftId: id,
      summary: 'मंजूरी वाला Draft तैयार है। Accept करने से पहले कोई live काम नहीं हुआ।');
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
          actor: 'Intelligent (Admin command)',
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
          actor: 'Intelligent',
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
        actor: 'Intelligent',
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
, caseSensitive: false).firstMatch(text);
    if (poster != null) return {'type':'set_poster_visibility','visible':enabledWord(poster.group(1)!)};

    final serviceMatch = RegExp(r'^(?:सेवा|service)\\s+(.+?)\\s+(चालू करो|बंद करो|चालू|बंद|enable|disable|on|off)
    final value = command.trim().toLowerCase();
    if (value.contains('नौकरी लाओ') || value.contains('नई नौकरी लाओ')) {
      return {'type': 'queue_government_research', 'requestType': 'jobs'};
    }
    if (value.contains('नई स्कीम लाओ') || value.contains('स्कीम लाओ')) {
      return {'type': 'queue_government_research', 'requestType': 'schemes'};
    }
    if (value.contains('विवाह मैच करो') || value.contains('शादी मैच करो')) {
      return {'type': 'run_matching', 'matchingType': 'marriage'};
    }
    if (value.contains('गाड़ी मैच करो') || value.contains('गाड़ी मैच करो') || value.contains('वाहन मैच करो')) {
      return {'type': 'run_matching', 'matchingType': 'vehicle'};
    }
    return null;
  }

  Future<AiAgentRunResult> _createApprovalDraft({
    required String commandId,
    required Map<String, dynamic> intent,
  }) async {
    final requestType = intent['requestType']?.toString();
    final matchingType = intent['matchingType']?.toString();
    final title = requestType == 'jobs' ? 'नई नौकरी के स्रोत खोजें'
        : requestType == 'schemes' ? 'नई सरकारी स्कीम के स्रोत खोजें'
        : matchingType == 'marriage' ? 'विवाह मैचिंग प्रस्ताव तैयार करें'
        : 'गाड़ी मैचिंग प्रस्ताव तैयार करें';
    final details = requestType == 'jobs'
        ? 'Accept करने पर सत्यापित सरकारी स्रोतों के लिए नौकरी अपडेट अनुरोध Worker queue में जाएगा। Worker से मिले रिकॉर्ड Smart Draft Box में जाँच के लिए आएँगे। कोई नौकरी अपने-आप प्रकाशित या किसी व्यक्ति को असाइन नहीं होगी।'
        : requestType == 'schemes'
        ? 'Accept करने पर सरकारी योजना स्रोतों के लिए अपडेट अनुरोध Worker queue में जाएगा। प्राप्त योजना Smart Draft Box में जाँच के लिए आएगी। कोई योजना बिना अलग Admin मंजूरी प्रकाशित नहीं होगी।'
        : matchingType == 'marriage'
        ? 'Accept करने पर केवल स्वीकृत विवाह प्रोफाइल से matching proposals तैयार होंगे। दोनों पक्षों की सहमति और Admin की पुष्टि के बिना कोई संपर्क या मैच confirm नहीं होगा।'
        : 'Accept करने पर pending वाहन/यात्रा अनुरोधों और approved providers के बीच प्रस्ताव बनेंगे। कोई बुकिंग अपने-आप confirm या provider को assign नहीं होगी।';
    final id = '${commandId}_approval';
    await AdminDraftStore.instance.add(AdminDraft(
      id: id, title: title, details: details,
      category: requestType == 'jobs' ? 'नौकरी' : requestType == 'schemes' ? 'सरकारी योजना' : 'Matching',
      cost: '0', costType: 'मुफ्त', createdAt: DateTime.now(),
      sourceCommandId: commandId, agentName: 'Intelligent', actionPayload: intent,
    ));
    await IntelligentDiaryService.instance.record(
      action: 'Admin command created approval Draft',
      how: 'Smart Chat Box → exact command intent → local Smart Draft Box',
      why: title, result: 'Draft तैयार; Accept से पहले कोई queue या matching काम नहीं चला।',
      status: 'pending', workDone: 0, workRemaining: 1, actor: 'Intelligent',
      safeDetails: {'draftId': id, 'actionType': intent['type']},
    );
    return AiAgentRunResult(agentName: 'Intelligent', success: true, draftId: id,
      summary: 'मंजूरी वाला Draft तैयार है। Accept करने से पहले कोई live काम नहीं हुआ।');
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
          actor: 'Intelligent (Admin command)',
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
          actor: 'Intelligent',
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
        actor: 'Intelligent',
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
, caseSensitive: false).firstMatch(text);
    if (serviceMatch != null) {
      final service = serviceFor(serviceMatch.group(1)!);
      if (service != null) return {'type':'set_service_enabled','serviceId':service.id,'enabled':enabledWord(serviceMatch.group(2)!)};
    }

    final locationMatch = RegExp(r'^देश\\s+([A-Za-z]{2})\\s+शहर\\s+(.+?)\\s+में\\s+सेवा\\s+(.+?)\\s+(चालू करो|बंद करो|चालू|बंद)
    final value = command.trim().toLowerCase();
    if (value.contains('नौकरी लाओ') || value.contains('नई नौकरी लाओ')) {
      return {'type': 'queue_government_research', 'requestType': 'jobs'};
    }
    if (value.contains('नई स्कीम लाओ') || value.contains('स्कीम लाओ')) {
      return {'type': 'queue_government_research', 'requestType': 'schemes'};
    }
    if (value.contains('विवाह मैच करो') || value.contains('शादी मैच करो')) {
      return {'type': 'run_matching', 'matchingType': 'marriage'};
    }
    if (value.contains('गाड़ी मैच करो') || value.contains('गाड़ी मैच करो') || value.contains('वाहन मैच करो')) {
      return {'type': 'run_matching', 'matchingType': 'vehicle'};
    }
    return null;
  }

  Future<AiAgentRunResult> _createApprovalDraft({
    required String commandId,
    required Map<String, dynamic> intent,
  }) async {
    final requestType = intent['requestType']?.toString();
    final matchingType = intent['matchingType']?.toString();
    final title = requestType == 'jobs' ? 'नई नौकरी के स्रोत खोजें'
        : requestType == 'schemes' ? 'नई सरकारी स्कीम के स्रोत खोजें'
        : matchingType == 'marriage' ? 'विवाह मैचिंग प्रस्ताव तैयार करें'
        : 'गाड़ी मैचिंग प्रस्ताव तैयार करें';
    final details = requestType == 'jobs'
        ? 'Accept करने पर सत्यापित सरकारी स्रोतों के लिए नौकरी अपडेट अनुरोध Worker queue में जाएगा। Worker से मिले रिकॉर्ड Smart Draft Box में जाँच के लिए आएँगे। कोई नौकरी अपने-आप प्रकाशित या किसी व्यक्ति को असाइन नहीं होगी।'
        : requestType == 'schemes'
        ? 'Accept करने पर सरकारी योजना स्रोतों के लिए अपडेट अनुरोध Worker queue में जाएगा। प्राप्त योजना Smart Draft Box में जाँच के लिए आएगी। कोई योजना बिना अलग Admin मंजूरी प्रकाशित नहीं होगी।'
        : matchingType == 'marriage'
        ? 'Accept करने पर केवल स्वीकृत विवाह प्रोफाइल से matching proposals तैयार होंगे। दोनों पक्षों की सहमति और Admin की पुष्टि के बिना कोई संपर्क या मैच confirm नहीं होगा।'
        : 'Accept करने पर pending वाहन/यात्रा अनुरोधों और approved providers के बीच प्रस्ताव बनेंगे। कोई बुकिंग अपने-आप confirm या provider को assign नहीं होगी।';
    final id = '${commandId}_approval';
    await AdminDraftStore.instance.add(AdminDraft(
      id: id, title: title, details: details,
      category: requestType == 'jobs' ? 'नौकरी' : requestType == 'schemes' ? 'सरकारी योजना' : 'Matching',
      cost: '0', costType: 'मुफ्त', createdAt: DateTime.now(),
      sourceCommandId: commandId, agentName: 'Intelligent', actionPayload: intent,
    ));
    await IntelligentDiaryService.instance.record(
      action: 'Admin command created approval Draft',
      how: 'Smart Chat Box → exact command intent → local Smart Draft Box',
      why: title, result: 'Draft तैयार; Accept से पहले कोई queue या matching काम नहीं चला।',
      status: 'pending', workDone: 0, workRemaining: 1, actor: 'Intelligent',
      safeDetails: {'draftId': id, 'actionType': intent['type']},
    );
    return AiAgentRunResult(agentName: 'Intelligent', success: true, draftId: id,
      summary: 'मंजूरी वाला Draft तैयार है। Accept करने से पहले कोई live काम नहीं हुआ।');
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
          actor: 'Intelligent (Admin command)',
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
          actor: 'Intelligent',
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
        actor: 'Intelligent',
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
, caseSensitive: false).firstMatch(text);
    if (locationMatch != null) {
      final service = serviceFor(locationMatch.group(3)!);
      if (service != null) return {
        'type':'set_location_service_availability','countryCode':locationMatch.group(1)!.toUpperCase(),
        'countryName':locationMatch.group(1)!.toUpperCase(),'city':locationMatch.group(2)!.trim(),
        'serviceId':service.id,'enabled':enabledWord(locationMatch.group(4)!),
      };
    }

    final subMatch = RegExp(r'^उप-सेवा\\s+(.+?)\\s+(चालू करो|बंद करो|चालू|बंद)
    final value = command.trim().toLowerCase();
    if (value.contains('नौकरी लाओ') || value.contains('नई नौकरी लाओ')) {
      return {'type': 'queue_government_research', 'requestType': 'jobs'};
    }
    if (value.contains('नई स्कीम लाओ') || value.contains('स्कीम लाओ')) {
      return {'type': 'queue_government_research', 'requestType': 'schemes'};
    }
    if (value.contains('विवाह मैच करो') || value.contains('शादी मैच करो')) {
      return {'type': 'run_matching', 'matchingType': 'marriage'};
    }
    if (value.contains('गाड़ी मैच करो') || value.contains('गाड़ी मैच करो') || value.contains('वाहन मैच करो')) {
      return {'type': 'run_matching', 'matchingType': 'vehicle'};
    }
    return null;
  }

  Future<AiAgentRunResult> _createApprovalDraft({
    required String commandId,
    required Map<String, dynamic> intent,
  }) async {
    final requestType = intent['requestType']?.toString();
    final matchingType = intent['matchingType']?.toString();
    final title = requestType == 'jobs' ? 'नई नौकरी के स्रोत खोजें'
        : requestType == 'schemes' ? 'नई सरकारी स्कीम के स्रोत खोजें'
        : matchingType == 'marriage' ? 'विवाह मैचिंग प्रस्ताव तैयार करें'
        : 'गाड़ी मैचिंग प्रस्ताव तैयार करें';
    final details = requestType == 'jobs'
        ? 'Accept करने पर सत्यापित सरकारी स्रोतों के लिए नौकरी अपडेट अनुरोध Worker queue में जाएगा। Worker से मिले रिकॉर्ड Smart Draft Box में जाँच के लिए आएँगे। कोई नौकरी अपने-आप प्रकाशित या किसी व्यक्ति को असाइन नहीं होगी।'
        : requestType == 'schemes'
        ? 'Accept करने पर सरकारी योजना स्रोतों के लिए अपडेट अनुरोध Worker queue में जाएगा। प्राप्त योजना Smart Draft Box में जाँच के लिए आएगी। कोई योजना बिना अलग Admin मंजूरी प्रकाशित नहीं होगी।'
        : matchingType == 'marriage'
        ? 'Accept करने पर केवल स्वीकृत विवाह प्रोफाइल से matching proposals तैयार होंगे। दोनों पक्षों की सहमति और Admin की पुष्टि के बिना कोई संपर्क या मैच confirm नहीं होगा।'
        : 'Accept करने पर pending वाहन/यात्रा अनुरोधों और approved providers के बीच प्रस्ताव बनेंगे। कोई बुकिंग अपने-आप confirm या provider को assign नहीं होगी।';
    final id = '${commandId}_approval';
    await AdminDraftStore.instance.add(AdminDraft(
      id: id, title: title, details: details,
      category: requestType == 'jobs' ? 'नौकरी' : requestType == 'schemes' ? 'सरकारी योजना' : 'Matching',
      cost: '0', costType: 'मुफ्त', createdAt: DateTime.now(),
      sourceCommandId: commandId, agentName: 'Intelligent', actionPayload: intent,
    ));
    await IntelligentDiaryService.instance.record(
      action: 'Admin command created approval Draft',
      how: 'Smart Chat Box → exact command intent → local Smart Draft Box',
      why: title, result: 'Draft तैयार; Accept से पहले कोई queue या matching काम नहीं चला।',
      status: 'pending', workDone: 0, workRemaining: 1, actor: 'Intelligent',
      safeDetails: {'draftId': id, 'actionType': intent['type']},
    );
    return AiAgentRunResult(agentName: 'Intelligent', success: true, draftId: id,
      summary: 'मंजूरी वाला Draft तैयार है। Accept करने से पहले कोई live काम नहीं हुआ।');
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
          actor: 'Intelligent (Admin command)',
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
          actor: 'Intelligent',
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
        actor: 'Intelligent',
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
, caseSensitive: false).firstMatch(text);
    if (subMatch != null) {
      final value = subMatch.group(1)!.trim().toLowerCase();
      final matches = <({PlatformServiceDefinition service, PlatformSubservice sub})>[];
      for (final service in services) {
        for (final sub in service.subservices.where((s) => s.id.toLowerCase() == value || s.name.toLowerCase() == value)) {
          matches.add((service:service, sub:sub));
        }
      }
      if (matches.length == 1) return {'type':'set_subservice_enabled','serviceId':matches.single.service.id,'subserviceId':matches.single.sub.id,'enabled':enabledWord(subMatch.group(2)!)};
    }

    final categoryMatch = RegExp(r'^कैटेगरी\\s+(.+?)\\s+(दिखाओ|छिपाओ|चालू करो|बंद करो|show|hide)
    final value = command.trim().toLowerCase();
    if (value.contains('नौकरी लाओ') || value.contains('नई नौकरी लाओ')) {
      return {'type': 'queue_government_research', 'requestType': 'jobs'};
    }
    if (value.contains('नई स्कीम लाओ') || value.contains('स्कीम लाओ')) {
      return {'type': 'queue_government_research', 'requestType': 'schemes'};
    }
    if (value.contains('विवाह मैच करो') || value.contains('शादी मैच करो')) {
      return {'type': 'run_matching', 'matchingType': 'marriage'};
    }
    if (value.contains('गाड़ी मैच करो') || value.contains('गाड़ी मैच करो') || value.contains('वाहन मैच करो')) {
      return {'type': 'run_matching', 'matchingType': 'vehicle'};
    }
    return null;
  }

  Future<AiAgentRunResult> _createApprovalDraft({
    required String commandId,
    required Map<String, dynamic> intent,
  }) async {
    final requestType = intent['requestType']?.toString();
    final matchingType = intent['matchingType']?.toString();
    final title = requestType == 'jobs' ? 'नई नौकरी के स्रोत खोजें'
        : requestType == 'schemes' ? 'नई सरकारी स्कीम के स्रोत खोजें'
        : matchingType == 'marriage' ? 'विवाह मैचिंग प्रस्ताव तैयार करें'
        : 'गाड़ी मैचिंग प्रस्ताव तैयार करें';
    final details = requestType == 'jobs'
        ? 'Accept करने पर सत्यापित सरकारी स्रोतों के लिए नौकरी अपडेट अनुरोध Worker queue में जाएगा। Worker से मिले रिकॉर्ड Smart Draft Box में जाँच के लिए आएँगे। कोई नौकरी अपने-आप प्रकाशित या किसी व्यक्ति को असाइन नहीं होगी।'
        : requestType == 'schemes'
        ? 'Accept करने पर सरकारी योजना स्रोतों के लिए अपडेट अनुरोध Worker queue में जाएगा। प्राप्त योजना Smart Draft Box में जाँच के लिए आएगी। कोई योजना बिना अलग Admin मंजूरी प्रकाशित नहीं होगी।'
        : matchingType == 'marriage'
        ? 'Accept करने पर केवल स्वीकृत विवाह प्रोफाइल से matching proposals तैयार होंगे। दोनों पक्षों की सहमति और Admin की पुष्टि के बिना कोई संपर्क या मैच confirm नहीं होगा।'
        : 'Accept करने पर pending वाहन/यात्रा अनुरोधों और approved providers के बीच प्रस्ताव बनेंगे। कोई बुकिंग अपने-आप confirm या provider को assign नहीं होगी।';
    final id = '${commandId}_approval';
    await AdminDraftStore.instance.add(AdminDraft(
      id: id, title: title, details: details,
      category: requestType == 'jobs' ? 'नौकरी' : requestType == 'schemes' ? 'सरकारी योजना' : 'Matching',
      cost: '0', costType: 'मुफ्त', createdAt: DateTime.now(),
      sourceCommandId: commandId, agentName: 'Intelligent', actionPayload: intent,
    ));
    await IntelligentDiaryService.instance.record(
      action: 'Admin command created approval Draft',
      how: 'Smart Chat Box → exact command intent → local Smart Draft Box',
      why: title, result: 'Draft तैयार; Accept से पहले कोई queue या matching काम नहीं चला।',
      status: 'pending', workDone: 0, workRemaining: 1, actor: 'Intelligent',
      safeDetails: {'draftId': id, 'actionType': intent['type']},
    );
    return AiAgentRunResult(agentName: 'Intelligent', success: true, draftId: id,
      summary: 'मंजूरी वाला Draft तैयार है। Accept करने से पहले कोई live काम नहीं हुआ।');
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
          actor: 'Intelligent (Admin command)',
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
          actor: 'Intelligent',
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
        actor: 'Intelligent',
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
, caseSensitive: false).firstMatch(text);
    if (categoryMatch != null) {
      final category = categoryFor(categoryMatch.group(1)!);
      if (category != null) return {'type':'set_category_visibility','categoryId':category.id,'visible':enabledWord(categoryMatch.group(2)!)};
    }

    final topicMatch = RegExp(r'^विषय\\s+(.+?)\\s+(चालू करो|बंद करो|दिखाओ|छिपाओ)
    final value = command.trim().toLowerCase();
    if (value.contains('नौकरी लाओ') || value.contains('नई नौकरी लाओ')) {
      return {'type': 'queue_government_research', 'requestType': 'jobs'};
    }
    if (value.contains('नई स्कीम लाओ') || value.contains('स्कीम लाओ')) {
      return {'type': 'queue_government_research', 'requestType': 'schemes'};
    }
    if (value.contains('विवाह मैच करो') || value.contains('शादी मैच करो')) {
      return {'type': 'run_matching', 'matchingType': 'marriage'};
    }
    if (value.contains('गाड़ी मैच करो') || value.contains('गाड़ी मैच करो') || value.contains('वाहन मैच करो')) {
      return {'type': 'run_matching', 'matchingType': 'vehicle'};
    }
    return null;
  }

  Future<AiAgentRunResult> _createApprovalDraft({
    required String commandId,
    required Map<String, dynamic> intent,
  }) async {
    final requestType = intent['requestType']?.toString();
    final matchingType = intent['matchingType']?.toString();
    final title = requestType == 'jobs' ? 'नई नौकरी के स्रोत खोजें'
        : requestType == 'schemes' ? 'नई सरकारी स्कीम के स्रोत खोजें'
        : matchingType == 'marriage' ? 'विवाह मैचिंग प्रस्ताव तैयार करें'
        : 'गाड़ी मैचिंग प्रस्ताव तैयार करें';
    final details = requestType == 'jobs'
        ? 'Accept करने पर सत्यापित सरकारी स्रोतों के लिए नौकरी अपडेट अनुरोध Worker queue में जाएगा। Worker से मिले रिकॉर्ड Smart Draft Box में जाँच के लिए आएँगे। कोई नौकरी अपने-आप प्रकाशित या किसी व्यक्ति को असाइन नहीं होगी।'
        : requestType == 'schemes'
        ? 'Accept करने पर सरकारी योजना स्रोतों के लिए अपडेट अनुरोध Worker queue में जाएगा। प्राप्त योजना Smart Draft Box में जाँच के लिए आएगी। कोई योजना बिना अलग Admin मंजूरी प्रकाशित नहीं होगी।'
        : matchingType == 'marriage'
        ? 'Accept करने पर केवल स्वीकृत विवाह प्रोफाइल से matching proposals तैयार होंगे। दोनों पक्षों की सहमति और Admin की पुष्टि के बिना कोई संपर्क या मैच confirm नहीं होगा।'
        : 'Accept करने पर pending वाहन/यात्रा अनुरोधों और approved providers के बीच प्रस्ताव बनेंगे। कोई बुकिंग अपने-आप confirm या provider को assign नहीं होगी।';
    final id = '${commandId}_approval';
    await AdminDraftStore.instance.add(AdminDraft(
      id: id, title: title, details: details,
      category: requestType == 'jobs' ? 'नौकरी' : requestType == 'schemes' ? 'सरकारी योजना' : 'Matching',
      cost: '0', costType: 'मुफ्त', createdAt: DateTime.now(),
      sourceCommandId: commandId, agentName: 'Intelligent', actionPayload: intent,
    ));
    await IntelligentDiaryService.instance.record(
      action: 'Admin command created approval Draft',
      how: 'Smart Chat Box → exact command intent → local Smart Draft Box',
      why: title, result: 'Draft तैयार; Accept से पहले कोई queue या matching काम नहीं चला।',
      status: 'pending', workDone: 0, workRemaining: 1, actor: 'Intelligent',
      safeDetails: {'draftId': id, 'actionType': intent['type']},
    );
    return AiAgentRunResult(agentName: 'Intelligent', success: true, draftId: id,
      summary: 'मंजूरी वाला Draft तैयार है। Accept करने से पहले कोई live काम नहीं हुआ।');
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
          actor: 'Intelligent (Admin command)',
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
          actor: 'Intelligent',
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
        actor: 'Intelligent',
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
, caseSensitive: false).firstMatch(text);
    if (topicMatch != null) {
      final topic = topicFor(topicMatch.group(1)!);
      if (topic != null) return {'type':'set_topic_enabled','topicId':topic.id,'enabled':enabledWord(topicMatch.group(2)!)};
    }

    final schemeMatch = RegExp(r'^स्कीम\\s+([A-Za-z0-9_-]+)\\s+(दिखाओ|छिपाओ)
    final value = command.trim().toLowerCase();
    if (value.contains('नौकरी लाओ') || value.contains('नई नौकरी लाओ')) {
      return {'type': 'queue_government_research', 'requestType': 'jobs'};
    }
    if (value.contains('नई स्कीम लाओ') || value.contains('स्कीम लाओ')) {
      return {'type': 'queue_government_research', 'requestType': 'schemes'};
    }
    if (value.contains('विवाह मैच करो') || value.contains('शादी मैच करो')) {
      return {'type': 'run_matching', 'matchingType': 'marriage'};
    }
    if (value.contains('गाड़ी मैच करो') || value.contains('गाड़ी मैच करो') || value.contains('वाहन मैच करो')) {
      return {'type': 'run_matching', 'matchingType': 'vehicle'};
    }
    return null;
  }

  Future<AiAgentRunResult> _createApprovalDraft({
    required String commandId,
    required Map<String, dynamic> intent,
  }) async {
    final requestType = intent['requestType']?.toString();
    final matchingType = intent['matchingType']?.toString();
    final title = requestType == 'jobs' ? 'नई नौकरी के स्रोत खोजें'
        : requestType == 'schemes' ? 'नई सरकारी स्कीम के स्रोत खोजें'
        : matchingType == 'marriage' ? 'विवाह मैचिंग प्रस्ताव तैयार करें'
        : 'गाड़ी मैचिंग प्रस्ताव तैयार करें';
    final details = requestType == 'jobs'
        ? 'Accept करने पर सत्यापित सरकारी स्रोतों के लिए नौकरी अपडेट अनुरोध Worker queue में जाएगा। Worker से मिले रिकॉर्ड Smart Draft Box में जाँच के लिए आएँगे। कोई नौकरी अपने-आप प्रकाशित या किसी व्यक्ति को असाइन नहीं होगी।'
        : requestType == 'schemes'
        ? 'Accept करने पर सरकारी योजना स्रोतों के लिए अपडेट अनुरोध Worker queue में जाएगा। प्राप्त योजना Smart Draft Box में जाँच के लिए आएगी। कोई योजना बिना अलग Admin मंजूरी प्रकाशित नहीं होगी।'
        : matchingType == 'marriage'
        ? 'Accept करने पर केवल स्वीकृत विवाह प्रोफाइल से matching proposals तैयार होंगे। दोनों पक्षों की सहमति और Admin की पुष्टि के बिना कोई संपर्क या मैच confirm नहीं होगा।'
        : 'Accept करने पर pending वाहन/यात्रा अनुरोधों और approved providers के बीच प्रस्ताव बनेंगे। कोई बुकिंग अपने-आप confirm या provider को assign नहीं होगी।';
    final id = '${commandId}_approval';
    await AdminDraftStore.instance.add(AdminDraft(
      id: id, title: title, details: details,
      category: requestType == 'jobs' ? 'नौकरी' : requestType == 'schemes' ? 'सरकारी योजना' : 'Matching',
      cost: '0', costType: 'मुफ्त', createdAt: DateTime.now(),
      sourceCommandId: commandId, agentName: 'Intelligent', actionPayload: intent,
    ));
    await IntelligentDiaryService.instance.record(
      action: 'Admin command created approval Draft',
      how: 'Smart Chat Box → exact command intent → local Smart Draft Box',
      why: title, result: 'Draft तैयार; Accept से पहले कोई queue या matching काम नहीं चला।',
      status: 'pending', workDone: 0, workRemaining: 1, actor: 'Intelligent',
      safeDetails: {'draftId': id, 'actionType': intent['type']},
    );
    return AiAgentRunResult(agentName: 'Intelligent', success: true, draftId: id,
      summary: 'मंजूरी वाला Draft तैयार है। Accept करने से पहले कोई live काम नहीं हुआ।');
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
          actor: 'Intelligent (Admin command)',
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
          actor: 'Intelligent',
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
        actor: 'Intelligent',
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
, caseSensitive: false).firstMatch(text);
    if (schemeMatch != null) return {'type':'set_government_scheme_visibility','schemeId':schemeMatch.group(1),'visible':enabledWord(schemeMatch.group(2)!)};

    final addCategory = RegExp(r'^नई कैटेगरी\\s+(.+?)\\s+जोड़ो
    final value = command.trim().toLowerCase();
    if (value.contains('नौकरी लाओ') || value.contains('नई नौकरी लाओ')) {
      return {'type': 'queue_government_research', 'requestType': 'jobs'};
    }
    if (value.contains('नई स्कीम लाओ') || value.contains('स्कीम लाओ')) {
      return {'type': 'queue_government_research', 'requestType': 'schemes'};
    }
    if (value.contains('विवाह मैच करो') || value.contains('शादी मैच करो')) {
      return {'type': 'run_matching', 'matchingType': 'marriage'};
    }
    if (value.contains('गाड़ी मैच करो') || value.contains('गाड़ी मैच करो') || value.contains('वाहन मैच करो')) {
      return {'type': 'run_matching', 'matchingType': 'vehicle'};
    }
    return null;
  }

  Future<AiAgentRunResult> _createApprovalDraft({
    required String commandId,
    required Map<String, dynamic> intent,
  }) async {
    final requestType = intent['requestType']?.toString();
    final matchingType = intent['matchingType']?.toString();
    final title = requestType == 'jobs' ? 'नई नौकरी के स्रोत खोजें'
        : requestType == 'schemes' ? 'नई सरकारी स्कीम के स्रोत खोजें'
        : matchingType == 'marriage' ? 'विवाह मैचिंग प्रस्ताव तैयार करें'
        : 'गाड़ी मैचिंग प्रस्ताव तैयार करें';
    final details = requestType == 'jobs'
        ? 'Accept करने पर सत्यापित सरकारी स्रोतों के लिए नौकरी अपडेट अनुरोध Worker queue में जाएगा। Worker से मिले रिकॉर्ड Smart Draft Box में जाँच के लिए आएँगे। कोई नौकरी अपने-आप प्रकाशित या किसी व्यक्ति को असाइन नहीं होगी।'
        : requestType == 'schemes'
        ? 'Accept करने पर सरकारी योजना स्रोतों के लिए अपडेट अनुरोध Worker queue में जाएगा। प्राप्त योजना Smart Draft Box में जाँच के लिए आएगी। कोई योजना बिना अलग Admin मंजूरी प्रकाशित नहीं होगी।'
        : matchingType == 'marriage'
        ? 'Accept करने पर केवल स्वीकृत विवाह प्रोफाइल से matching proposals तैयार होंगे। दोनों पक्षों की सहमति और Admin की पुष्टि के बिना कोई संपर्क या मैच confirm नहीं होगा।'
        : 'Accept करने पर pending वाहन/यात्रा अनुरोधों और approved providers के बीच प्रस्ताव बनेंगे। कोई बुकिंग अपने-आप confirm या provider को assign नहीं होगी।';
    final id = '${commandId}_approval';
    await AdminDraftStore.instance.add(AdminDraft(
      id: id, title: title, details: details,
      category: requestType == 'jobs' ? 'नौकरी' : requestType == 'schemes' ? 'सरकारी योजना' : 'Matching',
      cost: '0', costType: 'मुफ्त', createdAt: DateTime.now(),
      sourceCommandId: commandId, agentName: 'Intelligent', actionPayload: intent,
    ));
    await IntelligentDiaryService.instance.record(
      action: 'Admin command created approval Draft',
      how: 'Smart Chat Box → exact command intent → local Smart Draft Box',
      why: title, result: 'Draft तैयार; Accept से पहले कोई queue या matching काम नहीं चला।',
      status: 'pending', workDone: 0, workRemaining: 1, actor: 'Intelligent',
      safeDetails: {'draftId': id, 'actionType': intent['type']},
    );
    return AiAgentRunResult(agentName: 'Intelligent', success: true, draftId: id,
      summary: 'मंजूरी वाला Draft तैयार है। Accept करने से पहले कोई live काम नहीं हुआ।');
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
          actor: 'Intelligent (Admin command)',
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
          actor: 'Intelligent',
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
        actor: 'Intelligent',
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
).firstMatch(text);
    if (addCategory != null) return {'type':'add_product_category','name':addCategory.group(1)!.trim()};

    final addSubservice = RegExp(r'^सेवा\\s+(.+?)\\s+में\\s+नई उप-सेवा\\s+(.+?)\\s+जोड़ो
    final value = command.trim().toLowerCase();
    if (value.contains('नौकरी लाओ') || value.contains('नई नौकरी लाओ')) {
      return {'type': 'queue_government_research', 'requestType': 'jobs'};
    }
    if (value.contains('नई स्कीम लाओ') || value.contains('स्कीम लाओ')) {
      return {'type': 'queue_government_research', 'requestType': 'schemes'};
    }
    if (value.contains('विवाह मैच करो') || value.contains('शादी मैच करो')) {
      return {'type': 'run_matching', 'matchingType': 'marriage'};
    }
    if (value.contains('गाड़ी मैच करो') || value.contains('गाड़ी मैच करो') || value.contains('वाहन मैच करो')) {
      return {'type': 'run_matching', 'matchingType': 'vehicle'};
    }
    return null;
  }

  Future<AiAgentRunResult> _createApprovalDraft({
    required String commandId,
    required Map<String, dynamic> intent,
  }) async {
    final requestType = intent['requestType']?.toString();
    final matchingType = intent['matchingType']?.toString();
    final title = requestType == 'jobs' ? 'नई नौकरी के स्रोत खोजें'
        : requestType == 'schemes' ? 'नई सरकारी स्कीम के स्रोत खोजें'
        : matchingType == 'marriage' ? 'विवाह मैचिंग प्रस्ताव तैयार करें'
        : 'गाड़ी मैचिंग प्रस्ताव तैयार करें';
    final details = requestType == 'jobs'
        ? 'Accept करने पर सत्यापित सरकारी स्रोतों के लिए नौकरी अपडेट अनुरोध Worker queue में जाएगा। Worker से मिले रिकॉर्ड Smart Draft Box में जाँच के लिए आएँगे। कोई नौकरी अपने-आप प्रकाशित या किसी व्यक्ति को असाइन नहीं होगी।'
        : requestType == 'schemes'
        ? 'Accept करने पर सरकारी योजना स्रोतों के लिए अपडेट अनुरोध Worker queue में जाएगा। प्राप्त योजना Smart Draft Box में जाँच के लिए आएगी। कोई योजना बिना अलग Admin मंजूरी प्रकाशित नहीं होगी।'
        : matchingType == 'marriage'
        ? 'Accept करने पर केवल स्वीकृत विवाह प्रोफाइल से matching proposals तैयार होंगे। दोनों पक्षों की सहमति और Admin की पुष्टि के बिना कोई संपर्क या मैच confirm नहीं होगा।'
        : 'Accept करने पर pending वाहन/यात्रा अनुरोधों और approved providers के बीच प्रस्ताव बनेंगे। कोई बुकिंग अपने-आप confirm या provider को assign नहीं होगी।';
    final id = '${commandId}_approval';
    await AdminDraftStore.instance.add(AdminDraft(
      id: id, title: title, details: details,
      category: requestType == 'jobs' ? 'नौकरी' : requestType == 'schemes' ? 'सरकारी योजना' : 'Matching',
      cost: '0', costType: 'मुफ्त', createdAt: DateTime.now(),
      sourceCommandId: commandId, agentName: 'Intelligent', actionPayload: intent,
    ));
    await IntelligentDiaryService.instance.record(
      action: 'Admin command created approval Draft',
      how: 'Smart Chat Box → exact command intent → local Smart Draft Box',
      why: title, result: 'Draft तैयार; Accept से पहले कोई queue या matching काम नहीं चला।',
      status: 'pending', workDone: 0, workRemaining: 1, actor: 'Intelligent',
      safeDetails: {'draftId': id, 'actionType': intent['type']},
    );
    return AiAgentRunResult(agentName: 'Intelligent', success: true, draftId: id,
      summary: 'मंजूरी वाला Draft तैयार है। Accept करने से पहले कोई live काम नहीं हुआ।');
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
          actor: 'Intelligent (Admin command)',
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
          actor: 'Intelligent',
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
        actor: 'Intelligent',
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
).firstMatch(text);
    if (addSubservice != null) {
      final service = serviceFor(addSubservice.group(1)!);
      if (service != null) return {'type':'add_subservice','serviceId':service.id,'name':addSubservice.group(2)!.trim()};
    }

    final renameService = RegExp(r'^सेवा\\s+(.+?)\\s+का नाम\\s+(.+?)\\s+करो
    final value = command.trim().toLowerCase();
    if (value.contains('नौकरी लाओ') || value.contains('नई नौकरी लाओ')) {
      return {'type': 'queue_government_research', 'requestType': 'jobs'};
    }
    if (value.contains('नई स्कीम लाओ') || value.contains('स्कीम लाओ')) {
      return {'type': 'queue_government_research', 'requestType': 'schemes'};
    }
    if (value.contains('विवाह मैच करो') || value.contains('शादी मैच करो')) {
      return {'type': 'run_matching', 'matchingType': 'marriage'};
    }
    if (value.contains('गाड़ी मैच करो') || value.contains('गाड़ी मैच करो') || value.contains('वाहन मैच करो')) {
      return {'type': 'run_matching', 'matchingType': 'vehicle'};
    }
    return null;
  }

  Future<AiAgentRunResult> _createApprovalDraft({
    required String commandId,
    required Map<String, dynamic> intent,
  }) async {
    final requestType = intent['requestType']?.toString();
    final matchingType = intent['matchingType']?.toString();
    final title = requestType == 'jobs' ? 'नई नौकरी के स्रोत खोजें'
        : requestType == 'schemes' ? 'नई सरकारी स्कीम के स्रोत खोजें'
        : matchingType == 'marriage' ? 'विवाह मैचिंग प्रस्ताव तैयार करें'
        : 'गाड़ी मैचिंग प्रस्ताव तैयार करें';
    final details = requestType == 'jobs'
        ? 'Accept करने पर सत्यापित सरकारी स्रोतों के लिए नौकरी अपडेट अनुरोध Worker queue में जाएगा। Worker से मिले रिकॉर्ड Smart Draft Box में जाँच के लिए आएँगे। कोई नौकरी अपने-आप प्रकाशित या किसी व्यक्ति को असाइन नहीं होगी।'
        : requestType == 'schemes'
        ? 'Accept करने पर सरकारी योजना स्रोतों के लिए अपडेट अनुरोध Worker queue में जाएगा। प्राप्त योजना Smart Draft Box में जाँच के लिए आएगी। कोई योजना बिना अलग Admin मंजूरी प्रकाशित नहीं होगी।'
        : matchingType == 'marriage'
        ? 'Accept करने पर केवल स्वीकृत विवाह प्रोफाइल से matching proposals तैयार होंगे। दोनों पक्षों की सहमति और Admin की पुष्टि के बिना कोई संपर्क या मैच confirm नहीं होगा।'
        : 'Accept करने पर pending वाहन/यात्रा अनुरोधों और approved providers के बीच प्रस्ताव बनेंगे। कोई बुकिंग अपने-आप confirm या provider को assign नहीं होगी।';
    final id = '${commandId}_approval';
    await AdminDraftStore.instance.add(AdminDraft(
      id: id, title: title, details: details,
      category: requestType == 'jobs' ? 'नौकरी' : requestType == 'schemes' ? 'सरकारी योजना' : 'Matching',
      cost: '0', costType: 'मुफ्त', createdAt: DateTime.now(),
      sourceCommandId: commandId, agentName: 'Intelligent', actionPayload: intent,
    ));
    await IntelligentDiaryService.instance.record(
      action: 'Admin command created approval Draft',
      how: 'Smart Chat Box → exact command intent → local Smart Draft Box',
      why: title, result: 'Draft तैयार; Accept से पहले कोई queue या matching काम नहीं चला।',
      status: 'pending', workDone: 0, workRemaining: 1, actor: 'Intelligent',
      safeDetails: {'draftId': id, 'actionType': intent['type']},
    );
    return AiAgentRunResult(agentName: 'Intelligent', success: true, draftId: id,
      summary: 'मंजूरी वाला Draft तैयार है। Accept करने से पहले कोई live काम नहीं हुआ।');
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
          actor: 'Intelligent (Admin command)',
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
          actor: 'Intelligent',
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
        actor: 'Intelligent',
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
).firstMatch(text);
    if (renameService != null) {
      final service = serviceFor(renameService.group(1)!);
      if (service != null) return {'type':'update_service','serviceId':service.id,'name':renameService.group(2)!.trim()};
    }

    final renameSub = RegExp(r'^उप-सेवा\\s+(.+?)\\s+का नाम\\s+(.+?)\\s+करो
    final value = command.trim().toLowerCase();
    if (value.contains('नौकरी लाओ') || value.contains('नई नौकरी लाओ')) {
      return {'type': 'queue_government_research', 'requestType': 'jobs'};
    }
    if (value.contains('नई स्कीम लाओ') || value.contains('स्कीम लाओ')) {
      return {'type': 'queue_government_research', 'requestType': 'schemes'};
    }
    if (value.contains('विवाह मैच करो') || value.contains('शादी मैच करो')) {
      return {'type': 'run_matching', 'matchingType': 'marriage'};
    }
    if (value.contains('गाड़ी मैच करो') || value.contains('गाड़ी मैच करो') || value.contains('वाहन मैच करो')) {
      return {'type': 'run_matching', 'matchingType': 'vehicle'};
    }
    return null;
  }

  Future<AiAgentRunResult> _createApprovalDraft({
    required String commandId,
    required Map<String, dynamic> intent,
  }) async {
    final requestType = intent['requestType']?.toString();
    final matchingType = intent['matchingType']?.toString();
    final title = requestType == 'jobs' ? 'नई नौकरी के स्रोत खोजें'
        : requestType == 'schemes' ? 'नई सरकारी स्कीम के स्रोत खोजें'
        : matchingType == 'marriage' ? 'विवाह मैचिंग प्रस्ताव तैयार करें'
        : 'गाड़ी मैचिंग प्रस्ताव तैयार करें';
    final details = requestType == 'jobs'
        ? 'Accept करने पर सत्यापित सरकारी स्रोतों के लिए नौकरी अपडेट अनुरोध Worker queue में जाएगा। Worker से मिले रिकॉर्ड Smart Draft Box में जाँच के लिए आएँगे। कोई नौकरी अपने-आप प्रकाशित या किसी व्यक्ति को असाइन नहीं होगी।'
        : requestType == 'schemes'
        ? 'Accept करने पर सरकारी योजना स्रोतों के लिए अपडेट अनुरोध Worker queue में जाएगा। प्राप्त योजना Smart Draft Box में जाँच के लिए आएगी। कोई योजना बिना अलग Admin मंजूरी प्रकाशित नहीं होगी।'
        : matchingType == 'marriage'
        ? 'Accept करने पर केवल स्वीकृत विवाह प्रोफाइल से matching proposals तैयार होंगे। दोनों पक्षों की सहमति और Admin की पुष्टि के बिना कोई संपर्क या मैच confirm नहीं होगा।'
        : 'Accept करने पर pending वाहन/यात्रा अनुरोधों और approved providers के बीच प्रस्ताव बनेंगे। कोई बुकिंग अपने-आप confirm या provider को assign नहीं होगी।';
    final id = '${commandId}_approval';
    await AdminDraftStore.instance.add(AdminDraft(
      id: id, title: title, details: details,
      category: requestType == 'jobs' ? 'नौकरी' : requestType == 'schemes' ? 'सरकारी योजना' : 'Matching',
      cost: '0', costType: 'मुफ्त', createdAt: DateTime.now(),
      sourceCommandId: commandId, agentName: 'Intelligent', actionPayload: intent,
    ));
    await IntelligentDiaryService.instance.record(
      action: 'Admin command created approval Draft',
      how: 'Smart Chat Box → exact command intent → local Smart Draft Box',
      why: title, result: 'Draft तैयार; Accept से पहले कोई queue या matching काम नहीं चला।',
      status: 'pending', workDone: 0, workRemaining: 1, actor: 'Intelligent',
      safeDetails: {'draftId': id, 'actionType': intent['type']},
    );
    return AiAgentRunResult(agentName: 'Intelligent', success: true, draftId: id,
      summary: 'मंजूरी वाला Draft तैयार है। Accept करने से पहले कोई live काम नहीं हुआ।');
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
          actor: 'Intelligent (Admin command)',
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
          actor: 'Intelligent',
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
        actor: 'Intelligent',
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
).firstMatch(text);
    if (renameSub != null) {
      const none = null;
      final target = renameSub.group(1)!.trim().toLowerCase();
      final matches = <({PlatformServiceDefinition service, PlatformSubservice sub})>[];
      for (final service in services) {
        for (final sub in service.subservices.where((s) => s.id.toLowerCase() == target || s.name.toLowerCase() == target)) {
          matches.add((service:service, sub:sub));
        }
      }
      if (matches.length == 1) return {'type':'update_subservice','serviceId':matches.single.service.id,'subserviceId':matches.single.sub.id,'name':renameSub.group(2)!.trim()};
    }

    final renameCategory = RegExp(r'^कैटेगरी\\s+(.+?)\\s+का नाम\\s+(.+?)\\s+करो
    final value = command.trim().toLowerCase();
    if (value.contains('नौकरी लाओ') || value.contains('नई नौकरी लाओ')) {
      return {'type': 'queue_government_research', 'requestType': 'jobs'};
    }
    if (value.contains('नई स्कीम लाओ') || value.contains('स्कीम लाओ')) {
      return {'type': 'queue_government_research', 'requestType': 'schemes'};
    }
    if (value.contains('विवाह मैच करो') || value.contains('शादी मैच करो')) {
      return {'type': 'run_matching', 'matchingType': 'marriage'};
    }
    if (value.contains('गाड़ी मैच करो') || value.contains('गाड़ी मैच करो') || value.contains('वाहन मैच करो')) {
      return {'type': 'run_matching', 'matchingType': 'vehicle'};
    }
    return null;
  }

  Future<AiAgentRunResult> _createApprovalDraft({
    required String commandId,
    required Map<String, dynamic> intent,
  }) async {
    final requestType = intent['requestType']?.toString();
    final matchingType = intent['matchingType']?.toString();
    final title = requestType == 'jobs' ? 'नई नौकरी के स्रोत खोजें'
        : requestType == 'schemes' ? 'नई सरकारी स्कीम के स्रोत खोजें'
        : matchingType == 'marriage' ? 'विवाह मैचिंग प्रस्ताव तैयार करें'
        : 'गाड़ी मैचिंग प्रस्ताव तैयार करें';
    final details = requestType == 'jobs'
        ? 'Accept करने पर सत्यापित सरकारी स्रोतों के लिए नौकरी अपडेट अनुरोध Worker queue में जाएगा। Worker से मिले रिकॉर्ड Smart Draft Box में जाँच के लिए आएँगे। कोई नौकरी अपने-आप प्रकाशित या किसी व्यक्ति को असाइन नहीं होगी।'
        : requestType == 'schemes'
        ? 'Accept करने पर सरकारी योजना स्रोतों के लिए अपडेट अनुरोध Worker queue में जाएगा। प्राप्त योजना Smart Draft Box में जाँच के लिए आएगी। कोई योजना बिना अलग Admin मंजूरी प्रकाशित नहीं होगी।'
        : matchingType == 'marriage'
        ? 'Accept करने पर केवल स्वीकृत विवाह प्रोफाइल से matching proposals तैयार होंगे। दोनों पक्षों की सहमति और Admin की पुष्टि के बिना कोई संपर्क या मैच confirm नहीं होगा।'
        : 'Accept करने पर pending वाहन/यात्रा अनुरोधों और approved providers के बीच प्रस्ताव बनेंगे। कोई बुकिंग अपने-आप confirm या provider को assign नहीं होगी।';
    final id = '${commandId}_approval';
    await AdminDraftStore.instance.add(AdminDraft(
      id: id, title: title, details: details,
      category: requestType == 'jobs' ? 'नौकरी' : requestType == 'schemes' ? 'सरकारी योजना' : 'Matching',
      cost: '0', costType: 'मुफ्त', createdAt: DateTime.now(),
      sourceCommandId: commandId, agentName: 'Intelligent', actionPayload: intent,
    ));
    await IntelligentDiaryService.instance.record(
      action: 'Admin command created approval Draft',
      how: 'Smart Chat Box → exact command intent → local Smart Draft Box',
      why: title, result: 'Draft तैयार; Accept से पहले कोई queue या matching काम नहीं चला।',
      status: 'pending', workDone: 0, workRemaining: 1, actor: 'Intelligent',
      safeDetails: {'draftId': id, 'actionType': intent['type']},
    );
    return AiAgentRunResult(agentName: 'Intelligent', success: true, draftId: id,
      summary: 'मंजूरी वाला Draft तैयार है। Accept करने से पहले कोई live काम नहीं हुआ।');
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
          actor: 'Intelligent (Admin command)',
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
          actor: 'Intelligent',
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
        actor: 'Intelligent',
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
).firstMatch(text);
    if (renameCategory != null) {
      final category = categoryFor(renameCategory.group(1)!);
      if (category != null) return {'type':'update_product_category','categoryId':category.id,'name':renameCategory.group(2)!.trim()};
    }

    final topicContent = RegExp(r'^विषय\\s+(.+?)\\s+की सामग्री\\s+(.+)
    final value = command.trim().toLowerCase();
    if (value.contains('नौकरी लाओ') || value.contains('नई नौकरी लाओ')) {
      return {'type': 'queue_government_research', 'requestType': 'jobs'};
    }
    if (value.contains('नई स्कीम लाओ') || value.contains('स्कीम लाओ')) {
      return {'type': 'queue_government_research', 'requestType': 'schemes'};
    }
    if (value.contains('विवाह मैच करो') || value.contains('शादी मैच करो')) {
      return {'type': 'run_matching', 'matchingType': 'marriage'};
    }
    if (value.contains('गाड़ी मैच करो') || value.contains('गाड़ी मैच करो') || value.contains('वाहन मैच करो')) {
      return {'type': 'run_matching', 'matchingType': 'vehicle'};
    }
    return null;
  }

  Future<AiAgentRunResult> _createApprovalDraft({
    required String commandId,
    required Map<String, dynamic> intent,
  }) async {
    final requestType = intent['requestType']?.toString();
    final matchingType = intent['matchingType']?.toString();
    final title = requestType == 'jobs' ? 'नई नौकरी के स्रोत खोजें'
        : requestType == 'schemes' ? 'नई सरकारी स्कीम के स्रोत खोजें'
        : matchingType == 'marriage' ? 'विवाह मैचिंग प्रस्ताव तैयार करें'
        : 'गाड़ी मैचिंग प्रस्ताव तैयार करें';
    final details = requestType == 'jobs'
        ? 'Accept करने पर सत्यापित सरकारी स्रोतों के लिए नौकरी अपडेट अनुरोध Worker queue में जाएगा। Worker से मिले रिकॉर्ड Smart Draft Box में जाँच के लिए आएँगे। कोई नौकरी अपने-आप प्रकाशित या किसी व्यक्ति को असाइन नहीं होगी।'
        : requestType == 'schemes'
        ? 'Accept करने पर सरकारी योजना स्रोतों के लिए अपडेट अनुरोध Worker queue में जाएगा। प्राप्त योजना Smart Draft Box में जाँच के लिए आएगी। कोई योजना बिना अलग Admin मंजूरी प्रकाशित नहीं होगी।'
        : matchingType == 'marriage'
        ? 'Accept करने पर केवल स्वीकृत विवाह प्रोफाइल से matching proposals तैयार होंगे। दोनों पक्षों की सहमति और Admin की पुष्टि के बिना कोई संपर्क या मैच confirm नहीं होगा।'
        : 'Accept करने पर pending वाहन/यात्रा अनुरोधों और approved providers के बीच प्रस्ताव बनेंगे। कोई बुकिंग अपने-आप confirm या provider को assign नहीं होगी।';
    final id = '${commandId}_approval';
    await AdminDraftStore.instance.add(AdminDraft(
      id: id, title: title, details: details,
      category: requestType == 'jobs' ? 'नौकरी' : requestType == 'schemes' ? 'सरकारी योजना' : 'Matching',
      cost: '0', costType: 'मुफ्त', createdAt: DateTime.now(),
      sourceCommandId: commandId, agentName: 'Intelligent', actionPayload: intent,
    ));
    await IntelligentDiaryService.instance.record(
      action: 'Admin command created approval Draft',
      how: 'Smart Chat Box → exact command intent → local Smart Draft Box',
      why: title, result: 'Draft तैयार; Accept से पहले कोई queue या matching काम नहीं चला।',
      status: 'pending', workDone: 0, workRemaining: 1, actor: 'Intelligent',
      safeDetails: {'draftId': id, 'actionType': intent['type']},
    );
    return AiAgentRunResult(agentName: 'Intelligent', success: true, draftId: id,
      summary: 'मंजूरी वाला Draft तैयार है। Accept करने से पहले कोई live काम नहीं हुआ।');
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
          actor: 'Intelligent (Admin command)',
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
          actor: 'Intelligent',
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
        actor: 'Intelligent',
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
, dotAll: true).firstMatch(text);
    if (topicContent != null) {
      final topic = topicFor(topicContent.group(1)!);
      if (topic != null) return {'type':'update_topic_content','topicId':topic.id,'content':topicContent.group(2)!.trim()};
    }

    return null;
  }

  Map<String, dynamic>? _approvalIntent(String command) {
    final value = command.trim().toLowerCase();
    if (value.contains('नौकरी लाओ') || value.contains('नई नौकरी लाओ')) {
      return {'type': 'queue_government_research', 'requestType': 'jobs'};
    }
    if (value.contains('नई स्कीम लाओ') || value.contains('स्कीम लाओ')) {
      return {'type': 'queue_government_research', 'requestType': 'schemes'};
    }
    if (value.contains('विवाह मैच करो') || value.contains('शादी मैच करो')) {
      return {'type': 'run_matching', 'matchingType': 'marriage'};
    }
    if (value.contains('गाड़ी मैच करो') || value.contains('गाड़ी मैच करो') || value.contains('वाहन मैच करो')) {
      return {'type': 'run_matching', 'matchingType': 'vehicle'};
    }
    return null;
  }

  Future<AiAgentRunResult> _createApprovalDraft({
    required String commandId,
    required Map<String, dynamic> intent,
  }) async {
    final requestType = intent['requestType']?.toString();
    final matchingType = intent['matchingType']?.toString();
    final title = requestType == 'jobs' ? 'नई नौकरी के स्रोत खोजें'
        : requestType == 'schemes' ? 'नई सरकारी स्कीम के स्रोत खोजें'
        : matchingType == 'marriage' ? 'विवाह मैचिंग प्रस्ताव तैयार करें'
        : 'गाड़ी मैचिंग प्रस्ताव तैयार करें';
    final details = requestType == 'jobs'
        ? 'Accept करने पर सत्यापित सरकारी स्रोतों के लिए नौकरी अपडेट अनुरोध Worker queue में जाएगा। Worker से मिले रिकॉर्ड Smart Draft Box में जाँच के लिए आएँगे। कोई नौकरी अपने-आप प्रकाशित या किसी व्यक्ति को असाइन नहीं होगी।'
        : requestType == 'schemes'
        ? 'Accept करने पर सरकारी योजना स्रोतों के लिए अपडेट अनुरोध Worker queue में जाएगा। प्राप्त योजना Smart Draft Box में जाँच के लिए आएगी। कोई योजना बिना अलग Admin मंजूरी प्रकाशित नहीं होगी।'
        : matchingType == 'marriage'
        ? 'Accept करने पर केवल स्वीकृत विवाह प्रोफाइल से matching proposals तैयार होंगे। दोनों पक्षों की सहमति और Admin की पुष्टि के बिना कोई संपर्क या मैच confirm नहीं होगा।'
        : 'Accept करने पर pending वाहन/यात्रा अनुरोधों और approved providers के बीच प्रस्ताव बनेंगे। कोई बुकिंग अपने-आप confirm या provider को assign नहीं होगी।';
    final id = '${commandId}_approval';
    await AdminDraftStore.instance.add(AdminDraft(
      id: id, title: title, details: details,
      category: requestType == 'jobs' ? 'नौकरी' : requestType == 'schemes' ? 'सरकारी योजना' : 'Matching',
      cost: '0', costType: 'मुफ्त', createdAt: DateTime.now(),
      sourceCommandId: commandId, agentName: 'Intelligent', actionPayload: intent,
    ));
    await IntelligentDiaryService.instance.record(
      action: 'Admin command created approval Draft',
      how: 'Smart Chat Box → exact command intent → local Smart Draft Box',
      why: title, result: 'Draft तैयार; Accept से पहले कोई queue या matching काम नहीं चला।',
      status: 'pending', workDone: 0, workRemaining: 1, actor: 'Intelligent',
      safeDetails: {'draftId': id, 'actionType': intent['type']},
    );
    return AiAgentRunResult(agentName: 'Intelligent', success: true, draftId: id,
      summary: 'मंजूरी वाला Draft तैयार है। Accept करने से पहले कोई live काम नहीं हुआ।');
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
          actor: 'Intelligent (Admin command)',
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
          actor: 'Intelligent',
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
        actor: 'Intelligent',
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
