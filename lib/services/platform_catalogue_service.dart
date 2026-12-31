import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class PlatformSubservice {
  const PlatformSubservice({required this.id, required this.name, this.enabled = true});
  final String id;
  final String name;
  final bool enabled;
  Map<String, dynamic> toMap() => {'id': id, 'name': name, 'enabled': enabled};
  factory PlatformSubservice.fromMap(Map<String, dynamic> data) => PlatformSubservice(
    id: (data['id'] ?? '').toString(), name: (data['name'] ?? '').toString(), enabled: data['enabled'] != false,
  );
}

class PlatformServiceDefinition {
  const PlatformServiceDefinition({required this.id, required this.name, required this.iconCodePoint, required this.sortOrder, required this.subservices, this.enabled = true});
  final String id, name;
  final int iconCodePoint, sortOrder;
  final bool enabled;
  final List<PlatformSubservice> subservices;
  Map<String, dynamic> toMap() => {
    'serviceId': id, 'name': name, 'iconCodePoint': iconCodePoint, 'sortOrder': sortOrder,
    'enabled': enabled, 'subservices': subservices.map((s) => s.toMap()).toList(),
    'updatedAt': FieldValue.serverTimestamp(),
  };
  factory PlatformServiceDefinition.fromMap(Map<String, dynamic> data) => PlatformServiceDefinition(
    id: (data['serviceId'] ?? '').toString(), name: (data['name'] ?? '').toString(),
    iconCodePoint: data['iconCodePoint'] is int ? data['iconCodePoint'] as int : 0xe8b8,
    sortOrder: data['sortOrder'] is int ? data['sortOrder'] as int : 999,
    enabled: data['enabled'] != false,
    subservices: (data['subservices'] is List ? data['subservices'] as List : const [])
      .whereType<Map>().map((e) => PlatformSubservice.fromMap(Map<String, dynamic>.from(e))).toList(),
  );
}

class PlatformCatalogueService {
  PlatformCatalogueService._();
  static final instance = PlatformCatalogueService._();
  final _db = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;

