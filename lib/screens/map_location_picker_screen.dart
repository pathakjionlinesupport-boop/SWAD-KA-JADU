import 'dart:io';
import 'package:geocoding/geocoding.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:flutter_map_cache/flutter_map_cache.dart';
import 'package:dio_cache_interceptor_file_store/dio_cache_interceptor_file_store.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../services/device_location_service.dart';
import '../theme/app_theme.dart';
import '../utils/service_localization.dart';

class MapLocationPickerScreen extends StatefulWidget {
  MapLocationPickerScreen({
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
  final TextEditingController _addressController = TextEditingController();
  bool _loading = false;
  String? _error;
  late final Future<dynamic> _cacheStoreFuture = _createCacheStore();

  static Future<dynamic> _createCacheStore() async {
    final directory = await getApplicationSupportDirectory();
    return FileCacheStore('${directory.path}${Platform.pathSeparator}OpenStreetMapTiles');
  }

  @override
  void dispose() {
    _addressController.dispose();
    super.dispose();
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

  Future<void> _searchAddress() async {
    final query = _addressController.text.trim();
    if (query.isEmpty || _loading) return;
    setState(() { _loading = true; _error = null; });
    try {
      final matches = await locationFromAddress('$query, India');
      if (matches.isEmpty) throw StateError('इस पते की जगह नहीं मिली। पूरा पता या नजदीकी लैंडमार्क लिखें।');
      final match = matches.firstWhere(
        (item) => item.latitude >= 6 && item.latitude <= 38 && item.longitude >= 68 && item.longitude <= 98,
        orElse: () => throw StateError('यह पता भारत की सीमा के बाहर मिला। कृपया हरिद्वार का सही पता लिखें।'),
      );
      final location = await DeviceLocationService.fromCoordinates(match.latitude, match.longitude);
      if (mounted) setState(() => _selected = location);
    } catch (error) {
      if (mounted) setState(() => _error = error is StateError
          ? error.message
          : 'पता खोजा नहीं जा सका। पूरा पता, शहर या नजदीकी लैंडमार्क लिखकर फिर प्रयास करें।');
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
        ? LatLng(22.9734, 78.6569)
        : LatLng(_selected!.latitude, _selected!.longitude);
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: Column(children: [
        Expanded(
          child: FutureBuilder<dynamic>(
            future: _cacheStoreFuture,
            builder: (context, cacheSnapshot) {
              if (cacheSnapshot.hasError) {
                return Center(child: Text(serviceText(context, 'नक्शा कैश शुरू नहीं हो सका: ') + '${cacheSnapshot.error}'));
              }
              if (!cacheSnapshot.hasData) {
                return Center(child: CircularProgressIndicator());
              }
              return FlutterMap(
                key: ValueKey<String>('${_selected?.latitude}:${_selected?.longitude}'),
                options: MapOptions(
                  initialCenter: center,
                  initialZoom: _selected == null ? 4.5 : 15,
                  cameraConstraint: CameraConstraint.containCenter(
                    bounds: LatLngBounds(LatLng(6, 68), LatLng(38, 98)),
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
                      maxStale: Duration(days: 30),
                    ),
                  ),
                  if (_selected != null)
                    MarkerLayer(markers: [
                      Marker(
                        point: LatLng(_selected!.latitude, _selected!.longitude),
                        width: 48,
                        height: 48,
                        child: Icon(Icons.location_pin, color: Colors.red, size: 46),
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
            TextField(
              controller: _addressController,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _searchAddress(),
              decoration: InputDecoration(
                labelText: serviceText(context, 'पता लिखकर खोजें'),
                hintText: serviceText(context, 'मोहल्ला, सड़क, होटल, घाट या लैंडमार्क'),
                prefixIcon: Icon(Icons.search_rounded),
                suffixIcon: IconButton(
                  tooltip: serviceText(context, 'पता खोजें'),
                  onPressed: _loading ? null : _searchAddress,
                  icon: Icon(Icons.arrow_forward_rounded),
                ),
              ),
            ),
            SizedBox(height: 6),
            Text(serviceText(context, 'पता खोजने के बाद मैप पर पिन जाँचें। जरूरत हो तो पिन को सही जगह टैप करके बदलें।'),
              style: TextStyle(fontSize: 11, color: AppTheme.adaptiveTextColor(AppTheme.muted))),
            SizedBox(height: 8),
            if (_loading) LinearProgressIndicator(minHeight: 3),
            if (_error != null) Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(_error!, style: TextStyle(color: Colors.red, fontSize: 12)),
            ),
            Text(_selected?.address ?? serviceText(context, 'GPS लोकेशन पाने के लिए बटन दबाएँ या नक्शे पर स्थान चुनें।'),
              maxLines: 3, overflow: TextOverflow.ellipsis,
              style: TextStyle(color: AppTheme.adaptiveTextColor(AppTheme.forest), fontWeight: FontWeight.w700)),
            SizedBox(height: 8),
            Row(children: [
              Expanded(child: OutlinedButton.icon(
                onPressed: _loading ? null : _useCurrentLocation,
                icon: Icon(Icons.my_location_rounded),
                label: Text(serviceText(context, 'मेरी GPS लोकेशन')),
              )),
              SizedBox(width: 8),
              Expanded(child: ElevatedButton.icon(
                onPressed: _selected == null || _loading ? null : () => Navigator.pop(context, _selected),
                icon: Icon(Icons.check_circle_outline_rounded),
                label: Text(serviceText(context, widget.allowSelection ? 'यही स्थान चुनें' : 'यही GPS लोकेशन रखें')),
              )),
            ]),
          ]),
        ),
      ]),
    );
  }
}
