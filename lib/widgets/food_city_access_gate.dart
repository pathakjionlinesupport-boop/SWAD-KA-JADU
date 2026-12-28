import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../services/device_location_service.dart';
import '../utils/service_localization.dart';

/// Food is available only when the device GPS fix is inside Haridwar.
/// A manually selected city is deliberately never trusted.
class FoodCityAccessGate extends StatefulWidget {
  static bool _orderAllowed = false;
  static bool get isOrderAllowed => _orderAllowed;

  const FoodCityAccessGate({super.key, required this.child});
  final Widget child;
  @override
  State<FoodCityAccessGate> createState() => _FoodCityAccessGateState();
}

class _FoodCityAccessGateState extends State<FoodCityAccessGate> {
  bool _loading = true;
  bool _insideHaridwar = false;

  @override
  void initState() {
    super.initState();
    _checkGps();
  }

  Future<void> _checkGps() async {
    var allowed = false;
    try {
      final location = await DeviceLocationService.current(allowCached: false);
      final lat = location.latitude;
      final lon = location.longitude;
      // Conservative Haridwar municipal-area boundary. The server applies
      // the same bounds when an order is created.
      allowed = lat >= 29.82 && lat <= 30.00 &&
          lon >= 77.95 && lon <= 78.25;
    } catch (_) {
      allowed = false;
    }
    FoodCityAccessGate._orderAllowed = allowed;
    if (mounted) setState(() { _insideHaridwar = allowed; _loading = false; });
  }

  Widget _blocked() => Scaffold(
    appBar: AppBar(title: Text(serviceText(context, 'खाने की सेवा'))),
    body: Center(child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.location_off_rounded, size: 48, color: Colors.orange),
        const SizedBox(height: 14),
        Text(serviceText(context, 'यह सेवा कुछ समय में आपके स्थान पर चालू होगी'), textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
        const SizedBox(height: 12),
        OutlinedButton.icon(onPressed: () {
          setState(() { _loading = true; });
          _checkGps();
        }, icon: const Icon(Icons.my_location_rounded),
          label: Text(serviceText(context, 'GPS से दोबारा जाँचें'))),
      ]),
    )),
  );

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.doc('foodCityControls/haridwar').snapshots(),
      builder: (context, citySnapshot) {
        if (citySnapshot.hasError || citySnapshot.data?.data()?['enabled'] == false) {
          return Scaffold(appBar: AppBar(title: Text(serviceText(context, 'खाने की सेवा'))),
            body: Center(child: Text(serviceText(context, 'खाने की सेवा अभी अस्थायी रूप से बंद है। कृपया बाद में प्रयास करें।'))));
        }
        return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance.doc('serviceControls/current').snapshots(),
          builder: (context, snapshot) {
            final data = snapshot.data?.data();
            if (snapshot.hasError || data?['food'] == false ||
                data?['restaurantMarketplace'] == false) {
              return Scaffold(appBar: AppBar(title: Text(serviceText(context, 'खाने की सेवा'))),
                body: Center(child: Text(serviceText(context, 'खाने की सेवा अभी Admin द्वारा बंद है।'))));
            }
            return FoodCityScope(city: 'Haridwar', canOrder: _insideHaridwar, child: widget.child);
          },
        );
      },
    );
  }
}


class FoodCityScope extends InheritedWidget {
  const FoodCityScope({super.key, required this.city, this.canOrder = true, required super.child});
  final String city;
  final bool canOrder;
  static String? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<FoodCityScope>()?.city;
  static bool canOrderOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<FoodCityScope>()?.canOrder ??
      FoodCityAccessGate.isOrderAllowed;
  @override
  bool updateShouldNotify(FoodCityScope oldWidget) => city != oldWidget.city || canOrder != oldWidget.canOrder;
}

class FoodServiceAvailabilityNotice extends StatelessWidget {
  const FoodServiceAvailabilityNotice({super.key});

  @override
  Widget build(BuildContext context) {
    final isEnglish = Localizations.localeOf(context).languageCode == 'en';
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(14, 10, 14, 4),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF3D6),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE6B94F)),
      ),
      child: Text(
        isEnglish
            ? 'This service will start at your place in some time. Ordering is currently available only in Haridwar.'
            : 'यह सेवा आपके स्थान पर कुछ समय में चालू होगी। अभी order केवल हरिद्वार में है।',
        textAlign: TextAlign.center,
        style: const TextStyle(color: Color(0xFF654600), fontWeight: FontWeight.w800, height: 1.35),
      ),
    );
  }
}
