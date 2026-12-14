import 'package:flutter/material.dart';
import '../services/owner_security_service.dart';
import '../theme/app_theme.dart';
import 'admin_home_screen.dart';

class AdminGateScreen extends StatefulWidget {
  const AdminGateScreen({super.key});

  @override
  State<AdminGateScreen> createState() => _AdminGateScreenState();
}

class _AdminGateScreenState extends State<AdminGateScreen> {
  final _pin = TextEditingController();
  bool _busy = false;
  String? _error;
  int _attempts = 0;
  DateTime? _lockedUntil;

  Future<void> _continue() async {
    if (_busy) return;
    if (_lockedUntil != null && DateTime.now().isBefore(_lockedUntil!)) {
      setState(() => _error = 'बहुत प्रयास हुए। कुछ देर बाद कोशिश करें।');
      return;
    }
    setState(() { _busy = true; _error = null; });
    final valid = await OwnerSecurityService.instance.verify(_pin.text);
    if (!mounted) return;
    setState(() => _busy = false);
    if (!valid) {
      _attempts++;
      if (_attempts >= 5) {
        _lockedUntil = DateTime.now().add(const Duration(minutes: 1));
        _attempts = 0;
      }
      setState(() => _error = 'मास्टर कोड सही नहीं है।');
      return;
    }
    _attempts = 0;
    final configured = await OwnerSecurityService.instance.isConfigured;
    if (!mounted) return;
    if (!configured) {
      Navigator.of(context).pushReplacement(MaterialPageRoute(
        builder: (_) => _SetOwnerPinScreen(),
      ));
    } else {
      Navigator.of(context).pushReplacement(MaterialPageRoute(
        builder: (_) => const AdminSecondCheckScreen(),
      ));
    }
  }

  @override
  void dispose() { _pin.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppTheme.cream,
    appBar: AppBar(title: const Text('OWNER VERIFICATION')),
    body: Center(child: SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 420),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.shield_rounded, size: 64, color: AppTheme.emerald),
          const SizedBox(height: 18),
          const Text('एडमिन मास्टर सुरक्षा', style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold, color: AppTheme.forest)),
          const SizedBox(height: 8),
          const Text('आगे बढ़ने के लिए 6 अंकों का मास्टर कोड डालें।', textAlign: TextAlign.center),
          const SizedBox(height: 22),
          TextField(controller: _pin, keyboardType: TextInputType.number, obscureText: true, maxLength: 6,
            decoration: const InputDecoration(labelText: '6 अंकों का मास्टर कोड', border: OutlineInputBorder())),
          if (_error != null) Padding(padding: const EdgeInsets.only(bottom: 12), child: Text(_error!, style: const TextStyle(color: Colors.red))),
          SizedBox(width: double.infinity, child: ElevatedButton(onPressed: _busy ? null : _continue, child: Text(_busy ? 'जाँच हो रही है…' : 'आगे बढ़ें'))),
          const SizedBox(height: 12),
          const Text('सुरक्षा कारणों से कोड ऐप के सुरक्षित डिवाइस स्टोरेज में रखा जाता है।', textAlign: TextAlign.center, style: TextStyle(fontSize: 11, color: AppTheme.muted)),
        ]),
      ),
    )),
  );
}

class _SetOwnerPinScreen extends StatefulWidget {
  @override
  State<_SetOwnerPinScreen> createState() => _SetOwnerPinScreenState();
}
class _SetOwnerPinScreenState extends State<_SetOwnerPinScreen> {
  final _first = TextEditingController();
  final _second = TextEditingController();
  String? _error;
  Future<void> _save() async {
    if (_first.text != _second.text || !RegExp(r'^\d{6}).hasMatch(_first.text)) {
      setState(() => _error = 'दोनों जगह एक जैसा 6 अंकों का कोड डालें।');
      return;
    }
    await OwnerSecurityService.instance.setPin(_first.text);
    if (!mounted) return;
    Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const AdminSecondCheckScreen()));
  }
  @override
  void dispose() { _first.dispose(); _second.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('मास्टर कोड सेट करें')),
    body: Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      const Text('पहली बार प्रवेश सफल। अब अपना निजी 6 अंकों का कोड बनाएँ।', textAlign: TextAlign.center),
      const SizedBox(height: 20),
      TextField(controller: _first, keyboardType: TextInputType.number, obscureText: true, maxLength: 6, decoration: const InputDecoration(labelText: 'नया मास्टर कोड', border: OutlineInputBorder())),
      TextField(controller: _second, keyboardType: TextInputType.number, obscureText: true, maxLength: 6, decoration: const InputDecoration(labelText: 'दोबारा कोड डालें', border: OutlineInputBorder())),
      if (_error != null) Text(_error!, style: const TextStyle(color: Colors.red)),
      SizedBox(width: double.infinity, child: ElevatedButton(onPressed: _save, child: const Text('कोड सुरक्षित करें'))),
    ])),
  );
}

