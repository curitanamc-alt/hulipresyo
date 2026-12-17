import 'package:flutter/material.dart';
import '../core/app_theme.dart';
import '../core/supabase_service.dart';
import '../widgets/huli_ui.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _locationController = TextEditingController();
  bool _loading = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    final user = SupabaseService.currentUser;
    _nameController.text = SupabaseService.currentUserName ?? '';
    _emailController.text = user?.email ?? '';
    if (!SupabaseService.isConfigured || user == null) return;
    setState(() => _loading = true);
    try {
      final profile = await SupabaseService.fetchProfile();
      if (!mounted) return;
      if (profile != null) {
        final fullName = (profile['full_name'] as String?)?.trim();
        if (fullName != null && fullName.isNotEmpty) {
          _nameController.text = fullName;
        }
        final email = (profile['email'] as String?)?.trim();
        if (email != null && email.isNotEmpty) {
          _emailController.text = email;
        }
        final phone = (profile['phone'] as String?)?.trim();
        if (phone != null) _phoneController.text = phone;
        final location = (profile['location'] as String?)?.trim();
        if (location != null) _locationController.text = location;
      }
    } catch (_) {
      // Keep auth metadata values.
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _save() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      showAppSnack(
        context,
        'Please enter your full name.',
        kind: AppSnackKind.error,
      );
      return;
    }
    setState(() => _saving = true);
    try {
      if (SupabaseService.isConfigured && SupabaseService.currentUser != null) {
        await SupabaseService.updateProfile(
          fullName: name,
          phone: _phoneController.text.trim(),
          location: _locationController.text.trim(),
        );
      }
      if (!mounted) return;
      showAppSnack(
        context,
        'Profile updated successfully!',
        kind: AppSnackKind.success,
      );
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      showAppSnack(
        context,
        'Update failed: ${SupabaseService.errorMessage(e)}',
        kind: AppSnackKind.error,
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const HuliAppBarTitle('Edit Profile')),
      body: Column(
        children: [
          if (_loading)
            const LinearProgressIndicator(
              minHeight: 2,
              color: AppTheme.primaryColor,
              backgroundColor: Color(0xFFE3E8E6),
            ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Center(
                    child: CircleAvatar(
                      radius: 50,
                      backgroundColor: AppTheme.primaryColor,
                      child: Icon(Icons.person, size: 50, color: Colors.white),
                    ),
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'Full Name',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  TextField(controller: _nameController),
                  const SizedBox(height: 16),
                  const Text(
                    'Email Address',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  TextField(controller: _emailController, readOnly: true),
                  const SizedBox(height: 16),
                  const Text(
                    'Mobile Number',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _phoneController,
                    keyboardType: TextInputType.phone,
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Location',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _locationController,
                    decoration: const InputDecoration(
                      hintText: 'e.g. Barangay, City / Municipality',
                    ),
                  ),
                  const SizedBox(height: 32),
                  ElevatedButton(
                    onPressed: _saving ? null : _save,
                    child: _saving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text('Save Changes'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
