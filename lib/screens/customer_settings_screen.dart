import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:url_launcher/url_launcher.dart';
import 'welcome_screen.dart';
import '../services/app_settings.dart';
import '../theme/app_theme.dart';
import '../widgets/brand_identity.dart';
import 'customer_extra_screens.dart';
import 'customer_local_security_screen.dart';

class CustomerSettingsScreen extends StatelessWidget {
  const CustomerSettingsScreen({super.key});
  Future<void> _logout(BuildContext context, bool hi) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(hi ? 'लॉगआउट करें?' : 'Log out?'),
        content: Text(hi ? 'आपकी लॉगिन स्थिति इस डिवाइस से हट जाएगी। दोबारा आने पर फिर लॉगिन करना होगा।' : 'Your login will be cleared from this device. You will need to sign in again next time.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: Text(hi ? 'रद्द करें' : 'Cancel')),
          ElevatedButton(onPressed: () => Navigator.pop(dialogContext, true), child: Text(hi ? 'लॉगआउट' : 'Log out')),
        ],
      ),
    );
    if (confirmed != true) return;
    const storage = FlutterSecureStorage();
    await storage.delete(key: 'swad_last_gps_address_v1');
    await storage.delete(key: 'swad_last_gps_latitude_v1');
    await storage.delete(key: 'swad_last_gps_longitude_v1');
    await FirebaseAuth.instance.signOut();
    if (!context.mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const WelcomeScreen()),
      (route) => false,
    );
  }

  Future<void> _chooseLanguage(BuildContext context) async {
    final selected = await showModalBottomSheet<String>(
      context: context,
      builder: (sheetContext) => SafeArea(child: Column(mainAxisSize: MainAxisSize.min, children: [
        ListTile(leading: const Icon(Icons.language_rounded), title: const Text('हिन्दी'), onTap: () => Navigator.pop(sheetContext, 'hi')),
        ListTile(leading: const Icon(Icons.language_rounded), title: const Text('English'), onTap: () => Navigator.pop(sheetContext, 'en')),
      ])),
    );
    if (selected != null) await AppSettings.instance.changeLanguage(selected);
  }
  Future<void> _chooseTheme(BuildContext context, bool hi) async {
    final current = AppSettings.instance.themeMode.value;
    final selected = await showModalBottomSheet<String>(
      context: context,
      builder: (sheetContext) => SafeArea(child: Column(mainAxisSize: MainAxisSize.min, children: [
        ListTile(leading: const Icon(Icons.brightness_auto_rounded), title: Text(hi ? 'ऑटो मोड' : 'Auto mode'), subtitle: Text(hi ? 'मोबाइल की सेटिंग के अनुसार' : 'Follow device setting'), trailing: current == 'system' ? const Icon(Icons.check) : null, onTap: () => Navigator.pop(sheetContext, 'system')),
        ListTile(leading: const Icon(Icons.light_mode_rounded), title: Text(hi ? 'डे मोड' : 'Day mode'), trailing: current == 'light' ? const Icon(Icons.check) : null, onTap: () => Navigator.pop(sheetContext, 'light')),
        ListTile(leading: const Icon(Icons.dark_mode_rounded), title: Text(hi ? 'नाइट मोड' : 'Night mode'), trailing: current == 'dark' ? const Icon(Icons.check) : null, onTap: () => Navigator.pop(sheetContext, 'dark')),
      ])),
    );
    if (selected != null) await AppSettings.instance.changeThemeMode(selected);
  }
  @override
  Widget build(BuildContext context) {
    final hi = Localizations.localeOf(context).languageCode != 'en';
    final theme = AppSettings.instance.themeMode.value;
    return Scaffold(
      appBar: AppBar(title: Text(hi ? 'सेटिंग्स' : 'Settings')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(gradient: const LinearGradient(colors: [AppTheme.forest, AppTheme.emerald]), borderRadius: BorderRadius.circular(18)),
          child: Row(children: [
            const BrandEmblem(size: 42),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(hi ? 'आपकी ऐप सेटिंग्स' : 'Your app settings', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 17)),
              Text(hi ? 'सभी जरूरी विकल्प एक ही जगह' : 'All essential options in one place', style: TextStyle(color: Colors.white.withOpacity(.8), fontSize: 12)),
            ])),
          ]),
        ),
        const SizedBox(height: 14),
        Card(child: Column(children: [
          ListTile(leading: const Icon(Icons.person_rounded, color: AppTheme.emerald), title: Text(hi ? 'मेरा प्रोफाइल' : 'My profile'), subtitle: Text(hi ? 'प्रोफाइल और कैमरा फोटो' : 'Profile and camera photo'), trailing: const Icon(Icons.chevron_right_rounded), onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CustomerProfileScreen()))),
          const Divider(height: 1),
          ListTile(leading: const Icon(Icons.receipt_long_rounded, color: AppTheme.emerald), title: Text(hi ? 'मेरे ऑर्डर' : 'My orders'), subtitle: Text(hi ? 'अपने ऑर्डर और उनकी जानकारी देखें' : 'View your orders and details'), trailing: const Icon(Icons.chevron_right_rounded), onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CustomerOrdersScreen()))),
          const Divider(height: 1),
          ListTile(leading: const Icon(Icons.language_rounded, color: AppTheme.emerald), title: Text(hi ? 'ऐप की भाषा' : 'App language'), subtitle: Text(AppSettings.instance.language.value == 'hi' ? 'हिन्दी' : 'English'), trailing: const Icon(Icons.chevron_right_rounded), onTap: () => _chooseLanguage(context)),
          const Divider(height: 1),
          ListTile(leading: const Icon(Icons.brightness_6_rounded, color: AppTheme.emerald), title: Text(hi ? 'दिखावट और थीम' : 'Appearance and theme'), subtitle: Text(theme == 'light' ? (hi ? 'डे मोड' : 'Day mode') : theme == 'dark' ? (hi ? 'नाइट मोड' : 'Night mode') : (hi ? 'ऑटो मोड' : 'Auto mode')), trailing: const Icon(Icons.chevron_right_rounded), onTap: () => _chooseTheme(context, hi)),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.shield_rounded, color: AppTheme.emerald),
            title: Text(hi ? 'अतिरिक्त सुरक्षा' : 'Extra security'),
            subtitle: Text(hi ? 'फिंगरप्रिंट, Authenticator या बैकअप कोड' : 'Biometrics, Authenticator or backup codes'),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () {
              final uid = FirebaseAuth.instance.currentUser?.uid ?? 'local';
              Navigator.of(context).push(MaterialPageRoute(builder: (_) => CustomerLocalSecurityScreen(scope: 'customer_$uid')));
            },
          ),
          const Divider(height: 1),
          ListTile(leading: const Icon(Icons.support_agent_rounded, color: AppTheme.emerald), title: Text(hi ? 'ग्राहक सहायता' : 'Customer support'), subtitle: const Text('swadkajaaduindia@gmail.com'), trailing: const Icon(Icons.chevron_right_rounded), onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CustomerSupportScreen()))),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.privacy_tip_outlined, color: AppTheme.emerald),
            title: Text(hi ? 'गोपनीयता नीति' : 'Privacy Policy'),
            subtitle: Text(hi ? 'आपकी जानकारी का उपयोग और सुरक्षा' : 'How your information is used and protected'),
            trailing: const Icon(Icons.open_in_new_rounded),
            onTap: () async {
              final uri = Uri.parse('https://swad-ka-jadu.web.app/privacy-policy.html');
              final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
              if (!opened && context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(hi ? 'गोपनीयता नीति अभी नहीं खुल सकी।' : 'Privacy Policy could not be opened.')),
                );
              }
            },
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.delete_forever_outlined, color: AppTheme.ink),
            title: Text(hi ? 'खाता और डेटा हटाने का अनुरोध' : 'Request account and data deletion'),
            subtitle: Text(hi ? 'अपना खाता हटाने के लिए अनुरोध भेजें' : 'Submit a request to delete your account'),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const CustomerAccountDeletionRequestScreen()),
            ),
          ),
          const Divider(height: 1),
          ListTile(leading: const Icon(Icons.info_outline_rounded, color: AppTheme.emerald), title: Text(hi ? 'ऐप के बारे में' : 'About the app'), subtitle: Text(hi ? 'स्वाद का जादू · शुद्ध शाकाहारी स्वाद' : 'Swad Ka Jadu · Pure vegetarian food'), onTap: () => showAboutDialog(context: context, applicationName: 'SWAD KA JADU', applicationVersion: '1.0.1', applicationLegalese: hi ? 'हरिद्वार की पावन नगरी से' : 'A warm welcome from Haridwar')),
          const Divider(height: 1),
          ListTile(leading: const Icon(Icons.logout_rounded, color: AppTheme.ink), title: Text(hi ? 'लॉगआउट करें' : 'Log out'), subtitle: Text(hi ? 'इस डिवाइस से अपने खाते से बाहर निकलें' : 'Sign out of your account on this device'), trailing: const Icon(Icons.chevron_right_rounded), onTap: () => _logout(context, hi)),
        ])),
        const SizedBox(height: 12),
        Text(hi ? 'आपकी थीम और भाषा की पसंद इसी डिवाइस में सुरक्षित रहती है।' : 'Your theme and language preferences are saved on this device.', textAlign: TextAlign.center, style: const TextStyle(color: AppTheme.muted, fontSize: 12)),
      ]),
    );
  }
}
