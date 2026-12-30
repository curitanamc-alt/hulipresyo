import 'package:flutter/material.dart';
import '../core/app_theme.dart';
import '../core/supabase_service.dart';
import '../widgets/huli_ui.dart';
import 'price_monitor_screen.dart';
import 'fish_directory_screen.dart';
import 'price_trends_screen.dart';
import 'profile_screen.dart';
import 'notifications_screen.dart';
import 'catch_history_screen.dart';
import 'report_violation_screen.dart';

class HomeDashboardScreen extends StatefulWidget {
  const HomeDashboardScreen({super.key});

  @override
  State<HomeDashboardScreen> createState() => _HomeDashboardScreenState();
}

class _HomeDashboardScreenState extends State<HomeDashboardScreen> {
  int _currentIndex = 0;

  late final List<Widget> _screens = [
    _DashboardHomeTab(
      onOpenFish: () => setState(() => _currentIndex = 2),
      onOpenPrices: () => setState(() => _currentIndex = 3),
    ),
    const PriceMonitorScreen(),
    const FishDirectoryScreen(),
    const PriceTrendsScreen(),
    const ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: IndexedStack(index: _currentIndex, children: _screens),
      bottomNavigationBar: AppBottomNav(
        selectedIndex: _currentIndex,
        items: [
          AppNavItem(
            icon: Icons.home_outlined,
            label: 'Home',
            onTap: () => setState(() => _currentIndex = 0),
          ),
          AppNavItem(
            icon: Icons.assignment_outlined,
            label: 'Log',
            onTap: () => setState(() => _currentIndex = 1),
          ),
          AppNavItem(
            icon: Icons.set_meal_outlined,
            label: 'Fish',
            onTap: () => setState(() => _currentIndex = 2),
          ),
          AppNavItem(
            icon: Icons.payments_outlined,
            label: 'Prices',
            onTap: () => setState(() => _currentIndex = 3),
          ),
          AppNavItem(
            icon: Icons.account_circle_outlined,
            label: 'Profile',
            onTap: () => setState(() => _currentIndex = 4),
          ),
        ],
      ),
    );
  }
}

class _DashboardHomeTab extends StatefulWidget {
  final VoidCallback onOpenFish;
  final VoidCallback onOpenPrices;
  const _DashboardHomeTab({
    required this.onOpenFish,
    required this.onOpenPrices,
  });

  @override
  State<_DashboardHomeTab> createState() => _DashboardHomeTabState();
}

