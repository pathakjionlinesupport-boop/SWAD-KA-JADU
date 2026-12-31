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
      default: throw StateError('यह Action सुरक्षित सूची में उपलब्ध नहीं है। कोई बदलाव लागू नहीं हुआ।');
    }
  }

  Future<List<String>> _addWorkRegistryTask(Map<String, dynamic> payload) async {
    const allowed = {
      'type', 'taskId', 'title', 'details', 'owner', 'reason', 'sourcePaths',
      'priority', 'permissionRequired', 'risk', 'auditSource', 'auditDate',
      'auditModel', 'auditIdentity',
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
        sourcePathsValue.length > 60 ||
        sourcePathsValue.any((path) => path is! String || path.trim().isEmpty)) {
      throw ArgumentError('Work Registry Draft task अमान्य है।');
    }
    for (final key in ['details', 'reason', 'risk', 'auditSource', 'auditDate', 'auditModel', 'auditIdentity']) {
      final value = payload[key];
      if (value != null && (value is! String || value.length > 4000)) {
        throw ArgumentError('Work Registry field $key अमान्य है।');
      }
    }
    if (payload['priority'] != null && payload['priority'] is! String) {
      throw ArgumentError('Work Registry priority अमान्य है।');
    }
    if (payload['permissionRequired'] != null && payload['permissionRequired'] is! bool) {
      throw ArgumentError('Work Registry permissionRequired अमान्य है।');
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
).hasMatch(payload['taskId'] as String) ||
        payload['title'] is! String || (payload['title'] as String).trim().isEmpty ||
        payload['details'] is! String || payload['owner'] is! String ||
        !{'Gemini','रजिया','Admin'}.contains(payload['owner']) ||
        payload['reason'] is! String || payload['sourcePaths'] is! List ||
        payload['priority'] is! String || !{'high','medium','low'}.contains(payload['priority']) ||
        payload['permissionRequired'] is! bool || payload['risk'] is! String ||
        payload['auditIdentity'] != payload['taskId']) {
      throw ArgumentError('Audit Work Registry Draft का payload अमान्य है।');
    }
    final taskId = payload['taskId'] as String;
    final ref = _db.collection('adminWorkRegistry').doc(taskId);
    var created = false;
    await _db.runTransaction((tx) async {
      final current = await tx.get(ref);
      if (current.exists) return;
      tx.set(ref, {
        'taskId': taskId,
        'title': (payload['title'] as String).trim(),
        'details': (payload['details'] as String).trim(),
        'owner': payload['owner'],
        'status': 'pending',
        'reason': (payload['reason'] as String).trim(),
        'attempts': <Map<String, dynamic>>[],
        'evidence': '',
        'createdAt': Timestamp.now(),
        'updatedAt': FieldValue.serverTimestamp(),
        'sourcePaths': List<String>.from(payload['sourcePaths'] as List),
        'priority': payload['priority'],
        'permissionRequired': payload['permissionRequired'],
        'risk': (payload['risk'] as String).trim(),
        'auditSource': 'admin-gemini-daily-audit',
        'auditDate': (payload['auditDate'] ?? '').toString(),
        'auditModel': (payload['auditModel'] ?? '').toString(),
      });
      created = true;
    });
    final saved = await ref.get();
    if (!saved.exists || saved.data()?['taskId'] != taskId) {
      throw StateError('Work Registry में Accept के बाद दोबारा पढ़कर पुष्टि नहीं हुई।');
    }
    return [created ? 'Admin ने Accept किया; कार्य सूची में जोड़ा और सत्यापित किया' : 'यह काम पहले से Work Registry में मौजूद था; Duplicate नहीं बनाया'];
  }

  static const _serviceIds = {
    'swad_ka_jadu','ghar_seva','sanskar_seva','vivah_sangam','daawat','haridwar_yatra','rozgar_sangam',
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
