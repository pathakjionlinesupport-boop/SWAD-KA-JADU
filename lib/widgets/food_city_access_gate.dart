import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../services/app_settings.dart';
import '../services/platform_catalogue_service.dart';
import '../utils/service_localization.dart';

/// The selected country/city is used for availability. When food is not live
/// there, the customer can still submit an enquiry for the Admin Order Box.
class FoodCityAccessGate extends StatelessWidget {
  static bool get isOrderAllowed => true;
  const FoodCityAccessGate({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final country = AppSettings.instance.country.value;
    final city = AppSettings.instance.city.value;
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: PlatformCatalogueService.instance.watchLocationAvailability(country, city),
      builder: (context, locationSnapshot) {
        final availability = locationSnapshot.data?.data()?['serviceAvailability'];
        final configured = availability is Map && availability.containsKey('swad_ka_jadu');
        final locationEnabled = configured
          ? availability['swad_ka_jadu'] == true
          : country == 'IN' && ['haridwar','hardwar','हरिद्वार'].contains(city.toLowerCase());
        return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance.doc('platformServices/swad_ka_jadu').snapshots(),
          builder: (context, serviceSnapshot) {
            final globalEnabled = serviceSnapshot.data?.data()?['enabled'] != false;
            return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance.doc('serviceControls/current').snapshots(),
              builder: (context, controlsSnapshot) {
                final controls = controlsSnapshot.data?.data();
                final legacyEnabled = controls?['food'] != false && controls?['restaurantMarketplace'] != false;
                final active = locationEnabled && globalEnabled && legacyEnabled;
                return FoodCityScope(
                  city: city,
                  canOrder: true,
                  child: Column(children: [
                    if (!active) const FoodServiceAvailabilityNotice(),
                    Expanded(child: child),
                  ]),
                );
              },
            );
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
      context.dependOnInheritedWidgetOfExactType<FoodCityScope>()?.canOrder ?? true;
  @override
  bool updateShouldNotify(FoodCityScope oldWidget) => city != oldWidget.city || canOrder != oldWidget.canOrder;
}

class FoodServiceAvailabilityNotice extends StatelessWidget {
  const FoodServiceAvailabilityNotice({super.key});

  @override
  Widget build(BuildContext context) {
    final english = Localizations.localeOf(context).languageCode == 'en';
    final city = AppSettings.instance.city.value;
    final country = AppSettings.instance.country.value;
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
        english
          ? 'Food service is not marked live for $city, $country yet. You can still send an availability request to the Admin Order Box.'
          : '$city ($country) में भोजन सेवा अभी चालू नहीं है। आप फिर भी उपलब्धता का अनुरोध Order Box में भेज सकते हैं।',
        textAlign: TextAlign.center,
        style: const TextStyle(color: Color(0xFF654600), fontWeight: FontWeight.w800, height: 1.35),
      ),
    );
  }
}
