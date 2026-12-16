import 'package:flutter/material.dart';
import '../core/app_theme.dart';

class MyReportsScreen extends StatelessWidget {
  const MyReportsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My Reports History')),
      body: ListView(
        padding: const EdgeInsets.all(16.0),
        children: const [
          Card(
            child: ListTile(
              leading: Icon(Icons.description, color: AppTheme.primaryColor),
              title: Text('Divisoria Market - Sugar overpricing'),
              subtitle: Text('Ref: #HP-2026-9812 | Submitted 2 days ago'),
              trailing: Chip(label: Text('Under Review', style: TextStyle(color: Colors.white, fontSize: 11)), backgroundColor: AppTheme.accentColor),
            ),
          ),
          Card(
            child: ListTile(
              leading: Icon(Icons.description, color: AppTheme.primaryColor),
              title: Text('Quezon City - Pork Kasim price hike'),
              subtitle: Text('Ref: #HP-2026-8711 | Submitted last week'),
              trailing: Chip(label: Text('Resolved', style: TextStyle(color: Colors.white, fontSize: 11)), backgroundColor: AppTheme.successColor),
            ),
          ),
        ],
      ),
    );
  }
}
