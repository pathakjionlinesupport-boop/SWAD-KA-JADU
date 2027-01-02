import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'services/app_settings.dart';
import 'services/gemini_api_service.dart';
import 'theme/app_theme.dart';
import 'screens/customer_services_screen.dart';
import 'screens/welcome_screen.dart';
import 'screens/customer_flow.dart';
import 'services/menu_item_store.dart';
import 'services/app_update_service.dart';
import 'services/daily_master_sheet_scheduler.dart';
import 'services/auth_link_inbox.dart';
import 'screens/customer_local_security_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Firebase must not prevent the public app UI from starting. If its
  // configuration is temporarily unavailable, keep the app usable and log
  // the initialization failure for diagnosis.
  try {
    await Firebase.initializeApp();
  } catch (error, stackTrace) {
    debugPrint('Firebase initialization failed: $error');
    debugPrintStack(stackTrace: stackTrace);
  }
  await GeminiApiService.instance.deleteApiKey();
  await AuthLinkInbox.instance.initialize();
  runApp(const SwadApp());
}

class SwadApp extends StatefulWidget {
  const SwadApp({super.key});

  @override
  State<SwadApp> createState() => _SwadAppState();
}

class _SwadAppState extends State<SwadApp> {
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    Future.wait<void>([
      AppSettings.instance.load().catchError((Object error, StackTrace stackTrace) {
        debugPrint('App settings load failed: $error');
        debugPrintStack(stackTrace: stackTrace);
      }),
      MenuItemStore.instance.load().catchError((Object error, StackTrace stackTrace) {
        debugPrint('Menu data load failed: $error');
        debugPrintStack(stackTrace: stackTrace);
      }),
      PreviewCart.instance.load().catchError((Object error, StackTrace stackTrace) {
        debugPrint('Cart data load failed: $error');
        debugPrintStack(stackTrace: stackTrace);
      }),
    ]).then((_) {
      if (mounted) {
        setState(() => _ready = true);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          DailyMasterSheetScheduler.initialize();
          AppUpdateService.instance.start();
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_ready) {
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        locale: Locale(AppSettings.instance.language.value),
        supportedLocales: const [Locale('hi'), Locale('en')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: const Scaffold(
          backgroundColor: AppTheme.forest,
          body: Center(child: CircularProgressIndicator(color: AppTheme.gold)),
        ),
      );
    }
    return ValueListenableBuilder<String>(
      valueListenable: AppSettings.instance.language,
      builder: (context, language, _) => ValueListenableBuilder<String>(
        valueListenable: AppSettings.instance.themeMode,
        builder: (context, selectedTheme, _) => MaterialApp(
          debugShowCheckedModeBanner: false,
          navigatorKey: AppUpdateService.navigatorKey,
          title: 'SWAD KA JADU',
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          builder: (context, child) {
            AppTheme.isDarkMode = Theme.of(context).brightness == Brightness.dark;
            return child ?? const SizedBox.shrink();
          },
          themeMode: selectedTheme == 'light' ? ThemeMode.light : selectedTheme == 'dark' ? ThemeMode.dark : ThemeMode.system,
          locale: Locale(language),
          supportedLocales: const [Locale('hi'), Locale('en')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: FirebaseAuth.instance.currentUser?.emailVerified == true ? CustomerSecurityGate(child: const CustomerServicesScreen()) : WelcomeScreen(),
          routes: {'/home': (_) { final user = FirebaseAuth.instance.currentUser; return user != null && user.emailVerified && (user.email?.isNotEmpty ?? false) ? CustomerSecurityGate(child: const CustomerServicesScreen()) : CustomerLoginScreen(); }},
        ),
      ),
    );
  }
}
