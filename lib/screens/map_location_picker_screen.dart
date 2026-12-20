import 'dart:io';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:flutter_map_cache/flutter_map_cache.dart';
import 'package:dio_cache_interceptor_file_store/dio_cache_interceptor_file_store.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../services/device_location_service.dart';
import '../theme/app_theme.dart';

class MapLocationPickerScreen extends StatefulWidget {
  const MapLocationPickerScreen({
    super.key,
    this.initialLocation,
    this.title = 'कार्यक्रम का स्थान चुनें',
    this.allowSelection = true,
  });

  final DeliveryLocation? initialLocation;
  final String title;
  final bool allowSelection;

  @override
  State<MapLocationPickerScreen> createState() => _MapLocationPickerScreenState();
}

class _MapLocationPickerScreenState extends State<MapLocationPickerScreen> {
  DeliveryLocation? _selected;
  bool _loading = false;
  String? _error;
  late final Future<dynamic> _cacheStoreFuture = _createCacheStore();

  static Future<dynamic> _createCacheStore() async {
    final directory = await getApplicationSupportDirectory();
    return FileCacheStore('${directory.path}${Platform.pathSeparator}OpenStreetMapTiles');
  }

  @override
  void initState() {
    super.initState();
    _selected = widget.initialLocation;
    if (_selected == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _useCurrentLocation());
    }
  }

  Future<void> _useCurrentLocation() async {
    setState(() { _loading = true; _error = null; });
    try {
      final point = await DeviceLocationService.current();
      if (!mounted) return;
      setState(() => _selected = point);
    } catch (error) {
      if (mounted) setState(() => _error = error is StateError ? error.message : 'GPS लोकेशन नहीं मिल सकी।');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _choose(LatLng point) async {
    if (point.latitude < 6 || point.latitude > 38 ||
        point.longitude < 68 || point.longitude > 98) {
      setState(() => _error = 'कृपया भारत की सीमा के भीतर कार्यक्रम का स्थान चुनें।');
      return;
    }
    setState(() { _loading = true; _error = null; });
    try {
      final location = await DeviceLocationService.fromCoordinates(point.latitude, point.longitude);
      if (mounted) setState(() => _selected = location);
    } catch (_) {
      if (mounted) setState(() => _selected = DeliveryLocation(
        latitude: point.latitude,
        longitude: point.longitude,
        address: 'चुना गया स्थान: ${point.latitude.toStringAsFixed(6)}, ${point.longitude.toStringAsFixed(6)}',
      ));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final center = _selected == null
        ? const LatLng(22.9734, 78.6569)
        : LatLng(_selected!.latitude, _selected!.longitude);
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: Column(children: [
        Expanded(
          child: FutureBuilder<dynamic>(
            future: _cacheStoreFuture,
            builder: (context, cacheSnapshot) {
              if (cacheSnapshot.hasError) {
                return Center(child: Text('नक्शा कैश शुरू नहीं हो सका: ${cacheSnapshot.error}'));
              }
              if (!cacheSnapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              return FlutterMap(
                key: ValueKey<String>('${_selected?.latitude}:${_selected?.longitude}'),
                options: MapOptions(
                  initialCenter: center,
                  initialZoom: _selected == null ? 4.5 : 15,
                  cameraConstraint: CameraConstraint.containCenter(
                    bounds: LatLngBounds(const LatLng(6, 68), const LatLng(38, 98)),
                  ),
                  onTap: widget.allowSelection ? (_, point) => _choose(point) : null,
                ),
                children: [
                  TileLayer(
                    urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.swadkajadu.swad_ka_jadu',
                    maxZoom: 19,
                    tileProvider: CachedTileProvider(
                      store: cacheSnapshot.data!,
                      maxStale: const Duration(days: 30),
                    ),
                  ),
                  if (_selected != null)
                    MarkerLayer(markers: [
                      Marker(
                        point: LatLng(_selected!.latitude, _selected!.longitude),
                        width: 48,
                        height: 48,
                        child: const Icon(Icons.location_pin, color: Colors.red, size: 46),
                      ),
                    ]),
                  RichAttributionWidget(
                    attributions: [TextSourceAttribution('© OpenStreetMap contributors')],
                  ),
                ],
              );
            },
          ),
        ),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          decoration: BoxDecoration(color: Theme.of(context).scaffoldBackgroundColor,
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(.08), blurRadius: 12)]),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (_loading) const LinearProgressIndicator(minHeight: 3),
            if (_error != null) Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(_error!, style: const TextStyle(color: Colors.red, fontSize: 12)),
            ),
            Text(_selected?.address ?? 'GPS लोकेशन पाने के लिए बटन दबाएँ या नक्शे पर स्थान चुनें।',
              maxLines: 3, overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: AppTheme.forest, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Row(children: [
              Expanded(child: OutlinedButton.icon(
                onPressed: _loading ? null : _useCurrentLocation,
                icon: const Icon(Icons.my_location_rounded),
                label: const Text('मेरी GPS लोकेशन'),
              )),
              const SizedBox(width: 8),
              Expanded(child: ElevatedButton.icon(
                onPressed: _selected == null || _loading ? null : () => Navigator.pop(context, _selected),
                icon: const Icon(Icons.check_circle_outline_rounded),
                label: Text(widget.allowSelection ? 'यही स्थान चुनें' : 'यही GPS लोकेशन रखें'),
              )),
            ]),
          ]),
        ),
      ]),
    );
  }
}
