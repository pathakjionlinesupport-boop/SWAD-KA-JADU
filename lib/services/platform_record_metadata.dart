import 'app_settings.dart';

class PlatformRecordMetadata {
  PlatformRecordMetadata._();

  static Map<String, dynamic> current({
    required String recordId,
    required String serviceKey,
  }) => {
    'recordId': recordId,
    'serviceKey': serviceKey,
    'countryCode': AppSettings.instance.country.value,
    'countryName': AppSettings.instance.countryName.value,
    'city': AppSettings.instance.city.value,
    'currencyCode': AppSettings.instance.currencyCode.value,
  };
}