  static const defaults = <PlatformServiceDefinition>[
    PlatformServiceDefinition(id: 'swad_ka_jadu', name: 'Swad Ka Jadu', iconCodePoint: 0xe56c, sortOrder: 1, subservices: [
      PlatformSubservice(id: 'breakfast', name: 'नाश्ता'), PlatformSubservice(id: 'street_food', name: 'चाट / स्ट्रीट फूड'),
      PlatformSubservice(id: 'chinese', name: 'चाइनीज'), PlatformSubservice(id: 'fast_food', name: 'फास्ट फूड'),
      PlatformSubservice(id: 'meals', name: 'भारतीय / घर का खाना'),
    ]),
    PlatformServiceDefinition(id: 'ghar_seva', name: 'Ghar Seva', iconCodePoint: 0xe8b8, sortOrder: 2, subservices: [
      PlatformSubservice(id: 'electrician', name: 'इलेक्ट्रीशियन'), PlatformSubservice(id: 'plumber', name: 'प्लंबर'),
      PlatformSubservice(id: 'carpenter', name: 'बढ़ई / फर्नीचर'), PlatformSubservice(id: 'painter', name: 'पेंटर'),
      PlatformSubservice(id: 'mason', name: 'राजमिस्त्री'), PlatformSubservice(id: 'appliance_repair', name: 'AC / फ्रिज मरम्मत'),
      PlatformSubservice(id: 'ro_repair', name: 'RO मरम्मत'), PlatformSubservice(id: 'home_cleaning', name: 'घर की सफाई'),
      PlatformSubservice(id: 'home_cook', name: 'घर का रसोइया'), PlatformSubservice(id: 'laundry', name: 'कपड़े धोना / प्रेस'),
      PlatformSubservice(id: 'gardener', name: 'माली'), PlatformSubservice(id: 'pest_control', name: 'कीट नियंत्रण'),
      PlatformSubservice(id: 'packing_moving', name: 'पैकिंग / शिफ्टिंग'), PlatformSubservice(id: 'security_guard', name: 'सुरक्षा गार्ड'),
      PlatformSubservice(id: 'vehicle_mechanic', name: 'कार / बाइक मैकेनिक'), PlatformSubservice(id: 'tailor', name: 'दर्जी'),
      PlatformSubservice(id: 'beauty', name: 'ब्यूटी / मेकअप'), PlatformSubservice(id: 'driver', name: 'ड्राइवर'),
      PlatformSubservice(id: 'shop_cleaning', name: 'ऑफिस / दुकान सफाई'), PlatformSubservice(id: 'cctv_network', name: 'CCTV / नेटवर्क'),
    ]),
    PlatformServiceDefinition(id: 'sanskar_seva', name: 'Sanskar Seva', iconCodePoint: 0xe8f9, sortOrder: 3, subservices: [
      PlatformSubservice(id: 'marriage', name: 'विवाह संस्कार'), PlatformSubservice(id: 'engagement', name: 'सगाई / तिलक'),
      PlatformSubservice(id: 'mundan', name: 'मुंडन'), PlatformSubservice(id: 'naming', name: 'नामकरण'),
      PlatformSubservice(id: 'griha_pravesh', name: 'गृह प्रवेश / वास्तु पूजा'), PlatformSubservice(id: 'puja_havan', name: 'पूजा / हवन'),
      PlatformSubservice(id: 'satyanarayan', name: 'सत्यनारायण कथा'), PlatformSubservice(id: 'bhagwat', name: 'भागवत कथा'),
      PlatformSubservice(id: 'shraddh', name: 'श्राद्ध / पितृ कर्म'), PlatformSubservice(id: 'janeu', name: 'जनेऊ / उपनयन'),
      PlatformSubservice(id: 'daily_puja', name: 'दैनिक पूजा'), PlatformSubservice(id: 'religious_event', name: 'अन्य धार्मिक आयोजन'),
    ]),
    PlatformServiceDefinition(id: 'vivah_sangam', name: 'Vivah Sangam', iconCodePoint: 0xe7fb, sortOrder: 4, subservices: [
      PlatformSubservice(id: 'marriage_profile', name: 'विवाह परिचय'), PlatformSubservice(id: 'marriage_matching', name: 'विवाह मिलान'),
    ]),
    PlatformServiceDefinition(id: 'daawat', name: 'Daawat', iconCodePoint: 0xe56c, sortOrder: 5, subservices: [
      PlatformSubservice(id: 'bhandara', name: 'भंडारा'), PlatformSubservice(id: 'langar', name: 'लंगर सेवा'),
      PlatformSubservice(id: 'prasad', name: 'प्रसाद वितरण'), PlatformSubservice(id: 'catering', name: 'कार्यक्रम कैटरिंग'),
      PlatformSubservice(id: 'katha_meals', name: 'कथा / सत्संग भोजन'), PlatformSubservice(id: 'pilgrim_meals', name: 'तीर्थयात्री समूह भोजन'),
      PlatformSubservice(id: 'wedding_meals', name: 'शादी / विवाह भोजन'), PlatformSubservice(id: 'birthday', name: 'जन्मदिन / पार्टी'),
      PlatformSubservice(id: 'anniversary', name: 'सगाई / सालगिरह'), PlatformSubservice(id: 'other_event', name: 'अन्य आयोजन'),
    ]),
    PlatformServiceDefinition(id: 'haridwar_yatra', name: 'Haridwar Yatra', iconCodePoint: 0xe55c, sortOrder: 6, subservices: [
      PlatformSubservice(id: 'vehicle', name: 'वाहन / टैक्सी'), PlatformSubservice(id: 'room', name: 'कमरा / ठहराव'),
    ]),
    PlatformServiceDefinition(id: 'rozgar_sangam', name: 'Rozgar Sangam', iconCodePoint: 0xe8f9, sortOrder: 7, subservices: [
      PlatformSubservice(id: 'worker_registration', name: 'कामगार पंजीकरण'), PlatformSubservice(id: 'job_opportunities', name: 'रोजगार अवसर'),
    ]),
  ];

  Future<void> _requireAdmin() async {
    final user = _auth.currentUser;
    if (user == null || user.emailVerified != true) throw StateError('सत्यापित Admin सत्र जरूरी है।');
  }

