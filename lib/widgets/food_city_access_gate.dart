import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../services/device_location_service.dart';
import '../utils/service_localization.dart';

class FoodCityAccessGate extends StatefulWidget {
  const FoodCityAccessGate({super.key, required this.child});
  final Widget child;
  @override
  State<FoodCityAccessGate> createState() => _FoodCityAccessGateState();
}

class _FoodCityAccessGateState extends State<FoodCityAccessGate> {
  static const _storage = FlutterSecureStorage();
  String? _city;
  bool _loading = true;
  final _cityController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _resolveCity();
  }

  @override
  void dispose() {
    _cityController.dispose();
    super.dispose();
  }

  Future<void> _resolveCity() async {
    String? selected;
    try {
      final location = await DeviceLocationService.current();
      if (location.city.trim().isNotEmpty) selected = location.city.trim();
    } catch (_) {
      // GPS denial/offline: fall back to the customer's saved manual city.
    }
    if (selected == null || selected.trim().isEmpty) {
      selected = await _storage.read(key: 'seva_food_city_v1');
    }
    if (!mounted) return;
    setState(() { _city = selected; _loading = false; });
    if (selected == null || selected.isEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _chooseCity());
    }
  }

  Future<void> _chooseCity() async {
    _cityController.text = _city ?? '';
    final value = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: Text(serviceText(context, 'अपना शहर चुनें')),
        content: TextField(
          controller: _cityController,
          textCapitalization: TextCapitalization.words,
          decoration: InputDecoration(labelText: serviceText(context, 'शहर का नाम'), hintText: serviceText(context, 'जैसे हरिद्वार')),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text(serviceText(context, 'बाद में'))),
          FilledButton(onPressed: () {
            final city = _cityController.text.trim();
            if (city.isNotEmpty) Navigator.pop(context, city);
          }, child: Text(serviceText(context, 'शहर सेव करें'))),
        ],
      ),
    );
    if (value == null || value.trim().isEmpty) return;
    await _storage.write(key: 'seva_food_city_v1', value: value.trim());
    if (mounted) setState(() => _city = value.trim());
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    if (_city == null || _city!.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text(serviceText(context, 'खाने की सेवा'))),
        body: Center(child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(serviceText(context, 'खाने की सेवा देखने के लिए अपना शहर चुनें।'), textAlign: TextAlign.center),
            const SizedBox(height: 12),
            FilledButton(onPressed: _chooseCity, child: Text(serviceText(context, 'शहर चुनें'))),
          ]),
        )),
      );
    }
    final normalizedCity = _city!.trim().toLowerCase();
    final cityId = normalizedCity == 'haridwar' || normalizedCity == 'हरिद्वार'
        ? 'haridwar'
        : base64Url.encode(utf8.encode(normalizedCity)).replaceAll('=', '');
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.doc('foodCityControls/' + cityId).snapshots(),
      builder: (context, snapshot) {
        final enabled = cityId == 'haridwar'
            ? (snapshot.data?.data()?['enabled'] != false)
            : (snapshot.data?.data()?['enabled'] == true);
        if (snapshot.hasError || !enabled) {
          return Scaffold(
            appBar: AppBar(title: Text(serviceText(context, 'खाने की सेवा'))),
            body: Center(child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text(cityId == 'haridwar'
                    ? serviceText(context, 'खाने की सेवा अभी अस्थायी रूप से बंद है। कृपया बाद में प्रयास करें।')
                    : serviceText(context, 'यह सेवा कुछ समय में आपके स्थान पर चालू होगी'),
                    textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                Text('${serviceText(context, 'चुना गया शहर:')} $_city'),
                TextButton(onPressed: _chooseCity, child: Text(serviceText(context, 'शहर बदलें'))),
              ]),
            )),
          );
        }
        if (snapshot.hasError || !enabled) return Scaffold(
          appBar: AppBar(title: Text(serviceText(context, 'खाने की सेवा'))),
          body: Center(child: Text(serviceText(context, 'खाने की सेवा अभी अस्थायी रूप से बंद है। कृपया बाद में प्रयास करें।'))),
        );
        return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance.doc('serviceControls/current').snapshots(),
          builder: (context, serviceSnapshot) {
            if (serviceSnapshot.data?.data()?['food'] == false || serviceSnapshot.data?.data()?['restaurantMarketplace'] == false) {
              return Scaffold(
                appBar: AppBar(title: Text(serviceText(context, 'खाने की सेवा'))),
                body: Center(child: Text(serviceText(context, 'खाने की सेवा अभी Admin द्वारा बंद है।'))),
              );
            }
            return FoodCityScope(city: _city!, child: widget.child);
          },
        );
      },
    );
  }
}

class FoodCityScope extends InheritedWidget {
  const FoodCityScope({super.key, required this.city, required super.child});
  final String city;
  static String? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<FoodCityScope>()?.city;
  @override
  bool updateShouldNotify(FoodCityScope oldWidget) => city != oldWidget.city;
}
