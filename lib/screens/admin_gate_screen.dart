import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'dart:async';
import '../services/owner_security_service.dart';
import '../services/owner_pin_policy.dart';
import '../services/auth_link_inbox.dart';
import '../theme/app_theme.dart';
import 'admin_home_screen.dart';

class AdminGateScreen extends StatefulWidget {
  const AdminGateScreen({super.key});

  @override
  State<AdminGateScreen> createState() => _AdminGateScreenState();
}

class _AdminGateScreenState extends State<AdminGateScreen> {
  final TextEditingController _pin = TextEditingController();
  bool _busy = false;
  String? _error;

  Future<void> _continue() async {
    if (_busy) return;

    // On a fresh install, the owner creates a private PIN after opening
    // the hidden seven-tap entry. There is no shared/default PIN.
    final configured = await OwnerSecurityService.instance.isConfigured;
    if (!mounted) return;
    if (!configured) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => _SetOwnerPinScreen()),
      );
      return;
    }

    if (await OwnerSecurityService.instance.isAttemptLocked()) {
      setState(() => _error = 'बहुत प्रयास हुए। एक मिनट बाद कोशिश करें।');
      return;
    }

    setState(() { _busy = true; _error = null; });
    final valid = await OwnerSecurityService.instance.verify(_pin.text);
    if (!mounted) return;
    setState(() => _busy = false);

    if (!valid) {
      final locked = await OwnerSecurityService.instance.recordFailedPinAttempt();
      if (!mounted) return;
      setState(() => _error = locked
          ? '5 गलत प्रयास हो चुके हैं। एक मिनट के लिए प्रवेश लॉक है।'
          : 'मास्टर कोड सही नहीं है।');
      return;
    }

    await OwnerSecurityService.instance.clearFailedAttempts();
    if (!mounted) return;
    // Keep the approved Firebase admin session between app launches.
    // Once this device has a valid, verified admin session, the owner PIN
    // is the only interactive check on subsequent admin entries.
    const approvedAdminEmails = {
      'swadkajaaduindia@gmail.com',
      'pathakjionlinesupport@gmail.com',
    };
    final currentUser = FirebaseAuth.instance.currentUser;
    final hasVerifiedAdminSession = currentUser != null &&
        currentUser.emailVerified &&
        approvedAdminEmails.contains(currentUser.email?.trim().toLowerCase());

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => hasVerifiedAdminSession
            ? const AdminHomeScreen()
            : const AdminSecondCheckScreen(),
      ),
    );
  }

  @override
  void dispose() {
    _pin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppTheme.cream,
    appBar: AppBar(title: const Text('OWNER VERIFICATION')),
    body: Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.shield_rounded, size: 64, color: AppTheme.emerald),
              const SizedBox(height: 18),
              const Text('एडमिन मास्टर सुरक्षा', style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold, color: AppTheme.forest)),
              const SizedBox(height: 8),
              const Text('आगे बढ़ने के लिए 6 अंकों का मास्टर कोड डालें।', textAlign: TextAlign.center),
              const SizedBox(height: 22),
              TextField(controller: _pin, keyboardType: TextInputType.number, obscureText: true, maxLength: 6, decoration: const InputDecoration(labelText: '6 अंकों का मास्टर कोड', border: OutlineInputBorder())),
              if (_error != null) Padding(padding: const EdgeInsets.only(bottom: 12), child: Text(_error!, style: const TextStyle(color: Colors.black))),
              SizedBox(width: double.infinity, child: ElevatedButton(onPressed: _busy ? null : _continue, child: Text(_busy ? 'जाँच हो रही है…' : 'आगे बढ़ें'))),
              const SizedBox(height: 12),
              const Text('कोड डिवाइस के सुरक्षित स्टोरेज में रखा जाता है।', textAlign: TextAlign.center, style: TextStyle(fontSize: 11, color: AppTheme.muted)),
            ],
          ),
        ),
      ),
    ),
  );
}

class _SetOwnerPinScreen extends StatefulWidget {
  @override
  State<_SetOwnerPinScreen> createState() => _SetOwnerPinScreenState();
}

