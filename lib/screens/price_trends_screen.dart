import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/app_theme.dart';
import '../core/supabase_service.dart';
import '../widgets/huli_ui.dart';

class PriceTrendsScreen extends StatefulWidget {
  const PriceTrendsScreen({super.key});

  @override
  State<PriceTrendsScreen> createState() => _PriceTrendsScreenState();
}

class _PricePoint {
  final DateTime date;
  final double price;
  const _PricePoint(this.date, this.price);
}

class _FishSeries {
  final String name;
  final String english;
  final List<_PricePoint> points;

  const _FishSeries({
    required this.name,
    required this.english,
    required this.points,
  });

  double get first => points.first.price;
  double get latest => points.last.price;
  double get low => points.map((p) => p.price).reduce(math.min);
  double get high => points.map((p) => p.price).reduce(math.max);
  double get changePercent =>
      first == 0 ? 0 : ((latest - first) / first) * 100;
}

class _PriceTrendsScreenState extends State<PriceTrendsScreen> {
  List<_FishSeries> _series = const [];
  String _selected = '';

  static const _order = ['Bangus', 'Tilapia', 'Galunggong', 'Tulingan', 'Maya-maya'];

  @override
  void initState() {
    super.initState();
    _loadFromSupabase();
  }

  Future<void> _loadFromSupabase() async {
    if (!SupabaseService.isConfigured) return;
    try {
      final rows = await SupabaseService.fetchFishPrices(days: 30);
      final grouped = <String, List<_PricePoint>>{};
      for (final row in rows) {
        final species = row['fish_species'];
        final name = species is Map ? species['name'] as String? : null;
        final price = (row['price'] as num?)?.toDouble();
        final dateStr = row['recorded_on'] as String?;
        final date = dateStr != null ? DateTime.tryParse(dateStr) : null;
        if (name == null || name.isEmpty || price == null || date == null) {
          continue;
        }
        grouped.putIfAbsent(name, () => []).add(_PricePoint(date, price));
      }

      final loaded = <_FishSeries>[];
      grouped.forEach((name, points) {
        points.sort((a, b) => a.date.compareTo(b.date));
        if (points.length < 2) return;
        loaded.add(
          _FishSeries(
            name: name,
            english: name,
            points: points,
          ),
        );
      });

      loaded.sort((a, b) {
        final ai = _order.indexOf(a.name);
        final bi = _order.indexOf(b.name);
        if (ai == -1 && bi == -1) return a.name.compareTo(b.name);
        if (ai == -1) return 1;
        if (bi == -1) return -1;
        return ai.compareTo(bi);
      });

      if (!mounted) return;
      setState(() {
        _series = loaded;
        if (_series.any((s) => s.name == _selected)) {
          // Keep the current selection.
        } else if (_series.isNotEmpty) {
          _selected = _series.first.name;
        } else {
          _selected = '';
        }
      });
    } catch (_) {
      // Leave the list empty when Supabase is unreachable.
    }
  }

  _FishSeries get _current =>
      _series.firstWhere((s) => s.name == _selected, orElse: () => _series.first);

