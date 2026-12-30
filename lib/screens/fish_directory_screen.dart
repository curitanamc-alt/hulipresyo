import 'package:flutter/material.dart';
import '../core/app_theme.dart';
import '../core/supabase_service.dart';
import '../widgets/huli_ui.dart';
import '../core/language.dart';
import 'add_fish_screen.dart';
import 'earnings_estimator_screen.dart';

class _Fish {
  final String name;
  final String english;
  final double? priceMin;
  final double? priceMax;
  final String habitat;
  final String season;
  final String note;

  const _Fish({
    required this.name,
    required this.english,
    required this.priceMin,
    required this.priceMax,
    required this.habitat,
    required this.season,
    required this.note,
  });

  String get priceLabel {
    final min = priceMin;
    final max = priceMax;
    if (min == null && max == null) return '—';
    if (min != null && max != null) {
      if (min == max) return _peso(min);
      return '${_peso(min)}–${_peso(max)}';
    }
    return _peso((min ?? max)!);
  }

  static String _peso(double value) {
    final isWhole = value == value.roundToDouble();
    return '₱${value.toStringAsFixed(isWhole ? 0 : 2)}';
  }
}

class FishDirectoryScreen extends StatefulWidget {
  const FishDirectoryScreen({super.key});

  @override
  State<FishDirectoryScreen> createState() => _FishDirectoryScreenState();
}

