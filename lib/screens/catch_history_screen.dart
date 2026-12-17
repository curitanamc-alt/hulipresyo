import 'package:flutter/material.dart';
import '../core/app_theme.dart';
import '../core/supabase_service.dart';
import '../widgets/huli_ui.dart';

class CatchHistoryScreen extends StatefulWidget {
  const CatchHistoryScreen({super.key});

  @override
  State<CatchHistoryScreen> createState() => _CatchHistoryScreenState();
}

class _CatchHistoryScreenState extends State<CatchHistoryScreen> {
  bool _loading = false;
  List<Map<String, dynamic>> _rows = const [];

  @override
  void initState() {
    super.initState();
    _loadFromSupabase();
  }

  Future<void> _loadFromSupabase() async {
    if (!SupabaseService.isConfigured) return;
    setState(() => _loading = true);
    try {
      final rows = await SupabaseService.fetchCatchLogs(limit: 50);
      if (!mounted) return;
      setState(() => _rows = rows);
    } catch (_) {
      // Leave the list empty when Supabase is unavailable.
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(title: const HuliAppBarTitle('Catch History')),
      body: Column(
        children: [
          if (_loading)
            const LinearProgressIndicator(
              minHeight: 2,
              color: AppTheme.primaryColor,
              backgroundColor: Color(0xFFE3E8E6),
            ),
          Expanded(
            child: _rows.isEmpty
                ? const Center(
                    child: Text(
                      'No catch records yet.',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _rows.length,
                    itemBuilder: (context, index) {
                      final row = _rows[index];
                      final species = (row['species_name'] as String?)?.trim() ?? '';
                      final fisher = (row['fisher_name'] as String?)?.trim() ?? '';
                      final place = (row['place'] as String?)?.trim() ?? '';
                      final weight = (row['weight_kg'] as num?)?.toDouble() ?? 0;
                      final weightLabel = weight == weight.roundToDouble()
                          ? weight.round().toString()
                          : weight.toStringAsFixed(1);
                      final dateLabel = row['caught_on']?.toString() ?? '';
                      return Card(
                        child: ListTile(
                          leading: const Icon(
                            Icons.set_meal,
                            color: AppTheme.primaryColor,
                          ),
                          title: Text(
                            '$species · $weightLabel kg',
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          subtitle: Text(
                            [
                              dateLabel,
                              if (place.isNotEmpty) place,
                              if (fisher.isNotEmpty) 'by $fisher',
                            ].join(' · '),
                            style: const TextStyle(fontSize: 11.5),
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
