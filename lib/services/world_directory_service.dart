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
}

class WorldDirectoryService {
  WorldDirectoryService._();
  static final instance = WorldDirectoryService._();
  List<WorldCountry>? _cache;

  Future<List<WorldCountry>> countries({bool refresh = false}) async {
    if (!refresh && _cache != null) return _cache!;
    final response = await http.get(
      Uri.parse('https://restcountries.com/v3.1/all?fields=name,cca2,currencies'),
      headers: const {'accept': 'application/json'},
    ).timeout(const Duration(seconds: 15));
    if (response.statusCode != 200) throw StateError('देशों की सूची सर्वर से नहीं मिली (HTTP ${response.statusCode})।');
    final decoded = jsonDecode(response.body);
    if (decoded is! List) throw const FormatException('देशों की सूची का प्रारूप गलत है।');
    final result = decoded.whereType<Map>().map((row) => WorldCountry.fromJson(Map<String, dynamic>.from(row)))
      .where((country) => country.code.length == 2 && country.name.isNotEmpty)
      .toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    if (result.isEmpty) throw const FormatException('देशों की सूची खाली है।');
    _cache = List.unmodifiable(result);
    return _cache!;
  }
}