class _DashboardHomeTabState extends State<_DashboardHomeTab> {
  static const _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  List<(String, String, String, String)> _prices = const [];
  List<(String, String, String)> _catches = const [];
  String _todayWeight = '—';
  String _todayEarnings = '—';
  bool _loading = false;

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
        SupabaseService.fetchLatestPrices(),
        SupabaseService.fetchCatchLogs(limit: 50),
      ]);
      final priceRows = results[0];
      final catchRows = results[1];

      final priceByName = <String, double>{};
      final loadedPrices = <(String, String, String, String)>[];
      for (final row in priceRows) {
        final name = row['name'] as String? ?? '';
        final price = (row['price'] as num?)?.toDouble() ?? 0;
        if (name.isEmpty || price <= 0) continue;
        priceByName[name] = price;
        if (loadedPrices.length < 2) {
          loadedPrices.add((
            name,
            'Per kg · latest',
            '₱${price.toStringAsFixed(price == price.roundToDouble() ? 0 : 2)}',
            row['trend'] as String? ?? 'same',
          ));
        }
      }

      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final loadedCatches = <(String, String, String)>[];
      double todayWeight = 0;
      double todayEarnings = 0;
      for (final row in catchRows) {
        final species = (row['species_name'] as String?)?.trim() ?? '';
        final weight = (row['weight_kg'] as num?)?.toDouble() ?? 0;
        final place = (row['place'] as String?)?.trim() ?? '';
        if (species.isEmpty) continue;
        final date = DateTime.tryParse(row['caught_on']?.toString() ?? '');
        final dateLabel = date == null
            ? '—'
            : (DateTime(date.year, date.month, date.day) == today
                  ? 'Today'
                  : '${_months[date.month - 1]} ${date.day}');
        final weightLabel = weight == weight.roundToDouble()
            ? weight.toInt().toString()
            : weight.toStringAsFixed(1);
        final unitPrice = priceByName[species];
        final earnings = unitPrice == null ? '—' : _formatPeso(unitPrice * weight);
        if (date != null &&
            DateTime(date.year, date.month, date.day) == today) {
          todayWeight += weight;
          if (unitPrice != null) todayEarnings += unitPrice * weight;
        }
        if (loadedCatches.length < 2) {
          loadedCatches.add((
            '$species · $weightLabel kg',
            '$dateLabel${place.isEmpty ? '' : ' · $place'}',
            earnings,
          ));
        }
      }

      if (!mounted) return;
      setState(() {
        _prices = loadedPrices;
        _catches = loadedCatches;
        if (todayWeight > 0) {
          final weightLabel = todayWeight == todayWeight.roundToDouble()
              ? todayWeight.toInt().toString()
              : todayWeight.toStringAsFixed(1);
          _todayWeight = '$weightLabel kg';
          _todayEarnings = _formatPeso(todayEarnings);
        } else {
          _todayWeight = '0 kg';
          _todayEarnings = '₱0';
        }
      });
    } catch (_) {
      // Keep the sample rows when Supabase is unavailable.
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  static String _formatPeso(num value) {
    final s = value.round().toString();
    final buf = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buf.write(',');
      buf.write(s[i]);
    }
    return '₱$buf';
  }

  Future<List<String>> _speciesChoices() async {
    if (!SupabaseService.isConfigured) return const [];
    try {
      final rows = await SupabaseService.fetchFishSpecies();
      return rows
          .map((r) => (r['name'] as String?)?.trim() ?? '')
          .where((n) => n.isNotEmpty)
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<void> _openLogCatchSheet() async {
    final species = await _speciesChoices();
    if (!mounted) return;
    if (species.isEmpty) {
      showAppSnack(
        context,
        'No fish species yet. Add a fish SRP first.',
        kind: AppSnackKind.error,
      );
      return;
    }
    final result = await showModalBottomSheet<(String, double, String)>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _LogCatchSheet(species: species),
    );
    if (result == null) return;
    final (speciesName, weightKg, place) = result;
    try {
      if (SupabaseService.isConfigured) {
        await SupabaseService.insertCatchLog(
          speciesName: speciesName,
          weightKg: weightKg,
          place: place.isEmpty ? null : place,
        );
        await _loadFromSupabase();
      }
      if (!mounted) return;
      if (SupabaseService.isConfigured) {
        showAppSnack(context, 'Catch logged successfully!', kind: AppSnackKind.success);
      } else {
        showAppSnack(
          context,
          'Catch logged (demo mode). Connect Supabase to save it.',
        );
      }
    } catch (e) {
      if (!mounted) return;
      showAppSnack(
        context,
        'Save failed: ${SupabaseService.errorMessage(e)}',
        kind: AppSnackKind.error,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final name = SupabaseService.currentUserName;
    final firstName = (name == null || name.trim().isEmpty)
        ? 'Guest'
        : name.trim().split(' ').first;
    return Column(
      children: [
        WaveHeader(
          height: 62,
          waveHeight: 13,
          waves: 3,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Row(
              children: [
                const HuliLogo(size: 38),
                const SizedBox(width: 10),
                const HuliWordmark(fontSize: 22),
                const Spacer(),
                IconButton(
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  icon: const Icon(
                    Icons.notifications_none_rounded,
                    color: Colors.white,
                    size: 22,
                  ),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const NotificationsScreen(),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
        if (_loading)
          const LinearProgressIndicator(
            minHeight: 2,
            color: AppTheme.primaryColor,
            backgroundColor: Color(0xFFE3E8E6),
          ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Hello, $firstName',
                  style: const TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.primaryColor,
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: _SummaryCard(
                        label: "Today's catch",
                        value: _todayWeight,
                        color: AppTheme.primaryLight,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _SummaryCard(
                        label: 'Estimated Earning',
                        value: _todayEarnings,
                        color: AppTheme.secondaryColor,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                const Text(
                  'Quick actions',
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.primaryColor,
                  ),
                ),
                const SizedBox(height: 10),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _QuickAction(
                        label: 'Log Catch',
                        onTap: _openLogCatchSheet,
                      ),
                      const SizedBox(width: 10),
                      _QuickAction(
                        label: 'Prices',
                        onTap: widget.onOpenPrices,
                      ),
                      const SizedBox(width: 10),
                      _QuickAction(
                        label: 'Fish Inventory',
                        onTap: widget.onOpenFish,
                      ),
                      const SizedBox(width: 10),
                      _QuickAction(
                        label: 'Report Price',
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const ReportViolationScreen(),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                _SectionTitle(
                  title: 'Latest prices',
                  action: 'View all ›',
                  onTap: widget.onOpenPrices,
                ),
                const SizedBox(height: 6),
                if (_prices.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Text(
                      'No price data yet.',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ),
                ..._prices.map(
                  (p) => _PriceRow(
                    name: p.$1,
                    subtitle: p.$2,
                    price: p.$3,
                    trend: p.$4,
                  ),
                ),
                const SizedBox(height: 14),
                _SectionTitle(
                  title: 'Recent catches',
                  action: 'History ›',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const CatchHistoryScreen(),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 6),
                if (_catches.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Text(
                      'No catch logs yet.',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ),
                ..._catches.map(
                  (c) => _CatchRow(
                    title: c.$1,
                    subtitle: c.$2,
                    price: c.$3,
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

class _LogCatchSheet extends StatefulWidget {
  final List<String> species;
  const _LogCatchSheet({required this.species});

  @override
  State<_LogCatchSheet> createState() => _LogCatchSheetState();
}

class _LogCatchSheetState extends State<_LogCatchSheet> {
  final _weightController = TextEditingController();
  final _placeController = TextEditingController();
  late String _species = widget.species.first;
  String? _error;

  @override
  void dispose() {
    _weightController.dispose();
    _placeController.dispose();
    super.dispose();
  }

  void _submit() {
    final weight = double.tryParse(_weightController.text.trim().replaceAll(',', '.'));
    if (weight == null || weight <= 0) {
      setState(() => _error = 'Please enter a valid weight in kg.');
      return;
    }
    Navigator.pop(context, (_species, weight, _placeController.text.trim()));
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(20, 10, 20, 24 + bottomInset),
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
              const Text(
                'Log Catch',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Record your fish catch for today.',
                style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
              ),
              const SizedBox(height: 18),
              const Text(
                'Fish species',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue: _species,
                items: [
                  for (final s in widget.species)
                    DropdownMenuItem(value: s, child: Text(s)),
                ],
                onChanged: (v) {
                  if (v != null) setState(() => _species = v);
                },
                decoration: const InputDecoration(),
              ),
              const SizedBox(height: 14),
              const Text(
                'Weight (kg)',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _weightController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(hintText: 'e.g. 7.5'),
              ),
              const SizedBox(height: 14),
              const Text(
                'Place',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _placeController,
                decoration: const InputDecoration(hintText: 'e.g. Coastal landing'),
              ),
              if (_error != null) ...[
                const SizedBox(height: 10),
                Text(
                  _error!,
                  style: const TextStyle(fontSize: 12, color: AppTheme.errorColor),
                ),
              ],
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _submit,
                  child: const Text('Save Catch'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _SummaryCard({required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w500,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  const _QuickAction({required this.label, this.onTap});

  @override
  Widget build(BuildContext context) {
    return AppTap(
      onTap: onTap,
      color: AppTheme.darkTeal,
      radius: 22,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
        child: Text(
          label,
          style: const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  final String action;
  final VoidCallback onTap;

  const _SectionTitle({required this.title, required this.action, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 15.5,
            fontWeight: FontWeight.w700,
            color: AppTheme.textPrimary,
          ),
        ),
        const Spacer(),
        AppTap(
          onTap: onTap,
          color: Colors.transparent,
          radius: 8,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            child: Text(
              action,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: AppTheme.textSecondary,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _PriceRow extends StatelessWidget {
  final String name;
  final String subtitle;
  final String price;
  final String trend;

  const _PriceRow({
    required this.name,
    required this.subtitle,
    required this.price,
    required this.trend,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 11),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0xFFEDEFEE))),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(fontSize: 10.5, color: AppTheme.textSecondary),
                ),
              ],
            ),
          ),
          Text(
            price,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(width: 5),
          Icon(
            trend == 'up'
                ? Icons.arrow_upward_rounded
                : trend == 'down'
                    ? Icons.arrow_downward_rounded
                    : Icons.remove,
            size: 14,
            color: AppTheme.textPrimary,
          ),
        ],
      ),
    );
  }
}

class _CatchRow extends StatelessWidget {
  final String title;
  final String subtitle;
  final String price;

  const _CatchRow({required this.title, required this.subtitle, required this.price});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 11),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0xFFEDEFEE))),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(fontSize: 10.5, color: AppTheme.textSecondary),
                ),
              ],
            ),
          ),
          Text(
            price,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: AppTheme.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
