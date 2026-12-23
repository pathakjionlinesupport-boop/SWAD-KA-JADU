import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';

class AppScreenVisibilityDefinition {
  const AppScreenVisibilityDefinition({
    required this.id,
    required this.title,
    required this.description,
    required this.affectedScreens,
    this.canHide = true,
    this.lockReason = '',
  });

  final String id;
  final String title;
  final String description;
  final List<String> affectedScreens;
  final bool canHide;
  final String lockReason;
}

class AppScreenVisibilityStore {
  AppScreenVisibilityStore._();

  static final AppScreenVisibilityStore instance = AppScreenVisibilityStore._();

  static const List<AppScreenVisibilityDefinition> definitions = [
    AppScreenVisibilityDefinition(
      id: 'home',
      title: 'होम स्क्रीन',
      description: 'ऐप का मुख्य प्रवेश और शुरुआती पेज।',
      affectedScreens: ['HomeScreen', 'मुख्य ग्राहक नेविगेशन'],
      canHide: false,
      lockReason: 'मुख्य प्रवेश स्क्रीन हमेशा चालू रहनी चाहिए।',
    ),
    AppScreenVisibilityDefinition(
      id: 'menu',
      title: 'मेन्यू / रेस्टोरेंट',
      description: 'ग्राहक को रेस्टोरेंट मार्केटप्लेस का टैब दिखाता है।',
      affectedScreens: ['CustomerMenuScreen', 'RestaurantMarketplaceScreen', 'RestaurantStorefrontScreen'],
    ),
    AppScreenVisibilityDefinition(
      id: 'cart',
      title: 'कार्ट',
      description: 'ग्राहक के चुने हुए उत्पाद और कार्ट स्क्रीन का प्रवेश।',
      affectedScreens: ['CartScreen', 'कार्ट से खुलने वाली Checkout / Payment स्क्रीन'],
    ),
    AppScreenVisibilityDefinition(
      id: 'my_shop',
      title: 'माय शॉप',
      description: 'माय शॉप और उसके ग्राहक उत्पाद-ब्राउज़िंग प्रवेश का टैब।',
      affectedScreens: ['MyShopScreen', 'माय शॉप से खुलने वाले उत्पाद विवरण'],
    ),
    AppScreenVisibilityDefinition(
      id: 'settings',
      title: 'सेटिंग्स और खाता सुरक्षा',
      description: 'खाता, गोपनीयता, सहायता, अपडेट और लॉगआउट के जरूरी विकल्प।',
      affectedScreens: ['CustomerSettingsScreen', 'CustomerProfileScreen', 'CustomerLocalSecurityScreen', 'CustomerSupportScreen', 'AppAboutScreen', 'AppUpdateService'],
      canHide: false,
      lockReason: 'सुरक्षा, सहायता, गोपनीयता और लॉगआउट के कारण इसे छिपाना सुरक्षित नहीं है।',
    ),
  ];

  static const Set<String> hideableIds = {'menu', 'cart', 'my_shop'};

  DocumentReference<Map<String, dynamic>> get _document =>
      FirebaseFirestore.instance.collection('systemSettings').doc('customerScreenVisibility');

  Stream<Set<String>> watchHiddenScreens() {
    if (Firebase.apps.isEmpty) return Stream.value(<String>{});
    return _document.snapshots().map((snapshot) {
      final raw = snapshot.data()?['hiddenScreenIds'];
      if (raw is! List) return <String>{};
      return raw.whereType<String>().where(hideableIds.contains).toSet();
    });
  }

  Future<void> setScreenVisible(String id, bool visible) async {
    if (!hideableIds.contains(id)) {
      throw ArgumentError.value(id, 'id', 'यह स्क्रीन छिपाई नहीं जा सकती।');
    }
    await _document.set({
      'hiddenScreenIds': visible ? FieldValue.arrayRemove([id]) : FieldValue.arrayUnion([id]),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }
}
