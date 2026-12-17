import 'package:flutter/material.dart';
import '../core/app_theme.dart';
import '../core/supabase_service.dart';
import '../widgets/huli_ui.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _locationController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _loading = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _locationController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  bool get _confirmEmpty => _confirmPasswordController.text.isEmpty;
  bool get _passwordsMatch =>
      _passwordController.text == _confirmPasswordController.text;

  Future<void> _handleRegister() async {
    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    final phone = _phoneController.text.trim();
    final location = _locationController.text.trim();
    final password = _passwordController.text;
    final confirm = _confirmPasswordController.text;

    if (name.isEmpty ||
        email.isEmpty ||
        phone.isEmpty ||
        location.isEmpty ||
        password.isEmpty) {
      _showError('Please fill in all fields.');
      return;
    }
    if (!email.contains('@')) {
      _showError('Please enter a valid email address.');
      return;
    }
    final digits = phone.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length < 7) {
      _showError('Please enter a valid mobile number.');
      return;
    }
    if (password.length < 6) {
      _showError('Password must be at least 6 characters.');
      return;
    }
    if (password != confirm) {
      _showError('Passwords do not match.');
      return;
    }

    setState(() => _loading = true);
    try {
      if (SupabaseService.isConfigured) {
        final res = await SupabaseService.signUp(
          email: email,
          password: password,
          fullName: name,
          phone: phone,
          location: location,
        );
        if (!mounted) return;
        final message = res.session == null
            ? 'Account created. Check your email and confirm it, then login.'
            : 'Account created successfully! Please login.';
        showAppSnack(context, message, kind: AppSnackKind.success);
      } else {
        if (!mounted) return;
        showAppSnack(
          context,
          'Account created successfully! Please login.',
          kind: AppSnackKind.success,
        );
      }
      if (!mounted) return;
      Navigator.pop(context);
    } catch (e) {
      _showError('Register failed: ${SupabaseService.errorMessage(e)}');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    showAppSnack(context, message, kind: AppSnackKind.error);
  }

  Widget _eyeButton({required bool obscure, required VoidCallback onPressed}) {
    return IconButton(
      icon: Icon(
        obscure ? Icons.visibility_off : Icons.visibility,
        size: 19,
        color: AppTheme.textSecondary,
      ),
      onPressed: onPressed,
    );
  }

  @override
  Widget build(BuildContext context) {
    final showConfirmFeedback = !_confirmEmpty;
    final match = _passwordsMatch;

    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          const WaveHeader(
            height: 70,
            waveHeight: 16,
            waves: 3,
            child: Text(
              'Create account',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(26, 16, 26, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Join HuliPresyo Family!',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 18),
                  LabeledField(
                    label: 'Full name',
                    hint: 'Enter your full name',
                    controller: _nameController,
                  ),
                  const SizedBox(height: 14),
                  LabeledField(
                    label: 'Email',
                    hint: 'Enter your email',
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                  ),
                  const SizedBox(height: 14),
                  LabeledField(
                    label: 'Mobile number',
                    hint: 'e.g. 0917 123 4567',
                    controller: _phoneController,
                    keyboardType: TextInputType.phone,
                  ),
                  const SizedBox(height: 14),
                  LabeledField(
                    label: 'Location',
                    hint: 'e.g. Barangay, City / Municipality',
                    controller: _locationController,
                  ),
                  const SizedBox(height: 14),
                  LabeledField(
                    label: 'Password',
                    hint: 'Create a password',
                    controller: _passwordController,
                    obscure: _obscurePassword,
                    onChanged: (_) => setState(() {}),
                    suffixIcon: _eyeButton(
                      obscure: _obscurePassword,
                      onPressed: () {
                        setState(() => _obscurePassword = !_obscurePassword);
                      },
                    ),
                  ),
                  const SizedBox(height: 14),
                  LabeledField(
                    label: 'Confirm password',
                    hint: 'Re-enter your password',
                    controller: _confirmPasswordController,
                    obscure: _obscureConfirm,
                    onChanged: (_) => setState(() {}),
                    suffixIcon: _eyeButton(
                      obscure: _obscureConfirm,
                      onPressed: () {
                        setState(() => _obscureConfirm = !_obscureConfirm);
                      },
                    ),
                  ),
                  if (showConfirmFeedback) ...[
                    const SizedBox(height: 7),
                    Row(
                      children: [
                        Icon(
                          match ? Icons.check_circle : Icons.cancel,
                          size: 15,
                          color: match ? AppTheme.successColor : AppTheme.errorColor,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          match ? 'Passwords match' : 'Passwords do not match',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: match ? AppTheme.successColor : AppTheme.errorColor,
                          ),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 22),
                  ElevatedButton(
                    onPressed: _loading ? null : _handleRegister,
                    child: _loading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text('Register'),
                  ),
                  const SizedBox(height: 16),
                  Center(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text(
                          'Already registered? ',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                        AppTap(
                          onTap: () => Navigator.pop(context),
                          color: Colors.transparent,
                          radius: 8,
                          child: const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                            child: Text(
                              'Login',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.textPrimary,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),
                  const Center(child: HuliLogo(size: 84)),
                  const SizedBox(height: 22),
                  const AuthFooter(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
