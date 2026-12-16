import 'package:flutter/material.dart';
import '../core/app_theme.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Notifications')),
      body: ListView(
        padding: const EdgeInsets.all(16.0),
        children: const [
          Card(
            child: ListTile(
              leading: Icon(Icons.campaign, color: AppTheme.primaryColor),
              title: Text('New DTI SRP Bulletin Issued'),
              subtitle: Text('Updated price ceilings for rice and sugar took effect today.'),
              trailing: Text('3h ago', style: TextStyle(color: Colors.grey, fontSize: 12)),
            ),
          ),
          Card(
            child: ListTile(
              leading: Icon(Icons.check_circle, color: AppTheme.successColor),
              title: Text('Report #HP-2026-8711 Resolved'),
              subtitle: Text('DTI inspectors inspected and penalized the establishment.'),
              trailing: Text('1d ago', style: TextStyle(color: Colors.grey, fontSize: 12)),
            ),
          ),
        ],
      ),
    );
  }
}
