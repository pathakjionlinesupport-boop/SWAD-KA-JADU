import 'package:flutter/material.dart';
import '../services/app_settings.dart';
import '../services/currency_conversion_service.dart';

class GlobalMoneyText extends StatelessWidget {
  const GlobalMoneyText({super.key, required this.amountInr, this.style, this.textAlign});
  final double amountInr;
  final TextStyle? style;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) {
    final code = AppSettings.instance.currencyCode.value;
    if (code == 'INR' || code.isEmpty) {
      return Text('₹${amountInr.toStringAsFixed(2)}', style: style, textAlign: textAlign);
    }
    return FutureBuilder<double?>(
      future: CurrencyConversionService.instance.convertInr(amountInr, code),
      builder: (context, snapshot) {
        final converted = snapshot.data;
        return Text(
          converted == null
            ? 'INR ${amountInr.toStringAsFixed(2)} · $code rate unavailable'
            : '$code ${converted.toStringAsFixed(2)}',
          style: style,
          textAlign: textAlign,
        );
      },
    );
  }
}