  Stream<List<PlatformServiceDefinition>> watchServices() => _db.collection('platformServices').snapshots().map((snapshot) {
    final stored = {for (final doc in snapshot.docs) doc.id: doc.data()};
    final merged = defaults.map((fallback) {
      final data = stored[fallback.id];
      if (data == null) return fallback;
      return PlatformServiceDefinition(
        id: fallback.id,
        name: data['name'] is String && (data['name'] as String).isNotEmpty ? data['name'] as String : fallback.name,
        iconCodePoint: data['iconCodePoint'] is int ? data['iconCodePoint'] as int : fallback.iconCodePoint,
        sortOrder: data['sortOrder'] is int ? data['sortOrder'] as int : fallback.sortOrder,
        enabled: data['enabled'] is bool ? data['enabled'] as bool : fallback.enabled,
        subservices: data['subservices'] is List
          ? (data['subservices'] as List).whereType<Map>().map((e) => PlatformSubservice.fromMap(Map<String, dynamic>.from(e))).toList()
          : fallback.subservices,
      );
    }).toList();
    for (final doc in snapshot.docs.where((d) => !defaults.any((item) => item.id == d.id))) {
      merged.add(PlatformServiceDefinition.fromMap(doc.data()));
    }
    merged.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    return merged;
  });

