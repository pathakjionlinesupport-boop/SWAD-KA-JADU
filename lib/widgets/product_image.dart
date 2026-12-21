import 'dart:convert';
import 'package:flutter/material.dart';

/// Supports existing HTTPS links and small JPEGs stored in the product document.
Widget productImage(String value, {BoxFit fit = BoxFit.contain, Widget? fallback}) {
  final missing = fallback ?? const Icon(Icons.restaurant_rounded);
  final url = value.trim();
  if (url.isEmpty) return missing;
  if (url.startsWith('data:image/jpeg;base64,')) {
    try {
      final bytes = base64Decode(url.substring('data:image/jpeg;base64,'.length));
      return Image.memory(bytes, fit: fit, errorBuilder: (_, __, ___) => missing);
    } catch (_) {
      return missing;
    }
  }
  return Image.network(url, fit: fit, errorBuilder: (_, __, ___) => missing);
}
