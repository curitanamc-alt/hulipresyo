import 'package:flutter/material.dart';
import '../core/app_theme.dart';
import '../core/supabase_service.dart';
import '../widgets/huli_ui.dart';
import 'report_violation_screen.dart';

class _ReportItem {
  final String title;
  final String subtitle;
  final String status;
  final String store;
  final String location;
  final String item;
  final String type;
  final String priceLabel;
  final String reference;
  final String dateLabel;

  const _ReportItem({
    required this.title,
    required this.subtitle,
    required this.status,
    required this.store,
    required this.location,
    required this.item,
    required this.type,
    required this.priceLabel,
    required this.reference,
    required this.dateLabel,
  });
}

class MyReportsScreen extends StatefulWidget {
  const MyReportsScreen({super.key});

  @override
  State<MyReportsScreen> createState() => _MyReportsScreenState();
}

class _MyReportsScreenState extends State<MyReportsScreen> {
  bool _loading = false;
  List<_ReportItem> _reports = const [];

  @override
  void initState() {
    super.initState();
    _loadFromSupabase();
  }

  Future<void> _loadFromSupabase() async {
    if (!SupabaseService.isConfigured) return;
    setState(() => _loading = true);
    try {
      final rows = await SupabaseService.fetchMyReports();
      final loaded = <_ReportItem>[];
      for (final row in rows) {
        final store = (row['store_name'] as String?)?.trim() ?? '';
        final item = (row['item'] as String?)?.trim() ?? '';
        final type = (row['violation_type'] as String?)?.trim() ?? '';
        final location = (row['location'] as String?)?.trim() ?? '';
        final ref = (row['reference_no'] as String?) ?? '';
        final status = (row['status'] as String?) ?? 'Pending';
        final price = (row['observed_price'] as num?)?.toDouble();
        final created = DateTime.tryParse(row['created_at']?.toString() ?? '');
        final dateLabel = created != null
            ? '${created.year}-${created.month.toString().padLeft(2, '0')}-'
                '${created.day.toString().padLeft(2, '0')}'
            : '';
        loaded.add(
          _ReportItem(
            title: [store, item, type].where((s) => s.isNotEmpty).join(' - '),
            subtitle: 'Ref: $ref${dateLabel.isEmpty ? '' : ' | Submitted $dateLabel'}',
            status: status,
            store: store,
            location: location,
            item: item,
            type: type,
            priceLabel: price == null ? '—' : '₱${price.toStringAsFixed(2)}',
            reference: ref,
            dateLabel: dateLabel.isEmpty ? '—' : dateLabel,
          ),
        );
      }
      if (!mounted) return;
      setState(() => _reports = loaded);
    } catch (_) {
      // Leave the list empty when Supabase is unavailable.
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'resolved':
      case 'approved':
        return AppTheme.successColor;
      case 'pending':
      case 'under review':
        return AppTheme.accentColor;
      default:
        return AppTheme.secondaryColor;
    }
  }

  void _showReportPreview(_ReportItem report) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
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
                const SizedBox(height: 16),
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Report Preview',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                    ),
                    Chip(
                      label: Text(
                        report.status,
                        style: const TextStyle(color: Colors.white, fontSize: 11),
                      ),
                      backgroundColor: _statusColor(report.status),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                _DetailRow(label: 'Store / Market', value: report.store),
                _DetailRow(label: 'Location', value: report.location),
                _DetailRow(label: 'Fish / Item', value: report.item),
                _DetailRow(label: 'Violation type', value: report.type),
                _DetailRow(label: 'Observed price', value: report.priceLabel),
                _DetailRow(label: 'Reference no.', value: report.reference),
                _DetailRow(label: 'Submitted', value: report.dateLabel),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Close'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const HuliAppBarTitle('My Reports History')),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
        onPressed: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const ReportViolationScreen(),
            ),
          );
          await _loadFromSupabase();
        },
        icon: const Icon(Icons.add),
        label: const Text('New Report'),
      ),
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
              padding: const EdgeInsets.all(16.0),
              children: [
                if (_reports.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 40),
                    child: Center(
                      child: Text(
                        'No reports yet.',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ),
                  ),
                for (final report in _reports)
                  Card(
                    child: ListTile(
                      onTap: () => _showReportPreview(report),
                      leading: const Icon(
                        Icons.description,
                        color: AppTheme.primaryColor,
                      ),
                      title: Text(
                        report.title,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: Text(
                        report.subtitle,
                        style: const TextStyle(fontSize: 11.5),
                      ),
                      trailing: Chip(
                        label: Text(
                          report.status,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                          ),
                        ),
                        backgroundColor: _statusColor(report.status),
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

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;

  const _DetailRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: AppTheme.textSecondary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value.isEmpty ? '—' : value,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: AppTheme.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
