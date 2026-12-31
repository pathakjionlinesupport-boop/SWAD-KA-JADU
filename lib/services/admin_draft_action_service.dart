import 'dart:convert';
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'product_cloud_store.dart';
import 'poster_draft_service.dart';
import 'gemini_matching_service.dart';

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
      case 'queue_government_research': return _queueGovernmentResearch(payload);
      case 'run_matching': return _runMatching(payload);
      default: throw StateError('यह Action सुरक्षित सूची में उपलब्ध नहीं है। कोई बदलाव लागू नहीं हुआ।');
    }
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
          if (field == 'categoryId' && !categoryIds.contains(value.trim())) throw ArgumentError('अज्ञात categoryId है।');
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
    if (id is! String || !categoryIds.contains(id) || visible is! bool) throw ArgumentError('Category या visibility मान अमान्य है।');
    final ref = _db.doc('categorySettings/current');
    final snap = await ref.get();
    final raw = snap.data()?['visibleCategoryIds'];
    final ids = raw is List ? raw.whereType<String>().toSet().intersection(categoryIds) : {...categoryIds};
    if (visible) { ids.add(id); } else {
      if (ids.length <= 1) throw StateError('कम-से-कम एक Category ग्राहक को दिखनी चाहिए।');
      ids.remove(id);
    }
    final sorted = ids.toList()..sort();
    await ref.set({'visibleCategoryIds': sorted, 'updatedAt': FieldValue.serverTimestamp()});
    final check = await ref.get();
    final saved = (check.data()?['visibleCategoryIds'] as List? ?? []).whereType<String>().toSet();
    if (saved.length != ids.length || !saved.containsAll(ids)) throw StateError('Category visibility दोबारा पढ़कर सत्यापित नहीं हुई।');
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