class _SetOwnerPinScreenState extends State<_SetOwnerPinScreen> {
  final TextEditingController _first = TextEditingController();
  final TextEditingController _second = TextEditingController();
  String? _error;

  Future<void> _save() async {
    if (!OwnerPinPolicy.matches(_first.text, _second.text)) {
      setState(() => _error = 'दोनों जगह एक जैसा 6 अंकों का कोड डालें।');
      return;
    }
    await OwnerSecurityService.instance.setPin(_first.text);
    if (!mounted) return;
    Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const AdminSecondCheckScreen()));
  }

  @override
  void dispose() {
    _first.dispose();
    _second.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('मास्टर कोड सेट करें')),
    body: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text('पहली बार मालिक सेटअप: अपना निजी 6 अंकों का मास्टर कोड बनाएँ।', textAlign: TextAlign.center),
          const SizedBox(height: 20),
          TextField(controller: _first, keyboardType: TextInputType.number, obscureText: true, maxLength: 6, decoration: const InputDecoration(labelText: 'नया मास्टर कोड', border: OutlineInputBorder())),
          TextField(controller: _second, keyboardType: TextInputType.number, obscureText: true, maxLength: 6, decoration: const InputDecoration(labelText: 'दोबारा कोड डालें', border: OutlineInputBorder())),
          if (_error != null) Text(_error!, style: const TextStyle(color: Colors.black)),
          SizedBox(width: double.infinity, child: ElevatedButton(onPressed: _save, child: const Text('कोड सुरक्षित करें'))),
        ],
      ),
    ),
  );
}

class AdminSecondCheckScreen extends StatefulWidget {
  const AdminSecondCheckScreen({super.key});

  @override
  State<AdminSecondCheckScreen> createState() => _AdminSecondCheckScreenState();
}

class _AdminSecondCheckScreenState extends State<AdminSecondCheckScreen> {
  static const Map<String, String> _approvedAdmins = {
    '9877839519': 'swadkajaaduindia@gmail.com',
    '9311519518': 'pathakjionlinesupport@gmail.com',
  };
  static const _storage = FlutterSecureStorage();
  static const _pendingEmailKey = 'swad_admin_pending_email_v1';
  static const _pendingPhoneKey = 'swad_admin_pending_phone_v1';

  final _phone = TextEditingController();
  String? _email;
  bool _sending = false;
  bool _checking = false;
  bool _linkSent = false;
  String? _error;
  StreamSubscription<Uri>? _linkSubscription;

