import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';

class DeliveryLocation {
  const DeliveryLocation({
    required this.latitude,
    required this.longitude,
    required this.address,
  });

  final double latitude;
  final double longitude;
  final String address;
}

class DeviceLocationService {
  static Future<DeliveryLocation> current() async {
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

    final position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 25),
      ),
    );
    return fromCoordinates(position.latitude, position.longitude);
  }

  static Future<DeliveryLocation> fromCoordinates(double latitude, double longitude) async {
    var address = 'GPS लोकेशन: ${latitude.toStringAsFixed(6)}, ${longitude.toStringAsFixed(6)}';
    try {
      final marks = await placemarkFromCoordinates(latitude, longitude);
      if (marks.isNotEmpty) {
        final p = marks.first;
        final parts = <String>[
          p.name, p.street, p.subLocality, p.locality,
          p.subAdministrativeArea, p.administrativeArea, p.postalCode,
        ].whereType<String>().map((s) => s.trim()).where((s) => s.isNotEmpty).toSet().toList();
        if (parts.isNotEmpty) address = parts.join(', ');
      }
    } catch (_) {
      // Coordinates remain usable even when Android's reverse geocoder is offline.
    }
    return DeliveryLocation(latitude: latitude, longitude: longitude, address: address);
  }
}
