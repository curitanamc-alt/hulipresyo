import 'package:flutter/material.dart';
import '../core/app_theme.dart';
import '../core/supabase_service.dart';
import '../widgets/huli_ui.dart';

class EarningsEstimatorScreen extends StatefulWidget {
  final String? initialSpecies;
  const EarningsEstimatorScreen({super.key, this.initialSpecies});

  @override
  State<EarningsEstimatorScreen> createState() => _EarningsEstimatorScreenState();
}

class _EarningsEstimatorScreenState extends State<EarningsEstimatorScreen> {
  final _weightController = TextEditingController();
  bool _loading = false;
  List<String> _species = const [];
  Map<String, double> _avgPrices = const {};
  String? _selected;

  @override
  void initState() {
    super.initState();
    _loadFromSupabase();
  }

  @override
  void dispose() {
    _weightController.dispose();
    super.dispose();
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
      final names = <String>[];
      for (final row in speciesRows) {
        final name = (row['name'] as String?)?.trim() ?? '';
        if (name.isNotEmpty) names.add(name);
      }
      final prices = <String, double>{};
      for (final row in priceRows) {
        final name = row['name'] as String? ?? '';
        final price = (row['price'] as num?)?.toDouble() ?? 0;
        if (name.isNotEmpty && price > 0) prices[name] = price;
      }
      if (!mounted) return;
      setState(() {
        _species = names;
        _avgPrices = prices;
        final wanted = widget.initialSpecies;
        if (wanted != null && names.contains(wanted)) {
          _selected = wanted;
        } else if (names.isNotEmpty) {
          _selected = names.first;
        } else {
          _selected = null;
        }
      });
    } catch (_) {
      // Leave the estimator empty when Supabase is unavailable.
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  static String _formatPeso(num value) {
    final whole = value == value.roundToDouble();
    final s = whole ? value.round().toString() : value.toStringAsFixed(2);
    final parts = s.split('.');
    final digits = parts[0];
    final buf = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) buf.write(',');
      buf.write(digits[i]);
    }
    return '₱$buf${parts.length > 1 ? '.${parts[1]}' : ''}';
  }

  @override
  Widget build(BuildContext context) {
    final price = _selected == null ? null : _avgPrices[_selected];
    final weightText = _weightController.text.trim().replaceAll(',', '.');
    final weight = double.tryParse(weightText);
    final validWeight = weight != null && weight > 0;
    final earnings = (price != null && validWeight) ? price * weight : null;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const HuliAppBarTitle('Earnings Estimator'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_loading)
              const LinearProgressIndicator(
                minHeight: 2,
                color: AppTheme.primaryColor,
                backgroundColor: Color(0xFFE3E8E6),
              ),
            const SizedBox(height: 6),
            const Text(
              'Plan your potential earnings',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 22),
            const Text(
              'Fish species',
              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              initialValue: _selected,
              hint: const Text('No fish species yet'),
              items: [
                for (final s in _species)
                  DropdownMenuItem(value: s, child: Text(s)),
              ],
              onChanged: _species.isEmpty
                  ? null
                  : (v) => setState(() => _selected = v),
              decoration: const InputDecoration(),
            ),
            const SizedBox(height: 18),
            const Text(
              'Weight (kg)',
              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _weightController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(hintText: '7.5'),
            ),
            const SizedBox(height: 22),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF97CFBF),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Current average price',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w500,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    price == null ? '—' : '${_formatPeso(price)} / kg',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 16),
              decoration: BoxDecoration(
                color: const Color(0xFFF6F4A8),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                children: [
                  const Text(
                    'ESTIMATED EARNINGS',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.4,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    earnings == null ? '—' : _formatPeso(earnings),
                    style: const TextStyle(
                      fontSize: 34,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    earnings == null
                        ? 'Select a fish and enter a weight.'
                        : '${weightText} kg × ${_formatPeso(price!)} / kg',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Estimate only. Actual earnings depend on the final selling price, quality and market conditions.',
              style: TextStyle(
                fontSize: 11.5,
                height: 1.4,
                color: AppTheme.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
