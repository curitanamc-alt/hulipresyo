import 'package:flutter/material.dart';
import '../core/app_theme.dart';
import '../core/supabase_service.dart';
import '../widgets/huli_ui.dart';
import 'home_dashboard_screen.dart';
import 'register_screen.dart';
import 'admin_screen.dart';
import 'forgot_password_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _loading = false;

  Future<void> _handleLogin() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    if (email.isEmpty || password.isEmpty) {
      _showError('Please enter your email and password.');
      return;
    }
    setState(() => _loading = true);
    try {
      var isAdmin = email.toLowerCase().contains('admin') ||
          email.toLowerCase() == 'klawdiotons@gmail.com';
      if (SupabaseService.isConfigured) {
        await SupabaseService.signIn(email, password);
        try {
          final profile = await SupabaseService.fetchProfile();
          if (profile?['role'] == 'admin') isAdmin = true;
        } catch (_) {
          // Fall back to the email check if the profile cannot be read.
        }
      }
      if (!mounted) return;
      if (isAdmin) {
        await Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const AdminScreen()),
        );
      } else {
        await Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const HomeDashboardScreen()),
        );
      }
    } catch (e) {
      final message = SupabaseService.errorMessage(e);
      final lower = message.toLowerCase();
      final needsConfirm = SupabaseService.isConfigured &&
          (lower.contains('email not confirmed') ||
              lower.contains('email_not_confirmed'));
      if (needsConfirm) {
        await _offerResendConfirmation(email);
      } else {
        _showError('Login failed: $message');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _offerResendConfirmation(String email) async {
    if (!mounted) return;
    final resend = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Confirm your email'),
        content: Text(
          'Your account is not confirmed yet. Check your inbox for the confirmation link sent to $email.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Close'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Resend email'),
          ),
        ],
      ),
    );
    if (resend != true) return;
    try {
      await SupabaseService.resendConfirmation(email);
      if (!mounted) return;
      showAppSnack(
        context,
        'Confirmation email sent. Please check your inbox.',
        kind: AppSnackKind.success,
      );
    } catch (e) {
      _showError('Resend failed: ${SupabaseService.errorMessage(e)}');
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    showAppSnack(context, message, kind: AppSnackKind.error);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          const WaveHeader(
            height: 70,
            waveHeight: 16,
            waves: 3,
            child: HuliWordmark(fontSize: 24),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(26, 16, 26, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Center(child: HuliLogo(size: 96)),
                  const SizedBox(height: 22),
                  const Text(
                    'Welcome to HuliPresyo',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 3),
                  const Text(
                    'Record your catch. Know your market.',
                    style: TextStyle(fontSize: 12.5, color: AppTheme.textSecondary),
                  ),
                  const SizedBox(height: 22),
                  LabeledField(
                    label: 'Email',
                    hint: 'Enter your email',
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                  ),
                  const SizedBox(height: 16),
                  LabeledField(
                    label: 'Password',
                    hint: 'Enter your password',
                    controller: _passwordController,
                    obscure: _obscurePassword,
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscurePassword ? Icons.visibility_off : Icons.visibility,
                        size: 19,
                        color: AppTheme.textSecondary,
                      ),
                      onPressed: () {
                        setState(() => _obscurePassword = !_obscurePassword);
                      },
                    ),
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerRight,
                    child: AppTap(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const ForgotPasswordScreen(),
                          ),
                        );
                      },
                      color: Colors.transparent,
                      radius: 8,
                      child: const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                        child: Text(
                          'Forgot password?',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.primaryColor,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  ElevatedButton(
                    onPressed: _loading ? null : _handleLogin,
                    child: _loading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text('Login'),
                  ),
                  const SizedBox(height: 18),
                  Center(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text(
                          'New here? ',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                        AppTap(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(builder: (context) => const RegisterScreen()),
                            );
                          },
                          color: Colors.transparent,
                          radius: 8,
                          child: const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                            child: Text(
                              'Register',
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
                  const SizedBox(height: 28),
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
