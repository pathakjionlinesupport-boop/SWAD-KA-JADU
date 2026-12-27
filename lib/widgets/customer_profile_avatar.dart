import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import '../theme/app_theme.dart';
import '../utils/service_localization.dart';

class CustomerProfileAvatar extends StatefulWidget {
  final double size;
  const CustomerProfileAvatar({super.key, this.size = 88});
  @override
  State<CustomerProfileAvatar> createState() => _CustomerProfileAvatarState();
}
class _CustomerProfileAvatarState extends State<CustomerProfileAvatar> {
  static const FlutterSecureStorage _storage = FlutterSecureStorage();
  final ImagePicker _picker = ImagePicker();
  String? _photoPath;
  bool _busy = false;
  String? get _uid => FirebaseAuth.instance.currentUser?.uid;
  String get _storageKey => 'swad_customer_profile_photo_path_v1_${_uid ?? 'local'}';
  @override
  void initState() { super.initState(); _loadPhoto(); }
  Future<void> _loadPhoto() async {
    final path = await _storage.read(key: _storageKey);
    if (!mounted) return;
    setState(() => _photoPath = path != null && File(path).existsSync() ? path : null);
  }
  Future<void> _takePhoto() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      // Camera is the only source; no gallery or file picker is offered.
      final captured = await _picker.pickImage(source: ImageSource.camera, preferredCameraDevice: CameraDevice.front, imageQuality: 85, maxWidth: 1000);
      if (captured == null) return;
      final directory = await getApplicationSupportDirectory();
      final uid = _uid ?? 'local';
      final saved = await File(captured.path).copy('${directory.path}/swad_customer_profile_$uid.jpg');
      await _storage.write(key: _storageKey, value: saved.path);
      if (mounted) setState(() => _photoPath = saved.path);
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(serviceText(context, 'कैमरा फोटो सेव नहीं हो सकी। कैमरा अनुमति जाँचें।'))));
      debugPrint('Customer camera profile photo failed: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
  @override
  Widget build(BuildContext context) {
    final hasPhoto = _photoPath != null && File(_photoPath!).existsSync();
    return Semantics(
      button: true,
      label: serviceText(context, 'कैमरे से प्रोफाइल फोटो लें'),
      child: InkWell(
        onTap: _takePhoto,
        customBorder: const CircleBorder(),
        child: Stack(children: [
          Container(
            width: widget.size,
            height: widget.size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppTheme.gold.withOpacity(.2),
              border: Border.all(color: AppTheme.gold.withOpacity(.85), width: 2),
              image: hasPhoto ? DecorationImage(image: FileImage(File(_photoPath!)), fit: BoxFit.cover) : null,
            ),
            child: hasPhoto ? null : const Icon(Icons.person_rounded, color: AppTheme.gold, size: 44),
          ),
          Positioned(
            right: 0, bottom: 0,
            child: Container(
              width: 30, height: 30,
              decoration: BoxDecoration(color: AppTheme.gold, shape: BoxShape.circle, border: Border.all(color: AppTheme.forest, width: 1.5)),
              child: _busy ? const Padding(padding: EdgeInsets.all(7), child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.camera_alt_rounded, color: AppTheme.forest, size: 17),
            ),
          ),
        ]),
      ),
    );
  }
}