  Stream<DocumentSnapshot<Map<String, dynamic>>> watchLocationAvailability(String countryCode, String city) {
    final cc = countryCode.trim().toUpperCase();
    final key = '${cc}_${city.trim().toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_')}';
    return _db.collection('platformServiceAvailability').doc(key).snapshots();
  }

  Future<PlatformServiceDefinition> getService(String id) async {
    final fallback = defaults.where((s) => s.id == id).toList();
    if (fallback.length != 1) throw StateError('सेवा ID सूची में नहीं मिली।');
    final doc = await _db.collection('platformServices').doc(id).get();
    final data = doc.data();
    if (data == null) return fallback.single;
    return PlatformServiceDefinition(
      id: id,
      name: data['name'] is String && (data['name'] as String).isNotEmpty ? data['name'] as String : fallback.single.name,
      iconCodePoint: data['iconCodePoint'] is int ? data['iconCodePoint'] as int : fallback.single.iconCodePoint,
      sortOrder: data['sortOrder'] is int ? data['sortOrder'] as int : fallback.single.sortOrder,
      enabled: data['enabled'] is bool ? data['enabled'] as bool : fallback.single.enabled,
      subservices: data['subservices'] is List
        ? (data['subservices'] as List).whereType<Map>().map((e) => PlatformSubservice.fromMap(Map<String,dynamic>.from(e))).toList()
        : fallback.single.subservices,
    );
  }

  Future<void> updateService(String id, {String? name, int? iconCodePoint, bool? enabled}) async {
    final current = await getService(id);
    await saveService(PlatformServiceDefinition(
      id: current.id, name: name ?? current.name,
      iconCodePoint: iconCodePoint ?? current.iconCodePoint,
      sortOrder: current.sortOrder, enabled: enabled ?? current.enabled,
      subservices: current.subservices,
    ));
  }

  Future<void> updateSubservice(String serviceId, String subserviceId, {String? name, bool? enabled}) async {
    final service = await getService(serviceId);
    final matches = service.subservices.where((s) => s.id == subserviceId).toList();
    if (matches.length != 1) throw StateError('उप-सेवा ID इस सेवा में एक बार नहीं मिली।');
    final target = matches.single;
    final next = service.subservices.map((s) => s.id == subserviceId
      ? PlatformSubservice(id: s.id, name: name ?? s.name, enabled: enabled ?? s.enabled)
      : s).toList();
    await saveService(PlatformServiceDefinition(
      id: service.id, name: service.name, iconCodePoint: service.iconCodePoint,
      sortOrder: service.sortOrder, enabled: service.enabled, subservices: next,
    ));
  }

  Future<String> addSubservice(String serviceId, String name) async {
    final service = await getService(serviceId);
    final clean = name.trim();
    if (clean.isEmpty || clean.length > 100) throw ArgumentError('उप-सेवा का नाम 1 से 100 अक्षर रखें।');
    final id = 'custom_${DateTime.now().microsecondsSinceEpoch}';
    await saveService(PlatformServiceDefinition(
      id: service.id, name: service.name, iconCodePoint: service.iconCodePoint,
      sortOrder: service.sortOrder, enabled: service.enabled,
      subservices: [...service.subservices, PlatformSubservice(id: id, name: clean)],
    ));
    return id;
  }

  Future<void> saveService(PlatformServiceDefinition service) async {
    await _requireAdmin();
    if (service.id.trim().isEmpty || service.name.trim().isEmpty || service.name.length > 80 || service.subservices.length > 200) {
      throw ArgumentError('सेवा का विवरण अमान्य है।');
    }
    final ids = service.subservices.map((s) => s.id).toSet();
    if (ids.length != service.subservices.length || service.subservices.any((s) => s.id.isEmpty || s.name.trim().isEmpty || s.name.length > 100)) {
      throw ArgumentError('उप-सेवा की ID या नाम अमान्य/दोहराया हुआ है।');
    }
    await _db.collection('platformServices').doc(service.id).set(service.toMap(), SetOptions(merge: true));
    final check = await _db.collection('platformServices').doc(service.id).get();
    if (check.data()?['name'] != service.name || check.data()?['enabled'] != service.enabled) throw StateError('सेवा बदलाव सत्यापित नहीं हुआ।');
  }

  Future<void> setServiceEnabled(String id, bool enabled) async {
    await _requireAdmin();
    await _db.collection('platformServices').doc(id).set({'serviceId': id, 'enabled': enabled, 'updatedAt': FieldValue.serverTimestamp()}, SetOptions(merge: true));
  }

  Future<void> setSubserviceEnabled(PlatformServiceDefinition service, String id, bool enabled) async {
    final next = service.subservices.map((s) => s.id == id ? PlatformSubservice(id: s.id, name: s.name, enabled: enabled) : s).toList();
    await saveService(PlatformServiceDefinition(id: service.id, name: service.name, iconCodePoint: service.iconCodePoint, sortOrder: service.sortOrder, enabled: service.enabled, subservices: next));
  }

  Future<bool> isServiceEnabledAtLocation({required String countryCode, required String city, required String serviceId}) async {
    final cc = countryCode.trim().toUpperCase();
    final place = city.trim();
    if (!RegExp(r'^[A-Z]{2}
    await _requireAdmin();
    final cc = countryCode.trim().toUpperCase();
    final place = city.trim();
    if (!RegExp(r'^[A-Z]{2}$').hasMatch(cc) || place.isEmpty || place.length > 100) throw ArgumentError('देश का ISO code और शहर सही भरें।');
    final key = '${cc}_${place.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_')}';
    final ref = _db.collection('platformServiceAvailability').doc(key);
    await ref.set({
      'countryCode': cc, 'countryName': countryName.trim(), 'city': place,
      'serviceAvailability': {serviceId: enabled}, 'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    final check = await ref.get();
    if ((check.data()?['serviceAvailability'] as Map?)?[serviceId] != enabled) throw StateError('देश/शहर सेवा उपलब्धता सत्यापित नहीं हुई।');
  }
}
).hasMatch(cc) || place.isEmpty) return false;
    final key = '${cc}_${place.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_')}';
    final location = await _db.collection('platformServiceAvailability').doc(key).get();
    final map = location.data()?['serviceAvailability'];
    if (map is Map && map.containsKey(serviceId)) return map[serviceId] == true;
    final global = await _db.collection('platformServices').doc(serviceId).get();
    if (global.exists && global.data()?['enabled'] == false) return false;
    // Preserve the legacy Haridwar food-city switch until the owner explicitly
    // configures the new country/city registry for this location.
    if (serviceId == 'swad_ka_jadu' && cc == 'IN' &&
        ['haridwar', 'hardwar', 'हरिद्वार'].contains(place.toLowerCase())) {
      final legacy = await _db.collection('foodCityControls').doc('haridwar').get();
      return legacy.data()?['enabled'] != false;
    }
    return false;
  }

  Future<void> saveLocationAvailability({required String countryCode, required String countryName, required String city, required String serviceId, required bool enabled}) async {
    await _requireAdmin();
    final cc = countryCode.trim().toUpperCase();
    final place = city.trim();
    if (!RegExp(r'^[A-Z]{2}$').hasMatch(cc) || place.isEmpty || place.length > 100) throw ArgumentError('देश का ISO code और शहर सही भरें।');
    final key = '${cc}_${place.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_')}';
    final ref = _db.collection('platformServiceAvailability').doc(key);
    await ref.set({
      'countryCode': cc, 'countryName': countryName.trim(), 'city': place,
      'serviceAvailability': {serviceId: enabled}, 'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    final check = await ref.get();
    if ((check.data()?['serviceAvailability'] as Map?)?[serviceId] != enabled) throw StateError('देश/शहर सेवा उपलब्धता सत्यापित नहीं हुई।');
  }
}
