import 'package:flutter/material.dart';
import '../core/app_theme.dart';
import '../core/supabase_service.dart';
import '../widgets/huli_ui.dart';

class _NotificationItem {
  final String title;
  final String body;
  final String time;

  const _NotificationItem({
    required this.title,
    required this.body,
    required this.time,
  });
}

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  bool _loading = false;
  List<_NotificationItem> _items = const [];

  @override
  void initState() {
    super.initState();
    _loadFromSupabase();
  }

  Future<void> _loadFromSupabase() async {
    if (!SupabaseService.isConfigured) return;
    setState(() => _loading = true);
    try {
      final rows = await SupabaseService.fetchNotifications();
      final loaded = <_NotificationItem>[];
      for (final row in rows) {
        final title = (row['title'] as String?)?.trim() ?? '';
        if (title.isEmpty) continue;
        loaded.add(
          _NotificationItem(
            title: title,
            body: (row['body'] as String?)?.trim() ?? '',
            time: _relativeTime(row['created_at']?.toString()),
          ),
        );
      }
      if (!mounted) return;
      setState(() => _items = loaded);
    } catch (_) {
      // Leave the list empty when Supabase is unavailable.
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  static String _relativeTime(String? raw) {
    final time = DateTime.tryParse(raw ?? '');
    if (time == null) return '';
    final diff = DateTime.now().difference(time);
    if (diff.inMinutes < 1) return 'now';
    if (diff.inHours < 1) return '${diff.inMinutes}m ago';
    if (diff.inDays < 1) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const HuliAppBarTitle('Notifications')),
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
                if (_items.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 40),
                    child: Center(
                      child: Text(
                        'No notifications yet.',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ),
                  ),
                for (final item in _items)
                  Card(
                    child: ListTile(
                      leading: Icon(
                        item.title.toLowerCase().contains('resolved')
                            ? Icons.check_circle
                            : Icons.campaign,
                        color: item.title.toLowerCase().contains('resolved')
                            ? AppTheme.successColor
                            : AppTheme.primaryColor,
                      ),
                      title: Text(item.title),
                      subtitle: Text(item.body),
                      trailing: Text(
                        item.time,
                        style: const TextStyle(
                          color: Colors.grey,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