  @override
  Widget build(BuildContext context) {
    if (_series.isEmpty) {
      return Scaffold(
        appBar: AppBar(
          title: const HuliAppBarTitle('Price Trends & Analytics'),
        ),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'No price data yet. Price trends need at least 2 days of price records.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12.5, color: AppTheme.textSecondary),
            ),
          ),
        ),
      );
    }
    final series = _current;
    final change = series.changePercent;
    final up = change >= 0;
    final lowPoint = series.points.reduce(
      (a, b) => a.price <= b.price ? a : b,
    );
    final highPoint = series.points.reduce(
      (a, b) => a.price >= b.price ? a : b,
    );

    return Scaffold(
      appBar: AppBar(
        title: const HuliAppBarTitle('Price Trends & Analytics'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Fish Price Fluctuations',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 3),
            const Text(
              'Past 30 days · average market price per kg',
              style: TextStyle(fontSize: 11.5, color: AppTheme.textSecondary),
            ),
            const SizedBox(height: 14),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final s in _series) ...[
                    _SpeciesChip(
                      label: s.name,
                      selected: s.name == _selected,
                      onTap: () => setState(() => _selected = s.name),
                    ),
                    const SizedBox(width: 8),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
              decoration: BoxDecoration(
                color: AppTheme.cardColor,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${series.name} average price · ₱ / kg',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: (up ? AppTheme.primaryColor : AppTheme.errorColor)
                              .withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              up
                                  ? Icons.arrow_upward_rounded
                                  : Icons.arrow_downward_rounded,
                              size: 12,
                              color:
                                  up ? AppTheme.primaryColor : AppTheme.errorColor,
                            ),
                            const SizedBox(width: 2),
                            Text(
                              '${up ? '+' : ''}${change.toStringAsFixed(1)}%',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: up
                                    ? AppTheme.primaryColor
                                    : AppTheme.errorColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    height: 190,
                    width: double.infinity,
                    child: series.points.length < 2
                        ? const Center(
                            child: Text(
                              'Not enough price data yet.',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: AppTheme.textSecondary,
                              ),
                            ),
                          )
                        : CustomPaint(
                            painter: _PriceLinePainter(
                              points: series.points,
                              color: AppTheme.primaryColor,
                            ),
                          ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _StatCard(
                    label: 'Latest price',
                    value: _peso(series.latest),
                    color: AppTheme.primaryColor,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _StatCard(
                    label: '30-day low',
                    value: _peso(series.low),
                    color: AppTheme.darkTeal,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _StatCard(
                    label: '30-day high',
                    value: _peso(series.high),
                    color: AppTheme.secondaryColor,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            const Text(
              'Key Insights',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 10),
            Card(
              elevation: 0,
              color: AppTheme.cardColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: ListTile(
                leading: Icon(
                  up ? Icons.trending_up : Icons.trending_down,
                  color: up ? AppTheme.errorColor : AppTheme.successColor,
                ),
                title: Text(
                  '${series.name} prices ${up ? 'increased' : 'decreased'} '
                  'by ${change.abs().toStringAsFixed(1)}%',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: Text(
                  'Over the past 30 days, from ${_peso(series.first)} to '
                  '${_peso(series.latest)} per kg.',
                  style: const TextStyle(fontSize: 11.5),
                ),
              ),
            ),
            Card(
              elevation: 0,
              color: AppTheme.cardColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: ListTile(
                leading: const Icon(
                  Icons.insights_rounded,
                  color: AppTheme.primaryColor,
                ),
                title: Text(
                  'Lowest at ${_peso(lowPoint.price)} on ${_dateLabel(lowPoint.date)}',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: Text(
                  'Highest at ${_peso(highPoint.price)} on '
                  '${_dateLabel(highPoint.date)}.',
                  style: const TextStyle(fontSize: 11.5),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String _peso(double value) {
    final isWhole = value == value.roundToDouble();
    return '₱${value.toStringAsFixed(isWhole ? 0 : 2)}';
  }

  static const _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  static String _dateLabel(DateTime d) => '${_months[d.month - 1]} ${d.day}';
}

class _SpeciesChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _SpeciesChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AppTap(
      onTap: onTap,
      color: selected ? AppTheme.primaryColor : const Color(0xFFE9EAE8),
      radius: 18,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: selected ? Colors.white : AppTheme.textPrimary,
          ),
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _StatCard({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _PriceLinePainter extends CustomPainter {
  final List<_PricePoint> points;
  final Color color;

  _PriceLinePainter({required this.points, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;

    const leftPad = 40.0;
    const rightPad = 10.0;
    const topPad = 10.0;
    const bottomPad = 24.0;

    final chartWidth = size.width - leftPad - rightPad;
    final chartHeight = size.height - topPad - bottomPad;

    final prices = points.map((p) => p.price).toList();
    final rawMin = prices.reduce(math.min);
    final rawMax = prices.reduce(math.max);
    final span = rawMax - rawMin;
    final pad = span == 0 ? math.max(rawMax.abs() * 0.05, 1.0) : span * 0.18;
    final minVal = rawMin - pad;
    final maxVal = rawMax + pad;

    double yFor(double v) =>
        topPad + chartHeight - ((v - minVal) / (maxVal - minVal)) * chartHeight;
    double xFor(int i) =>
        leftPad + chartWidth * i / (points.length - 1);

    final gridPaint = Paint()
      ..color = const Color(0xFFE2E5E4)
      ..strokeWidth = 1;

    const labelStyle = TextStyle(
      fontSize: 9,
      color: AppTheme.textSecondary,
      fontWeight: FontWeight.w500,
    );

    // Horizontal grid + y labels (4 levels)
    for (var i = 0; i < 4; i++) {
      final value = minVal + (maxVal - minVal) * i / 3;
      final y = yFor(value);
      canvas.drawLine(
        Offset(leftPad, y),
        Offset(size.width - rightPad, y),
        gridPaint,
      );
      final tp = TextPainter(
        text: TextSpan(text: '₱${value.round()}', style: labelStyle),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(leftPad - tp.width - 8, y - tp.height / 2));
    }

    // Filled area under the line
    final areaPath = Path()..moveTo(xFor(0), yFor(points.first.price));
    for (var i = 1; i < points.length; i++) {
      areaPath.lineTo(xFor(i), yFor(points[i].price));
    }
    areaPath
      ..lineTo(xFor(points.length - 1), topPad + chartHeight)
      ..lineTo(xFor(0), topPad + chartHeight)
      ..close();

    final areaPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          color.withValues(alpha: 0.24),
          color.withValues(alpha: 0.02),
        ],
      ).createShader(
        Rect.fromLTWH(leftPad, topPad, chartWidth, chartHeight),
      );
    canvas.drawPath(areaPath, areaPaint);

    // Price line
    final linePaint = Paint()
      ..color = color
      ..strokeWidth = 2.4
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;

    final linePath = Path()..moveTo(xFor(0), yFor(points.first.price));
    for (var i = 1; i < points.length; i++) {
      linePath.lineTo(xFor(i), yFor(points[i].price));
    }
    canvas.drawPath(linePath, linePaint);

    // Dots: every point for short series, only last point for long series
    final dotPaint = Paint()..color = color;
    final dotStroke = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    if (points.length <= 14) {
      for (var i = 0; i < points.length; i++) {
        final c = Offset(xFor(i), yFor(points[i].price));
        canvas.drawCircle(c, 3.2, dotPaint);
        canvas.drawCircle(c, 3.2, dotStroke);
      }
    }
    final last = Offset(
      xFor(points.length - 1),
      yFor(points.last.price),
    );
    final haloPaint = Paint()..color = color.withValues(alpha: 0.25);
    canvas.drawCircle(last, 6, haloPaint);
    canvas.drawCircle(last, 3.8, dotPaint);
    canvas.drawCircle(last, 3.8, dotStroke);

    // X labels (5 evenly spaced dates)
    const labels = 5;
    final used = <int>{};
    for (var i = 0; i < labels; i++) {
      final idx = ((points.length - 1) * i / (labels - 1)).round();
      if (!used.add(idx)) continue;
      final d = points[idx].date;
      final tp = TextPainter(
        text: TextSpan(
          text: '${d.month}/${d.day}',
          style: labelStyle,
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final x = xFor(idx);
      final dx = (x - tp.width / 2)
          .clamp(leftPad - 4, size.width - rightPad - tp.width)
          .toDouble();
      tp.paint(canvas, Offset(dx, size.height - tp.height));
    }
  }

  @override
  bool shouldRepaint(covariant _PriceLinePainter oldDelegate) {
    return oldDelegate.points != points || oldDelegate.color != color;
  }
}
