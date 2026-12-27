import 'package:flutter/material.dart' show Color, Icons;
import 'package:flutter_test/flutter_test.dart';
import 'package:swad_ka_jadu/screens/customer_services_screen.dart';
import 'package:swad_ka_jadu/widgets/service_brand_poster.dart';

void main() {
  test('seven services keep the requested customer-facing order', () {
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

  test('Ghar, Daawat and Rozgar use the requested unmistakable symbols', () {
    expect(serviceBrands['ghar']!.icon, Icons.home_rounded);
    expect(serviceBrands['daawat']!.icon, Icons.room_service_rounded);
    expect(serviceBrands['rozgar']!.icon, Icons.work_rounded);
  });

  test('seven service icons keep distinct premium color identities', () {
    const keys = ['food', 'ghar', 'sanskar', 'vivah', 'daawat', 'yatra', 'rozgar'];
    final colors = keys.map((key) => serviceBrands[key]!.color.value).toSet();
    expect(colors.length, 7);
    expect(serviceBrands['rozgar']!.color, const Color(0xFF087E8B));
    expect(serviceBrands['rozgar']!.color, isNot(serviceBrands['food']!.color));
    expect(serviceBrands['yatra']!.icon, Icons.directions_car_filled_rounded);
    expect(serviceBrands.containsKey('seva'), isFalse);
  });
}
