import 'app_settings.dart';

class PlatformRecordMetadata {
  PlatformRecordMetadata._();

  static bool isValidPhone(String value, String countryCode) {
    final phone = value.trim();
    if (countryCode.toUpperCase() == 'IN') {
      return RegExp(r'^([6-9][0-9]{9}|\\+91[6-9][0-9]{9})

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
).hasMatch(phone);
    }
    return RegExp(r'^\\+[1-9][0-9]{7,14}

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
).hasMatch(phone);
  }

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
