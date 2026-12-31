import 'dart:convert';
import 'package:http/http.dart' as http;

class CurrencyConversionService {
  CurrencyConversionService._();
  static final instance = CurrencyConversionService._();
  final Map<String, double> _rates = {};
  final Map<String, DateTime> _updated = {};

  Future<double?> convertInr(double amount, String currencyCode) async {
    if (!amount.isFinite) return null;
    final code = currencyCode.trim().toUpperCase();
    if (code == 'INR') return amount;
    if (!RegExp(r'^[A-Z]{3}$').hasMatch(code)) return null;
    final key = 'INR_$code';
    final updated = _updated[key];
    if (!_rates.containsKey(key) || updated == null || DateTime.now().difference(updated) > const Duration(hours: 6)) {
      try {
        final uri = Uri.https('api.frankfurter.dev', '/v1/latest', {'base': 'INR', 'symbols': code});
        final response = await http.get(uri).timeout(const Duration(seconds: 12));
        if (response.statusCode != 200) return null;
        final json = jsonDecode(response.body);
        final rates = json is Map && json['rates'] is Map ? json['rates'] as Map : null;
        final rate = rates?[code];
        if (rate is! num || !rate.isFinite || rate <= 0) return null;
        _rates[key] = rate.toDouble();
        _updated[key] = DateTime.now();
      } catch (_) {
        return null;
      }
    }
    return amount * _rates[key]!;
  }
}