class _FishDirectoryScreenState extends State<FishDirectoryScreen> {
  String _query = '';
  String _selected = 'All';
  bool _loading = false;
  List<_Fish> _fish = const [];
  Map<String, double> _avgPrices = const {};
  Map<String, String> _trends = const {};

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
      final rows = results[0];
      final priceRows = results[1];
      final prices = <String, double>{};
      final trends = <String, String>{};
      for (final row in priceRows) {
        final name = row['name'] as String? ?? '';
        final price = (row['price'] as num?)?.toDouble() ?? 0;
        if (name.isNotEmpty && price > 0) prices[name] = price;
        trends[name] = row['trend'] as String? ?? 'same';
      }
      final loaded = <_Fish>[];
      for (final row in rows) {
        final name = (row['name'] as String?)?.trim() ?? '';
        if (name.isEmpty) continue;
        loaded.add(
          _Fish(
            name: name,
            english: (row['english_name'] as String?)?.trim() ?? name,
            priceMin: (row['price_min'] as num?)?.toDouble(),
            priceMax: (row['price_max'] as num?)?.toDouble(),
            habitat: (row['habitat'] as String?)?.trim() ?? '—',
            season: (row['peak_season'] as String?)?.trim() ?? '—',
            note: (row['description'] as String?)?.trim() ?? '',
          ),
        );
      }
      if (!mounted) return;
      setState(() {
        _fish = loaded;
        _avgPrices = prices;
        _trends = trends;
        if (_selected != 'All' && !_fish.any((f) => f.name == _selected)) {
          _selected = 'All';
        }
      });
    } catch (_) {
      // Leave the list empty when Supabase is unreachable.
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _showFishInfo(_Fish fish) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => _FishInfoSheet(
        fish: fish,
        averagePrice: _avgPrices[fish.name],
        trend: _trends[fish.name] ?? 'same',
        onSetAlert: () {
          Navigator.pop(sheetContext);
          _setPriceAlert(fish.name);
        },
        onEstimate: () {
          Navigator.pop(sheetContext);
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) =>
                  EarningsEstimatorScreen(initialSpecies: fish.name),
            ),
          );
        },
      ),
    );
  }

  bool _settingAlert = false;

  Future<void> _setPriceAlert(String species) async {
    if (_settingAlert) return;
    if (!SupabaseService.isConfigured) {
      showAppSnack(context, 'Connect Supabase to set price alerts.');
      return;
    }
    _settingAlert = true;
    try {
      await SupabaseService.addPriceAlert(species);
      if (!mounted) return;
      showAppSnack(
        context,
        'Price alert set for $species.',
        kind: AppSnackKind.success,
      );
    } catch (e) {
      if (!mounted) return;
      showAppSnack(
        context,
        'Save failed: ${SupabaseService.errorMessage(e)}',
        kind: AppSnackKind.error,
      );
    } finally {
      _settingAlert = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final q = _query.trim().toLowerCase();
    final categories = ['All', ..._fish.map((f) => f.name)];
    final visible = _fish.where((f) {
      final matchesChip = _selected == 'All' || f.name == _selected;
      final matchesQuery = q.isEmpty ||
          f.name.toLowerCase().contains(q) ||
          f.english.toLowerCase().contains(q);
      return matchesChip && matchesQuery;
    }).toList();

    return Column(
      children: [
        WaveHeader(
          height: 70,
          waveHeight: 15,
          waves: 3,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              HuliLogo(size: 32),
              SizedBox(width: 10),
              Text(
                tr(context, 'Fish Inventory'),
                style: TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
        if (_loading)
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: LinearProgressIndicator(
              minHeight: 2,
              color: AppTheme.primaryColor,
              backgroundColor: Color(0xFFE3E8E6),
            ),
          ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  onChanged: (v) => setState(() => _query = v),
                  style: const TextStyle(fontSize: 13),
                  decoration: InputDecoration(
                    hintText: tr(context, 'Search fish species...'),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 13,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(24),
                      borderSide: const BorderSide(color: AppTheme.textPrimary),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(24),
                      borderSide: const BorderSide(
                        color: Color(0xFF3E4A4A),
                        width: 1,
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(24),
                      borderSide: const BorderSide(
                        color: AppTheme.primaryColor,
                        width: 1.5,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Align(
                  alignment: Alignment.centerLeft,
                  child: PopupMenuButton<String>(
                    tooltip: 'Filter fish species',
                    onSelected: (value) => setState(() => _selected = value),
                    itemBuilder: (context) => [
                      for (final c in categories)
                        PopupMenuItem(
                          value: c,
                          child: Row(
                            children: [
                              if (c == _selected)
                                const Icon(
                                  Icons.check,
                                  size: 16,
                                  color: AppTheme.primaryColor,
                                )
                              else
                                const SizedBox(width: 16),
                              const SizedBox(width: 8),
                              Text(c == 'All' ? tr(context, 'All') : c),
                            ],
                          ),
                        ),
                    ],
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE9EAE8),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.menu,
                            size: 16,
                            color: AppTheme.textPrimary,
                          ),
                          const SizedBox(width: 8),
                                                      Text(
                            _selected == 'All' ? tr(context, 'All') : _selected,
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                          const SizedBox(width: 4),
                          const Icon(
                            Icons.arrow_drop_down,
                            size: 18,
                            color: AppTheme.textPrimary,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () async {
                      final added = await Navigator.push<bool>(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const AddFishScreen(),
                        ),
                      );
                      if (added == true) await _loadFromSupabase();
                    },
                    icon: const Icon(Icons.add, size: 19),
                    label: Text(tr(context, 'Add a Fish')),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  '${visible.length} ${tr(context, 'fish species')}',
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.4,
                    color: AppTheme.textSecondary,
                  ),
                ),
                const SizedBox(height: 10),
                if (visible.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 28),
                    child: Center(
                      child: Text(
                        q.isEmpty && _selected == 'All'
                            ? tr(context, 'No fish species yet.')
                            : tr(context, 'No fish found.'),
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ),
                  )
                else
                  ...visible.map(
                    (f) => _FishCard(
                      fish: f,
                      onTap: () => _showFishInfo(f),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _FishCard extends StatelessWidget {
  final _Fish fish;
  final VoidCallback onTap;

  const _FishCard({required this.fish, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: AppTap(
        onTap: onTap,
        borderColor: const Color(0xFFEDEFEE),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: AppTheme.primaryLight,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: const Icon(
                    Icons.set_meal,
                    color: Colors.white,
                    size: 26,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        fish.name,
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        fish.english,
                        style: const TextStyle(
                          fontSize: 10.5,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      fish.priceLabel,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.primaryColor,
                      ),
                    ),
                    Text(
                      tr(context, 'per kg'),
                      style: TextStyle(
                        fontSize: 9.5,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 4),
                const Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: AppTheme.textSecondary,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                _Tag(label: fish.habitat),
                _Tag(label: 'Peak: ${fish.season}'),
              ],
            ),
            if (fish.note.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                fish.note,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11,
                  height: 1.35,
                  color: AppTheme.textSecondary,
                ),
              ),
            ],
            const SizedBox(height: 10),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  tr(context, 'Tap to view info'),
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.primaryColor,
                  ),
                ),
                SizedBox(width: 2),
                Icon(
                  Icons.info_outline_rounded,
                  size: 13,
                  color: AppTheme.primaryColor,
                ),
              ],
            ),
          ],
          ),
        ),
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  final String label;
  const _Tag({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE3E8E6)),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: AppTheme.textPrimary,
        ),
      ),
    );
  }
}

