import 'package:flutter/material.dart';
import '../core/app_theme.dart';
import '../widgets/huli_ui.dart';
import 'login_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(seconds: 3), () {
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const LoginScreen()),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          // Top green wave
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: size.height * 0.34,
            child: const WaveHeader(
              height: 120,
              waveHeight: 30,
              waves: 1.7,
            ),
          ),
          // Tilted script wordmark on the green area
          Positioned(
            top: size.height * 0.11,
            left: 22,
            child: Transform.rotate(
              angle: -0.18,
              alignment: Alignment.centerLeft,
              child: const HuliWordmark(fontSize: 40),
            ),
          ),
          // Center logo card + Get Started button
          Align(
            alignment: const Alignment(0, 0.22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const HuliLogo(size: 150),
                const SizedBox(height: 70),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 36),
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: AppTheme.primaryColor,
                      side: const BorderSide(color: AppTheme.primaryColor, width: 1.5),
                      minimumSize: const Size(double.infinity, 48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(26),
                      ),
                      textStyle: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    onPressed: () {
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(builder: (context) => const LoginScreen()),
                      );
                    },
                    child: const Text('Get Started'),
                  ),
                ),
              ],
            ),
          ),
          // Bottom green wave
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: WaveBottomArea(
              height: size.height * 0.28,
              waveHeight: 34,
              waves: 1.2,
            ),
          ),
        ],
      ),
    );
  }
}
