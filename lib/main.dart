import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'screens/splash_screen.dart';
import 'utils/app_config.dart';
import 'utils/app_theme.dart';

/// Global theme mode notifier so any screen can toggle dark/light dynamically.
final ValueNotifier<ThemeMode> appThemeModeNotifier =
    ValueNotifier(ThemeMode.light);

Future<void> loadThemePreference() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final isDark = prefs.getBool('app_dark_mode') ?? false;
    appThemeModeNotifier.value = isDark ? ThemeMode.dark : ThemeMode.light;
  } catch (_) {}
}

Future<void> saveThemePreference(bool isDark) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('app_dark_mode', isDark);
  } catch (_) {}
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  const supabaseUrl = AppConfig.supabaseUrl;
  const supabaseAnonKey = AppConfig.supabaseAnonKey;

  if (supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty) {
    await Supabase.initialize(url: supabaseUrl, anonKey: supabaseAnonKey);
  }

  await loadThemePreference();

  runApp(const TravelGuideApp());
}

class TravelGuideApp extends StatelessWidget {
  const TravelGuideApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: appThemeModeNotifier,
      builder: (_, mode, __) => MaterialApp(
        title: 'VoyageMind',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: mode,
        home: const SplashScreen(),
      ),
    );
  }
}
