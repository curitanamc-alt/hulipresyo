import 'package:flutter/material.dart';
import '../core/app_theme.dart';
import '../core/supabase_service.dart';
import '../widgets/huli_ui.dart';

class PriceAlertsScreen extends StatefulWidget {
  const PriceAlertsScreen({super.key});

  @override
  State<PriceAlertsScreen> createState() => _PriceAlertsScreenState();
}

class _PriceAlertsScreenState extends State<PriceAlertsScreen> {
  bool _loading = false;
  bool _working = false;
  List<String> _species = const [];
  List<String> _alerts = const [];
  Map<String, double> _avgPrices = const {};
  Map<String, String> _trends = const {};
  String? _selectedToAdd;

  @override
  void initState() {
    super.initState();
    _loadFromSupabase();
  }

  Future<void> _loadFromSupabase() async {
    if (!SupabaseService.isConfigured) return;
    setState(() => _loading = true);
    try {
      final speciesRows = await SupabaseService.fetchFishSpecies();
      final priceRows = await SupabaseService.fetchLatestPrices();
      final alerts = await SupabaseService.fetchPriceAlerts();
      final names = <String>[];
      for (final row in speciesRows) {
        final name = (row['name'] as String?)?.trim() ?? '';
        if (name.isNotEmpty) names.add(name);
      }
      final prices = <String, double>{};
      final trends = <String, String>{};
      for (final row in priceRows) {
        final name = row['name'] as String? ?? '';
        final price = (row['price'] as num?)?.toDouble() ?? 0;
        if (name.isNotEmpty && price > 0) prices[name] = price;
        trends[name] = row['trend'] as String? ?? 'same';
      }
      if (!mounted) return;
      setState(() {
        _species = names;
        _alerts = alerts;
        _avgPrices = prices;
        _trends = trends;
      });
    } catch (_) {
      // Leave the list empty when Supabase is unavailable.
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _addAlert() async {
    if (_working) return;
    final species = _selectedToAdd;
    if (species == null) {
      _showMessage('Please choose a fish species first.', error: true);
      return;
    }
    if (!SupabaseService.isConfigured) {
      _showMessage('Connect Supabase to manage price alerts.', error: true);
      return;
    }
    setState(() => _working = true);
    try {
      await SupabaseService.addPriceAlert(species);
      if (!mounted) return;
      setState(() {
        _alerts = [species, ..._alerts.where((a) => a != species)];
        _selectedToAdd = null;
      });
      _showMessage(
        'Price alert added for $species.',
        kind: AppSnackKind.success,
      );
    } catch (e) {
      _showMessage(
        'Save failed: ${SupabaseService.errorMessage(e)}',
        error: true,
      );
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _removeAlert(String species) async {
    if (_working) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Remove price alert'),
        content: Text('Remove the price alert for $species?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    setState(() => _working = true);
    try {
      if (SupabaseService.isConfigured) {
        await SupabaseService.removePriceAlert(species);
      }
      if (!mounted) return;
      setState(() => _alerts = _alerts.where((a) => a != species).toList());
      _showMessage(
        'Price alert removed for $species.',
        kind: AppSnackKind.success,
      );
    } catch (e) {
      _showMessage(
        'Remove failed: ${SupabaseService.errorMessage(e)}',
        error: true,
      );
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  void _showMessage(
    String message, {
    bool error = false,
    AppSnackKind kind = AppSnackKind.info,
  }) {
    if (!mounted) return;
    showAppSnack(
      context,
      message,
      kind: error ? AppSnackKind.error : kind,
    );
  }

  static String _peso(double value) {
    final isWhole = value == value.roundToDouble();
    return '₱${value.toStringAsFixed(isWhole ? 0 : 2)}';
  }

  IconData _trendIcon(String trend) {
    switch (trend) {
      case 'up':
        return Icons.arrow_upward_rounded;
      case 'down':
        return Icons.arrow_downward_rounded;
      default:
        return Icons.remove;
    }
  }

  @override
  Widget build(BuildContext context) {
    final available = _species.where((s) => !_alerts.contains(s)).toList();
    final selectedForAdd = available.contains(_selectedToAdd)
        ? _selectedToAdd
        : null;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(title: const HuliAppBarTitle('Price Alerts')),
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
              padding: const EdgeInsets.all(20),
              children: [
                const Text(
                  'Watch a fish species and keep it on your list.',
                  style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: selectedForAdd,
                        hint: Text(
                          available.isEmpty
                              ? 'No more fish to add'
                              : 'Choose a fish species',
                          style: const TextStyle(fontSize: 13),
                        ),
                        items: [
                          for (final s in available)
                            DropdownMenuItem(value: s, child: Text(s)),
                        ],
                        onChanged: available.isEmpty
                            ? null
                            : (v) => setState(() => _selectedToAdd = v),
                        decoration: const InputDecoration(),
                      ),
                    ),
                    const SizedBox(width: 10),
                    ElevatedButton(
                      onPressed: available.isEmpty || _working ? null : _addAlert,
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(72, 48),
                      ),
                      child: _working
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text('Add'),
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                const Text(
                  'Watched species',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 10),
                if (_alerts.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: Center(
                      child: Text(
                        'No price alerts yet.',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ),
                  ),
                for (final name in _alerts)
                  Card(
                    child: ListTile(
                      leading: const Icon(
                        Icons.notifications_active_outlined,
                        color: AppTheme.primaryColor,
                      ),
                      title: Text(
                        name,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: Text(
                        _avgPrices[name] == null
                            ? 'No price data yet.'
                            : 'Latest: ${_peso(_avgPrices[name]!)} / kg',
                        style: const TextStyle(fontSize: 11.5),
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (_avgPrices[name] != null)
                            Icon(
                              _trendIcon(_trends[name] ?? 'same'),
                              size: 17,
                              color: AppTheme.textPrimary,
                            ),
                          IconButton(
                            icon: const Icon(
                              Icons.delete_outline,
                              color: AppTheme.errorColor,
                            ),
                            onPressed: _working ? null : () => _removeAlert(name),
                          ),
                        ],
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
