import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class AppSettings {
  AppSettings._();
  static final AppSettings instance = AppSettings._();
  static const FlutterSecureStorage _storage = FlutterSecureStorage();
  static const _languageKey = 'swad_language_v1';
  static const _countryKey = 'swad_country_v1';
  static const _welcomeKey = 'swad_welcome_done_v1';

  final ValueNotifier<String> language = ValueNotifier<String>('hi');
  final ValueNotifier<String> country = ValueNotifier<String>('IN');
  bool welcomeCompleted = false;

  Future<void> load() async {
    language.value = await _storage.read(key: _languageKey) ?? 'hi';
    country.value = await _storage.read(key: _countryKey) ?? 'IN';
    welcomeCompleted = (await _storage.read(key: _welcomeKey)) == 'yes';
  }

  Future<void> saveSelection({required String languageCode, required String countryCode}) async {
    language.value = languageCode;
    country.value = countryCode;
    welcomeCompleted = true;
    await _storage.write(key: _languageKey, value: languageCode);
    await _storage.write(key: _countryKey, value: countryCode);
    await _storage.write(key: _welcomeKey, value: 'yes');
  }

  Future<void> changeLanguage(String languageCode) async {
    language.value = languageCode;
    await _storage.write(key: _languageKey, value: languageCode);
  }
}
