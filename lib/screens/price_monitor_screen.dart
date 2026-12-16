import 'package:flutter/material.dart';
import '../core/app_theme.dart';

class PriceMonitorScreen extends StatefulWidget {
  const PriceMonitorScreen({super.key});

  @override
  State<PriceMonitorScreen> createState() => _PriceMonitorScreenState();
}

class _PriceMonitorScreenState extends State<PriceMonitorScreen> {
  final List<Map<String, dynamic>> _items = [
    {'name': 'Regular Milled Rice (1kg)', 'srp': 50.0, 'market': '₱52.00', 'status': 'Slightly Above SRP'},
    {'name': 'Whole Chicken (1kg)', 'srp': 190.0, 'market': '₱185.00', 'status': 'Within SRP'},
    {'name': 'Pork Kasim (1kg)', 'srp': 320.0, 'market': '₱340.00', 'status': 'Overpriced'},
    {'name': 'Bangus / Milkfish (1kg)', 'srp': 200.0, 'market': '₱195.00', 'status': 'Within SRP'},
    {'name': 'White Sugar (1kg)', 'srp': 85.0, 'market': '₱90.00', 'status': 'Slightly Above SRP'},
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Bantay Presyo - Price Monitor'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Search commodity or market...',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (val) {},
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: _items.length,
              itemBuilder: (context, index) {
                final item = _items[index];
                final isOver = item['status'] == 'Overpriced';
                return Card(
                  margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: isOver ? AppTheme.errorColor : AppTheme.successColor,
                      child: Icon(isOver ? Icons.warning : Icons.check, color: Colors.white),
                    ),
                    title: Text(item['name'], style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text('SRP: ₱${item['srp']} | Market Price: ${item['market']}'),
                    trailing: Chip(
                      label: Text(item['status'], style: const TextStyle(fontSize: 11, color: Colors.white)),
                      backgroundColor: isOver ? AppTheme.errorColor : AppTheme.successColor,
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