class _FishInfoSheet extends StatelessWidget {
  final _Fish fish;
  final double? averagePrice;
  final String trend;
  final VoidCallback onSetAlert;
  final VoidCallback onEstimate;

  const _FishInfoSheet({
    required this.fish,
    required this.averagePrice,
    required this.trend,
    required this.onSetAlert,
    required this.onEstimate,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFD5DBD9),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: AppTheme.primaryLight,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Icon(
                      Icons.set_meal,
                      color: Colors.white,
                      size: 32,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          fish.name,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          fish.english,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(
                      Icons.close_rounded,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.payments_outlined,
                      color: AppTheme.primaryColor,
                      size: 22,
                    ),
                    const SizedBox(width: 10),
                    Text(
                      tr(context, 'Admin SRP'),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '${fish.priceLabel} / kg',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.primaryColor,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFF97CFBF).withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.show_chart_rounded,
                      color: AppTheme.primaryColor,
                      size: 22,
                    ),
                    const SizedBox(width: 10),
                    Text(
                      tr(context, 'Current average'),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    const Spacer(),
                    if (averagePrice == null)
                      Text(
                        tr(context, 'No price data'),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textSecondary,
                        ),
                      )
                    else ...[
                      Text(
                        '${_Fish._peso(averagePrice!)} / kg',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.primaryColor,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        trend == 'up'
                            ? Icons.arrow_upward_rounded
                            : trend == 'down'
                                ? Icons.arrow_downward_rounded
                                : Icons.remove,
                        size: 16,
                        color: AppTheme.textPrimary,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _InfoTile(
                      icon: Icons.water_rounded,
                      label: tr(context, 'Habitat'),
                      value: fish.habitat,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _InfoTile(
                      icon: Icons.calendar_month_outlined,
                      label: tr(context, 'Peak season'),
                      value: fish.season,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                tr(context, 'About this fish'),
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                fish.note.isEmpty ? tr(context, 'No description available.') : fish.note,
                style: const TextStyle(
                  fontSize: 12,
                  height: 1.5,
                  color: AppTheme.textSecondary,
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: onSetAlert,
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 10,
                        ),
                        textStyle: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      icon: const Icon(
                        Icons.notifications_active_outlined,
                        size: 17,
                      ),
                      label: Text(tr(context, 'Set Price Alert')),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: onEstimate,
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 10,
                        ),
                        textStyle: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      icon: const Icon(Icons.calculate_outlined, size: 17),
                      label: Text(tr(context, 'Estimate Earnings')),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(tr(context, 'Close')),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.cardColor,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 15, color: AppTheme.primaryColor),
              const SizedBox(width: 6),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: AppTheme.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
