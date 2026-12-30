import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../core/app_theme.dart';
import '../core/supabase_service.dart';
import '../widgets/huli_ui.dart';

class AddFishScreen extends StatefulWidget {
  const AddFishScreen({super.key});

  @override
  State<AddFishScreen> createState() => _AddFishScreenState();
}

class _AddFishScreenState extends State<AddFishScreen> {
  final _nameController = TextEditingController();
  final _englishController = TextEditingController();
  final _minController = TextEditingController();
  final _maxController = TextEditingController();
  final _descriptionController = TextEditingController();
  bool _submitting = false;

  Uint8List? _photoBytes;
  String? _photoName;

  @override
  void dispose() {
    _nameController.dispose();
    _englishController.dispose();
    _minController.dispose();
    _maxController.dispose();
    _descriptionController.dispose();
    super.dispose();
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

  Future<void> _submit() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      _showMessage('Please enter the fish name.');
      return;
    }
    final priceMin = double.tryParse(_minController.text.trim().replaceAll(',', '.'));
    final priceMax = double.tryParse(_maxController.text.trim().replaceAll(',', '.'));
    if (priceMin != null && priceMax != null && priceMax < priceMin) {
      _showMessage('Max price must be higher than or equal to min price.');
      return;
    }
    if (!SupabaseService.isConfigured) {
      _showMessage('Connect Supabase to submit a fish.');
      return;
    }

    // Constraint: do not allow adding a fish that already exists in the system.
    try {
      final existing = await SupabaseService.fetchFishSpecies();
      final lower = name.toLowerCase();
      final alreadyExists = existing.any(
        (row) => ((row['name'] as String?)?.trim().toLowerCase() ?? '') == lower,
      );
      if (alreadyExists) {
        _showMessage('This fish already exists in the system. Try a different name.');
        return;
      }
    } catch (_) {
      // If the check fails, continue and let the server decide.
    }

    setState(() => _submitting = true);
    try {
      String? imageUrl;
      if (_photoBytes != null) {
        imageUrl = await SupabaseService.uploadFishSubmissionImage(
          _photoBytes!,
          _photoName ?? 'fish.jpg',
        );
      }
      await SupabaseService.insertFishSubmission(
        name: name,
        englishName: _englishController.text.trim(),
        priceMin: priceMin,
        priceMax: priceMax,
        description: _descriptionController.text.trim(),
        imageUrl: imageUrl,
      );
      if (!mounted) return;
      showAppSnack(
        context,
        'Submitted! Waiting for admin approval.',
        kind: AppSnackKind.success,
      );
      Navigator.pop(context, true);
    } catch (e) {
      _showMessage('Submit failed: ${SupabaseService.errorMessage(e)}');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    showAppSnack(context, message, kind: AppSnackKind.error);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(title: const HuliAppBarTitle('Add a Fish')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Suggest a fish species or an SRP update.',
              style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
            ),
            const SizedBox(height: 6),
            const Text(
              'Your submission will wait for admin approval before it appears in Fish Inventory.',
              style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
            ),
            const SizedBox(height: 18),
            const Text('Fish name', style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(hintText: 'e.g. Dalagang bukid'),
            ),
            const SizedBox(height: 14),
            const Text('English name', style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            TextField(
              controller: _englishController,
              decoration: const InputDecoration(hintText: 'e.g. Yellowtail fusilier'),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Min price (₱)', style: TextStyle(fontWeight: FontWeight.w600)),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _minController,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(hintText: 'e.g. 180'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Max price (₱)', style: TextStyle(fontWeight: FontWeight.w600)),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _maxController,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(hintText: 'e.g. 200'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            const Text('Description', style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            TextField(
              controller: _descriptionController,
              maxLines: 3,
              decoration: const InputDecoration(hintText: 'Short description'),
            ),
            const SizedBox(height: 14),
            const Text('Photo', style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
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
              icon: const Icon(Icons.photo),
              label: Text(
                _photoBytes == null ? 'Pick picture' : 'Change picture',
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
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _submitting ? null : _submit,
              child: _submitting
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text('Submit for Approval'),
            ),
          ],
        ),
      ),
    );
  }
}
