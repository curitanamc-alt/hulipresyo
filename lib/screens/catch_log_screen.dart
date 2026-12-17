import 'package:flutter/material.dart';
import '../core/app_theme.dart';
import '../core/supabase_service.dart';
import '../widgets/admin_nav.dart';
import '../widgets/huli_ui.dart';

class CatchLogScreen extends StatefulWidget {
  const CatchLogScreen({super.key});

  @override
  State<CatchLogScreen> createState() => _CatchLogScreenState();
}

class _CatchLogScreenState extends State<CatchLogScreen> {
  static const _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  List<(String, String, String, String, String)> _rows = const [];
  bool _live = false;
  bool _loading = false;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String? _speciesFilter;
  String? _userFilter;
  DateTime? _dateFilter;
  int _page = 0;
  static const _pageSize = 10;

  @override
  void initState() {
    super.initState();
    _loadFromSupabase();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadFromSupabase() async {
    if (!SupabaseService.isConfigured) return;
    setState(() => _loading = true);
    try {
      final rows = await SupabaseService.fetchCatchLogs(limit: 20);
      final loaded = <(String, String, String, String, String)>[];
      for (final row in rows) {
        final date = DateTime.tryParse(row['caught_on']?.toString() ?? '');
        final dateLabel = date == null
            ? '—'
            : '${date.day}\n${_months[date.month - 1]}';
        final fisher = (row['fisher_name'] as String?)?.trim();
        final species = (row['species_name'] as String?)?.trim() ?? '';
        final weight = (row['weight_kg'] as num?)?.toDouble();
        final weightLabel = weight == null
            ? '—'
            : (weight == weight.roundToDouble()
                  ? weight.toInt().toString()
                  : weight.toStringAsFixed(1));
        final place = (row['place'] as String?)?.trim() ?? '—';
        if (species.isEmpty) continue;
        loaded.add((
          dateLabel,
          (fisher == null || fisher.isEmpty) ? '—' : fisher,
          species,
          weightLabel,
          place,
        ));
      }
      if (!mounted) return;
      setState(() {
        _rows = loaded;
        _live = true;
      });
    } catch (_) {
      // Leave the list empty when Supabase is unavailable.
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<(String, String, String, String, String)> get _filteredRows {
    final q = _searchQuery.trim().toLowerCase();
    return _rows.where((r) {
      if (_speciesFilter != null && !r.$3.toLowerCase().contains(_speciesFilter!.toLowerCase())) return false;
      if (_userFilter != null && !r.$2.toLowerCase().contains(_userFilter!.toLowerCase())) return false;
      if (_dateFilter != null) {
        const months = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
        final label = r.$1;
        final dayStr = _dateFilter!.day.toString();
        final mon = months[_dateFilter!.month - 1];
        if (!label.contains(dayStr) || !label.contains(mon)) return false;
      }
      if (q.isEmpty) return true;
      return r.$2.toLowerCase().contains(q) ||
          r.$3.toLowerCase().contains(q) ||
          r.$5.toLowerCase().contains(q);
    }).toList();
  }

  Future<void> _pickSpecies() async {
    final species = _rows.map((r) => r.$3).toSet().toList()..sort();
    final picked = await showDialog<String?>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('Filter by species'),
        children: [
          for (final s in species)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(ctx, s),
              child: Text(s),
            ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(ctx, ''),
            child: const Text('All'),
          ),
        ],
      ),
    );
    if (picked == null) return;
    setState(() { _speciesFilter = picked.isEmpty ? null : picked; _page = 0; });
  }

