import 'package:flutter/material.dart' show Icons;
import 'package:flutter_test/flutter_test.dart';
import 'package:swad_ka_jadu/screens/customer_services_screen.dart';
import 'package:swad_ka_jadu/widgets/service_brand_poster.dart';

void main() {
  test('service brands keep the requested customer-facing order', () {
    expect(CustomerServicesScreen.serviceBrandOrder, [
      'Swad Ka Jadu',
      'Ghar Seva',
      'Sanskar Seva',
      'Vivah Sangam',
      'Daawat',
      'Haridwar Yatra',
      'Rozgar Sangam',
    ]);
  });

  test('seven service icons use distinct premium identities', () {
    const keys = ['food', 'ghar', 'sanskar', 'vivah', 'daawat', 'yatra', 'rozgar'];
    final colors = keys.map((key) => serviceBrands[key]!.color.value).toSet();
    expect(colors.length, 7);
    expect(serviceBrands['daawat']!.icon, Icons.dinner_dining_rounded);
    expect(serviceBrands['yatra']!.icon, Icons.directions_car_filled_rounded);
    expect(serviceBrands.containsKey('seva'), isFalse);
  });
}
