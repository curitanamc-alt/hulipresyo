import 'package:flutter/material.dart';
import '../core/app_theme.dart';

class PriceTrendsScreen extends StatelessWidget {
  const PriceTrendsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Price Trends & Analytics'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Commodity Price Fluctuations (Past 30 Days)',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            Container(
              height: 220,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.show_chart, size: 64, color: AppTheme.primaryColor),
                  const SizedBox(height: 12),
                  const Text('Rice and Pork prices show stable trends with minor weekly variances.', textAlign: TextAlign.center, style: TextStyle(color: AppTheme.textSecondary)),
                ],
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'Key Insights',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Card(
              child: ListTile(
                leading: const Icon(Icons.trending_down, color: AppTheme.successColor),
                title: const Text('Chicken prices decreased by 3%'),
                subtitle: const Text('Abundant poultry supply in Luzon regions.'),
              ),
            ),
            Card(
              child: ListTile(
                leading: const Icon(Icons.trending_up, color: AppTheme.errorColor),
                title: const Text('Imported garlic increased by 5%'),
                subtitle: const Text('Logistical delays reported at ports.'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
