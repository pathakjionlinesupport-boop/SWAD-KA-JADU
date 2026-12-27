import 'package:flutter_test/flutter_test.dart';
import 'package:swad_ka_jadu/screens/customer_services_screen.dart';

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
}
