import 'package:flutter/material.dart';
import '../core/app_theme.dart';

class AdminAnalyticsScreen extends StatelessWidget {
  const AdminAnalyticsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Admin Analytics & Reports')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('National Price Monitoring Summary', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            Container(
              height: 200,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: const Center(
                child: Icon(Icons.bar_chart, size: 80, color: AppTheme.primaryColor),
              ),
            ),
            const SizedBox(height: 24),
            const Text('Compliance Rate by Region', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            Card(
              child: ListTile(
                title: const Text('National Capital Region (NCR)'),
                subtitle: const Text('Compliance Rate: 92%'),
                trailing: const Text('Stable', style: TextStyle(color: AppTheme.successColor, fontWeight: FontWeight.bold)),
              ),
            ),
            Card(
              child: ListTile(
                title: const Text('Region IV-A (CALABARZON)'),
                subtitle: const Text('Compliance Rate: 88%'),
                trailing: const Text('Monitored', style: TextStyle(color: AppTheme.accentColor, fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
