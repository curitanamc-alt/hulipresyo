import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/app_theme.dart';
import '../core/supabase_service.dart';
import '../widgets/admin_nav.dart';
import '../widgets/huli_ui.dart';

class AdminAnalyticsScreen extends StatefulWidget {
  const AdminAnalyticsScreen({super.key});

  @override
  State<AdminAnalyticsScreen> createState() => _AdminAnalyticsScreenState();
}

class _AdminAnalyticsScreenState extends State<AdminAnalyticsScreen> {
  bool _priceTrends = true;
  bool _loading = false;
  List<Map<String, dynamic>> _prices = const [];
  List<Map<String, dynamic>> _catches = const [];
  String? _selectedSpecies;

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
        SupabaseService.fetchFishPrices(days: 14),
        SupabaseService.fetchCatchLogs(limit: 100),
      ]);
      if (!mounted) return;
      setState(() {
        _prices = results[0];
        _catches = results[1];
        if (_selectedSpecies == null) {
          final avail = _availableSpecies();
          if (avail.isNotEmpty) _selectedSpecies = avail.first;
        }
      });
    } catch (_) {
      // Leave the charts empty when Supabase is unavailable.
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<String> _availableSpecies() {
    final names = <String>{};
    for (final row in _prices) {
      final species = row['fish_species'];
      final name = species is Map ? species['name'] as String? : null;
      if (name != null && name.isNotEmpty) names.add(name);
    }
    final list = names.toList()..sort();
    return list;
  }

  (String, List<double>, List<String>)? _priceSeries() {
    final grouped = <String, List<(DateTime, double)>>{};
    for (final row in _prices) {
      final species = row['fish_species'];
      final name = species is Map ? species['name'] as String? : null;
      final price = (row['price'] as num?)?.toDouble();
      final date = DateTime.tryParse(row['recorded_on']?.toString() ?? '');
      if (name == null || name.isEmpty || price == null || date == null) {
        continue;
      }
      grouped.putIfAbsent(name, () => []).add((date, price));
    }
    // Pick selected species if available and has enough points, else first.
    final candidates = <String>[];
    if (_selectedSpecies != null && grouped.containsKey(_selectedSpecies)) {
      candidates.add(_selectedSpecies!);
    }
    candidates.addAll(grouped.keys.where((k) => k != _selectedSpecies));
    for (final key in candidates) {
      final points = List<(DateTime, double)>.from(grouped[key]!)..sort((a, b) => a.$1.compareTo(b.$1));
      if (points.length < 2) continue;
      return (
        key,
        points.map((p) => p.$2).toList(),
        points.map((p) => '${p.$1.month}/${p.$1.day}').toList(),
      );
    }
    return null;
  }

  List<(String, double)> _topSpecies() {
    final weights = <String, double>{};
    for (final row in _catches) {
      final species = (row['species_name'] as String?)?.trim() ?? '';
      final weight = (row['weight_kg'] as num?)?.toDouble() ?? 0;
      if (species.isEmpty || weight <= 0) continue;
      weights[species] = (weights[species] ?? 0) + weight;
    }
    final list = weights.entries.map((e) => (e.key, e.value)).toList()
      ..sort((a, b) => b.$2.compareTo(a.$2));
    return list.take(3).toList();
  }

  static String _formatWeight(double value) {
    return value == value.roundToDouble()
        ? value.round().toString()
        : value.toStringAsFixed(1);
  }

  static String _formatNumber(num value) {
    final s = value.round().toString();
    final buf = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buf.write(',');
      buf.write(s[i]);
    }
    return buf.toString();
  }

  @override
  Widget build(BuildContext context) {
    final series = _priceSeries();
    final top = _topSpecies();
    double totalWeight = 0;
    for (final row in _catches) {
      final weight = (row['weight_kg'] as num?)?.toDouble() ?? 0;
      if (weight > 0) totalWeight += weight;
    }
    final hasData = series != null || top.isNotEmpty;
    final dataLabel = !SupabaseService.isConfigured
        ? 'DEMO · NOT CONNECTED'
        : (hasData ? 'LAST 14 DAYS · LIVE DATA' : 'LIVE DATA · NO RECORDS YET');

    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          WaveHeader(
            height: 70,
            waveHeight: 15,
            waves: 3,
            child: Row(
              children: [
                HuliLogo(size: 32),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Admin Analytics',
                    style: TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.refresh, color: Colors.white),
                  onPressed: () => _loadFromSupabase(),
                ),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _SegmentToggle(
                    priceTrends: _priceTrends,
                    onChanged: (v) => setState(() => _priceTrends = v),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    dataLabel,
                    style: const TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.4,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                  if (_loading)
                    const Padding(
                      padding: EdgeInsets.only(top: 8),
                      child: LinearProgressIndicator(
                        minHeight: 2,
                        color: AppTheme.primaryColor,
                        backgroundColor: Color(0xFFE3E8E6),
                      ),
                    ),
                  const SizedBox(height: 10),
                  if (_priceTrends) ...[
                    // Species selector
                    Row(
                      children: [
                        const Text('Fish:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                        const SizedBox(width: 8),
                        Expanded(
                          child: DropdownButton<String>(
                            value: _selectedSpecies,
                            isExpanded: true,
                            hint: const Text('Select fish'),
                            items: _availableSpecies()
                                .map((s) => DropdownMenuItem(value: s, child: Text(s, style: const TextStyle(fontSize: 12))))
                                .toList(),
                            onChanged: (v) => setState(() => _selectedSpecies = v),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    // Price trend line chart card
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
                      decoration: BoxDecoration(
                        color: AppTheme.cardColor,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            series == null
                                ? 'Average price · ₱ / kg'
                                : '${series.$1} average price · ₱ / kg',
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 14),
                          SizedBox(
                            height: 150,
                            width: double.infinity,
                            child: series == null
                                ? const Center(
                                    child: Text(
                                      'No price data yet.',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        color: AppTheme.textSecondary,
                                      ),
                                    ),
                                  )
                                : CustomPaint(
                                    painter: _PriceLinePainter(
                                      values: series.$2,
                                      labels: series.$3,
                                    ),
                                  ),
                          ),
                        ],
                      ),
                    ),
                  ] else ...[
                    // Top species bar chart card
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
                      decoration: BoxDecoration(
                        color: AppTheme.primaryLight,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Catch per species · kg',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 14),
                          _SpeciesBarChart(data: top),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: _HighlightCard(
                            label: 'Total catch',
                            value: totalWeight > 0
                                ? '${_formatNumber(totalWeight)} kg'
                                : '—',
                            color: AppTheme.darkTeal,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _HighlightCard(
                            label: 'Top species',
                            value: top.isEmpty ? '—' : top.first.$1,
                            color: AppTheme.accentColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _catches.isEmpty
                        ? 'No catch logs recorded yet.'
                        : 'Across ${_catches.length} catch logs recorded.',
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const AdminBottomNav(selectedIndex: 4),
        ],
      ),
    );
  }
}

class _SegmentToggle extends StatelessWidget {
  final bool priceTrends;
  final ValueChanged<bool> onChanged;

  const _SegmentToggle({required this.priceTrends, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    Widget segment(String label, bool active, VoidCallback onTap) {
      return Expanded(
        child: AppTap(
          onTap: onTap,
          color: active ? Colors.white : Colors.transparent,
          radius: 9,
          borderColor: active ? const Color(0xFF3E4A4A) : null,
          child: Container(
            alignment: Alignment.center,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                color: active ? AppTheme.textPrimary : const Color(0xFF6F7B7B),
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      height: 38,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: const Color(0xFFE7E9E8),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          segment('Price Trends', priceTrends, () => onChanged(true)),
          segment('Catch per Species', !priceTrends, () => onChanged(false)),
        ],
      ),
    );
  }
}

class _SpeciesBarChart extends StatelessWidget {
  final List<(String, double)> data;
  const _SpeciesBarChart({required this.data});

  @override
  Widget build(BuildContext context) {
    if (data.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 30),
        child: Center(
          child: Text(
            'No catch data yet.',
            style: TextStyle(fontSize: 11.5, color: AppTheme.textSecondary),
          ),
        ),
      );
    }
    final maxWeight = data.map((d) => d.$2).reduce(math.max);
    return Column(
      children: [
        SizedBox(
          height: 122,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (final d in data)
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Text(
                        _AdminAnalyticsScreenState._formatWeight(d.$2),
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        width: 34,
                        height: maxWeight <= 0 ? 4 : 90 * (d.$2 / maxWeight) + 4,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            for (final d in data)
              Expanded(
                child: Center(
                  child: Text(
                    d.$1,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w500,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _HighlightCard extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _HighlightCard({required this.label, required this.value, required this.color});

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
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w500,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}

class _PriceLinePainter extends CustomPainter {
  final List<double> values;
  final List<String> labels;

  _PriceLinePainter({required this.values, required this.labels});

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2) return;

    const leftPad = 38.0;
    const rightPad = 8.0;
    const topPad = 6.0;
    const bottomPad = 20.0;

    final chartWidth = size.width - leftPad - rightPad;
    final chartHeight = size.height - topPad - bottomPad;

    final rawMin = values.reduce(math.min);
    final rawMax = values.reduce(math.max);
    final span = rawMax - rawMin;
    final pad = span == 0 ? math.max(rawMax.abs() * 0.05, 1.0) : span * 0.18;
    final minVal = rawMin - pad;
    final maxVal = rawMax + pad;

    double yFor(double v) =>
        topPad + chartHeight - ((v - minVal) / (maxVal - minVal)) * chartHeight;
    double xFor(int i) => leftPad + chartWidth * i / (values.length - 1);

    final gridPaint = Paint()
      ..color = const Color(0xFFE2E5E4)
      ..strokeWidth = 1;

    const labelStyle = TextStyle(
      fontSize: 9,
      color: AppTheme.textSecondary,
      fontWeight: FontWeight.w500,
    );

    for (var i = 0; i < 4; i++) {
      final value = minVal + (maxVal - minVal) * i / 3;
      final y = yFor(value);
      canvas.drawLine(Offset(leftPad, y), Offset(size.width - rightPad, y), gridPaint);
      final tp = TextPainter(
        text: TextSpan(text: '₱${value.round()}', style: labelStyle),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(leftPad - tp.width - 8, y - tp.height / 2));
    }

    // Line
    final linePaint = Paint()
      ..color = const Color(0xFFB42318)
      ..strokeWidth = 1.8
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;

    final path = Path()..moveTo(xFor(0), yFor(values[0]));
    for (int i = 1; i < values.length; i++) {
      path.lineTo(xFor(i), yFor(values[i]));
    }
    canvas.drawPath(path, linePaint);

    // X labels (up to 5 evenly spaced)
    final step = math.max(1, ((values.length - 1) / 4).ceil());
    for (int i = 0; i < values.length; i += step) {
      final x = xFor(i);
      final tp = TextPainter(
        text: TextSpan(
          text: i < labels.length ? labels[i] : '',
          style: labelStyle,
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final dx = (x - tp.width / 2)
          .clamp(leftPad - 4, size.width - rightPad - tp.width)
          .toDouble();
      tp.paint(canvas, Offset(dx, size.height - tp.height));
    }
  }

  @override
  bool shouldRepaint(covariant _PriceLinePainter oldDelegate) {
    return oldDelegate.values != values || oldDelegate.labels != labels;
  }
}
