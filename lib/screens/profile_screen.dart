import 'package:flutter/material.dart';
import '../core/app_theme.dart';
import '../core/language.dart';
import '../core/supabase_service.dart';
import '../widgets/huli_ui.dart';
import 'add_fish_screen.dart';
import 'catch_history_screen.dart';
import 'edit_profile_screen.dart';
import 'login_screen.dart';
import 'my_reports_screen.dart';
import 'notifications_screen.dart';
import 'price_alerts_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  Map<String, dynamic>? _profile;
  List<Map<String, dynamic>> _submissions = const [];
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    if (!SupabaseService.isConfigured) return;
    if (SupabaseService.currentUser == null) return;
    setState(() => _loading = true);
    try {
      final profile = await SupabaseService.fetchProfile();
      final submissions = await SupabaseService.fetchMySubmissions();
      if (!mounted) return;
      setState(() {
        _profile = profile;
        _submissions = submissions;
      });
    } catch (_) {
      // Keep auth metadata / fallback values.
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'approved':
        return AppTheme.successColor;
      case 'rejected':
        return AppTheme.errorColor;
      default:
        return AppTheme.accentColor;
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = SupabaseService.currentUser;
    final profileName = (_profile?['full_name'] as String?)?.trim();
    final name = (profileName != null && profileName.isNotEmpty)
        ? profileName
        : (SupabaseService.currentUserName ?? 'Guest');
    final profileEmail = (_profile?['email'] as String?)?.trim();
    final email = (profileEmail != null && profileEmail.isNotEmpty)
        ? profileEmail
        : (user?.email ?? '—');
    final phone = (_profile?['phone'] as String?)?.trim();
    final location = (_profile?['location'] as String?)?.trim();
    final role = _profile?['role'] as String?;

    return Scaffold(
      appBar: AppBar(
        title: const HuliAppBarTitle('User Profile'),
      ),
      body: Column(
        children: [
          if (_loading)
            const LinearProgressIndicator(
              minHeight: 2,
              color: AppTheme.primaryColor,
              backgroundColor: Color(0xFFE3E8E6),
            ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16.0),
              children: [
                const Center(
                  child: CircleAvatar(
                    radius: 46,
                    backgroundColor: AppTheme.primaryColor,
                    child: Icon(Icons.person, size: 46, color: Colors.white),
                  ),
                ),
                const SizedBox(height: 12),
                Center(
                  child: Text(
                    name,
                    style: const TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
                  ),
                ),
                Center(
                  child: Text(
                    email,
                    style: const TextStyle(color: AppTheme.textSecondary),
                  ),
                ),
                if (phone != null && phone.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Center(
                    child: Text(
                      phone,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ),
                ],
                if (location != null && location.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Center(
                    child: Text(
                      location,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ),
                ],
                if (role == 'admin') ...[
                  const SizedBox(height: 8),
                  const Center(
                    child: Chip(
                      label: Text(
                        'Admin',
                        style: TextStyle(color: Colors.white, fontSize: 11),
                      ),
                      backgroundColor: AppTheme.darkTeal,
                    ),
                  ),
                ],
                const SizedBox(height: 22),
                const Text(
                  'My Submissions',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                if (_submissions.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Text(
                      'No submissions yet.',
                      style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                    ),
                  ),
                for (final row in _submissions)
                  Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      dense: true,
                      title: Text(
                        (row['name'] as String?)?.trim() ?? '',
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      trailing: Chip(
                        label: Text(
                          (row['status'] as String?) ?? 'Pending',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10.5,
                          ),
                        ),
                        backgroundColor: _statusColor(
                          (row['status'] as String?) ?? 'Pending',
                        ),
                      ),
                    ),
                  ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: _ProfileTile(
                        icon: Icons.set_meal,
                        label: 'Add a Fish',
                        onTap: () async {
                          final added = await Navigator.push<bool>(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const AddFishScreen(),
                            ),
                          );
                          if (added == true) await _loadProfile();
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _ProfileTile(
                        icon: Icons.notifications_active_outlined,
                        label: 'Price Alerts',
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const PriceAlertsScreen(),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _ProfileTile(
                        icon: Icons.grid_on_rounded,
                        label: 'Catch History',
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const CatchHistoryScreen(),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                const Text(
                  'Account Settings',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                Card(
                  child: Column(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.person_outline),
                        title: const Text('Edit Profile'),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () async {
                          await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const EditProfileScreen(),
                            ),
                          );
                          await _loadProfile();
                        },
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(Icons.history),
                        title: const Text('My Reports History'),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const MyReportsScreen(),
                            ),
                          );
                        },
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(Icons.notifications_outlined),
                        title: const Text('Notifications'),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const NotificationsScreen(),
                            ),
                          );
                        },
                      ),
                      const Divider(height: 1),
                      AnimatedBuilder(
                        animation: LanguageScope.of(context),
                        builder: (context, _) {
                          final controller = LanguageScope.of(context);
                          final isTagalog = controller.language == AppLanguage.tl;
                          return ListTile(
                            leading: const Icon(Icons.language),
                            title: Text(tr(context, 'Language')),
                            trailing: Switch(
                              value: isTagalog,
                              onChanged: (_) => controller.toggle(),
                            ),
                            subtitle: Text(
                              isTagalog ? 'Tagalog' : 'English',
                              style: const TextStyle(fontSize: 11),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.errorColor,
                  ),
                  onPressed: () async {
                    final confirmed = await showDialog<bool>(
                      context: context,
                      builder: (dialogContext) => AlertDialog(
                        title: const Text('Log out'),
                        content: const Text(
                          'Are you sure you want to log out of your account?',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(dialogContext, false),
                            child: const Text('Cancel'),
                          ),
                          ElevatedButton(
                            onPressed: () => Navigator.pop(dialogContext, true),
                            child: const Text('Log out'),
                          ),
                        ],
                      ),
                    );
                    if (confirmed != true) return;
                    await SupabaseService.signOut();
                    if (!context.mounted) return;
                    Navigator.pushAndRemoveUntil(
                      context,
                      MaterialPageRoute(builder: (context) => const LoginScreen()),
                      (route) => false,
                    );
                  },
                  icon: const Icon(Icons.logout_rounded),
                  label: const Text('Log Out'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _ProfileTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AppTap(
      onTap: onTap,
      borderColor: const Color(0xFFEDEFEE),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
        child: Column(
          children: [
            Icon(icon, size: 32, color: AppTheme.primaryColor),
            const SizedBox(height: 10),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppTheme.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
