import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../core/app_theme.dart';
import '../core/supabase_service.dart';
import '../widgets/huli_ui.dart';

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
  bool _submitting = false;
  Uint8List? _photoBytes;
  String? _photoName;

  Future<void> _submitReport() async {
    final store = _storeController.text.trim();
    final location = _locationController.text.trim();
    final item = _itemController.text.trim();
    if (store.isEmpty || item.isEmpty) {
      _showMessage('Please enter the store name and fish item.');
      return;
    }
    final price = double.tryParse(
      _priceController.text.trim().replaceAll(',', '.'),
    );
    final now = DateTime.now();
    final referenceNo =
        '#HP-${now.year}-${(now.millisecondsSinceEpoch % 9000) + 1000}';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Preview Report'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _previewRow('Store', store),
              _previewRow('Location', location.isEmpty ? '—' : location),
              _previewRow('Item', item),
              _previewRow('Violation', _violationType),
              _previewRow(
                'Observed price',
                price == null ? '—' : '₱${price.toStringAsFixed(2)}',
              ),
              _previewRow('Reference', referenceNo),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Edit'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Submit'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() => _submitting = true);
    try {
      String? photoUrl;
      if (_photoBytes != null && SupabaseService.isConfigured) {
        photoUrl = await SupabaseService.uploadReportImage(
          _photoBytes!,
          _photoName ?? 'receipt.jpg',
        );
      }
      if (SupabaseService.isConfigured) {
        await SupabaseService.insertReport(
          storeName: store,
          location: location,
          item: item,
          violationType: _violationType,
          observedPrice: price,
          referenceNo: referenceNo,
          imageUrl: photoUrl,
        );
      }
      if (!mounted) return;
      showAppSnack(
        context,
        'Fish price report submitted successfully! Ref: $referenceNo',
        kind: AppSnackKind.success,
      );
      _storeController.clear();
      _locationController.clear();
      _itemController.clear();
      _priceController.clear();
    } catch (e) {
      _showMessage('Submit failed: ${SupabaseService.errorMessage(e)}');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Widget _previewRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: AppTheme.textSecondary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: AppTheme.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

    Future<void> _pickPhoto() async {
    final picker = ImagePicker();
    final file = await picker.pickImage(source: ImageSource.gallery, imageQuality: 80);
    if (file == null) return;
    final bytes = await file.readAsBytes();
    if (!mounted) return;
    setState(() {
      _photoBytes = bytes;
      _photoName = file.name;
    });
  }

  void _showMessage(String message) {
    if (!mounted) return;
    showAppSnack(context, message, kind: AppSnackKind.error);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const HuliAppBarTitle('Report Violation'),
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
              'Help monitor unfair fish prices and hoarding.',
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
            const Text('Fish / Seafood Item', style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            TextField(controller: _itemController, decoration: const InputDecoration(hintText: 'e.g. Bangus 1kg')),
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
            TextField(controller: _priceController, keyboardType: TextInputType.number, decoration: const InputDecoration(hintText: 'e.g. 210.00')),
            const SizedBox(height: 24),
                        if (_photoBytes != null) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.memory(
                  _photoBytes!,
                  height: 140,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(height: 8),
            ],
            OutlinedButton.icon(
              onPressed: _pickPhoto,
              icon: const Icon(Icons.camera_alt),
              label: Text(
                _photoBytes == null
                    ? 'Attach Receipt / Proof Photo'
                    : 'Change Photo',
              ),
            ),
            if (_photoBytes != null) ...[
              const SizedBox(height: 8),
              TextButton.icon(
                onPressed: () => setState(() {
                  _photoBytes = null;
                  _photoName = null;
                }),
                icon: const Icon(Icons.delete_outline),
                label: const Text('Remove Photo'),
              ),
            ],
            const SizedBox(height: 32),
            ElevatedButton(
              onPressed: _submitting ? null : _submitReport,
              child: _submitting
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text('Submit Report'),
            ),
          ],
        ),
      ),
    );
  }
}
