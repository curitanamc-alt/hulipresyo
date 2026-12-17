import 'package:flutter/material.dart';
import '../core/app_theme.dart';
import '../widgets/huli_ui.dart';

class ReportSuccessScreen extends StatelessWidget {
  const ReportSuccessScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const HuliLogo(size: 90),
              const SizedBox(height: 24),
              const CircleAvatar(
                radius: 48,
                backgroundColor: AppTheme.successColor,
                child: Icon(Icons.check, size: 64, color: Colors.white),
              ),
              const SizedBox(height: 24),
              const Text(
                'Report Submitted Successfully!',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: AppTheme.textPrimary),
              ),
              const SizedBox(height: 12),
              const Text(
                'Thank you for helping monitor fish prices in your market. Your reference number is #HP-2026-9812. We will check the reported fish stall.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, color: AppTheme.textSecondary, height: 1.5),
              ),
              const SizedBox(height: 48),
              ElevatedButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Back to Dashboard'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