  @override
  void initState() {
    super.initState();
    _email = _approvedAdmins.values.first;
    _linkSubscription = AuthLinkInbox.instance.links.listen(
      _handleIncomingLink,
      onError: (Object error) => debugPrint('Admin sign-in link error: $error'),
    );
    final pendingLink = AuthLinkInbox.instance.takePending();
    if (pendingLink != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _handleIncomingLink(pendingLink);
      });
    }
  }

  @override
  void dispose() {
    _linkSubscription?.cancel();
    _phone.dispose();
    super.dispose();
  }

  void _showError(String message) {
    if (mounted) setState(() => _error = message);
  }

  Future<void> _sendVerificationLink() async {
    if (_sending || _checking) return;
    final phone = _phone.text.trim();
    final email = (_email ?? '').trim().toLowerCase();
    if (_approvedAdmins[phone] != email) {
      _showError('मोबाइल नंबर और स्वीकृत Gmail का जोड़ा सही नहीं है।');
      return;
    }
    if (Firebase.apps.isEmpty) {
      _showError('Firebase उपलब्ध नहीं है। इंटरनेट और Firebase सेटिंग जाँचें।');
      return;
    }

    setState(() {
      _sending = true;
      _error = null;
      _linkSent = false;
    });
    try {
      await _storage.write(key: _pendingEmailKey, value: email);
      await _storage.write(key: _pendingPhoneKey, value: phone);
      await FirebaseAuth.instance.sendSignInLinkToEmail(
        email: email,
        actionCodeSettings: ActionCodeSettings(
          url: 'https://swad-ka-jadu.firebaseapp.com',
          handleCodeInApp: true,
          androidPackageName: 'com.swadkajadu.swad_ka_jadu',
          androidInstallApp: true,
          androidMinimumVersion: '23',
        ),
      );
      if (!mounted) return;
      setState(() => _linkSent = true);
    } on FirebaseAuthException catch (error) {
      _showError(error.message ?? 'Gmail सत्यापन लिंक नहीं भेजी जा सकी।');
    } catch (error) {
      debugPrint('Admin email-link send failed: $error');
      _showError('Gmail लिंक भेजने में समस्या आई। Firebase सेटिंग जाँचें।');
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _handleIncomingLink(Uri uri) async {
    if (!mounted || _checking || Firebase.apps.isEmpty) return;
    final link = uri.toString();
    final auth = FirebaseAuth.instance;
    if (!auth.isSignInWithEmailLink(link)) return;

    setState(() {
      _checking = true;
      _error = null;
    });
    try {
      final savedEmail = await _storage.read(key: _pendingEmailKey);
      final savedPhone = await _storage.read(key: _pendingPhoneKey);
      if (savedEmail == null || savedPhone == null ||
          _approvedAdmins[savedPhone] != savedEmail) {
        _showError('एडमिन सत्यापन का सुरक्षित अनुरोध नहीं मिला। PIN दोबारा जाँचें।');
        return;
      }
      final credential = await auth.signInWithEmailLink(
        email: savedEmail,
        emailLink: link,
      );
      final verifiedEmail = credential.user?.email?.trim().toLowerCase();
      if (verifiedEmail != savedEmail) {
        await auth.signOut();
        _showError('सत्यापित Gmail स्वीकृत एडमिन Gmail से मेल नहीं खाती।');
        return;
      }
      await _storage.delete(key: _pendingEmailKey);
      await _storage.delete(key: _pendingPhoneKey);
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const AdminHomeScreen()),
      );
    } on FirebaseAuthException catch (error) {
      _showError(error.message ?? 'Gmail सत्यापन पूरा नहीं हो सका।');
    } catch (error) {
      debugPrint('Admin email-link verification failed: $error');
      _showError('Gmail सत्यापन में समस्या आई। लिंक दोबारा खोलें।');
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('एडमिन Gmail सत्यापन')),
    body: Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.verified_user_rounded, size: 58, color: AppTheme.emerald),
              const SizedBox(height: 16),
              const Text(
                'दूसरी सुरक्षा जाँच',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppTheme.forest),
              ),
              const SizedBox(height: 8),
              const Text(
                'अपना स्वीकृत मोबाइल नंबर और उससे जुड़ा Gmail चुनें। एडमिन पैनल Gmail लिंक सत्यापित होने के बाद ही खुलेगा।',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              TextField(
                controller: _phone,
                keyboardType: TextInputType.phone,
                maxLength: 10,
                decoration: const InputDecoration(
                  labelText: 'स्वीकृत मोबाइल नंबर',
                  border: OutlineInputBorder(),
                ),
              ),
              DropdownButtonFormField<String>(
                value: _email,
                decoration: const InputDecoration(
                  labelText: 'स्वीकृत Gmail पता',
                  border: OutlineInputBorder(),
                ),
                items: _approvedAdmins.values
                    .map((email) => DropdownMenuItem(value: email, child: Text(email)))
                    .toList(),
                onChanged: _sending || _checking
                    ? null
                    : (value) => setState(() => _email = value),
              ),
              if (_linkSent) ...[
                const SizedBox(height: 12),
                const Text(
                  'Gmail पर सत्यापन लिंक भेज दी गई है। उसी डिवाइस पर ईमेल खोलकर लिंक दबाएँ।',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppTheme.forest),
                ),
              ],
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(_error!, textAlign: TextAlign.center, style: const TextStyle(color: Colors.black)),
              ],
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _sending || _checking ? null : _sendVerificationLink,
                  child: Text(
                    _checking
                        ? 'Gmail सत्यापन जाँचा जा रहा है…'
                        : _sending
                            ? 'लिंक भेजी जा रही है…'
                            : 'Gmail सत्यापन लिंक भेजें',
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
