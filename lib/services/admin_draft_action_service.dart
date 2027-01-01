import 'dart:convert';
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'product_cloud_store.dart';
import 'poster_draft_service.dart';
import 'gemini_matching_service.dart';
import 'platform_catalogue_service.dart';
import 'product_category_catalog_service.dart';
import 'daily_topic_catalog_service.dart';
import 'daily_update_engine.dart';

/// Executes only narrowly allow-listed, reversible Admin-approved operations.
class AdminDraftActionService {
  AdminDraftActionService._();
  static final instance = AdminDraftActionService._();
  final _db = FirebaseFirestore.instance;

  static const categoryIds = <String>{
    'breakfast', 'indian', 'fast_food', 'chinese', 'south_indian',
    'snacks', 'chaat_street_food', 'paratha_kulcha',
  };

  Future<List<Map<String, dynamic>>> readCatalogueForAdmin() async {
    final rows = await ProductCloudStore.instance.getProductsForAdmin();
    return rows.map((row) => {
      'id': row['id'], 'name': row['name'], 'description': row['description'],
      'categoryId': row['categoryId'], 'price': row['price'],
      'available': row['available'], 'discountPercent': row['discountPercent'] ?? 0,
    }).toList(growable: false);
  }

  Future<List<String>> apply(Map<String, dynamic> payload) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || !user.emailVerified) {
      throw StateError('सत्यापित Admin सत्र नहीं मिला। कोई बदलाव लागू नहीं हुआ।');
    }
    switch (payload['type']) {
      case 'update_product': return _updateProduct(payload);
      case 'set_category_visibility': return _setCategoryVisibility(payload);
      case 'update_global_settings': return _updateGlobalSettings(payload);
      case 'publish_poster': return _publishPoster(payload);
      case 'set_poster_visibility': return _setPosterVisibility(payload);
      case 'set_service_enabled': return _setServiceEnabled(payload);
      case 'update_service': return _updateService(payload);
      case 'set_subservice_enabled': return _setSubserviceEnabled(payload);
      case 'update_subservice': return _updateSubservice(payload);
      case 'add_subservice': return _addSubservice(payload);
      case 'set_location_service_availability': return _setLocationServiceAvailability(payload);
      case 'update_product_category': return _updateProductCategory(payload);
      case 'add_product_category': return _addProductCategory(payload);
      case 'set_topic_enabled': return _setTopicEnabled(payload);
      case 'update_topic_content': return _updateTopicContent(payload);
      case 'set_government_scheme_visibility': return _setGovernmentSchemeVisibility(payload);
      case 'update_government_scheme': return _updateGovernmentScheme(payload);
      case 'queue_government_research': return _queueGovernmentResearch(payload);
      case 'run_matching': return _runMatching(payload);
      case 'add_work_registry_task': return _addWorkRegistryTask(payload);
      case 'record_build_failure': return _recordBuildFailure(payload);
      case 'approve_rule_block_permission': return _approveRuleBlockPermission(payload);
      case 'reject_rule_blocked_task': return _rejectRuleBlockedTask(payload);
      case 'apply_rule_block_alternative': return _applyRuleBlockAlternative(payload);
      default: throw StateError('यह Action सुरक्षित सूची में उपलब्ध नहीं है। कोई बदलाव लागू नहीं हुआ।');
    }
  }

  Future<List<String>> _approveRuleBlockPermission(Map<String, dynamic> payload) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || !user.emailVerified) throw StateError('सत्यापित Admin सत्र नहीं मिला।');
    const allowed = {'type','taskId','ruleId','ruleText','purpose','risk','alternative'};
    if (payload.keys.any((key) => !allowed.contains(key)) ||
        payload['taskId'] is! String || (payload['taskId'] as String).isEmpty ||
        payload['ruleId'] is! String || (payload['ruleId'] as String).isEmpty ||
        payload['ruleText'] is! String || (payload['ruleText'] as String).length > 300 ||
        payload['purpose'] is! String || (payload['purpose'] as String).length > 1000 ||
        payload['risk'] is! String || (payload['risk'] as String).length > 1000 ||
        payload['alternative'] is! String || (payload['alternative'] as String).length > 1000) {
      throw ArgumentError('नियम अनुमति Draft में आवश्यक जानकारी नहीं है।');
    }
    final taskId = payload['taskId'] as String;
    final taskRef = _db.collection('adminWorkRegistry').doc(taskId);
    final controlRef = _db.collection('adminWorkRegistryControl').doc('current');
    final permissionRef = _db.collection('adminAiPermissions').doc('rule_$taskId');
    await _db.runTransaction((tx) async {
      final taskSnap = await tx.get(taskRef);
      final controlSnap = await tx.get(controlRef);
      final permissionSnap = await tx.get(permissionRef);
      if (!taskSnap.exists) throw StateError('वही Task अब Registry में नहीं है।');
      final task = taskSnap.data()!;
      if (task['requiredRuleId'] == 'RULE_DETAILS_MISSING' ||
          task['requiredRuleId'] != payload['ruleId'] ||
          task['requiredRuleText'] != payload['ruleText'] ||
          task['permissionPurpose'] != payload['purpose'] ||
          task['permissionRisk'] != payload['risk'] ||
          task['permissionAlternative'] != payload['alternative']) {
        throw StateError('इस Task में वास्तविक नियम ID/Text उपलब्ध नहीं है या कार्ड का नियम Task से मेल नहीं खाता। अनुमति नहीं दी गई।');
      }
      if (task['permissionRequired'] != true ||
          !{'pending','blocked'}.contains(task['status'])) {
        throw StateError('Task अब नियम-अनुमति की प्रतीक्षा में नहीं है।');
      }
      if (permissionSnap.exists && permissionSnap.data()?['taskId'] != taskId) {
        throw StateError('मौजूदा अनुमति रिकॉर्ड किसी दूसरे Task से जुड़ा है।');
      }
      if (permissionSnap.exists &&
          (permissionSnap.data()?['permission'] != payload['ruleText'] ||
           permissionSnap.data()?['purpose'] != payload['purpose'] ||
           permissionSnap.data()?['risk'] != payload['risk'] ||
           permissionSnap.data()?['alternative'] != payload['alternative'])) {
        throw StateError('मौजूदा अनुमति रिकॉर्ड का नियम-पाठ इस Task के कार्ड से मेल नहीं खाता।');
      }
      final active = Map<String, dynamic>.from(
        controlSnap.data()?['activeTaskIds'] as Map? ?? {},
      );
      if (active.isNotEmpty && !active.values.any((value) => value == taskId)) {
        throw StateError('दूसरा Task सक्रिय है; इस Task को शुरू नहीं किया गया।');
      }
      final needsSandboxScope = task['owner'] == 'Gemini' &&
          ((task['branch'] ?? '').toString().isEmpty ||
           (task['agentSafeInstruction'] ?? '').toString().isEmpty);
      active
        ..clear()
        ..[(task['owner'] ?? 'Gemini').toString()] = taskId;
      tx.set(permissionRef, {
        'permissionId': 'rule_$taskId',
        'permission': payload['ruleText'],
        'purpose': payload['purpose'],
        'risk': payload['risk'],
        'alternative': payload['alternative'],
        'approved': true,
        'decision': 'approved',
        'approvedAt': FieldValue.serverTimestamp(),
        'approvedBy': user.uid,
        'createdAt': permissionSnap.data()?['createdAt'] ?? FieldValue.serverTimestamp(),
        'taskId': taskId,
        'requestedBy': permissionSnap.data()?['requestedBy'] ?? user.uid,
      }, SetOptions(merge: true));
      tx.set(controlRef, {
        'activeTaskIds': active,
        'activeTaskId': FieldValue.delete(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      tx.update(taskRef, {
        'status': needsSandboxScope ? 'blocked' : 'running',
        'permissionRequired': false,
        'reason': needsSandboxScope
            ? 'नियम अनुमति उसी Task के लिए मिली। सुरक्षित Sandbox Branch और गैर-निजी निर्देश दर्ज होने तक वही Task रुका है।'
            : '',
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
    return ['नियम अनुमति उसी Task $taskId के लिए atomic रूप से दर्ज और सत्यापित; वही Task आगे बढ़ा।'];
  }

  Future<List<String>> _applyRuleBlockAlternative(Map<String, dynamic> payload) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || !user.emailVerified) throw StateError('सत्यापित Admin सत्र नहीं मिला।');
    if (payload.keys.any((key) => !{'type','taskId','alternative'}.contains(key)) ||
        payload['taskId'] is! String || (payload['taskId'] as String).isEmpty ||
        payload['alternative'] is! String || (payload['alternative'] as String).trim().length < 20 ||
        (payload['alternative'] as String).length > 3000) {
      throw ArgumentError('बिना अनुमति वाले वैकल्पिक तरीके का विवरण अमान्य है।');
    }
    final taskId = payload['taskId'] as String;
    final taskRef = _db.collection('adminWorkRegistry').doc(taskId);
    final controlRef = _db.collection('adminWorkRegistryControl').doc('current');
    final permissionRef = _db.collection('adminAiPermissions').doc('rule_$taskId');
    await _db.runTransaction((tx) async {
      final taskSnap = await tx.get(taskRef);
      final controlSnap = await tx.get(controlRef);
      final permissionSnap = await tx.get(permissionRef);
      if (!taskSnap.exists) throw StateError('वही Task अब Registry में नहीं है।');
      final task = taskSnap.data()!;
      if (task['permissionRequired'] != true ||
          !{'pending','blocked'}.contains(task['status']) ||
          task['permissionAlternative'] != payload['alternative']) {
        throw StateError('Task अब नियम-अनुमति की प्रतीक्षा में नहीं है या वैकल्पिक तरीका उसी Task से मेल नहीं खाता।');
      }
      if (permissionSnap.exists && permissionSnap.data()?['taskId'] != taskId) {
        throw StateError('मौजूदा अनुमति रिकॉर्ड किसी दूसरे Task से जुड़ा है।');
      }
      final active = Map<String, dynamic>.from(controlSnap.data()?['activeTaskIds'] as Map? ?? {});
      if (active.isNotEmpty && !active.values.any((value) => value == taskId)) {
        throw StateError('दूसरा Task सक्रिय है; वैकल्पिक Task शुरू नहीं किया गया।');
      }
      final needsSandboxScope = task['owner'] == 'Gemini' &&
          ((task['branch'] ?? '').toString().isEmpty ||
           (task['agentSafeInstruction'] ?? '').toString().isEmpty);
      final existingInstruction = (task['agentSafeInstruction'] ?? '').toString().trim();
      final alternativeInstruction = existingInstruction.isEmpty
          ? payload['alternative'] as String
          : '$existingInstruction\\n\\nबिना अनुमति विकल्प: ${payload['alternative']}';
      if (alternativeInstruction.length > 2000 ||
          RegExp(r'[A-Z0-9._%+-]+@[A-Z0-9.-]+\\.[A-Z]{2,}|\\+?\\d[\\d\\s().-]{8,}\\d|\\b\\d{12}\\b|\\b(?:otp|pin|password|api key|secret|token)\\s*[:=]\\s*\\S+', caseSensitive: false).hasMatch(alternativeInstruction)) {
        throw StateError('वैकल्पिक निर्देश में निजी जानकारी या असुरक्षित आकार है।');
      }
      active
        ..clear()
        ..[(task['owner'] ?? 'Gemini').toString()] = taskId;
      if (permissionSnap.exists) {
        tx.update(permissionRef, {
          'approved': false,
          'decision': 'rejected',
          'approvedAt': FieldValue.serverTimestamp(),
          'approvedBy': user.uid,
        });
      }
      tx.set(controlRef, {
        'activeTaskIds': active,
        'activeTaskId': FieldValue.delete(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      tx.update(taskRef, {
        'status': needsSandboxScope ? 'blocked' : 'running',
        'permissionRequired': false,
        'reason': needsSandboxScope
            ? 'बिना अनुमति वाला विकल्प चुना गया। वही Task सुरक्षित Sandbox Branch और गैर-निजी निर्देश दर्ज होने तक रुका है।'
            : '',
        'progressNote': payload['alternative'],
        'agentSafeInstruction': alternativeInstruction,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
    return ['बिना नियम अनुमति वाला विकल्प उसी Task $taskId में सेव; वही Task आगे बढ़ा।'];
  }

  Future<List<String>> _rejectRuleBlockedTask(Map<String, dynamic> payload) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || !user.emailVerified) throw StateError('सत्यापित Admin सत्र नहीं मिला।');
    if (payload.keys.any((key) => !{'type','taskId'}.contains(key)) ||
        payload['taskId'] is! String || (payload['taskId'] as String).isEmpty) {
      throw ArgumentError('नियम-अस्वीकृति Draft अमान्य है।');
    }
    final taskId = payload['taskId'] as String;
    final taskRef = _db.collection('adminWorkRegistry').doc(taskId);
    final controlRef = _db.collection('adminWorkRegistryControl').doc('current');
    final permissionRef = _db.collection('adminAiPermissions').doc('rule_$taskId');
    await _db.runTransaction((tx) async {
      final taskSnap = await tx.get(taskRef);
      final controlSnap = await tx.get(controlRef);
      final permissionSnap = await tx.get(permissionRef);
      if (!taskSnap.exists) throw StateError('वही Task अब Registry में नहीं है।');
      final task = taskSnap.data()!;
      if (task['permissionRequired'] != true ||
          !{'pending','blocked'}.contains(task['status'])) {
        throw StateError('Task अब नियम-अनुमति की प्रतीक्षा में नहीं है।');
      }
      if (permissionSnap.exists && permissionSnap.data()?['taskId'] != taskId) {
        throw StateError('मौजूदा अनुमति रिकॉर्ड किसी दूसरे Task से जुड़ा है।');
      }
      final active = Map<String, dynamic>.from(controlSnap.data()?['activeTaskIds'] as Map? ?? {});
      active.removeWhere((key, value) => value == taskId);
      if (permissionSnap.exists) {
        tx.update(permissionRef, {
          'approved': false,
          'decision': 'rejected',
          'approvedAt': FieldValue.serverTimestamp(),
          'approvedBy': user.uid,
        });
      }
      tx.update(taskRef, {
        'status': 'cancelled',
        'permissionRequired': true,
        'fileOpen': false,
        'reason': 'Admin ने नियम अनुमति अस्वीकार की; Task रद्द और समाप्त। कोई अनुमति नहीं दी गई।',
        'updatedAt': FieldValue.serverTimestamp(),
      });
      tx.set(controlRef, {
        'activeTaskIds': active,
        'activeTaskId': FieldValue.delete(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    });
    return ['Task $taskId रद्द हुआ; कोई अनुमति नहीं दी गई।'];
  }

  Future<List<String>> _addWorkRegistryTask(Map<String, dynamic> payload) async {
    const allowed = {
      'type', 'taskId', 'title', 'details', 'owner', 'reason', 'sourcePaths',
      'priority', 'permissionRequired', 'risk', 'auditSource', 'auditDate',
      'auditModel', 'auditIdentity', 'agentSafeInstruction', 'agentSafePatch', 'agentSafeError', 'branch',
      'requiredRuleId', 'requiredRuleText', 'permissionReason',
      'permissionPurpose', 'permissionRisk', 'permissionAlternative',
    };
    final taskIdValue = payload['taskId'];
    final titleValue = payload['title'];
    final ownerValue = payload['owner'];
    final sourcePathsValue = payload['sourcePaths'];
    if (payload.keys.any((key) => !allowed.contains(key)) ||
        taskIdValue is! String ||
        !RegExp(r'^[a-f0-9]{32}$').hasMatch(taskIdValue) ||
        titleValue is! String ||
        titleValue.trim().isEmpty ||
        titleValue.length > 200 ||
        !{'Gemini', 'रजिया', 'Admin'}.contains(ownerValue) ||
        sourcePathsValue is! List ||
        sourcePathsValue.isEmpty ||
        sourcePathsValue.length > 30 ||
        sourcePathsValue.any((path) => path is! String || path.trim().isEmpty)) {
      throw ArgumentError('Work Registry Draft task अमान्य है।');
    }
    for (final key in [
      'details','reason','risk','auditSource','auditDate','auditModel','auditIdentity',
      'requiredRuleId','requiredRuleText','permissionReason','permissionPurpose',
      'permissionRisk','permissionAlternative',
    ]) {
      final value = payload[key];
      final max = key == 'requiredRuleId' ? 80 : (key == 'requiredRuleText' ? 300 : (key == 'details' ? 3000 : (key == 'reason' ? 2000 : 1000)));
      if (value != null && (value is! String || value.length > max)) {
        throw ArgumentError('Work Registry field $key अमान्य है।');
      }
    }
    if (payload['priority'] != null && !{'high','medium','low'}.contains(payload['priority'])) {
      throw ArgumentError('Work Registry priority अमान्य है।');
    }
    if (payload['permissionRequired'] != null && payload['permissionRequired'] is! bool) {
      throw ArgumentError('Work Registry permissionRequired अमान्य है।');
    }
    final taskBranch = payload['branch'];
    if (taskBranch != null &&
        (taskBranch is! String || taskBranch == 'main' ||
         !RegExp(r'^[A-Za-z0-9._/-]{1,120}$').hasMatch(taskBranch))) {
      throw ArgumentError('Task branch केवल सुरक्षित non-main branch हो सकती है।');
    }
    final safeInstruction = payload['agentSafeInstruction'];
    if (safeInstruction != null &&
        (safeInstruction is! String || safeInstruction.length > 2000 ||
         RegExp(r'[A-Z0-9._%+-]+@[A-Z0-9.-]+\.[A-Z]{2,}|\+?\d[\d\s().-]{8,}\d|\b\d{12}\b|\b(?:otp|pin|password|api key|secret|token)\s*[:=]\s*\S+|\b(?:sk-[A-Za-z0-9]{16,}|AIza[A-Za-z0-9_-]{20,}|gh[pousr]_[A-Za-z0-9]{20,})\b', caseSensitive: false).hasMatch(safeInstruction))) {
      throw ArgumentError('Agent निर्देश में निजी जानकारी या असुरक्षित शब्द हैं; Agent निर्देश सेव नहीं हुआ।');
    }
    for (final key in ['agentSafePatch','agentSafeError']) {
      final value = payload[key];
      final max = key == 'agentSafePatch' ? 60000 : 20000;
      if (value != null && (value is! String || value.length > max ||
          RegExp(r'[A-Z0-9._%+-]+@[A-Z0-9.-]+\.[A-Z]{2,}|\+?\d[\d\s().-]{8,}\d|\b\d{12}\b|\b(?:otp|pin|password|api key|secret|token)\s*[:=]\s*\S+|\b(?:sk-[A-Za-z0-9]{16,}|AIza[A-Za-z0-9_-]{20,}|gh[pousr]_[A-Za-z0-9]{20,})\b', caseSensitive: false).hasMatch(value))) {
        throw ArgumentError('Agent patch/error में निजी जानकारी या असुरक्षित आकार है।');
      }
    }
    final permissionRequired = (payload['permissionRequired'] as bool?) ?? false;
    final taskId = taskIdValue;
    final ref = _db.collection('adminWorkRegistry').doc(taskId);
    await _db.runTransaction((transaction) async {
      final current = await transaction.get(ref);
      if (current.exists) return;
      transaction.set(ref, {
        'taskId': taskId,
        'title': titleValue.trim(),
        'details': (payload['details'] as String?) ?? '',
        'owner': ownerValue,
        'reason': (payload['reason'] as String?) ?? '',
        'sourcePaths': List<String>.from(sourcePathsValue),
        'priority': (payload['priority'] as String?) ?? 'medium',
        'permissionRequired': permissionRequired,
        if (safeInstruction is String && safeInstruction.trim().isNotEmpty) 'agentSafeInstruction': safeInstruction.trim(),
        if (payload['agentSafePatch'] is String && (payload['agentSafePatch'] as String).trim().isNotEmpty) 'agentSafePatch': (payload['agentSafePatch'] as String).trim(),
        if (payload['agentSafeError'] is String && (payload['agentSafeError'] as String).trim().isNotEmpty) 'agentSafeError': (payload['agentSafeError'] as String).trim(),
        if (taskBranch is String && taskBranch.isNotEmpty) 'branch': taskBranch,
        if (permissionRequired) 'requiredRuleId': (payload['requiredRuleId'] as String?) ?? 'RULE_DETAILS_MISSING',
        if (permissionRequired) 'requiredRuleText': (payload['requiredRuleText'] as String?) ?? 'इस Task में वास्तविक नियम की पहचान दर्ज नहीं है।',
        if (permissionRequired) 'permissionReason': (payload['permissionReason'] as String?) ?? (payload['reason'] as String? ?? 'नियम रुकावट का सटीक कारण दर्ज नहीं है।'),
        if (permissionRequired) 'permissionPurpose': (payload['permissionPurpose'] as String?) ?? (payload['details'] as String? ?? 'उसी Task को नियम के अनुसार पूरा करना।'),
        if (permissionRequired) 'permissionRisk': (payload['permissionRisk'] as String?) ?? (payload['risk'] as String? ?? 'नियम की अनुमति के बिना आगे बढ़ने का जोखिम।'),
        if (permissionRequired) 'permissionAlternative': (payload['permissionAlternative'] as String?) ?? 'बिना अनुमति नियम-संगत वैकल्पिक तरीका खोजें।',
        'risk': (payload['risk'] as String?) ?? '',
        'auditSource': (payload['auditSource'] as String?) ?? '',
        'auditDate': (payload['auditDate'] as String?) ?? '',
        'auditModel': (payload['auditModel'] as String?) ?? '',
        'auditIdentity': (payload['auditIdentity'] as String?) ?? '',
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
    return ['Work Registry कार्य $taskId Draft Accept से सेव/पहले से मौजूद और सत्यापित'];
  }


  Future<List<String>> _recordBuildFailure(Map<String, dynamic> payload) async {
    const allowed = {'type','taskId','runId','runNumber','file','error','logEvidence','attempts','blocker','solution'};
    if (payload.keys.any((key) => !allowed.contains(key)) ||
        payload['taskId'] is! String || payload['taskId'].toString().isEmpty) {
      throw ArgumentError('Build failure evidence Draft अमान्य है।');
    }
    String requiredText(String key, int max) {
      final value = payload[key];
      if (value is! String || value.trim().isEmpty || value.length > max) {
        throw ArgumentError('Build failure field $key अमान्य है।');
      }
      return value.trim();
    }
    String clipped(String value, int max) => value.length > max ? value.substring(0, max) : value;
    String sanitize(String value) => value
        .replaceAll(RegExp(r'[A-Z0-9._%+-]+@[A-Z0-9.-]+\.[A-Z]{2,}', caseSensitive: false), '[redacted-email]')
        .replaceAll(RegExp(r'\+?\d[\d\s().-]{8,}\d'), '[redacted-number]')
        .replaceAll(RegExp(r'\b\d{12}\b'), '[redacted-number]')
        .replaceAll(RegExp(r'\bupi\s*[:=]\s*\S+', caseSensitive: false), '[redacted-payment]')
        .replaceAll(RegExp(r'\b(?:bank account|account number)\s*[:=]\s*\d{8,}', caseSensitive: false), '[redacted-account]')
        .replaceAll(RegExp(r'\b(?:sk-[A-Za-z0-9]{16,}|AIza[A-Za-z0-9_-]{20,}|gh[pousr]_[A-Za-z0-9]{20,})\b'), '[redacted-secret]')
        .replaceAll(RegExp(r'\b(?:api key|token|secret|password|otp|pin)\s*[:=]\s*\S+', caseSensitive: false), '[redacted-secret]');
    final taskId = payload['taskId'] as String;
    final file = requiredText('file', 300);
    final error = sanitize(requiredText('error', 5000));
    final logEvidence = sanitize(requiredText('logEvidence', 6000));
    final tried = sanitize(requiredText('attempts', 2000));
    final blocker = sanitize(requiredText('blocker', 2000));
    final solution = sanitize(requiredText('solution', 2000));
    final runNumber = requiredText('runNumber', 30);
    final runId = requiredText('runId', 40);
    final controlRef = _db.collection('adminWorkRegistryControl').doc('current');
    final taskRef = _db.collection('adminWorkRegistry').doc(taskId);
    await _db.runTransaction((transaction) async {
      final control = await transaction.get(controlRef);
      final task = await transaction.get(taskRef);
      if (!task.exists) throw StateError('उसी Master Work List Task की फाइल नहीं मिली।');
      final active = Map<String, dynamic>.from(control.data()?['activeTaskIds'] as Map? ?? {});
      if (!active.values.any((value) => value == taskId) || active.length != 1) {
        throw StateError('यह Task अब अकेला वैश्विक Lock नहीं है; किसी दूसरे Task पर failure लागू नहीं किया गया।');
      }
      final d = task.data()!;
      if (d['permissionRequired'] == true || d['status'] == 'cancelled') {
        throw StateError('नियम-अनुमति या रद्द Task को Build failure से स्वतः आगे नहीं बढ़ाया जाएगा।');
      }
      final attempts = List<Map<String, dynamic>>.from(
        (d['attempts'] as List? ?? []).whereType<Map>().map((e) => Map<String, dynamic>.from(e)),
      );
      if (attempts.length >= 30) throw StateError('Task attempt सीमा पूरी है; इतिहास overwrite नहीं किया गया।');
      attempts.add({
        'action': 'Build failure — same Task repair queued',
        'reason': error,
        'tried': tried,
        'logEvidence': logEvidence,
        'file': file,
        'runNumber': runNumber,
        'runId': runId,
        'date': DateTime.now().toIso8601String(),
      });
      final history = List<Map<String, dynamic>>.from(
        (d['fileHistory'] as List? ?? []).whereType<Map>().map((e) => Map<String, dynamic>.from(e)),
      );
      history.add({
        'action': 'Build failure evidence recorded for same Task',
        'at': Timestamp.now(),
        'by': FirebaseAuth.instance.currentUser?.uid ?? 'Admin',
        'reason': error,
        'जुड़ी जानकारी': 'Run #$runNumber • $file • $solution',
      });
      final approvedPaths = List<String>.from((d['sourcePaths'] as List? ?? []).whereType<String>());
      final safeFile = approvedPaths.contains(file) ? file : 'केवल उसी Task के स्वीकृत sourcePaths देखें।';
      final safeError = clipped(
        'Build #' + runNumber + '\nFile: ' + safeFile + '\nError: ' + error +
        '\nLog evidence: ' + logEvidence + '\nPrevious attempts: ' + tried +
        '\nBlocker: ' + blocker + '\nCorrection target: ' + solution,
        20000,
      );
      transaction.update(taskRef, {
        'status': 'running',
        'agentWaitReason': 'build-failure',
        'agentManagerReviewPending': false,
        'sandboxPendingBuild': false,
        'agentSafeError': safeError,
        'fileOpen': false,
        'reason': clipped('Build #' + runNumber + ': ' + error + ' • रुकावट: ' + blocker + ' • समाधान: ' + solution, 2000),
        'evidence': clipped('Run #' + runNumber + ' • ' + logEvidence, 3000),
        'attempts': attempts,
        'fileHistory': history,
        'firstBlockedAt': d['firstBlockedAt'] ?? FieldValue.serverTimestamp(),
        'lastTriedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      // Keep the same activeTaskIds lock. The next Registry Monitor pass sends
      // only this sanitized error to the next worker; it never creates a Task.
    });
    return ['Build #' + runNumber + ' का प्रमाण उसी Task में दर्ज; वही Task running और repair के लिए सक्रिय रहा।'];
  }

  static const _serviceIds = <String>{
    'swad_ka_jadu',
    'ghar_seva',
    'sanskar_seva',
    'vivah_sangam',
    'daawat',
    'haridwar_yatra',
    'rozgar_sangam',
  };

  Future<List<String>> _setServiceEnabled(Map<String, dynamic> payload) async {
    if (payload.keys.any((k) => !{'type','serviceId','enabled'}.contains(k)) ||
        !_serviceIds.contains(payload['serviceId']) || payload['enabled'] is! bool) {
      throw ArgumentError('Service ON/OFF command अमान्य है।');
    }
    await PlatformCatalogueService.instance.updateService(payload['serviceId'] as String, enabled: payload['enabled'] as bool);
    final check = await PlatformCatalogueService.instance.getService(payload['serviceId'] as String);
    if (check.enabled != payload['enabled']) throw StateError('Service स्थिति सत्यापित नहीं हुई।');
    return ['सेवा ${check.name} ${check.enabled ? 'चालू' : 'बंद'} और सत्यापित'];
  }

  Future<List<String>> _updateService(Map<String, dynamic> payload) async {
    if (payload.keys.any((k) => !{'type','serviceId','name','iconCodePoint'}.contains(k)) ||
        !_serviceIds.contains(payload['serviceId']) || payload.length < 3) throw ArgumentError('Service बदलाव command अमान्य है।');
    final name = payload['name'];
    final icon = payload['iconCodePoint'];
    if (name != null && (name is! String || name.trim().isEmpty || name.length > 80)) throw ArgumentError('Service नाम अमान्य है।');
    if (icon != null && (icon is! int || icon <= 0)) throw ArgumentError('Service iconCodePoint अमान्य है।');
    await PlatformCatalogueService.instance.updateService(payload['serviceId'] as String,
      name: name as String?, iconCodePoint: icon as int?);
    final check = await PlatformCatalogueService.instance.getService(payload['serviceId'] as String);
    if ((name != null && check.name != name) || (icon != null && check.iconCodePoint != icon)) throw StateError('Service बदलाव सत्यापित नहीं हुआ।');
    return ['Service ${check.id} का नाम/आइकॉन बदलकर सत्यापित'];
  }

  Future<List<String>> _setSubserviceEnabled(Map<String, dynamic> payload) async {
    if (payload.keys.any((k) => !{'type','serviceId','subserviceId','enabled'}.contains(k)) ||
        !_serviceIds.contains(payload['serviceId']) || payload['subserviceId'] is! String || payload['enabled'] is! bool) {
      throw ArgumentError('Subservice ON/OFF command अमान्य है।');
    }
    await PlatformCatalogueService.instance.updateSubservice(payload['serviceId'] as String, payload['subserviceId'] as String, enabled: payload['enabled'] as bool);
    final check = await PlatformCatalogueService.instance.getService(payload['serviceId'] as String);
    final sub = check.subservices.where((s) => s.id == payload['subserviceId']).toList();
    if (sub.length != 1 || sub.single.enabled != payload['enabled']) throw StateError('Subservice स्थिति सत्यापित नहीं हुई।');
    return ['उप-सेवा ${sub.single.name} ${sub.single.enabled ? 'चालू' : 'बंद'} और सत्यापित'];
  }

  Future<List<String>> _updateSubservice(Map<String, dynamic> payload) async {
    if (payload.keys.any((k) => !{'type','serviceId','subserviceId','name'}.contains(k)) ||
        !_serviceIds.contains(payload['serviceId']) || payload['subserviceId'] is! String ||
        payload['name'] is! String || (payload['name'] as String).trim().isEmpty || (payload['name'] as String).length > 100) {
      throw ArgumentError('Subservice rename command अमान्य है।');
    }
    await PlatformCatalogueService.instance.updateSubservice(payload['serviceId'] as String, payload['subserviceId'] as String, name: (payload['name'] as String).trim());
    return ['उप-सेवा नाम बदला और सेव किया'];
  }

  Future<List<String>> _addSubservice(Map<String, dynamic> payload) async {
    if (payload.keys.any((k) => !{'type','serviceId','name'}.contains(k)) ||
        !_serviceIds.contains(payload['serviceId']) || payload['name'] is! String) throw ArgumentError('नई उप-सेवा command अमान्य है।');
    final id = await PlatformCatalogueService.instance.addSubservice(payload['serviceId'] as String, payload['name'] as String);
    return ['नई उप-सेवा ID $id जोड़कर सत्यापित'];
  }

  Future<List<String>> _setLocationServiceAvailability(Map<String, dynamic> payload) async {
    if (payload.keys.any((k) => !{'type','serviceId','countryCode','countryName','city','enabled'}.contains(k)) ||
        !_serviceIds.contains(payload['serviceId']) || payload['countryCode'] is! String ||
        payload['countryName'] is! String || payload['city'] is! String || payload['enabled'] is! bool) {
      throw ArgumentError('देश/शहर सेवा availability command अमान्य है।');
    }
    await PlatformCatalogueService.instance.saveLocationAvailability(
      countryCode: payload['countryCode'] as String, countryName: payload['countryName'] as String,
      city: payload['city'] as String, serviceId: payload['serviceId'] as String, enabled: payload['enabled'] as bool,
    );
    return ['${payload['serviceId']} की ${payload['countryName']} · ${payload['city']} उपलब्धता सेव और सत्यापित'];
  }

  Future<List<String>> _updateProductCategory(Map<String, dynamic> payload) async {
    if (payload.keys.any((k) => !{'type','categoryId','name','iconCodePoint','enabled'}.contains(k)) ||
        payload['categoryId'] is! String || payload.length < 3) throw ArgumentError('Category बदलाव command अमान्य है।');
    final current = await ProductCategoryCatalogService.instance.getCategory(payload['categoryId'] as String);
    final name = payload['name'];
    final icon = payload['iconCodePoint'];
    final enabled = payload['enabled'];
    if (name != null && (name is! String || name.trim().isEmpty || name.length > 80)) throw ArgumentError('Category नाम अमान्य है।');
    if (icon != null && (icon is! int || icon <= 0)) throw ArgumentError('Category icon अमान्य है।');
    if (enabled != null && enabled is! bool) throw ArgumentError('Category चालू/बंद मान अमान्य है।');
    await ProductCategoryCatalogService.instance.save(ProductCategory(
      id: current.id, name: (name as String?)?.trim() ?? current.name,
      iconCodePoint: icon as int? ?? current.iconCodePoint,
      sortOrder: current.sortOrder, enabled: enabled as bool? ?? current.enabled,
    ));
    return ['Food Category ${current.id} का बदलाव सेव और सत्यापित'];
  }

  Future<List<String>> _addProductCategory(Map<String, dynamic> payload) async {
    if (payload.keys.any((k) => !{'type','name'}.contains(k)) || payload['name'] is! String) throw ArgumentError('नई Category command अमान्य है।');
    await ProductCategoryCatalogService.instance.add(payload['name'] as String);
    return ['नई Food Category जोड़कर सत्यापित'];
  }

  Future<List<String>> _setTopicEnabled(Map<String, dynamic> payload) async {
    if (payload.keys.any((k) => !{'type','topicId','enabled'}.contains(k)) || payload['topicId'] is! String || payload['enabled'] is! bool ||
        !dailyServiceCatalogue.any((topic) => topic.id == payload['topicId'])) throw ArgumentError('Topic ON/OFF command अमान्य है।');
    await DailyTopicCatalogService.instance.setEnabled(payload['topicId'] as String, payload['enabled'] as bool);
    return ['विषय ${payload['topicId']} ${payload['enabled'] == true ? 'चालू' : 'बंद'} और सत्यापित'];
  }

  Future<List<String>> _updateTopicContent(Map<String, dynamic> payload) async {
    if (payload.keys.any((k) => !{'type','topicId','content'}.contains(k)) || payload['topicId'] is! String ||
        payload['content'] is! String || !dailyServiceCatalogue.any((topic) => topic.id == payload['topicId'])) {
      throw ArgumentError('Topic सामग्री command अमान्य है।');
    }
    await DailyTopicCatalogService.instance.setContent(payload['topicId'] as String, payload['content'] as String);
    return ['विषय ${payload['topicId']} की सामग्री सेव और सत्यापित'];
  }

  Future<List<String>> _setPosterVisibility(Map<String, dynamic> payload) async {
    if (payload.keys.any((k) => !{'type','visible'}.contains(k)) || payload['visible'] is! bool) throw ArgumentError('Poster visibility command अमान्य है।');
    final ref = _db.doc('publishedPosters/current');
    final current = await ref.get();
    if (!current.exists) throw StateError('कोई प्रकाशित Poster मौजूद नहीं है।');
    await ref.update({'active': payload['visible'], 'updatedAt': FieldValue.serverTimestamp()});
    final check = await ref.get();
    if (check.data()?['active'] != payload['visible']) throw StateError('Poster visibility सत्यापित नहीं हुई।');
    return ['प्रकाशित Poster ${payload['visible'] == true ? 'दिखेगा' : 'छिपेगा'} और सत्यापित'];
  }

  Future<List<String>> _setGovernmentSchemeVisibility(Map<String, dynamic> payload) async {
    if (payload.keys.any((k) => !{'type','schemeId','visible'}.contains(k)) || payload['schemeId'] is! String || payload['visible'] is! bool) {
      throw ArgumentError('Scheme visibility command अमान्य है।');
    }
    final ref = _db.collection('governmentSchemes').doc(payload['schemeId'] as String);
    if (!(await ref.get()).exists) throw StateError('सरकारी स्कीम ID नहीं मिली।');
    await ref.update({'status': payload['visible'] == true ? 'approved' : 'hidden', 'updatedAt': FieldValue.serverTimestamp()});
    final check = await ref.get();
    if (check.data()?['status'] != (payload['visible'] == true ? 'approved' : 'hidden')) throw StateError('Scheme visibility सत्यापित नहीं हुई।');
    return ['सरकारी स्कीम ${payload['visible'] == true ? 'दिखेगी' : 'छिपेगी'} और सत्यापित'];
  }

  Future<List<String>> _updateGovernmentScheme(Map<String, dynamic> payload) async {
    const allowed = {'type','schemeId','title','summary','description','sourceUrl','deadline','status'};
    if (payload.keys.any((k) => !allowed.contains(k)) || payload['schemeId'] is! String || payload.length < 3) throw ArgumentError('Scheme edit command अमान्य है।');
    final ref = _db.collection('governmentSchemes').doc(payload['schemeId'] as String);
    if (!(await ref.get()).exists) throw StateError('सरकारी स्कीम ID नहीं मिली।');
    final changes = <String,dynamic>{};
    for (final key in ['title','summary','description','sourceUrl']) {
      if (!payload.containsKey(key)) continue;
      final value = payload[key];
      final max = key == 'title' ? 150 : key == 'sourceUrl' ? 1000 : 4000;
      if (value is! String || value.trim().isEmpty || value.length > max) throw ArgumentError('Scheme $key अमान्य है।');
      changes[key] = value.trim();
    }
    if (payload.containsKey('status')) {
      if (!{'approved','hidden','draft'}.contains(payload['status'])) throw ArgumentError('Scheme status अमान्य है।');
      changes['status'] = payload['status'];
    }
    if (payload.containsKey('deadline')) {
      final value = payload['deadline'];
      if (value is! String || value.length > 40) throw ArgumentError('Scheme deadline अमान्य है।');
      changes['deadline'] = value;
    }
    if (changes.isEmpty) throw ArgumentError('Scheme में कोई बदलाव नहीं दिया गया।');
    changes['updatedAt'] = FieldValue.serverTimestamp();
    await ref.update(changes);
    final check = await ref.get();
    if (check.data() == null || changes.entries.any((e) => e.key != 'updatedAt' && check.data()![e.key] != e.value)) throw StateError('Scheme बदलाव दोबारा पढ़कर सत्यापित नहीं हुआ।');
    return ['सरकारी स्कीम ${payload['schemeId']} बदलाव सेव और सत्यापित'];
  }

  Future<List<String>> _queueGovernmentResearch(Map<String, dynamic> payload) async {
    if (payload.keys.any((key) => !{'type', 'requestType'}.contains(key))) {
      throw ArgumentError('Research request में अज्ञात field मिला।');
    }
    final requestType = payload['requestType'];
    if (requestType != 'jobs' && requestType != 'schemes') {
      throw ArgumentError('नौकरी या योजना request type अमान्य है।');
    }
    final user = FirebaseAuth.instance.currentUser!;
    final ref = await _db.collection('governmentSchemeRequests').add({
      'requestedBy': user.uid,
      'status': 'queued',
      'createdAt': FieldValue.serverTimestamp(),
      'scope': ['central', 'punjab'],
      'domains': ['pib.gov.in', 'india.gov.in', 'upsc.gov.in', 'ibps.in'],
      'requestedTypes': requestType == 'jobs' ? ['job'] : ['scheme'],
      'requestSource': 'Smart Draft Box Admin Accept',
    });
    final check = await ref.get();
    if (check.data()?['requestedBy'] != user.uid || check.data()?['status'] != 'queued') {
      throw StateError('Research request queue में दोबारा पढ़कर सत्यापित नहीं हुई।');
    }
    return [requestType == 'jobs'
        ? 'नौकरी स्रोत खोजने की request queue में दर्ज और सत्यापित हुई'
        : 'सरकारी योजना स्रोत खोजने की request queue में दर्ज और सत्यापित हुई'];
  }

  Future<List<String>> _runMatching(Map<String, dynamic> payload) async {
    if (payload.keys.any((key) => !{'type', 'matchingType'}.contains(key))) {
      throw ArgumentError('Matching request में अज्ञात field मिला।');
    }
    final matchingType = payload['matchingType'];
    if (matchingType != 'marriage' && matchingType != 'vehicle') {
      throw ArgumentError('Matching प्रकार अमान्य है।');
    }
    final count = matchingType == 'marriage'
        ? await GeminiMatchingService.instance.runBatch()
        : await GeminiMatchingService.instance.runProviderBatch();
    return [matchingType == 'marriage'
        ? 'विवाह के $count matching प्रस्ताव तैयार हुए; confirm नहीं किए गए'
        : 'गाड़ी/यात्रा के $count provider प्रस्ताव तैयार हुए; booking confirm नहीं हुई'];
  }

  Future<List<String>> _updateProduct(Map<String, dynamic> payload) async {
    final id = (payload['productId'] ?? '').toString().trim();
    if (!id.startsWith('SKJ-PRD-')) throw ArgumentError('उत्पाद की यूनिक ID अमान्य है।');
    final products = await ProductCloudStore.instance.getProductsForAdmin();
    final matches = products.where((p) => p['id'] == id).toList();
    if (matches.length != 1) throw StateError('उत्पाद मौजूदा कैटलॉग में एक बार नहीं मिला।');
    const mutable = ['price', 'available', 'name', 'description', 'categoryId', 'discountPercent'];
    const allowed = {'type', 'productId', ...mutable};
    if (payload.keys.any((key) => !allowed.contains(key))) throw ArgumentError('अनुमति से बाहर product field मिला।');
    final changes = <String, dynamic>{};
    for (final field in mutable) {
      if (!payload.containsKey(field)) continue;
      final value = payload[field];
      switch (field) {
        case 'price':
          if (value is! num || !value.isFinite || value <= 0 || value > 1000000) throw ArgumentError('कीमत अमान्य है।');
          changes[field] = value.toDouble();
          break;
        case 'discountPercent':
          if (value is! num || value < 0 || value > 100 || value != value.round()) throw ArgumentError('Discount 0 से 100 के बीच पूर्णांक होना चाहिए।');
          changes[field] = value.toInt();
          break;
        case 'available':
          if (value is! bool) throw ArgumentError('उपलब्धता का मान अमान्य है।');
          changes[field] = value;
          break;
        default:
          final max = field == 'description' ? 500 : 150;
          if (value is! String || value.trim().isEmpty || value.trim().length > max) throw ArgumentError(field + ' विवरण अमान्य है।');
          if (field == 'categoryId') await ProductCategoryCatalogService.instance.getCategory(value.trim());
          changes[field] = value.trim();
      }
    }
    if (changes.isEmpty) throw ArgumentError('कोई अनुमत product बदलाव नहीं दिया गया।');
    changes['updatedAt'] = FieldValue.serverTimestamp();
    await _db.collection('products').doc(id).update(changes);
    final verified = await ProductCloudStore.instance.getProductsForAdmin();
    final updated = verified.where((p) => p['id'] == id).toList();
    if (updated.length != 1 || changes.entries.any((e) => e.key != 'updatedAt' && updated.single[e.key] != e.value)) {
      throw StateError('उत्पाद बदलाव Firestore से दोबारा पढ़कर सत्यापित नहीं हुआ।');
    }
    return ['उत्पाद ' + id + ' के ' + changes.keys.where((k) => k != 'updatedAt').join(', ') + ' बदलाव सत्यापित'];
  }

  Future<List<String>> _setCategoryVisibility(Map<String, dynamic> payload) async {
    if (payload.keys.any((k) => !{'type','categoryId','visible'}.contains(k))) throw ArgumentError('अज्ञात category setting field।');
    final id = payload['categoryId'];
    final visible = payload['visible'];
    if (id is! String || visible is! bool) throw ArgumentError('Category या visibility मान अमान्य है।');
    final category = await ProductCategoryCatalogService.instance.getCategory(id);
    await ProductCategoryCatalogService.instance.setEnabled(category, visible);
    final check = await ProductCategoryCatalogService.instance.getCategory(id);
    if (check.enabled != visible) throw StateError('Category visibility दोबारा पढ़कर सत्यापित नहीं हुई।');
    return ['Category ' + id + (visible ? ' ग्राहक स्क्रीन पर दिखेगी' : ' ग्राहक स्क्रीन पर छिपेगी') + '; सर्वर सेटिंग सत्यापित'];
  }

  Future<List<String>> _updateGlobalSettings(Map<String, dynamic> payload) async {
    const allowedFields = {
      'title','message','phone','whatsapp','email','website','facebook','instagram',
      'youtube','telegram','other','showPhone','showWhatsapp','showEmail',
      'showWebsite','showFacebook','showInstagram','showYoutube','showTelegram','showOther',
    };
    if (payload.keys.any((k) => k != 'type' && !allowedFields.contains(k)) || payload.keys.length <= 1) {
      throw ArgumentError('Global setting में केवल अनुमत contact fields बदल सकते हैं।');
    }
    final ref = _db.doc('contactSettings/current');
    final snap = await ref.get();
    final data = <String, dynamic>{
      'title': 'हमसे संपर्क करें', 'message': 'हम आपकी सहायता के लिए उपलब्ध हैं।',
      'phone': '', 'whatsapp': '', 'email': '', 'website': '', 'facebook': '',
      'instagram': '', 'youtube': '', 'telegram': '', 'other': '',
      'showPhone': true, 'showWhatsapp': true, 'showEmail': true,
      'showWebsite': false, 'showFacebook': false, 'showInstagram': false,
      'showYoutube': false, 'showTelegram': false, 'showOther': false,
      ...?snap.data(),
    };
    for (final entry in payload.entries) {
      if (entry.key == 'type') continue;
      final value = entry.value;
      if (entry.key.startsWith('show')) {
        if (value is! bool) throw ArgumentError(entry.key + ' true/false होना चाहिए।');
      } else {
        final max = entry.key == 'message' ? 500 : (entry.key == 'title' ? 100 : 500);
        if (value is! String || value.length > max) throw ArgumentError(entry.key + ' का मान अमान्य है।');
      }
      data[entry.key] = value;
    }
    data['updatedAt'] = FieldValue.serverTimestamp();
    await ref.set(data);
    final check = await ref.get();
    final saved = check.data();
    if (saved == null || payload.entries.any((e) => e.key != 'type' && saved[e.key] != e.value)) {
      throw StateError('Global settings दोबारा पढ़कर सत्यापित नहीं हुईं।');
    }
    return ['केंद्रीय ग्राहक संपर्क/दिखावट सेटिंग Firestore में सत्यापित'];
  }

  Future<List<String>> _publishPoster(Map<String, dynamic> payload) async {
    const allowed = {'type','title','headline','message','theme'};
    if (payload.keys.any((k) => !allowed.contains(k))) throw ArgumentError('Poster में अज्ञात field मिला।');
    String readText(String key, int max) {
      final value = payload[key];
      if (value is! String || value.trim().isEmpty || value.trim().length > max) throw ArgumentError('Poster का ' + key + ' अमान्य है।');
      return value.trim();
    }
    final title = readText('title', 100);
    final headline = readText('headline', 120);
    final message = readText('message', 250);
    final theme = payload['theme'];
    if (theme is! String || !{'food','temple','festival','service'}.contains(theme)) throw ArgumentError('Poster theme अमान्य है।');
    final path = await PosterDraftService.createPoster(title: title, headline: headline, message: message, theme: theme);
    final bytes = await File(path).readAsBytes();
    if (bytes.length > 500000) throw StateError('तैयार Poster Firestore की सुरक्षित सीमा से बड़ा है; प्रकाशित नहीं हुआ।');
    final encoded = base64Encode(bytes);
    final ref = _db.doc('publishedPosters/current');
    await ref.set({'title': title, 'imageBase64': encoded, 'active': true, 'updatedAt': FieldValue.serverTimestamp()});
    final check = await ref.get();
    final saved = check.data();
    if (saved == null || saved['active'] != true || saved['title'] != title || saved['imageBase64'] != encoded) {
      throw StateError('Poster दोबारा पढ़कर सत्यापित नहीं हो सका।');
    }
    return ['Poster "' + title + '" ग्राहक ऐप पर प्रकाशित और सत्यापित'];
  }
}
).hasMatch(taskBranch))) {
      throw ArgumentError('Task branch केवल सुरक्षित non-main branch हो सकती है।');
    }
    final safeInstruction = payload['agentSafeInstruction'];
    if (safeInstruction != null && (safeInstruction is! String || safeInstruction.length > 2000 ||
        RegExp(r'customer|admin profile|manual.?setting|registry record|email|phone|date of birth|\\bpin\\b|payment|secret|token', caseSensitive: false).hasMatch(safeInstruction))) {
      throw ArgumentError('Agent निर्देश में निजी जानकारी या असुरक्षित शब्द हैं; Agent निर्देश सेव नहीं हुआ।');
    }
    final taskId = taskIdValue;
    final ref = _db.collection('adminWorkRegistry').doc(taskId);
    await _db.runTransaction((transaction) async {
      final current = await transaction.get(ref);
      if (current.exists) return;
      transaction.set(ref, {
        'taskId': taskId,
        'title': titleValue.trim(),
        'details': (payload['details'] as String?) ?? '',
        'owner': ownerValue,
        'reason': (payload['reason'] as String?) ?? '',
        'sourcePaths': List<String>.from(sourcePathsValue),
        'priority': (payload['priority'] as String?) ?? 'normal',
        'permissionRequired': (payload['permissionRequired'] as bool?) ?? false,
        if (safeInstruction is String && safeInstruction.trim().isNotEmpty) 'agentSafeInstruction': safeInstruction.trim(),
        'risk': (payload['risk'] as String?) ?? '',
        'auditSource': (payload['auditSource'] as String?) ?? '',
        'auditDate': (payload['auditDate'] as String?) ?? '',
        'auditModel': (payload['auditModel'] as String?) ?? '',
        'auditIdentity': (payload['auditIdentity'] as String?) ?? '',
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
    return ['Work Registry कार्य $taskId Draft Accept से सेव/पहले से मौजूद और सत्यापित'];
  }


  Future<List<String>> _recordBuildFailure(Map<String, dynamic> payload) async {
    const allowed = {'type','taskId','runId','runNumber','file','error','logEvidence','attempts','blocker','solution'};
    if (payload.keys.any((key) => !allowed.contains(key)) ||
        payload['taskId'] is! String || payload['taskId'].toString().isEmpty) {
      throw ArgumentError('Build failure evidence Draft अमान्य है।');
    }
    String requiredText(String key, int max) {
      final value = payload[key];
      if (value is! String || value.trim().isEmpty || value.length > max) {
        throw ArgumentError('Build failure field $key अमान्य है।');
      }
      return value.trim();
    }
    String clipped(String value, int max) => value.length > max ? value.substring(0, max) : value;
    final taskId = payload['taskId'] as String;
    final file = requiredText('file', 300);
    final error = requiredText('error', 1000);
    final logEvidence = requiredText('logEvidence', 1000);
    final tried = requiredText('attempts', 800);
    final blocker = requiredText('blocker', 800);
    final solution = requiredText('solution', 1000);
    final runNumber = requiredText('runNumber', 30);
    final runId = requiredText('runId', 40);
    final controlRef = _db.collection('adminWorkRegistryControl').doc('current');
    final taskRef = _db.collection('adminWorkRegistry').doc(taskId);
    await _db.runTransaction((transaction) async {
      final control = await transaction.get(controlRef);
      final task = await transaction.get(taskRef);
      if (!task.exists) throw StateError('उसी Master Work List Task की फाइल नहीं मिली।');
      final active = Map<String, dynamic>.from(control.data()?['activeTaskIds'] as Map? ?? {});
      if (!active.values.any((value) => value == taskId)) {
        throw StateError('यह Task अब वैश्विक Lock में सक्रिय नहीं है; किसी दूसरे Task पर failure लागू नहीं किया गया।');
      }
      final d = task.data()!;
      final attempts = List<Map<String, dynamic>>.from(
        (d['attempts'] as List? ?? []).whereType<Map>().map((e) => Map<String, dynamic>.from(e)),
      );
      if (attempts.length >= 30) throw StateError('Task attempt सीमा पूरी है; इतिहास overwrite नहीं किया गया।');
      attempts.add({
        'action': 'Build failure — Draft Box evidence accepted',
        'reason': error,
        'tried': tried,
        'logEvidence': logEvidence,
        'file': file,
        'runNumber': runNumber,
        'runId': runId,
        'date': DateTime.now().toIso8601String(),
      });
      final history = List<Map<String, dynamic>>.from(
        (d['fileHistory'] as List? ?? []).whereType<Map>().map((e) => Map<String, dynamic>.from(e)),
      );
      history.add({
        'action': 'Build failure evidence recorded',
        'at': Timestamp.now(),
        'by': FirebaseAuth.instance.currentUser?.uid ?? 'Admin',
        'reason': error,
        'जुड़ी जानकारी': 'Run #$runNumber • $file • $solution',
      });
      active.removeWhere((key, value) => value == taskId);
      transaction.update(taskRef, {
        'status': 'blocked',
        'fileOpen': false,
        'reason': clipped('Build #$runNumber: $error • रुकावट: $blocker • समाधान: $solution', 2000),
        'evidence': clipped('Run #$runNumber • $logEvidence', 3000),
        'attempts': attempts,
        'fileHistory': history,
        'firstBlockedAt': d['firstBlockedAt'] ?? FieldValue.serverTimestamp(),
        'lastTriedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      transaction.set(controlRef, {
        'activeTaskIds': active,
        'activeTaskId': FieldValue.delete(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    });
    return ['Build #$runNumber का असली Log प्रमाण उसी Task में दर्ज; Task सुरक्षित रूप से blocked और global lock release हुआ।'];
  }

  static const _serviceIds = <String>{
    'swad_ka_jadu',
    'ghar_seva',
    'sanskar_seva',
    'vivah_sangam',
    'daawat',
    'haridwar_yatra',
    'rozgar_sangam',
  };

  Future<List<String>> _setServiceEnabled(Map<String, dynamic> payload) async {
    if (payload.keys.any((k) => !{'type','serviceId','enabled'}.contains(k)) ||
        !_serviceIds.contains(payload['serviceId']) || payload['enabled'] is! bool) {
      throw ArgumentError('Service ON/OFF command अमान्य है।');
    }
    await PlatformCatalogueService.instance.updateService(payload['serviceId'] as String, enabled: payload['enabled'] as bool);
    final check = await PlatformCatalogueService.instance.getService(payload['serviceId'] as String);
    if (check.enabled != payload['enabled']) throw StateError('Service स्थिति सत्यापित नहीं हुई।');
    return ['सेवा ${check.name} ${check.enabled ? 'चालू' : 'बंद'} और सत्यापित'];
  }

  Future<List<String>> _updateService(Map<String, dynamic> payload) async {
    if (payload.keys.any((k) => !{'type','serviceId','name','iconCodePoint'}.contains(k)) ||
        !_serviceIds.contains(payload['serviceId']) || payload.length < 3) throw ArgumentError('Service बदलाव command अमान्य है।');
    final name = payload['name'];
    final icon = payload['iconCodePoint'];
    if (name != null && (name is! String || name.trim().isEmpty || name.length > 80)) throw ArgumentError('Service नाम अमान्य है।');
    if (icon != null && (icon is! int || icon <= 0)) throw ArgumentError('Service iconCodePoint अमान्य है।');
    await PlatformCatalogueService.instance.updateService(payload['serviceId'] as String,
      name: name as String?, iconCodePoint: icon as int?);
    final check = await PlatformCatalogueService.instance.getService(payload['serviceId'] as String);
    if ((name != null && check.name != name) || (icon != null && check.iconCodePoint != icon)) throw StateError('Service बदलाव सत्यापित नहीं हुआ।');
    return ['Service ${check.id} का नाम/आइकॉन बदलकर सत्यापित'];
  }

  Future<List<String>> _setSubserviceEnabled(Map<String, dynamic> payload) async {
    if (payload.keys.any((k) => !{'type','serviceId','subserviceId','enabled'}.contains(k)) ||
        !_serviceIds.contains(payload['serviceId']) || payload['subserviceId'] is! String || payload['enabled'] is! bool) {
      throw ArgumentError('Subservice ON/OFF command अमान्य है।');
    }
    await PlatformCatalogueService.instance.updateSubservice(payload['serviceId'] as String, payload['subserviceId'] as String, enabled: payload['enabled'] as bool);
    final check = await PlatformCatalogueService.instance.getService(payload['serviceId'] as String);
    final sub = check.subservices.where((s) => s.id == payload['subserviceId']).toList();
    if (sub.length != 1 || sub.single.enabled != payload['enabled']) throw StateError('Subservice स्थिति सत्यापित नहीं हुई।');
    return ['उप-सेवा ${sub.single.name} ${sub.single.enabled ? 'चालू' : 'बंद'} और सत्यापित'];
  }

  Future<List<String>> _updateSubservice(Map<String, dynamic> payload) async {
    if (payload.keys.any((k) => !{'type','serviceId','subserviceId','name'}.contains(k)) ||
        !_serviceIds.contains(payload['serviceId']) || payload['subserviceId'] is! String ||
        payload['name'] is! String || (payload['name'] as String).trim().isEmpty || (payload['name'] as String).length > 100) {
      throw ArgumentError('Subservice rename command अमान्य है।');
    }
    await PlatformCatalogueService.instance.updateSubservice(payload['serviceId'] as String, payload['subserviceId'] as String, name: (payload['name'] as String).trim());
    return ['उप-सेवा नाम बदला और सेव किया'];
  }

  Future<List<String>> _addSubservice(Map<String, dynamic> payload) async {
    if (payload.keys.any((k) => !{'type','serviceId','name'}.contains(k)) ||
        !_serviceIds.contains(payload['serviceId']) || payload['name'] is! String) throw ArgumentError('नई उप-सेवा command अमान्य है।');
    final id = await PlatformCatalogueService.instance.addSubservice(payload['serviceId'] as String, payload['name'] as String);
    return ['नई उप-सेवा ID $id जोड़कर सत्यापित'];
  }

  Future<List<String>> _setLocationServiceAvailability(Map<String, dynamic> payload) async {
    if (payload.keys.any((k) => !{'type','serviceId','countryCode','countryName','city','enabled'}.contains(k)) ||
        !_serviceIds.contains(payload['serviceId']) || payload['countryCode'] is! String ||
        payload['countryName'] is! String || payload['city'] is! String || payload['enabled'] is! bool) {
      throw ArgumentError('देश/शहर सेवा availability command अमान्य है।');
    }
    await PlatformCatalogueService.instance.saveLocationAvailability(
      countryCode: payload['countryCode'] as String, countryName: payload['countryName'] as String,
      city: payload['city'] as String, serviceId: payload['serviceId'] as String, enabled: payload['enabled'] as bool,
    );
    return ['${payload['serviceId']} की ${payload['countryName']} · ${payload['city']} उपलब्धता सेव और सत्यापित'];
  }

  Future<List<String>> _updateProductCategory(Map<String, dynamic> payload) async {
    if (payload.keys.any((k) => !{'type','categoryId','name','iconCodePoint','enabled'}.contains(k)) ||
        payload['categoryId'] is! String || payload.length < 3) throw ArgumentError('Category बदलाव command अमान्य है।');
    final current = await ProductCategoryCatalogService.instance.getCategory(payload['categoryId'] as String);
    final name = payload['name'];
    final icon = payload['iconCodePoint'];
    final enabled = payload['enabled'];
    if (name != null && (name is! String || name.trim().isEmpty || name.length > 80)) throw ArgumentError('Category नाम अमान्य है।');
    if (icon != null && (icon is! int || icon <= 0)) throw ArgumentError('Category icon अमान्य है।');
    if (enabled != null && enabled is! bool) throw ArgumentError('Category चालू/बंद मान अमान्य है।');
    await ProductCategoryCatalogService.instance.save(ProductCategory(
      id: current.id, name: (name as String?)?.trim() ?? current.name,
      iconCodePoint: icon as int? ?? current.iconCodePoint,
      sortOrder: current.sortOrder, enabled: enabled as bool? ?? current.enabled,
    ));
    return ['Food Category ${current.id} का बदलाव सेव और सत्यापित'];
  }

  Future<List<String>> _addProductCategory(Map<String, dynamic> payload) async {
    if (payload.keys.any((k) => !{'type','name'}.contains(k)) || payload['name'] is! String) throw ArgumentError('नई Category command अमान्य है।');
    await ProductCategoryCatalogService.instance.add(payload['name'] as String);
    return ['नई Food Category जोड़कर सत्यापित'];
  }

  Future<List<String>> _setTopicEnabled(Map<String, dynamic> payload) async {
    if (payload.keys.any((k) => !{'type','topicId','enabled'}.contains(k)) || payload['topicId'] is! String || payload['enabled'] is! bool ||
        !dailyServiceCatalogue.any((topic) => topic.id == payload['topicId'])) throw ArgumentError('Topic ON/OFF command अमान्य है।');
    await DailyTopicCatalogService.instance.setEnabled(payload['topicId'] as String, payload['enabled'] as bool);
    return ['विषय ${payload['topicId']} ${payload['enabled'] == true ? 'चालू' : 'बंद'} और सत्यापित'];
  }

  Future<List<String>> _updateTopicContent(Map<String, dynamic> payload) async {
    if (payload.keys.any((k) => !{'type','topicId','content'}.contains(k)) || payload['topicId'] is! String ||
        payload['content'] is! String || !dailyServiceCatalogue.any((topic) => topic.id == payload['topicId'])) {
      throw ArgumentError('Topic सामग्री command अमान्य है।');
    }
    await DailyTopicCatalogService.instance.setContent(payload['topicId'] as String, payload['content'] as String);
    return ['विषय ${payload['topicId']} की सामग्री सेव और सत्यापित'];
  }

  Future<List<String>> _setPosterVisibility(Map<String, dynamic> payload) async {
    if (payload.keys.any((k) => !{'type','visible'}.contains(k)) || payload['visible'] is! bool) throw ArgumentError('Poster visibility command अमान्य है।');
    final ref = _db.doc('publishedPosters/current');
    final current = await ref.get();
    if (!current.exists) throw StateError('कोई प्रकाशित Poster मौजूद नहीं है।');
    await ref.update({'active': payload['visible'], 'updatedAt': FieldValue.serverTimestamp()});
    final check = await ref.get();
    if (check.data()?['active'] != payload['visible']) throw StateError('Poster visibility सत्यापित नहीं हुई।');
    return ['प्रकाशित Poster ${payload['visible'] == true ? 'दिखेगा' : 'छिपेगा'} और सत्यापित'];
  }

  Future<List<String>> _setGovernmentSchemeVisibility(Map<String, dynamic> payload) async {
    if (payload.keys.any((k) => !{'type','schemeId','visible'}.contains(k)) || payload['schemeId'] is! String || payload['visible'] is! bool) {
      throw ArgumentError('Scheme visibility command अमान्य है।');
    }
    final ref = _db.collection('governmentSchemes').doc(payload['schemeId'] as String);
    if (!(await ref.get()).exists) throw StateError('सरकारी स्कीम ID नहीं मिली।');
    await ref.update({'status': payload['visible'] == true ? 'approved' : 'hidden', 'updatedAt': FieldValue.serverTimestamp()});
    final check = await ref.get();
    if (check.data()?['status'] != (payload['visible'] == true ? 'approved' : 'hidden')) throw StateError('Scheme visibility सत्यापित नहीं हुई।');
    return ['सरकारी स्कीम ${payload['visible'] == true ? 'दिखेगी' : 'छिपेगी'} और सत्यापित'];
  }

  Future<List<String>> _updateGovernmentScheme(Map<String, dynamic> payload) async {
    const allowed = {'type','schemeId','title','summary','description','sourceUrl','deadline','status'};
    if (payload.keys.any((k) => !allowed.contains(k)) || payload['schemeId'] is! String || payload.length < 3) throw ArgumentError('Scheme edit command अमान्य है।');
    final ref = _db.collection('governmentSchemes').doc(payload['schemeId'] as String);
    if (!(await ref.get()).exists) throw StateError('सरकारी स्कीम ID नहीं मिली।');
    final changes = <String,dynamic>{};
    for (final key in ['title','summary','description','sourceUrl']) {
      if (!payload.containsKey(key)) continue;
      final value = payload[key];
      final max = key == 'title' ? 150 : key == 'sourceUrl' ? 1000 : 4000;
      if (value is! String || value.trim().isEmpty || value.length > max) throw ArgumentError('Scheme $key अमान्य है।');
      changes[key] = value.trim();
    }
    if (payload.containsKey('status')) {
      if (!{'approved','hidden','draft'}.contains(payload['status'])) throw ArgumentError('Scheme status अमान्य है।');
      changes['status'] = payload['status'];
    }
    if (payload.containsKey('deadline')) {
      final value = payload['deadline'];
      if (value is! String || value.length > 40) throw ArgumentError('Scheme deadline अमान्य है।');
      changes['deadline'] = value;
    }
    if (changes.isEmpty) throw ArgumentError('Scheme में कोई बदलाव नहीं दिया गया।');
    changes['updatedAt'] = FieldValue.serverTimestamp();
    await ref.update(changes);
    final check = await ref.get();
    if (check.data() == null || changes.entries.any((e) => e.key != 'updatedAt' && check.data()![e.key] != e.value)) throw StateError('Scheme बदलाव दोबारा पढ़कर सत्यापित नहीं हुआ।');
    return ['सरकारी स्कीम ${payload['schemeId']} बदलाव सेव और सत्यापित'];
  }

  Future<List<String>> _queueGovernmentResearch(Map<String, dynamic> payload) async {
    if (payload.keys.any((key) => !{'type', 'requestType'}.contains(key))) {
      throw ArgumentError('Research request में अज्ञात field मिला।');
    }
    final requestType = payload['requestType'];
    if (requestType != 'jobs' && requestType != 'schemes') {
      throw ArgumentError('नौकरी या योजना request type अमान्य है।');
    }
    final user = FirebaseAuth.instance.currentUser!;
    final ref = await _db.collection('governmentSchemeRequests').add({
      'requestedBy': user.uid,
      'status': 'queued',
      'createdAt': FieldValue.serverTimestamp(),
      'scope': ['central', 'punjab'],
      'domains': ['pib.gov.in', 'india.gov.in', 'upsc.gov.in', 'ibps.in'],
      'requestedTypes': requestType == 'jobs' ? ['job'] : ['scheme'],
      'requestSource': 'Smart Draft Box Admin Accept',
    });
    final check = await ref.get();
    if (check.data()?['requestedBy'] != user.uid || check.data()?['status'] != 'queued') {
      throw StateError('Research request queue में दोबारा पढ़कर सत्यापित नहीं हुई।');
    }
    return [requestType == 'jobs'
        ? 'नौकरी स्रोत खोजने की request queue में दर्ज और सत्यापित हुई'
        : 'सरकारी योजना स्रोत खोजने की request queue में दर्ज और सत्यापित हुई'];
  }

  Future<List<String>> _runMatching(Map<String, dynamic> payload) async {
    if (payload.keys.any((key) => !{'type', 'matchingType'}.contains(key))) {
      throw ArgumentError('Matching request में अज्ञात field मिला।');
    }
    final matchingType = payload['matchingType'];
    if (matchingType != 'marriage' && matchingType != 'vehicle') {
      throw ArgumentError('Matching प्रकार अमान्य है।');
    }
    final count = matchingType == 'marriage'
        ? await GeminiMatchingService.instance.runBatch()
        : await GeminiMatchingService.instance.runProviderBatch();
    return [matchingType == 'marriage'
        ? 'विवाह के $count matching प्रस्ताव तैयार हुए; confirm नहीं किए गए'
        : 'गाड़ी/यात्रा के $count provider प्रस्ताव तैयार हुए; booking confirm नहीं हुई'];
  }

  Future<List<String>> _updateProduct(Map<String, dynamic> payload) async {
    final id = (payload['productId'] ?? '').toString().trim();
    if (!id.startsWith('SKJ-PRD-')) throw ArgumentError('उत्पाद की यूनिक ID अमान्य है।');
    final products = await ProductCloudStore.instance.getProductsForAdmin();
    final matches = products.where((p) => p['id'] == id).toList();
    if (matches.length != 1) throw StateError('उत्पाद मौजूदा कैटलॉग में एक बार नहीं मिला।');
    const mutable = ['price', 'available', 'name', 'description', 'categoryId', 'discountPercent'];
    const allowed = {'type', 'productId', ...mutable};
    if (payload.keys.any((key) => !allowed.contains(key))) throw ArgumentError('अनुमति से बाहर product field मिला।');
    final changes = <String, dynamic>{};
    for (final field in mutable) {
      if (!payload.containsKey(field)) continue;
      final value = payload[field];
      switch (field) {
        case 'price':
          if (value is! num || !value.isFinite || value <= 0 || value > 1000000) throw ArgumentError('कीमत अमान्य है।');
          changes[field] = value.toDouble();
          break;
        case 'discountPercent':
          if (value is! num || value < 0 || value > 100 || value != value.round()) throw ArgumentError('Discount 0 से 100 के बीच पूर्णांक होना चाहिए।');
          changes[field] = value.toInt();
          break;
        case 'available':
          if (value is! bool) throw ArgumentError('उपलब्धता का मान अमान्य है।');
          changes[field] = value;
          break;
        default:
          final max = field == 'description' ? 500 : 150;
          if (value is! String || value.trim().isEmpty || value.trim().length > max) throw ArgumentError(field + ' विवरण अमान्य है।');
          if (field == 'categoryId') await ProductCategoryCatalogService.instance.getCategory(value.trim());
          changes[field] = value.trim();
      }
    }
    if (changes.isEmpty) throw ArgumentError('कोई अनुमत product बदलाव नहीं दिया गया।');
    changes['updatedAt'] = FieldValue.serverTimestamp();
    await _db.collection('products').doc(id).update(changes);
    final verified = await ProductCloudStore.instance.getProductsForAdmin();
    final updated = verified.where((p) => p['id'] == id).toList();
    if (updated.length != 1 || changes.entries.any((e) => e.key != 'updatedAt' && updated.single[e.key] != e.value)) {
      throw StateError('उत्पाद बदलाव Firestore से दोबारा पढ़कर सत्यापित नहीं हुआ।');
    }
    return ['उत्पाद ' + id + ' के ' + changes.keys.where((k) => k != 'updatedAt').join(', ') + ' बदलाव सत्यापित'];
  }

  Future<List<String>> _setCategoryVisibility(Map<String, dynamic> payload) async {
    if (payload.keys.any((k) => !{'type','categoryId','visible'}.contains(k))) throw ArgumentError('अज्ञात category setting field।');
    final id = payload['categoryId'];
    final visible = payload['visible'];
    if (id is! String || visible is! bool) throw ArgumentError('Category या visibility मान अमान्य है।');
    final category = await ProductCategoryCatalogService.instance.getCategory(id);
    await ProductCategoryCatalogService.instance.setEnabled(category, visible);
    final check = await ProductCategoryCatalogService.instance.getCategory(id);
    if (check.enabled != visible) throw StateError('Category visibility दोबारा पढ़कर सत्यापित नहीं हुई।');
    return ['Category ' + id + (visible ? ' ग्राहक स्क्रीन पर दिखेगी' : ' ग्राहक स्क्रीन पर छिपेगी') + '; सर्वर सेटिंग सत्यापित'];
  }

  Future<List<String>> _updateGlobalSettings(Map<String, dynamic> payload) async {
    const allowedFields = {
      'title','message','phone','whatsapp','email','website','facebook','instagram',
      'youtube','telegram','other','showPhone','showWhatsapp','showEmail',
      'showWebsite','showFacebook','showInstagram','showYoutube','showTelegram','showOther',
    };
    if (payload.keys.any((k) => k != 'type' && !allowedFields.contains(k)) || payload.keys.length <= 1) {
      throw ArgumentError('Global setting में केवल अनुमत contact fields बदल सकते हैं।');
    }
    final ref = _db.doc('contactSettings/current');
    final snap = await ref.get();
    final data = <String, dynamic>{
      'title': 'हमसे संपर्क करें', 'message': 'हम आपकी सहायता के लिए उपलब्ध हैं।',
      'phone': '', 'whatsapp': '', 'email': '', 'website': '', 'facebook': '',
      'instagram': '', 'youtube': '', 'telegram': '', 'other': '',
      'showPhone': true, 'showWhatsapp': true, 'showEmail': true,
      'showWebsite': false, 'showFacebook': false, 'showInstagram': false,
      'showYoutube': false, 'showTelegram': false, 'showOther': false,
      ...?snap.data(),
    };
    for (final entry in payload.entries) {
      if (entry.key == 'type') continue;
      final value = entry.value;
      if (entry.key.startsWith('show')) {
        if (value is! bool) throw ArgumentError(entry.key + ' true/false होना चाहिए।');
      } else {
        final max = entry.key == 'message' ? 500 : (entry.key == 'title' ? 100 : 500);
        if (value is! String || value.length > max) throw ArgumentError(entry.key + ' का मान अमान्य है।');
      }
      data[entry.key] = value;
    }
    data['updatedAt'] = FieldValue.serverTimestamp();
    await ref.set(data);
    final check = await ref.get();
    final saved = check.data();
    if (saved == null || payload.entries.any((e) => e.key != 'type' && saved[e.key] != e.value)) {
      throw StateError('Global settings दोबारा पढ़कर सत्यापित नहीं हुईं।');
    }
    return ['केंद्रीय ग्राहक संपर्क/दिखावट सेटिंग Firestore में सत्यापित'];
  }

  Future<List<String>> _publishPoster(Map<String, dynamic> payload) async {
    const allowed = {'type','title','headline','message','theme'};
    if (payload.keys.any((k) => !allowed.contains(k))) throw ArgumentError('Poster में अज्ञात field मिला।');
    String readText(String key, int max) {
      final value = payload[key];
      if (value is! String || value.trim().isEmpty || value.trim().length > max) throw ArgumentError('Poster का ' + key + ' अमान्य है।');
      return value.trim();
    }
    final title = readText('title', 100);
    final headline = readText('headline', 120);
    final message = readText('message', 250);
    final theme = payload['theme'];
    if (theme is! String || !{'food','temple','festival','service'}.contains(theme)) throw ArgumentError('Poster theme अमान्य है।');
    final path = await PosterDraftService.createPoster(title: title, headline: headline, message: message, theme: theme);
    final bytes = await File(path).readAsBytes();
    if (bytes.length > 500000) throw StateError('तैयार Poster Firestore की सुरक्षित सीमा से बड़ा है; प्रकाशित नहीं हुआ।');
    final encoded = base64Encode(bytes);
    final ref = _db.doc('publishedPosters/current');
    await ref.set({'title': title, 'imageBase64': encoded, 'active': true, 'updatedAt': FieldValue.serverTimestamp()});
    final check = await ref.get();
    final saved = check.data();
    if (saved == null || saved['active'] != true || saved['title'] != title || saved['imageBase64'] != encoded) {
      throw StateError('Poster दोबारा पढ़कर सत्यापित नहीं हो सका।');
    }
    return ['Poster "' + title + '" ग्राहक ऐप पर प्रकाशित और सत्यापित'];
  }
}
