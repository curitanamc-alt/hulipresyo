import 'package:flutter/material.dart';
import '../core/app_theme.dart';

class CommodityDetailScreen extends StatelessWidget {
  const CommodityDetailScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Commodity Price Details')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppTheme.primaryColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: const [
                  Icon(Icons.rice_bowl, size: 48, color: AppTheme.primaryColor),
                  SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Regular Milled Rice', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                        SizedBox(height: 4),
                        Text('Suggested Retail Price (SRP): ₱50.00 / kg', style: TextStyle(color: AppTheme.primaryColor, fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            const Text('Market Price Breakdown', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            Card(
              child: ListTile(
                title: const Text('Quezon City Public Market'),
                subtitle: const Text('Average Market Price: ₱52.00'),
                trailing: const Chip(label: Text('+₱2.00 vs SRP', style: TextStyle(color: Colors.white, fontSize: 11)), backgroundColor: AppTheme.accentColor),
              ),
            ),
            Card(
              child: ListTile(
                title: const Text('Divisoria Market'),
                subtitle: const Text('Average Market Price: ₱48.00'),
                trailing: const Chip(label: Text('Below SRP', style: TextStyle(color: Colors.white, fontSize: 11)), backgroundColor: AppTheme.successColor),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
