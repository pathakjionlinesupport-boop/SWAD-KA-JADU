import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class AppSettings {
  AppSettings._();
  static final AppSettings instance = AppSettings._();
  static const FlutterSecureStorage _storage = FlutterSecureStorage();
  static const _languageKey = 'swad_language_v1';
  static const _countryKey = 'swad_country_v1';
  static const _countryNameKey = 'swad_country_name_v1';
  static const _currencyKey = 'swad_currency_code_v1';
  static const _cityKey = 'swad_city_v1';
  static const _welcomeKey = 'swad_welcome_done_v1';
  static const _themeModeKey = 'swad_theme_mode_v1';

  final ValueNotifier<String> language = ValueNotifier<String>('hi');
  final ValueNotifier<String> themeMode = ValueNotifier<String>('system');
  final ValueNotifier<String> country = ValueNotifier<String>('IN');
  final ValueNotifier<String> countryName = ValueNotifier<String>('India');
  final ValueNotifier<String> currencyCode = ValueNotifier<String>('INR');
  final ValueNotifier<String> city = ValueNotifier<String>('');
  bool welcomeCompleted = false;

  static String _supportedLanguage(String? value) => value == 'en' ? 'en' : 'hi';

  Future<void> load() async {
    language.value = _supportedLanguage(await _storage.read(key: _languageKey));
    country.value = (await _storage.read(key: _countryKey) ?? 'IN').toUpperCase();
    countryName.value = await _storage.read(key: _countryNameKey) ?? (country.value == 'IN' ? 'India' : country.value);
    currencyCode.value = (await _storage.read(key: _currencyKey) ?? (country.value == 'IN' ? 'INR' : '')).toUpperCase();
    city.value = await _storage.read(key: _cityKey) ?? (country.value == 'IN' ? 'Haridwar' : '');
    welcomeCompleted = (await _storage.read(key: _welcomeKey)) == 'yes';
    final savedThemeMode = await _storage.read(key: _themeModeKey) ?? 'system';
    themeMode.value = const {'system', 'light', 'dark'}.contains(savedThemeMode) ? savedThemeMode : 'system';
  }

  Future<void> saveSelection({required String languageCode, required String countryCode, String? countryDisplayName, String? currency, String? cityName}) async {
    language.value = _supportedLanguage(languageCode);
    country.value = countryCode.toUpperCase();
    countryName.value = (countryDisplayName ?? countryCode).trim();
    currencyCode.value = (currency ?? '').toUpperCase();
    city.value = (cityName ?? '').trim();
    welcomeCompleted = true;
    await _storage.write(key: _languageKey, value: language.value);
    await _storage.write(key: _countryKey, value: countryCode.toUpperCase());
    await _storage.write(key: _countryNameKey, value: countryName.value);
    await _storage.write(key: _currencyKey, value: currencyCode.value);
    await _storage.write(key: _cityKey, value: city.value);
    await _storage.write(key: _welcomeKey, value: 'yes');
  }

  Future<void> changeLanguage(String languageCode) async {
    language.value = _supportedLanguage(languageCode);
    await _storage.write(key: _languageKey, value: language.value);
  }

  Future<void> changeThemeMode(String mode) async {
    if (!const {'system', 'light', 'dark'}.contains(mode)) return;
    themeMode.value = mode;
    await _storage.write(key: _themeModeKey, value: mode);
  }
}