class AdminSecondCheckScreen extends StatefulWidget {
  const AdminSecondCheckScreen({super.key});
  @override
  State<AdminSecondCheckScreen> createState() => _AdminSecondCheckScreenState();
}
class _AdminSecondCheckScreenState extends State<AdminSecondCheckScreen> {
  bool _confirmed = false;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('दूसरी सुरक्षा जाँच')),
    body: Center(child: Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisSize: MainAxisSize.min, children: [
      const Icon(Icons.verified_user_rounded, size: 60, color: AppTheme.emerald),
      const SizedBox(height: 16),
      const Text('मालिक की पुष्टि', style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold)),
      const SizedBox(height: 10),
      const Text('यह अतिरिक्त पुष्टि स्क्रीन है। आगे डिवाइस बायोमेट्रिक और अन्य सुरक्षा जाँच जोड़ी जा सकेंगी।', textAlign: TextAlign.center),
      CheckboxListTile(value: _confirmed, onChanged: (v) => setState(() => _confirmed = v ?? false), title: const Text('मैं मालिक हूँ और एडमिन में प्रवेश चाहता हूँ.')),
      SizedBox(width: double.infinity, child: ElevatedButton(onPressed: _confirmed ? () => Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const AdminHomeScreen())) : null, child: const Text('एडमिन पैनल खोलें'))),
    ]))),
  );
}
).hasMatch(_first.text)) {
      setState(() => _error = 'दोनों जगह एक जैसा 6 अंकों का कोड डालें।');
      return;
    }
    await OwnerSecurityService.instance.setPin(_first.text);
    if (!mounted) return;
    Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const AdminSecondCheckScreen()));
  }
  @override
  void dispose() { _first.dispose(); _second.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('मास्टर कोड सेट करें')),
    body: Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      const Text('पहली बार प्रवेश सफल। अब अपना निजी 6 अंकों का कोड बनाएँ।', textAlign: TextAlign.center),
      const SizedBox(height: 20),
      TextField(controller: _first, keyboardType: TextInputType.number, obscureText: true, maxLength: 6, decoration: const InputDecoration(labelText: 'नया मास्टर कोड', border: OutlineInputBorder())),
      TextField(controller: _second, keyboardType: TextInputType.number, obscureText: true, maxLength: 6, decoration: const InputDecoration(labelText: 'दोबारा कोड डालें', border: OutlineInputBorder())),
      if (_error != null) Text(_error!, style: const TextStyle(color: Colors.red)),
      SizedBox(width: double.infinity, child: ElevatedButton(onPressed: _save, child: const Text('कोड सुरक्षित करें'))),
    ])),
  );
}

class AdminSecondCheckScreen extends StatefulWidget {
  const AdminSecondCheckScreen({super.key});
  @override
  State<AdminSecondCheckScreen> createState() => _AdminSecondCheckScreenState();
}
class _AdminSecondCheckScreenState extends State<AdminSecondCheckScreen> {
  bool _confirmed = false;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('दूसरी सुरक्षा जाँच')),
    body: Center(child: Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisSize: MainAxisSize.min, children: [
      const Icon(Icons.verified_user_rounded, size: 60, color: AppTheme.emerald),
      const SizedBox(height: 16),
      const Text('मालिक की पुष्टि', style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold)),
      const SizedBox(height: 10),
      const Text('यह अतिरिक्त पुष्टि स्क्रीन है। आगे डिवाइस बायोमेट्रिक और अन्य सुरक्षा जाँच जोड़ी जा सकेंगी।', textAlign: TextAlign.center),
      CheckboxListTile(value: _confirmed, onChanged: (v) => setState(() => _confirmed = v ?? false), title: const Text('मैं मालिक हूँ और एडमिन में प्रवेश चाहता हूँ.')),
      SizedBox(width: double.infinity, child: ElevatedButton(onPressed: _confirmed ? () => Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const AdminHomeScreen())) : null, child: const Text('एडमिन पैनल खोलें'))),
    ]))),
  );
}
