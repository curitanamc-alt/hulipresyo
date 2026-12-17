import 'package:flutter/material.dart';
import '../core/app_theme.dart';
import '../core/supabase_service.dart';
import '../widgets/huli_ui.dart';

class _PriceItem {
  final String name;
  final double? srpMin;
  final double? srpMax;
  final double? market;
  final String? trend;

  const _PriceItem({
    required this.name,
    this.srpMin,
    this.srpMax,
    this.market,
    this.trend,
  });

  double? get _srpLimit => srpMax ?? srpMin;

  String get status {
    final limit = _srpLimit;
    final price = market;
    if (price == null || limit == null) return 'No record';
    if (price <= limit) return 'Within SRP';
    if (price <= limit * 1.10) return 'Slightly Above SRP';
    return 'Overpriced';
  }

  static String _peso(double value) {
    final isWhole = value == value.roundToDouble();
    return '₱${value.toStringAsFixed(isWhole ? 0 : 2)}';
  }

  String get srpLabel {
    final min = srpMin;
    final max = srpMax;
    if (min == null && max == null) return '—';
    if (min != null && max != null) {
      return min == max ? _peso(min) : '${_peso(min)}–${_peso(max)}';
    }
    return _peso((min ?? max)!);
  }

  String get marketLabel => market == null ? '—' : _peso(market!);
}

class PriceMonitorScreen extends StatefulWidget {
  const PriceMonitorScreen({super.key});

  @override
  State<PriceMonitorScreen> createState() => _PriceMonitorScreenState();
}

class _PriceMonitorScreenState extends State<PriceMonitorScreen> {
  String _query = '';
  bool _loading = false;
  List<_PriceItem> _items = const [];

  @override
  void initState() {
    super.initState();
    _loadFromSupabase();
  }

  Future<void> _loadFromSupabase() async {
    if (!SupabaseService.isConfigured) return;
    setState(() => _loading = true);
    try {
      final results = await Future.wait([
        SupabaseService.fetchFishSpecies(),
        SupabaseService.fetchLatestPrices(),
      ]);
      final speciesRows = results[0];
      final priceRows = results[1];
      final marketByName = <String, double>{};
      final trendByName = <String, String>{};
      for (final row in priceRows) {
        final name = row['name'] as String? ?? '';
        final price = (row['price'] as num?)?.toDouble() ?? 0;
        if (name.isNotEmpty && price > 0) marketByName[name] = price;
        trendByName[name] = row['trend'] as String? ?? 'same';
      }
      final loaded = <_PriceItem>[];
      for (final row in speciesRows) {
        final name = (row['name'] as String?)?.trim() ?? '';
        if (name.isEmpty) continue;
        loaded.add(
          _PriceItem(
            name: name,
            srpMin: (row['price_min'] as num?)?.toDouble(),
            srpMax: (row['price_max'] as num?)?.toDouble(),
            market: marketByName[name],
            trend: trendByName[name],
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

  Color _statusColor(String status) {
    switch (status) {
      case 'Overpriced':
        return AppTheme.errorColor;
      case 'Slightly Above SRP':
        return AppTheme.accentColor;
      case 'Within SRP':
        return AppTheme.successColor;
      default:
        return AppTheme.textSecondary;
    }
  }

  @override
  Widget build(BuildContext context) {
    final q = _query.trim().toLowerCase();
    final visible = _items
        .where((item) => q.isEmpty || item.name.toLowerCase().contains(q))
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: const HuliAppBarTitle('Bantay Presyo - Price Monitor'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Search fish or market...',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (val) => setState(() => _query = val),
            ),
          ),
          if (_loading)
            const LinearProgressIndicator(
              minHeight: 2,
              color: AppTheme.primaryColor,
              backgroundColor: Color(0xFFE3E8E6),
            ),
          Expanded(
            child: visible.isEmpty
                ? Center(
                    child: Text(
                      q.isEmpty ? 'No price data yet.' : 'No fish found.',
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  )
                : ListView.builder(
              itemCount: visible.length,
              itemBuilder: (context, index) {
                final item = visible[index];
                final status = item.status;
                final isOver = status == 'Overpriced';
                final color = _statusColor(status);
                return Card(
                  margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: color,
                      child: Icon(
                        isOver ? Icons.warning : Icons.check,
                        color: Colors.white,
                      ),
                    ),
                    title: Text(
                      item.name,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(
                      'SRP: ${item.srpLabel} | Market Price: ${item.marketLabel}'
                      '${item.trend == 'up' ? ' · ▲ Higher' : item.trend == 'down' ? ' · ▼ Lower' : item.trend == 'same' ? ' · – No change' : ''}',
                    ),
                    trailing: Chip(
                      label: Text(
                        status,
                        style: const TextStyle(fontSize: 11, color: Colors.white),
                      ),
                      backgroundColor: color,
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
