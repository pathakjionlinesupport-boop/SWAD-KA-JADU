import 'dart:convert';
import 'package:http/http.dart' as http;

class WorldCountry {
  const WorldCountry({required this.code, required this.name, required this.currencyCode, required this.currencyName, required this.currencySymbol});
  final String code;
  final String name;
  final String currencyCode;
  final String currencyName;
  final String currencySymbol;

  factory WorldCountry.fromJson(Map<String, dynamic> json) {
    final currencies = json['currencies'] is Map ? Map<String, dynamic>.from(json['currencies'] as Map) : <String, dynamic>{};
    final first = currencies.entries.isEmpty ? null : currencies.entries.first;
    final currency = first?.value is Map ? Map<String, dynamic>.from(first!.value as Map) : <String, dynamic>{};
    return WorldCountry(
      code: (json['cca2'] ?? '').toString().toUpperCase(),
      name: (json['name'] is Map ? (json['name']['common'] ?? '') : '').toString(),
      currencyCode: first?.key ?? '',
      currencyName: (currency['name'] ?? '').toString(),
      currencySymbol: (currency['symbol'] ?? first?.key ?? '').toString(),
    );
  }

  factory WorldCountry.fromCountriesNow(Map<String, dynamic> json) {
    final currency = (json['currency'] ?? '').toString().toUpperCase();
    return WorldCountry(
      code: (json['iso2'] ?? '').toString().toUpperCase(),
      name: (json['name'] ?? '').toString(),
      currencyCode: currency,
      currencyName: currency,
      currencySymbol: currency,
    );
  }
}

class WorldDirectoryService {
  WorldDirectoryService._();
  static final instance = WorldDirectoryService._();
  List<WorldCountry>? _cache;

  Future<List<WorldCountry>> countries({bool refresh = false}) async {
    if (!refresh && _cache != null) return _cache!;
    try {
      final response = await http.get(
        Uri.parse('https://restcountries.com/v3.1/all?fields=name,cca2,currencies'),
        headers: const {'accept': 'application/json'},
      ).timeout(const Duration(seconds: 15));
      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        if (decoded is List) {
          final result = decoded.whereType<Map>()
              .map((row) => WorldCountry.fromJson(Map<String, dynamic>.from(row)))
              .where((country) => country.code.length == 2 && country.name.isNotEmpty)
              .toList()
            ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
          if (result.isNotEmpty) {
            _cache = List.unmodifiable(result);
            return _cache!;
          }
        }
      }
    } catch (_) {
      // Try the secondary directory below; never expose technical errors to customers.
    }

    try {
      final response = await http.get(
        Uri.parse('https://countriesnow.space/api/v0.1/countries/currency'),
        headers: const {'accept': 'application/json'},
      ).timeout(const Duration(seconds: 15));
      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        final rows = decoded is Map && decoded['data'] is List ? decoded['data'] as List : const [];
        final result = rows.whereType<Map>()
            .map((row) => WorldCountry.fromCountriesNow(Map<String, dynamic>.from(row)))
            .where((country) => country.code.length == 2 && country.name.isNotEmpty)
            .toList()
          ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
        if (result.isNotEmpty) {
          _cache = List.unmodifiable(result);
          return _cache!;
        }
      }
    } catch (_) {
      // A localized, non-technical message is shown by the welcome screen.
    }
    throw StateError('Country directory unavailable');
  }
}
