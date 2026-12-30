import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:url_launcher/url_launcher.dart';
import 'welcome_screen.dart';
import '../services/app_settings.dart';
import '../services/app_update_service.dart';
import '../theme/app_theme.dart';
import '../widgets/customer_chat_action.dart';
import 'customer_local_security_screen.dart';
import 'customer_extra_screens.dart';
import 'my_confirmed_matches_screen.dart';
import 'app_about_screen.dart';
import 'daily_update_sources_screen.dart';

class CustomerSettingsScreen extends StatelessWidget {
  CustomerSettingsScreen({super.key});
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
      MaterialPageRoute(builder: (_) => WelcomeScreen()),
      (route) => false,
    );
  }

  Future<void> _chooseTheme(BuildContext context, bool hi) async {
    final current = AppSettings.instance.themeMode.value;
    final selected = await showModalBottomSheet<String>(
      context: context,
      builder: (sheetContext) => SafeArea(child: Column(mainAxisSize: MainAxisSize.min, children: [
        ListTile(leading: Icon(Icons.brightness_auto_rounded), title: Text(hi ? 'ऑटो मोड' : 'Auto mode'), subtitle: Text(hi ? 'मोबाइल की सेटिंग के अनुसार' : 'Follow device setting'), trailing: current == 'system' ? Icon(Icons.check) : null, onTap: () => Navigator.pop(sheetContext, 'system')),
        ListTile(leading: Icon(Icons.light_mode_rounded), title: Text(hi ? 'डे मोड' : 'Day mode'), trailing: current == 'light' ? Icon(Icons.check) : null, onTap: () => Navigator.pop(sheetContext, 'light')),
        ListTile(leading: Icon(Icons.dark_mode_rounded), title: Text(hi ? 'नाइट मोड' : 'Night mode'), trailing: current == 'dark' ? Icon(Icons.check) : null, onTap: () => Navigator.pop(sheetContext, 'dark')),
      ])),
    );
    if (selected != null) await AppSettings.instance.changeThemeMode(selected);
  }
  Future<void> _chooseLanguage(BuildContext context) async {
    final current = AppSettings.instance.language.value;
    final selected = await showModalBottomSheet<String>(
      context: context,
      builder: (sheetContext) => SafeArea(child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(children: [
          Expanded(child: _languageChoice(sheetContext, 'हिंदी', 'hi', current)),
          const SizedBox(width: 12),
          Expanded(child: _languageChoice(sheetContext, 'English', 'en', current)),
        ]),
      )),
    );
    if (selected != null) await AppSettings.instance.changeLanguage(selected);
  }

  Widget _languageChoice(BuildContext context, String label, String code, String current) =>
    OutlinedButton(
      onPressed: () => Navigator.pop(context, code),
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(58),
        foregroundColor: AppTheme.forest,
        backgroundColor: current == code ? AppTheme.gold.withOpacity(.22) : Colors.white,
        side: BorderSide(color: current == code ? AppTheme.emerald : AppTheme.border, width: 1.4),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      child: Text(label, style: const TextStyle(fontWeight: FontWeight.w900)),
    );

  @override
  Widget build(BuildContext context) {
    final hi = Localizations.localeOf(context).languageCode != 'en';
    final theme = AppSettings.instance.themeMode.value;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final muted = AppTheme.adaptiveTextColor(AppTheme.muted);
    Widget section(String title, List<Widget> items) => Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
          child: Text(title, style: TextStyle(color: muted, fontSize: 12, fontWeight: FontWeight.w900, letterSpacing: .35)),
        ),
        Container(
          decoration: BoxDecoration(
            color: dark ? const Color(0xFF14211B) : Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: dark ? const Color(0xFF31463A) : AppTheme.border),
            boxShadow: dark ? const [] : [BoxShadow(color: AppTheme.forest.withOpacity(.045), blurRadius: 12, offset: const Offset(0, 4))],
          ),
          child: Column(children: [
            for (var i = 0; i < items.length; i++) ...[
              items[i],
              if (i != items.length - 1) Divider(height: 1, indent: 58, endIndent: 14, color: dark ? const Color(0xFF31463A) : AppTheme.border),
            ],
          ]),
        ),
      ]),
    );
    return Scaffold(
      appBar: AppBar(title: Text(hi ? 'सेटिंग्स' : 'Settings'), actions: const [CustomerChatAction()]),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        children: [
          Builder(builder: (context) {
            final user = FirebaseAuth.instance.currentUser;
            final displayName = (user?.displayName ?? '').trim();
            final displayEmail = user?.email ?? '';
            return Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: dark ? const Color(0xFF14211B) : Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppTheme.gold.withOpacity(.7)),
                boxShadow: [BoxShadow(color: AppTheme.forest.withOpacity(.06), blurRadius: 14, offset: const Offset(0, 4))],
              ),
              child: Row(children: [
                CircleAvatar(
                  radius: 31,
                  backgroundColor: AppTheme.gold.withOpacity(.22),
                  backgroundImage: user?.photoURL != null ? NetworkImage(user!.photoURL!) : null,
                  child: user?.photoURL == null ? const Icon(Icons.person_rounded, size: 34, color: AppTheme.emerald) : null,
                ),
                const SizedBox(width: 13),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(displayName.isEmpty ? (hi ? 'ग्राहक' : 'Customer') : displayName,
                    maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: AppTheme.adaptiveTextColor(AppTheme.forest), fontSize: 18, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 4),
                  Text(displayEmail, maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: muted, fontSize: 12)),
                ])),
              ]),
            );
          }),
          const SizedBox(height: 20),
          section(hi ? 'आपका खाता' : 'YOUR ACCOUNT', [
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 4),
              leading: _settingIcon(Icons.person_rounded),
              title: Text(hi ? 'मेरा प्रोफाइल' : 'My profile', style: const TextStyle(fontWeight: FontWeight.w800)),
              subtitle: Text(hi ? 'व्यक्तिगत जानकारी और प्रोफाइल फोटो' : 'Personal details and profile photo', style: const TextStyle(fontSize: 11)),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => CustomerProfileScreen())),
            ),
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 4),
              leading: _settingIcon(Icons.handshake_rounded),
              title: Text(hi ? 'मेरे पक्के मिलान' : 'My confirmed matches', style: const TextStyle(fontWeight: FontWeight.w800)),
              subtitle: Text(hi ? 'पुष्ट परिचय और साझा संपर्क विवरण' : 'Confirmed introductions and shared contact details', style: const TextStyle(fontSize: 11)),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const MyConfirmedMatchesScreen())),
            ),
          ]),
          section(hi ? 'ऐप की पसंद' : 'APP PREFERENCES', [
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 4),
              leading: _settingIcon(Icons.translate_rounded),
              title: Text(hi ? 'भाषा' : 'Language', style: const TextStyle(fontWeight: FontWeight.w800)),
              subtitle: Text(hi ? 'हिंदी' : 'English', style: const TextStyle(fontSize: 11)),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => _chooseLanguage(context),
            ),

            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 4),
              leading: _settingIcon(Icons.brightness_6_rounded),
              title: Text(hi ? 'थीम' : 'Appearance', style: const TextStyle(fontWeight: FontWeight.w800)),
              subtitle: Text(theme == 'light' ? (hi ? 'डे मोड' : 'Light mode') : theme == 'dark' ? (hi ? 'नाइट मोड' : 'Dark mode') : (hi ? 'ऑटो मोड' : 'System default'), style: const TextStyle(fontSize: 11)),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => _chooseTheme(context, hi),
            ),
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 4),
              leading: _settingIcon(Icons.system_update_rounded),
              title: Text(hi ? 'अपडेट की जाँच करें' : 'Check for updates', style: const TextStyle(fontWeight: FontWeight.w800)),
              subtitle: Text(hi ? 'नए संस्करण की उपलब्धता देखें' : 'Check whether a newer version is available', style: const TextStyle(fontSize: 11)),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => AppUpdateService.instance.checkForUpdate(manual: true),
            ),
          ]),
          section(hi ? 'सुरक्षा और सहायता' : 'SECURITY & SUPPORT', [
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 4),
              leading: _settingIcon(Icons.shield_rounded),
              title: Text(hi ? 'अतिरिक्त सुरक्षा' : 'Extra security', style: const TextStyle(fontWeight: FontWeight.w800)),
              subtitle: Text(hi ? 'फिंगरप्रिंट, सुरक्षा कोड ऐप और बैकअप कोड' : 'Biometrics, authenticator and backup codes', style: const TextStyle(fontSize: 11)),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () {
                final uid = FirebaseAuth.instance.currentUser?.uid ?? 'local';
                Navigator.of(context).push(MaterialPageRoute(builder: (_) => CustomerLocalSecurityScreen(scope: 'customer_$uid')));
              },
            ),
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 4),
              leading: _settingIcon(Icons.support_agent_rounded),
              title: Text(hi ? 'ग्राहक सहायता' : 'Customer support', style: const TextStyle(fontWeight: FontWeight.w800)),
              subtitle: Text(hi ? 'सहायता और शिकायत के लिए' : 'Help and complaint support', style: const TextStyle(fontSize: 11)),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => CustomerSupportScreen())),
            ),
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 4),
              leading: _settingIcon(Icons.fact_check_outlined),
              title: Text(hi ? 'दैनिक जानकारी के स्रोत और लाइसेंस' : 'Daily information sources & licences', style: const TextStyle(fontWeight: FontWeight.w800)),
              subtitle: Text(hi ? 'मौसम स्रोत और डेटा उपयोग की जानकारी' : 'Weather source and data-use details', style: const TextStyle(fontSize: 11)),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const DailyUpdateSourcesScreen())),
            ),
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 4),
              leading: _settingIcon(Icons.privacy_tip_outlined),
              title: Text(hi ? 'गोपनीयता नीति' : 'Privacy policy', style: const TextStyle(fontWeight: FontWeight.w800)),
              subtitle: Text(hi ? 'आपकी जानकारी की सुरक्षा' : 'How your information is handled', style: const TextStyle(fontSize: 11)),
              trailing: const Icon(Icons.open_in_new_rounded),
              onTap: () async {
                final uri = Uri.parse('https://swad-ka-jadu.web.app/privacy-policy.html');
                final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
                if (!opened && context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(hi ? 'गोपनीयता नीति अभी नहीं खुल सकी।' : 'Privacy Policy could not be opened.')));
                }
              },
            ),
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 4),
              leading: _settingIcon(Icons.delete_forever_outlined),
              title: Text(hi ? 'खाता और डेटा हटाना' : 'Account and data deletion', style: const TextStyle(fontWeight: FontWeight.w800)),
              subtitle: Text(hi ? 'खाता हटाने का अनुरोध भेजें' : 'Request removal of your account', style: const TextStyle(fontSize: 11)),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => CustomerAccountDeletionRequestScreen())),
            ),
          ]),
          section(hi ? 'ऐप के बारे में' : 'ABOUT', [
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 4),
              leading: _settingIcon(Icons.info_outline_rounded),
              title: Text(hi ? 'ऐप के बारे में' : 'About SEVA SANGAM', style: const TextStyle(fontWeight: FontWeight.w800)),
              subtitle: Text(hi ? 'सेवाएँ और जरूरी जानकारी' : 'Services and important information', style: const TextStyle(fontSize: 11)),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AppAboutScreen())),
            ),
          ]),
          section(hi ? 'खाता' : 'ACCOUNT', [
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 4),
              leading: _settingIcon(Icons.logout_rounded, danger: true),
              title: Text(hi ? 'लॉगआउट करें' : 'Log out', style: const TextStyle(fontWeight: FontWeight.w900)),
              subtitle: Text(hi ? 'इस डिवाइस से सुरक्षित रूप से बाहर निकलें' : 'Sign out securely from this device', style: const TextStyle(fontSize: 11)),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => _logout(context, hi),
            ),
          ]),
          const SizedBox(height: 2),
          Text(hi ? 'आपकी पसंद इसी डिवाइस में सुरक्षित रहती है।' : 'Your preferences are saved on this device.', textAlign: TextAlign.center, style: TextStyle(color: muted, fontSize: 11)),
        ],
      ),
    );
  }

  Widget _settingIcon(IconData icon, {bool danger = false}) => Container(
    width: 40, height: 40,
    decoration: BoxDecoration(
      color: danger ? AppTheme.crimson.withOpacity(.10) : AppTheme.emerald.withOpacity(.10),
      borderRadius: BorderRadius.circular(13),
    ),
    child: Icon(icon, color: danger ? AppTheme.crimson : AppTheme.emerald, size: 21),
  );

}
