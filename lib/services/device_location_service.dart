import 'dart:async';

import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';

class DeliveryLocation {
  const DeliveryLocation({
    required this.latitude,
    required this.longitude,
    required this.address,
    this.city = '',
  });

  final double latitude;
  final double longitude;
  final String address;
  final String city;
}

class DeviceLocationService {
  static Future<DeliveryLocation> current({bool allowCached = true}) async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw StateError('मोबाइल की Location/GPS सेटिंग चालू करें।');
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied) {
      throw StateError('डिलीवरी लोकेशन के लिए GPS अनुमति जरूरी है।');
    }
    if (permission == LocationPermission.deniedForever) {
      throw StateError('GPS अनुमति बंद है। मोबाइल की App permissions में जाकर Location अनुमति दें।');
    }

    Position position;
    try {
      position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 25),
        ),
      );
    } on TimeoutException {
      if (!allowCached) throw StateError('ताजा GPS लोकेशन नहीं मिली।');
      // A recent cached GPS fix can help non-food service forms on slow GPS devices.
      final cached = await Geolocator.getLastKnownPosition();
      final age = cached == null
          ? null
          : DateTime.now().difference(cached.timestamp).abs();
      if (cached == null || age == null || age > const Duration(minutes: 10) ||
          !cached.accuracy.isFinite || cached.accuracy > 1000) {
        throw StateError('GPS लोकेशन मिलने में समय लग रहा है। खुले स्थान पर जाकर दोबारा प्रयास करें या मैप पर लोकेशन चुनें।');
      }
      position = cached;
    }
    if (position.isMocked) {
      throw StateError('खाने की सेवा के लिए वास्तविक GPS लोकेशन जरूरी है।');
    }
    return fromCoordinates(position.latitude, position.longitude);
  }

  static Future<DeliveryLocation> fromCoordinates(double latitude, double longitude) async {
    if (!latitude.isFinite || !longitude.isFinite ||
        latitude < 6.0 || latitude > 38.0 ||
        longitude < 68.0 || longitude > 98.0) {
      throw StateError('SWAD KA JADU की सेवाएँ केवल भारत के भीतर उपलब्ध हैं। कृपया भारत का स्थान चुनें।');
    }
    var address = 'GPS लोकेशन: ${latitude.toStringAsFixed(6)}, ${longitude.toStringAsFixed(6)}';
    var city = '';
    try {
      final marks = await placemarkFromCoordinates(latitude, longitude)
          .timeout(const Duration(seconds: 8));
      if (marks.isNotEmpty) {
        final p = marks.first;
        final countryCode = p.isoCountryCode?.trim().toUpperCase();
        city = (p.locality ?? p.subAdministrativeArea ?? p.administrativeArea ?? '').trim();
        if (countryCode != null && countryCode.isNotEmpty && countryCode != 'IN') {
          throw StateError('SWAD KA JADU केवल भारत में काम करता है। विदेश का स्थान स्वीकार नहीं किया जाएगा।');
        }
        final parts = [
          p.name, p.street, p.subLocality, p.locality,
          p.subAdministrativeArea, p.administrativeArea, p.postalCode,
        ].whereType<String>().map((s) => s.trim()).where((s) => s.isNotEmpty).toSet().toList();
        if (parts.isNotEmpty) address = parts.join(', ');
      }
    } on StateError {
      rethrow;
    } catch (_) {
      // Coordinates remain usable within the India-only geographic bounds when reverse geocoding is offline.
    }
    return DeliveryLocation(latitude: latitude, longitude: longitude, address: address, city: city);
  }
}
