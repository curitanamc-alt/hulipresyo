import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'core/app_theme.dart';
import 'core/language.dart';
import 'core/supabase_config.dart';
import 'screens/splash_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (SupabaseConfig.isConfigured) {
    await Supabase.initialize(
      url: SupabaseConfig.url,
      publishableKey: SupabaseConfig.anonKey,
    );
  }

  runApp(
    LanguageScope(
      controller: LanguageController(),
      child: const HuliPresyoApp(),
    ),
  );
}

class HuliPresyoApp extends StatelessWidget {
  const HuliPresyoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'HuliPresyo',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: const SplashScreen(),
    );
  }
}
