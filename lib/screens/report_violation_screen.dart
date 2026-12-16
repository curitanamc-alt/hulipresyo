import 'package:flutter/material.dart';
import '../core/app_theme.dart';

class ReportViolationScreen extends StatefulWidget {
  const ReportViolationScreen({super.key});

  @override
  State<ReportViolationScreen> createState() => _ReportViolationScreenState();
}

class _ReportViolationScreenState extends State<ReportViolationScreen> {
  final _storeController = TextEditingController();
  final _locationController = TextEditingController();
  final _itemController = TextEditingController();
  final _priceController = TextEditingController();
  String _violationType = 'Overpricing';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Report Violation'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Submit a Price Violation Report',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppTheme.textPrimary),
            ),
            const SizedBox(height: 8),
            const Text(
              'Help DTI monitor unreasonable price hikes and hoarding.',
              style: TextStyle(fontSize: 14, color: AppTheme.textSecondary),
            ),
            const SizedBox(height: 24),
            const Text('Store / Establishment Name', style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            TextField(controller: _storeController, decoration: const InputDecoration(hintText: 'e.g. Supermarket Name')),
            const SizedBox(height: 16),
            const Text('Location / Market Address', style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            TextField(controller: _locationController, decoration: const InputDecoration(hintText: 'e.g. Quezon City Public Market')),
            const SizedBox(height: 16),
            const Text('Commodity Item', style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            TextField(controller: _itemController, decoration: const InputDecoration(hintText: 'e.g. Sugar 1kg')),
            const SizedBox(height: 16),
            const Text('Violation Type', style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              value: _violationType,
              items: const [
                DropdownMenuItem(value: 'Overpricing', child: Text('Overpricing above SRP')),
                DropdownMenuItem(value: 'Hoarding', child: Text('Hoarding / Artificial Shortage')),
                DropdownMenuItem(value: 'No Price Tag', child: Text('No Price Tag / Mislabeling')),
              ],
              onChanged: (val) {
                if (val != null) setState(() => _violationType = val);
              },
              decoration: const InputDecoration(),
            ),
            const SizedBox(height: 16),
            const Text('Observed Price (₱)', style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            TextField(controller: _priceController, keyboardType: TextInputType.number, decoration: const InputDecoration(hintText: 'e.g. 95.00')),
            const SizedBox(height: 24),
            OutlinedButton.icon(
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Photo attached.')));
              },
              icon: const Icon(Icons.camera_alt),
              label: const Text('Attach Receipt / Proof Photo'),
            ),
            const SizedBox(height: 32),
            ElevatedButton(
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Violation report submitted successfully! Ref: #HP-2026-9812')),
                );
                _storeController.clear();
                _locationController.clear();
                _itemController.clear();
                _priceController.clear();
              },
              child: const Text('Submit Report'),
            ),
          ],
        ),
      ),
    );
  }
}
