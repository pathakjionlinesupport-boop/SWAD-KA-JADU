import 'package:flutter/material.dart';
import '../services/menu_item_store.dart';
import 'global_money_text.dart';

/// Displays the actual sale price, original price and savings together.
class OfferPrice extends StatelessWidget {
  const OfferPrice({super.key, required this.item, required this.priceColor});
  final MenuItem item;
  final Color priceColor;

  @override
  Widget build(BuildContext context) {
    final hasOffer = item.discountPercent > 0;
    final hi = Localizations.localeOf(context).languageCode != 'en';
    final savings = item.price - item.salePrice;
    return Wrap(
      spacing: 6,
      runSpacing: 3,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        GlobalMoneyText(amountInr: hasOffer ? item.salePrice : item.price,
          style: TextStyle(color: priceColor, fontWeight: FontWeight.w900, fontSize: 14)),
        if (hasOffer) ...[
          GlobalMoneyText(amountInr: item.price,
            style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant,
              decoration: TextDecoration.lineThrough, fontSize: 12)),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
            decoration: BoxDecoration(color: const Color(0xff176b45),
              borderRadius: BorderRadius.circular(6)),
            child: Text(hi ? '${item.discountPercent}% छूट' : '${item.discountPercent}% OFF',
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 10)),
          ),
          Row(mainAxisSize: MainAxisSize.min, children: [
            Text(hi ? 'बचत ' : 'Save ', style: TextStyle(color: priceColor, fontWeight: FontWeight.w600, fontSize: 11)),
            GlobalMoneyText(amountInr: savings, style: TextStyle(color: priceColor, fontWeight: FontWeight.w600, fontSize: 11)),
          ]),
        ],
      ],
    );
  }
}
