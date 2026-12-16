import 'package:flutter/material.dart';
import '../core/app_theme.dart';
import 'login_screen.dart';

class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  int _adminTab = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('DTI Admin Portal - HuliPresyo'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () {
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (context) => const LoginScreen()),
                (route) => false,
              );
            },
          ),
        ],
      ),
      body: Row(
        children: [
          NavigationRail(
            selectedIndex: _adminTab,
            onDestinationSelected: (index) {
              setState(() => _adminTab = index);
            },
            labelType: NavigationRailLabelType.all,
            destinations: const [
              NavigationRailDestination(icon: Icon(Icons.dashboard), label: Text('Dashboard')),
              NavigationRailDestination(icon: Icon(Icons.report_gmailerrorred), label: Text('Reports')),
              NavigationRailDestination(icon: Icon(Icons.edit_note), label: Text('SRP Update')),
            ],
          ),
          const VerticalDivider(thickness: 1, width: 1),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: _adminTab == 0
                  ? const _AdminDashboardTab()
                  : _adminTab == 1
                      ? const _AdminReportsTab()
                      : const _AdminSrpTab(),
            ),
          ),
        ],
      ),
    );
  }
}

class _AdminDashboardTab extends StatelessWidget {
  const _AdminDashboardTab();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Admin Dashboard & Statistics', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
        const SizedBox(height: 24),
        Row(
          children: const [
            Expanded(child: _StatCard(title: 'Total Reports', value: '1,248', color: Colors.blue)),
            SizedBox(width: 16),
            Expanded(child: _StatCard(title: 'Pending Investigation', value: '42', color: AppTheme.accentColor)),
            SizedBox(width: 16),
            Expanded(child: _StatCard(title: 'Resolved Cases', value: '1,206', color: AppTheme.successColor)),
          ],
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final Color color;

  const _StatCard({required this.title, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: TextStyle(color: color, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          Text(value, style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: color)),
        ],
      ),
    );
  }
}

class _AdminReportsTab extends StatelessWidget {
  const _AdminReportsTab();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Incoming Violation Reports', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
        const SizedBox(height: 16),
        Expanded(
          child: ListView(
            children: const [
              ListTile(
                leading: CircleAvatar(backgroundColor: AppTheme.errorColor, child: Icon(Icons.warning, color: Colors.white)),
                title: Text('Divisoria Public Market - Sugar overpricing'),
                subtitle: Text('Reported by Juan Dela Cruz | 2 hrs ago'),
                trailing: Chip(label: Text('Pending', style: TextStyle(color: Colors.white)), backgroundColor: AppTheme.accentColor),
              ),
              Divider(),
              ListTile(
                leading: CircleAvatar(backgroundColor: AppTheme.successColor, child: Icon(Icons.check, color: Colors.white)),
                title: Text('Commonwealth Market - Pork Price Check'),
                subtitle: Text('Reported by Maria Santos | 1 day ago'),
                trailing: Chip(label: Text('Resolved', style: TextStyle(color: Colors.white)), backgroundColor: AppTheme.successColor),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _AdminSrpTab extends StatelessWidget {
  const _AdminSrpTab();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Manage Suggested Retail Prices (SRP)', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
        const SizedBox(height: 16),
        TextField(
          decoration: const InputDecoration(labelText: 'Search Commodity', prefixIcon: Icon(Icons.search)),
        ),
        const SizedBox(height: 16),
        ElevatedButton.icon(
          onPressed: () {},
          icon: const Icon(Icons.add),
          label: const Text('Add New Commodity SRP'),
        ),
      ],
    );
  }
}
