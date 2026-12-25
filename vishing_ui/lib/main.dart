import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'l10n/app_localizations.dart';

import 'core/constants.dart';
import 'core/theme.dart';
import 'core/locale_provider.dart';
import 'core/settings_provider.dart';
import 'screens/onboarding_screen.dart';
import 'screens/main_screen.dart';
import 'screens/pin_screen.dart';
import 'services/background_service_config.dart';
import 'services/security_service.dart';

// Global notifier to handle theme changes across the app
final ValueNotifier<ThemeMode> themeNotifier = ValueNotifier(ThemeMode.dark);

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // [FAZ 3] Çevresel değişkenleri (.env) yükle
  await AppEnv.load(fileName: ".env");
  
  // İlk açılış kontrolü
  final prefs = await SharedPreferences.getInstance();
  final isFirstTime = prefs.getBool('isFirstTime') ?? true;
  final bool isAppLocked = await SecurityService.hasPin();

  // [Audit #1] Eski düz metin PIN kalıntısını temizle (Migration)
  if (prefs.containsKey('app_pin')) {
    await prefs.remove('app_pin');
  }

  // [Audit #12] Tema tercihini yükle
  final savedTheme = prefs.getString('theme_mode') ?? 'dark';
  themeNotifier.value = savedTheme == 'light' ? ThemeMode.light : ThemeMode.dark;

  // [FAZ 2] Arka plan servisini güvenli şekilde başlat
  if (!kIsWeb && (Platform.isAndroid || Platform.isIOS)) {
    try {
      await initializeBackgroundService();
    } catch (e) {
      debugPrint("VishingAnalyzer: Background service initialization warning: $e");
    }
  }

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => LocaleProvider()),
        ChangeNotifierProvider(create: (_) => SettingsProvider()),
      ],
      child: VishingApp(isFirstTime: isFirstTime, isAppLocked: isAppLocked),
    ),
  );
}

class VishingApp extends StatelessWidget {
  final bool isFirstTime;
  final bool isAppLocked;
  
  const VishingApp({super.key, required this.isFirstTime, this.isAppLocked = false});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: themeNotifier,
      builder: (_, ThemeMode currentMode, __) {
        Widget initialScreen;
        if (isAppLocked) {
          initialScreen = const PinScreen();
        } else if (isFirstTime) {
          initialScreen = const OnboardingScreen();
        } else {
          initialScreen = const MainScreen();
        }

        final localeProvider = Provider.of<LocaleProvider>(context);

        return MaterialApp(
          title: 'Vishing Analyzer',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: currentMode,
          locale: localeProvider.locale,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: const [
            Locale('tr'),
            Locale('en'),
          ],
          home: initialScreen,
        );
      },
    );
  }
}
