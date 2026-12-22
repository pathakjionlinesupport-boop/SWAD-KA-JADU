import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:url_launcher/url_launcher.dart';
import 'welcome_screen.dart';
import '../services/app_settings.dart';
import '../services/app_update_service.dart';
import '../theme/app_theme.dart';
import '../widgets/brand_identity.dart';
import 'customer_local_security_screen.dart';
import 'customer_extra_screens.dart';
import 'customer_rewards_screen.dart';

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
  @override
  Widget build(BuildContext context) {
    final hi = Localizations.localeOf(context).languageCode != 'en';
    final theme = AppSettings.instance.themeMode.value;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      appBar: AppBar(title: Text(hi ? 'सेटिंग्स' : 'Settings')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: isDark ? Colors.black : Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: isDark ? const Color(0xFF424242) : AppTheme.border),
          ),
          child: Row(children: [
            BrandEmblem(size: 42),
            SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(hi ? 'आपकी ऐप सेटिंग्स' : 'Your app settings', style: TextStyle(color: AppTheme.adaptiveTextColor(AppTheme.forest), fontWeight: FontWeight.w900, fontSize: 17)),
              Text(hi ? 'सभी जरूरी विकल्प एक ही जगह' : 'All essential options in one place', style: TextStyle(color: AppTheme.adaptiveTextColor(AppTheme.muted), fontSize: 12)),
            ])),
          ]),
        ),
        SizedBox(height: 14),
        Padding(padding: const EdgeInsets.fromLTRB(4, 12, 4, 4), child: Text(hi ? 'खाता और लाभ' : 'Account and rewards', style: TextStyle(fontWeight: FontWeight.w700, color: AppTheme.adaptiveTextColor(AppTheme.muted)))),
        Card(child: Column(children: [
          ListTile(leading: Icon(Icons.card_membership_rounded, color: AppTheme.emerald), title: Text(hi ? 'मेरे लाभ एवं सम्मान' : 'My Rewards & Recognition'), subtitle: Text(hi ? 'मासिक ऑर्डर और पात्रता' : 'Monthly orders and eligibility'), trailing: Icon(Icons.chevron_right_rounded), onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CustomerRewardsScreen()))),
        ])),
        Card(child: Column(children: [
          ListTile(leading: Icon(Icons.person_rounded, color: AppTheme.emerald), title: Text(hi ? 'मेरा प्रोफाइल' : 'My profile'), subtitle: Text(hi ? 'प्रोफाइल और कैमरा फोटो' : 'Profile and camera photo'), trailing: Icon(Icons.chevron_right_rounded), onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => CustomerProfileScreen()))),
        ])),
        Padding(padding: const EdgeInsets.fromLTRB(4, 12, 4, 4), child: Text(hi ? 'थीम' : 'Theme', style: TextStyle(fontWeight: FontWeight.w700, color: AppTheme.adaptiveTextColor(AppTheme.muted)))),
        Card(child: Column(children: [
          ListTile(leading: Icon(Icons.brightness_6_rounded, color: AppTheme.emerald), title: Text(hi ? 'थीम' : 'Theme'), subtitle: Text(theme == 'light' ? (hi ? 'डे मोड' : 'Day mode') : theme == 'dark' ? (hi ? 'नाइट मोड' : 'Night mode') : (hi ? 'ऑटो मोड' : 'Auto mode')), trailing: Icon(Icons.chevron_right_rounded), onTap: () => _chooseTheme(context, hi)),
        ])),
        Padding(padding: const EdgeInsets.fromLTRB(4, 12, 4, 4), child: Text(hi ? 'सुरक्षा और गोपनीयता' : 'Security and privacy', style: TextStyle(fontWeight: FontWeight.w700, color: AppTheme.adaptiveTextColor(AppTheme.muted)))),
        Card(child: Column(children: [
          ListTile(
            leading: Icon(Icons.shield_rounded, color: AppTheme.emerald),
            title: Text(hi ? 'अतिरिक्त सुरक्षा' : 'Extra security'),
            subtitle: Text(hi ? 'फिंगरप्रिंट, Authenticator या बैकअप कोड' : 'Biometrics, Authenticator or backup codes'),
            trailing: Icon(Icons.chevron_right_rounded),
            onTap: () {
              final uid = FirebaseAuth.instance.currentUser?.uid ?? 'local';
              Navigator.of(context).push(MaterialPageRoute(builder: (_) => CustomerLocalSecurityScreen(scope: 'customer_$uid')));
            },
          ),
        ])),
        Padding(padding: const EdgeInsets.fromLTRB(4, 12, 4, 4), child: Text(hi ? 'सहायता' : 'Support', style: TextStyle(fontWeight: FontWeight.w700, color: AppTheme.adaptiveTextColor(AppTheme.muted)))),
        Card(child: Column(children: [
          ListTile(leading: Icon(Icons.support_agent_rounded, color: AppTheme.emerald), title: Text(hi ? 'ग्राहक सहायता' : 'Customer support'), subtitle: Text('swadkajaaduindia@gmail.com'), trailing: Icon(Icons.chevron_right_rounded), onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => CustomerSupportScreen()))),
        ])),
        Card(child: Column(children: [
          ListTile(
            leading: Icon(Icons.privacy_tip_outlined, color: AppTheme.emerald),
            title: Text(hi ? 'गोपनीयता नीति' : 'Privacy Policy'),
            subtitle: Text(hi ? 'आपकी जानकारी का उपयोग और सुरक्षा' : 'How your information is used and protected'),
            trailing: Icon(Icons.open_in_new_rounded),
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
        ])),
        Card(child: Column(children: [
          ListTile(
            leading: Icon(Icons.delete_forever_outlined, color: AppTheme.adaptiveTextColor(AppTheme.ink)),
            title: Text(hi ? 'खाता और डेटा हटाने का अनुरोध' : 'Request account and data deletion'),
            subtitle: Text(hi ? 'अपना खाता हटाने के लिए अनुरोध भेजें' : 'Submit a request to delete your account'),
            trailing: Icon(Icons.chevron_right_rounded),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => CustomerAccountDeletionRequestScreen()),
            ),
          ),
        ])),
        Padding(padding: const EdgeInsets.fromLTRB(4, 12, 4, 4), child: Text(hi ? 'ऐप की जानकारी' : 'App information', style: TextStyle(fontWeight: FontWeight.w700, color: AppTheme.adaptiveTextColor(AppTheme.muted)))),
        Card(child: Column(children: [
          ListTile(
            leading: Icon(Icons.system_update_rounded, color: AppTheme.emerald),
            title: Text(hi ? 'अपडेट की जाँच करें' : 'Check for updates'),
            subtitle: Text(hi ? 'नए संस्करण की स्थिति देखें' : 'Check the latest version'),
            trailing: Icon(Icons.chevron_right_rounded),
            onTap: () => AppUpdateService.instance.checkForUpdate(manual: true),
          ),
        ])),
        Card(child: Column(children: [
          ListTile(leading: Icon(Icons.info_outline_rounded, color: AppTheme.emerald), title: Text(hi ? 'ऐप के बारे में' : 'About the app'), subtitle: Text(hi ? 'स्वाद का जादू · शुद्ध शाकाहारी स्वाद' : 'Swad Ka Jadu · Pure vegetarian food'), onTap: () => showDialog<void>(context: context, builder: (dialogContext) => AlertDialog(
            title: Text(hi ? 'SWAD KA JADU के बारे में' : 'About SWAD KA JADU'),
            content: SingleChildScrollView(child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              Text(hi ? 'हरिद्वार की पावन नगरी से आपका स्वागत है।' : 'A warm welcome from Haridwar.', style: TextStyle(fontWeight: FontWeight.bold)),
              SizedBox(height: 12),
              Text(hi ? 'SWAD KA JADU शुद्ध शाकाहारी भोजन और खानपान सेवाओं के लिए बनाया गया ऐप है। हमारा उद्देश्य स्वाद, सुविधा और भरोसे को एक जगह लाना है।' : 'SWAD KA JADU brings pure vegetarian food and catering services together for taste, convenience and trust.'),
              SizedBox(height: 12),
              Text(hi ? 'ऐप में आप मेन्यू और ऑफर देख सकते हैं, पसंदीदा व्यंजन कार्ट में जोड़कर ऑर्डर कर सकते हैं, कैटरिंग की जानकारी ले सकते हैं, अपने ऑर्डर और लाभ देख सकते हैं तथा ग्राहक सहायता से संपर्क कर सकते हैं।' : 'Explore menus and offers, add dishes to your cart, place orders, explore catering, view orders and rewards, and contact customer support.'),
              SizedBox(height: 12),
              Text(hi ? 'आइए, अपने अगले भोजन के लिए SWAD KA JADU आजमाएँ। आपकी प्रतिक्रिया हमें बेहतर बनाने में मदद करती है।' : 'Try SWAD KA JADU for your next meal. Your feedback helps us improve.'),
            ])),
            actions: [TextButton(onPressed: () => Navigator.pop(dialogContext), child: Text(hi ? 'बंद करें' : 'Close'))],
          ))),
        ])),
        Padding(padding: const EdgeInsets.fromLTRB(4, 12, 4, 4), child: Text(hi ? 'खाते से बाहर निकलें' : 'Sign out', style: TextStyle(fontWeight: FontWeight.w700, color: AppTheme.adaptiveTextColor(AppTheme.muted)))),
        Card(child: Column(children: [
          ListTile(leading: Icon(Icons.logout_rounded, color: AppTheme.adaptiveTextColor(AppTheme.ink)), title: Text(hi ? 'लॉगआउट करें' : 'Log out'), subtitle: Text(hi ? 'इस डिवाइस से अपने खाते से बाहर निकलें' : 'Sign out of your account on this device'), trailing: Icon(Icons.chevron_right_rounded), onTap: () => _logout(context, hi)),
        ])),
        SizedBox(height: 12),
        Text(hi ? 'आपकी थीम की पसंद इसी डिवाइस में सुरक्षित रहती है।' : 'Your theme preference is saved on this device.', textAlign: TextAlign.center, style: TextStyle(color: AppTheme.adaptiveTextColor(AppTheme.muted), fontSize: 12)),
      ]),
    );
  }
}
