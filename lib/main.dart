import 'package:flutter/material.dart';
import 'core/app_theme.dart';
import 'screens/splash_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // TODO: Initialize Supabase when you have your credentials ready:
  // await Supabase.initialize(
  //   url: 'YOUR_SUPABASE_URL',
  //   anonKey: 'YOUR_SUPABASE_ANON_KEY',
  // );

  runApp(const HuliPresyoApp());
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