  Future<void> _pickUser() async {
    final users = _rows.map((r) => r.$2).toSet().toList()..sort();
    final picked = await showDialog<String?>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('Filter by user'),
        children: [
          for (final u in users)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(ctx, u),
              child: Text(u),
            ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(ctx, ''),
            child: const Text('All'),
          ),
        ],
      ),
    );
    if (picked == null) return;
    setState(() { _userFilter = picked.isEmpty ? null : picked; _page = 0; });
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _dateFilter ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked == null) return;
    setState(() { _dateFilter = picked; _page = 0; });
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final headerDate =
        '${now.day} ${_months[now.month - 1].toUpperCase()} ${now.year}';
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          const WaveHeader(
            height: 70,
            waveHeight: 15,
            waves: 3,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                HuliLogo(size: 32),
                SizedBox(width: 10),
                Text(
                  'Catch Log Monitoring',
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
            const LinearProgressIndicator(
              minHeight: 2,
              color: AppTheme.primaryColor,
              backgroundColor: Color(0xFFE3E8E6),
            ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: _searchController,
                    onChanged: (v) => setState(() { _searchQuery = v; _page = 0; }),
                    style: const TextStyle(fontSize: 13),
                    decoration: InputDecoration(
                      hintText: 'Search catch records...',
                      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: const BorderSide(color: AppTheme.textPrimary),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: const BorderSide(color: Color(0xFF3E4A4A), width: 1),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: const BorderSide(color: AppTheme.primaryColor, width: 1.5),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      _TappableFilterChip(
                        label: _speciesFilter ?? 'Species',
                        active: _speciesFilter != null,
                        onTap: () => _pickSpecies(),
                      ),
                      const SizedBox(width: 10),
                      _TappableFilterChip(
                        label: _dateFilter == null ? 'Date' : '${_dateFilter!.day}/${_dateFilter!.month}',
                        active: _dateFilter != null,
                        onTap: () => _pickDate(),
                      ),
                      const SizedBox(width: 10),
                      _TappableFilterChip(
                        label: _userFilter ?? 'User',
                        active: _userFilter != null,
                        onTap: () => _pickUser(),
                      ),
                      const SizedBox(width: 10),
                      if (_speciesFilter != null || _dateFilter != null || _userFilter != null || _searchQuery.isNotEmpty)
                        TextButton(
                          onPressed: () => setState(() {
                            _speciesFilter = null;
                            _userFilter = null;
                            _dateFilter = null;
                            _searchQuery = '';
                            _searchController.clear();
                            _page = 0;
                          }),
                          child: const Text('Clear', style: TextStyle(fontSize: 11)),
                        ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Text(
                    '$headerDate · ${_live ? 'LIVE RECORDS' : 'NOT CONNECTED'}',
                    style: const TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.4,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Builder(builder: (context) {
                    final filtered = _filteredRows;
                    final totalPages = (filtered.length / _pageSize).ceil().clamp(1, 999);
                    final page = _page.clamp(0, totalPages - 1);
                    final start = page * _pageSize;
                    final end = (start + _pageSize).clamp(0, filtered.length);
                    final pageRows = filtered.sublist(start, end);
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (filtered.isEmpty)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 24),
                            child: Center(
                              child: Text(
                                'No catch records yet.',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppTheme.textSecondary,
                                ),
                              ),
                            ),
                          )
                        else
                          _CatchTable(rows: pageRows),
                        const SizedBox(height: 14),
                        Text(
                          'Showing ${pageRows.length} of ${filtered.length} catch records',
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            InkWell(
                              onTap: page > 0 ? () => setState(() => _page = page - 1) : null,
                              child: Text(
                                '‹ Previous',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w500,
                                  color: page > 0 ? AppTheme.primaryColor : Colors.grey.shade400,
                                  decoration: TextDecoration.underline,
                                ),
                              ),
                            ),
                            const Spacer(),
                            InkWell(
                              onTap: page < totalPages - 1 ? () => setState(() => _page = page + 1) : null,
                              child: Text(
                                'Next ›',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: page < totalPages - 1 ? AppTheme.primaryColor : Colors.grey.shade400,
                                  decoration: TextDecoration.underline,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    );
                  }),
                ],
              ),
            ),
          ),
          const AdminBottomNav(selectedIndex: 3),
        ],
      ),
    );
  }
}

class _TappableFilterChip extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;
  const _TappableFilterChip({required this.label, required this.active, required this.onTap});
  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: active ? AppTheme.primaryColor.withValues(alpha: 0.15) : const Color(0xFFE9EAE8),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: active ? AppTheme.primaryColor : Colors.transparent),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: active ? AppTheme.primaryColor : AppTheme.textPrimary,
              ),
            ),
            const SizedBox(width: 4),
            Icon(Icons.arrow_drop_down, size: 15, color: active ? AppTheme.primaryColor : AppTheme.textPrimary),
          ],
        ),
      ),
    );
  }
}


class _CatchTable extends StatelessWidget {
  final List<(String, String, String, String, String)> rows;
  const _CatchTable({required this.rows});

  static const _headerStyle = TextStyle(
    fontSize: 10.5,
    fontWeight: FontWeight.w600,
    color: AppTheme.textPrimary,
  );

  static const _cellStyle = TextStyle(
    fontSize: 10.5,
    fontWeight: FontWeight.w400,
    color: AppTheme.textPrimary,
    height: 1.35,
  );

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0xFFE3E8E6)),
        ),
        child: Column(
          children: [
            Container(
              color: const Color(0xFF97CFBF),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
              child: const Row(
                children: [
                  Expanded(flex: 10, child: Text('Date', style: _headerStyle)),
                  Expanded(flex: 12, child: Text('User', style: _headerStyle)),
                  Expanded(flex: 16, child: Text('Species', style: _headerStyle)),
                  Expanded(flex: 8, child: Text('kg', style: _headerStyle)),
                  Expanded(flex: 18, child: Text('Place', style: _headerStyle)),
                ],
              ),
            ),
            ...List.generate(rows.length, (i) {
              final r = rows[i];
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
                decoration: BoxDecoration(
                  border: Border(
                    top: BorderSide(
                      color: i == 0 ? Colors.transparent : const Color(0xFFEDEFEE),
                    ),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 10, child: Text(r.$1, style: _cellStyle)),
                    Expanded(flex: 12, child: Text(r.$2, style: _cellStyle)),
                    Expanded(flex: 16, child: Text(r.$3, style: _cellStyle)),
                    Expanded(flex: 8, child: Text(r.$4, style: _cellStyle)),
                    Expanded(flex: 18, child: Text(r.$5, style: _cellStyle)),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}
