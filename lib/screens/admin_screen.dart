import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../core/app_theme.dart';
import '../core/supabase_service.dart';
import '../widgets/admin_nav.dart';
import '../widgets/huli_ui.dart';
import 'login_screen.dart';

class AdminScreen extends StatefulWidget {
  final int initialTab;
  const AdminScreen({super.key, this.initialTab = 0});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  late int _adminTab = widget.initialTab;

  String get _title {
    switch (_adminTab) {
      case 1:
        return 'Approvals';
      case 2:
        return 'Prices';
      default:
        return 'Admin Dashboard';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          WaveHeader(
            height: 70,
            waveHeight: 15,
            waves: 3,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  const HuliLogo(size: 32),
                  Expanded(
                    child: Center(
                      child: Text(
                        _title,
                        style: const TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    icon: const Icon(Icons.logout_rounded, color: Colors.white, size: 21),
                    onPressed: () async {
                      final confirmed = await showDialog<bool>(
                        context: context,
                        builder: (dialogContext) => AlertDialog(
                          title: const Text('Log out'),
                          content: const Text(
                            'Are you sure you want to log out of your admin account?',
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(dialogContext, false),
                              child: const Text('Cancel'),
                            ),
                            ElevatedButton(
                              onPressed: () => Navigator.pop(dialogContext, true),
                              child: const Text('Log out'),
                            ),
                          ],
                        ),
                      );
                      if (confirmed != true) return;
                      await SupabaseService.signOut();
                      if (!context.mounted) return;
                      Navigator.pushAndRemoveUntil(
                        context,
                        MaterialPageRoute(builder: (context) => const LoginScreen()),
                        (route) => false,
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
              child: _adminTab == 0
                  ? const _AdminDashboardTab()
                  : _adminTab == 1
                      ? const _AdminReportsTab()
                      : const _AdminSrpTab(),
            ),
          ),
          AdminBottomNav(selectedIndex: _adminTab),
        ],
      ),
    );
  }
}

class _AdminDashboardTab extends StatefulWidget {
  const _AdminDashboardTab();

  @override
  State<_AdminDashboardTab> createState() => _AdminDashboardTabState();
}

class _AdminDashboardTabState extends State<_AdminDashboardTab> {
  bool _loading = false;
  int? _total;
  int? _pending;
  int? _resolved;
  List<_ReportRow> _pendingReports = const [];
  List<Map<String, dynamic>> _pendingSubmissions = const [];

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    if (!SupabaseService.isConfigured) return;
    setState(() => _loading = true);
    try {
      final results = await Future.wait([
        SupabaseService.fetchAllReports(),
        SupabaseService.fetchPendingSubmissions(),
      ]);
      final rows = results[0];
      final submissions = results[1];
      var pending = 0;
      var resolved = 0;
      final loaded = <_ReportRow>[];
      for (final row in rows) {
        final status = (row['status'] as String?)?.toLowerCase() ?? '';
        if (status == 'pending' || status == 'under review') {
          pending++;
        } else if (status == 'resolved' || status == 'approved') {
          resolved++;
        }
        if (status == 'pending' || status == 'under review') {
          final store = (row['store_name'] as String?)?.trim() ?? '';
          final item = (row['item'] as String?)?.trim() ?? '';
          loaded.add(_ReportRow(
            id: (row['id'] as num?)?.toInt(),
            title: [store, item].where((s) => s.isNotEmpty).join(' - '),
            subtitle: (row['violation_type'] as String?)?.trim() ?? '',
            status: (row['status'] as String?)?.trim() ?? 'Pending',
          ));
        }
      }
      if (!mounted) return;
      setState(() {
        _total = rows.length;
        _pending = pending;
        _resolved = resolved;
        _pendingReports = loaded;
        _pendingSubmissions = submissions;
      });
    } catch (_) {
      // Keep empty when Supabase is unavailable.
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final total = _total ?? 0;
    final pending = _pending ?? 0;
    final resolved = _resolved ?? 0;
    return Column(
      children: [
        if (_loading)
          const LinearProgressIndicator(
            minHeight: 2,
            color: AppTheme.primaryColor,
            backgroundColor: Color(0xFFE3E8E6),
          ),
        Expanded(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Admin Dashboard & Statistics',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: _StatCard(
                        title: 'Total Reports',
                        value: _total?.toString() ?? '—',
                        color: AppTheme.primaryColor,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _StatCard(
                        title: 'Pending',
                        value: _pending?.toString() ?? '—',
                        color: AppTheme.secondaryColor,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _StatCard(
                        title: 'Resolved',
                        value: _resolved?.toString() ?? '—',
                        color: AppTheme.darkTeal,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                // Status graph
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppTheme.cardColor,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Reports by status',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        height: 100,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            _DashBar(label: 'Total', value: total, max: total == 0 ? 1 : total, color: AppTheme.primaryColor),
                            _DashBar(label: 'Pending', value: pending, max: total == 0 ? 1 : total, color: AppTheme.secondaryColor),
                            _DashBar(label: 'Resolved', value: resolved, max: total == 0 ? 1 : total, color: AppTheme.darkTeal),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Pending items',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                if (_loading)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                if (!_loading && _pendingReports.isEmpty && _pendingSubmissions.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Text(
                      'No pending items.',
                      style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                    ),
                  ),
                for (final r in _pendingReports)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.warning_amber_rounded,
                        color: AppTheme.errorColor),
                    title: Text(r.title, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                    subtitle: Text(r.subtitle, style: const TextStyle(fontSize: 11)),
                    trailing: Chip(
                      label: Text(r.status, style: const TextStyle(color: Colors.white, fontSize: 10)),
                      backgroundColor: AppTheme.secondaryColor,
                    ),
                  ),
                for (final s in _pendingSubmissions)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.add_circle_outline, color: AppTheme.primaryColor),
                    title: Text((s['name'] as String?) ?? '', style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                    subtitle: Text('Submitted by ${(s['submitted_by'] as String?) ?? 'Unknown'}', style: const TextStyle(fontSize: 11)),
                  ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
        if (_loading)
          const Padding(
            padding: EdgeInsets.only(bottom: 8),
            child: Center(
              child: SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final Color color;

  const _StatCard({required this.title, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: color),
          ),
          const SizedBox(height: 10),
          Text(
            value,
            style: TextStyle(fontSize: 21, fontWeight: FontWeight.w700, color: color),
          ),
        ],
      ),
    );
  }
}

class _DashBar extends StatelessWidget {
  final String label;
  final int value;
  final int max;
  final Color color;
  const _DashBar({required this.label, required this.value, required this.max, required this.color});
  @override
  Widget build(BuildContext context) {
    final h = max <= 0 ? 4.0 : (60.0 * (value / max)).clamp(4.0, 60.0);
    return Expanded(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Text('$value', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: color)),
          const SizedBox(height: 4),
          Container(
            width: 26,
            height: h,
            decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(6)),
          ),
          const SizedBox(height: 4),
          Text(label, style: const TextStyle(fontSize: 10, color: AppTheme.textSecondary)),
        ],
      ),
    );
  }
}

class _FishThumb extends StatelessWidget {
  final String? url;
  const _FishThumb({this.url});
  @override
  Widget build(BuildContext context) {
    if (url == null || url!.isEmpty) {
      return const Icon(Icons.set_meal, color: AppTheme.primaryColor);
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Image.network(url!, width: 40, height: 40, fit: BoxFit.cover,
          errorBuilder: (_, _, _) => const Icon(Icons.set_meal, color: AppTheme.primaryColor)),
    );
  }
}

class _ReportRow {
  final int? id;
  final String title;
  final String subtitle;
  final String status;
  final String? location;
  final num? observedPrice;
  final String? violationType;

  const _ReportRow({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.status,
    this.location,
    this.observedPrice,
    this.violationType,
  });
}

class _AdminReportsTab extends StatefulWidget {
  const _AdminReportsTab();

  @override
  State<_AdminReportsTab> createState() => _AdminReportsTabState();
}

class _AdminReportsTabState extends State<_AdminReportsTab> {
  bool _loading = false;
  List<_ReportRow> _reports = const [];
  List<Map<String, dynamic>> _submissions = const [];
  String? _busySubmission;
  int? _changingReportId;

  @override
  void initState() {
    super.initState();
    _loadReports();
  }

  Future<void> _loadReports() async {
    if (!SupabaseService.isConfigured) return;
    setState(() => _loading = true);
    try {
      final results = await Future.wait([
        SupabaseService.fetchAllReports(),
        SupabaseService.fetchPendingSubmissions(),
      ]);
      final rows = results[0];
      final submissions = results[1];
      final loaded = <_ReportRow>[];
      for (final row in rows) {
        final store = (row['store_name'] as String?)?.trim() ?? '';
        final item = (row['item'] as String?)?.trim() ?? '';
        final type = (row['violation_type'] as String?)?.trim() ?? '';
        final reporter = (row['reporter_name'] as String?)?.trim();
        final status = (row['status'] as String?)?.trim() ?? 'Pending';
        final location = (row['location'] as String?)?.trim();
        final observed = row['observed_price'];
        final created = DateTime.tryParse(row['created_at']?.toString() ?? '');
        final dateLabel = created != null
            ? '${created.year}-${created.month.toString().padLeft(2, '0')}-'
                '${created.day.toString().padLeft(2, '0')}'
            : '';
        loaded.add(
          _ReportRow(
            id: (row['id'] as num?)?.toInt(),
            title: [store, item].where((s) => s.isNotEmpty).join(' - '),
            subtitle:
                'Reported by ${(reporter == null || reporter.isEmpty) ? 'Unknown' : reporter}'
                '${dateLabel.isEmpty ? '' : ' | $dateLabel'}',
            status: status,
            location: (location == null || location.isEmpty) ? null : location,
            observedPrice: observed is num ? observed : null,
            violationType: (type.isEmpty) ? null : type,
          ),
        );
      }
      if (!mounted) return;
      setState(() {
        _reports = loaded;
        _submissions = submissions;
      });
    } catch (_) {
      // Leave the list empty when Supabase is unavailable.
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _showSubmissionDetail(Map<String, dynamic> submission) {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                (submission['name'] as String?) ?? '',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              Text('Submitted by ${(submission['submitted_by'] as String?) ?? 'Unknown'}', style: const TextStyle(fontSize: 12)),
              Text('English: ${(submission['english_name'] as String?) ?? '—'}', style: const TextStyle(fontSize: 12)),
              Text('Min: ${submission['price_min'] ?? '—'} | Max: ${submission['price_max'] ?? '—'}', style: const TextStyle(fontSize: 12)),
              if ((submission['description'] as String?)?.isNotEmpty == true)
                Text('Desc: ${submission['description']}', style: const TextStyle(fontSize: 12)),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () {
                      Navigator.pop(ctx);
                      _reviewSubmission(submission, false);
                    },
                    child: const Text('Reject'),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: () {
                      Navigator.pop(ctx);
                      _reviewSubmission(submission, true);
                    },
                    child: const Text('Approve'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _reviewSubmission(
    Map<String, dynamic> submission,
    bool approve,
  ) async {
    if (_busySubmission != null) return;
    setState(() => _busySubmission = (submission['name'] as String?) ?? '');
    try {
      await SupabaseService.reviewFishSubmission(submission, approve: approve);
      if (!mounted) return;
      showAppSnack(
        context,
        approve
            ? 'Fish approved and added to Fish Inventory.'
            : 'Fish submission rejected.',
        kind: AppSnackKind.success,
      );
      await _loadReports();
    } catch (e) {
      if (!mounted) return;
      showAppSnack(
        context,
        'Update failed: ${SupabaseService.errorMessage(e)}',
        kind: AppSnackKind.error,
      );
    } finally {
      if (mounted) setState(() => _busySubmission = null);
    }
  }

  void _showReportDetail(_ReportRow report) {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(report.title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Text(report.subtitle, style: const TextStyle(fontSize: 12)),
              if (report.location != null) Text('Location: ${report.location}', style: const TextStyle(fontSize: 12)),
              if (report.observedPrice != null) Text('Observed: ₱${report.observedPrice}', style: const TextStyle(fontSize: 12)),
              if (report.violationType != null) Text('Type: ${report.violationType}', style: const TextStyle(fontSize: 12)),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
                  const SizedBox(width: 8),
                  if (report.id != null && report.status.toLowerCase() != 'resolved')
                    ElevatedButton(
                      onPressed: () {
                        Navigator.pop(ctx);
                        _changeStatusToResolved(report);
                      },
                      child: const Text('Resolve'),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _changeStatusToResolved(_ReportRow report) async {
    if (report.id == null || _changingReportId != null) return;
    setState(() => _changingReportId = report.id);
    try {
      await SupabaseService.updateReportStatus(report.id!, 'Resolved');
      if (!mounted) return;
      showAppSnack(context, 'Marked as resolved.', kind: AppSnackKind.success);
      await _loadReports();
    } catch (e) {
      if (!mounted) return;
      showAppSnack(context, 'Update failed: ${SupabaseService.errorMessage(e)}', kind: AppSnackKind.error);
    } finally {
      if (mounted) setState(() => _changingReportId = null);
    }
  }


  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'resolved':
      case 'approved':
        return AppTheme.primaryColor;
      default:
        return AppTheme.secondaryColor;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Market Price Entries',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 12),
        if (_loading)
          const LinearProgressIndicator(
            minHeight: 2,
            color: AppTheme.primaryColor,
            backgroundColor: Color(0xFFE3E8E6),
          ),
        Expanded(
          child: ListView(
            children: [
              if (_reports.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 32),
                  child: Center(
                    child: Text(
                      'No market entries yet.',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ),
                ),
              for (final report in _reports) ...[
                Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => _showReportDetail(report),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  report.title,
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              Chip(
                                label: Text(
                                  report.status,
                                  style: const TextStyle(color: Colors.white, fontSize: 10.5),
                                ),
                                backgroundColor: _statusColor(report.status),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            report.subtitle,
                            style: const TextStyle(fontSize: 11.5),
                          ),
                          if (report.location != null) ...[
                            const SizedBox(height: 2),
                            Text(
                              'Location: ${report.location}',
                              style: const TextStyle(fontSize: 11.5),
                            ),
                          ],
                          if (report.observedPrice != null) ...[
                            const SizedBox(height: 2),
                            Text(
                              'Observed: ₱${report.observedPrice}',
                              style: const TextStyle(fontSize: 11.5),
                            ),
                          ],
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              TextButton(
                                onPressed: () => _showReportDetail(report),
                                child: const Text('Preview'),
                              ),
                              const SizedBox(width: 8),
                              if (report.status.toLowerCase() != 'resolved' &&
                                  report.status.toLowerCase() != 'approved' &&
                                  report.id != null)
                                ElevatedButton(
                                  onPressed: _changingReportId != null
                                      ? null
                                      : () => _changeStatusToResolved(report),
                                  child: _changingReportId == report.id
                                      ? const SizedBox(
                                          width: 16,
                                          height: 16,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: Colors.white,
                                          ),
                                        )
                                      : const Text('Resolve'),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
              if (_submissions.isNotEmpty) ...[
                const SizedBox(height: 20),
                const Text(
                  'Pending Fish Submissions',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                for (final sub in _submissions)
                  Card(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => _showSubmissionDetail(sub),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    (sub['name'] as String?) ?? '',
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                const Chip(
                                  label: Text('Pending', style: TextStyle(color: Colors.white, fontSize: 10.5)),
                                  backgroundColor: AppTheme.secondaryColor,
                                ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Submitted by ${(sub['submitted_by'] as String?)?.trim().isNotEmpty == true ? sub['submitted_by'] : 'Unknown'}\n'
                              'Min: ${sub['price_min'] ?? '—'} | Max: ${sub['price_max'] ?? '—'}',
                              style: const TextStyle(fontSize: 11.5),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                TextButton(
                                  onPressed: () => _showSubmissionDetail(sub),
                                  child: const Text('Preview'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _AdminSrpTab extends StatefulWidget {
  const _AdminSrpTab();

  @override
  State<_AdminSrpTab> createState() => _AdminSrpTabState();
}

class _AdminSrpTabState extends State<_AdminSrpTab> {
  bool _loading = false;
  String _query = '';
  List<Map<String, dynamic>> _species = const [];

  @override
  void initState() {
    super.initState();
    _loadSpecies();
  }

  @override
  void dispose() {
    super.dispose();
  }

  Future<void> _loadSpecies() async {
    if (!SupabaseService.isConfigured) return;
    setState(() => _loading = true);
    try {
      final rows = await SupabaseService.fetchFishSpecies();
      if (!mounted) return;
      setState(() => _species = rows);
    } catch (_) {
      // Keep an empty list when Supabase is unavailable.
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openFishDialog({Map<String, dynamic>? existing}) async {
    final result = await showDialog<_FishSrpResult>(
      context: context,
      builder: (dialogContext) => _FishSrpDialog(existing: existing),
    );
    if (result == null) return;
    final name = result.name.trim();
    if (name.isEmpty) {
      _showMessage('Please enter the fish name.', kind: AppSnackKind.error);
      return;
    }
    try {
      if (SupabaseService.isConfigured) {
        String? finalImageUrl = result.imageUrl;
        if (result.pickedBytes != null) {
          finalImageUrl = await SupabaseService.uploadFishImage(
            result.pickedBytes!,
            result.pickedFileName ?? 'fish.jpg',
          );
        }
        await SupabaseService.saveFishSpecies(
          name: name,
          englishName: result.englishName.trim(),
          priceMin: result.priceMin,
          priceMax: result.priceMax,
          imageUrl: finalImageUrl,
        );
        await _loadSpecies();
        _showMessage('Fish SRP saved.', kind: AppSnackKind.success);
      } else {
        _showMessage('Connect Supabase to save fish SRP updates.');
      }
    } catch (e) {
      _showMessage(
        'Save failed: ${SupabaseService.errorMessage(e)}',
        kind: AppSnackKind.error,
      );
    }
  }

  void _showMessage(String message, {AppSnackKind kind = AppSnackKind.info}) {
    if (!mounted) return;
    showAppSnack(context, message, kind: kind);
  }

  String _priceLabel(Map<String, dynamic> row) {
    final min = (row['price_min'] as num?)?.toDouble();
    final max = (row['price_max'] as num?)?.toDouble();
    String peso(double v) => '₱${v.toStringAsFixed(v == v.roundToDouble() ? 0 : 2)}';
    if (min == null && max == null) return '—';
    if (min != null && max != null) {
      return min == max ? peso(min) : '${peso(min)}–${peso(max)}';
    }
    return peso((min ?? max)!);
  }

  @override
  Widget build(BuildContext context) {
    final q = _query.trim().toLowerCase();
    final visible = _species.where((row) {
      final name = (row['name']?.toString() ?? '').toLowerCase();
      final english = (row['english_name']?.toString() ?? '').toLowerCase();
      return q.isEmpty || name.contains(q) || english.contains(q);
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Manage Fish Suggested Retail Prices (SRP)',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 16),
        TextField(
          onChanged: (v) => setState(() => _query = v),
          decoration: const InputDecoration(
            hintText: 'Search Fish Species',
            prefixIcon: Icon(Icons.search, color: AppTheme.textSecondary, size: 20),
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
        const SizedBox(height: 16),
        ElevatedButton.icon(
          onPressed: () => _openFishDialog(),
          icon: const Icon(Icons.add, size: 19),
          label: const Text('Add New Fish SRP'),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: ListView(
            children: [
              if (visible.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Center(
                    child: Text(
                      _query.trim().isEmpty
                          ? 'No fish species yet.'
                          : 'No fish found.',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ),
                ),
              for (final row in visible)
                Card(
                  child: ListTile(
                    onTap: () => _openFishDialog(existing: row),
                    leading: _FishThumb(url: row['image_url']?.toString()),
                    title: Text(
                      row['name']?.toString() ?? '',
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(
                      row['english_name']?.toString() ?? '',
                      style: const TextStyle(fontSize: 11.5),
                    ),
                    trailing: Text(
                      _priceLabel(row),
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.primaryColor,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _FishSrpResult {
  final String name;
  final String englishName;
  final double? priceMin;
  final double? priceMax;
  final String? imageUrl;
  final Uint8List? pickedBytes;
  final String? pickedFileName;
  const _FishSrpResult({
    required this.name,
    required this.englishName,
    this.priceMin,
    this.priceMax,
    this.imageUrl,
    this.pickedBytes,
    this.pickedFileName,
  });
}

class _FishSrpDialog extends StatefulWidget {
  final Map<String, dynamic>? existing;
  const _FishSrpDialog({this.existing});

  @override
  State<_FishSrpDialog> createState() => _FishSrpDialogState();
}

class _FishSrpDialogState extends State<_FishSrpDialog> {
  late final TextEditingController nameController;
  late final TextEditingController englishController;
  late final TextEditingController minController;
  late final TextEditingController maxController;
  String? imageUrl;
  Uint8List? pickedBytes;
  String? pickedFileName;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    nameController = TextEditingController(text: e?['name']?.toString() ?? '');
    englishController = TextEditingController(text: e?['english_name']?.toString() ?? '');
    minController = TextEditingController(text: e?['price_min']?.toString() ?? '');
    maxController = TextEditingController(text: e?['price_max']?.toString() ?? '');
    imageUrl = e?['image_url']?.toString();
  }

  @override
  void dispose() {
    nameController.dispose();
    englishController.dispose();
    minController.dispose();
    maxController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ImageProvider? provider;
    if (pickedBytes != null) {
      provider = MemoryImage(pickedBytes!);
    } else if (imageUrl != null && imageUrl!.isNotEmpty) {
      provider = NetworkImage(imageUrl!);
    }
    return AlertDialog(
      title: Text(widget.existing != null ? 'Edit Fish SRP' : 'Add New Fish SRP'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(labelText: 'Fish name'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: englishController,
              decoration: const InputDecoration(labelText: 'English name'),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: minController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'Min price (₱)'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: maxController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'Max price (₱)'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (provider != null)
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image(
                  image: provider!,
                  height: 140,
                  fit: BoxFit.cover,
                ),
              ),
            if (provider != null) const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () async {
                final picker = ImagePicker();
                final file = await picker.pickImage(source: ImageSource.gallery, imageQuality: 80);
                if (file == null) return;
                final bytes = await file.readAsBytes();
                if (!mounted) return;
                setState(() {
                  pickedBytes = bytes;
                  pickedFileName = file.name;
                });
              },
              icon: const Icon(Icons.photo),
              label: Text(
                pickedBytes == null && (imageUrl == null || imageUrl!.isEmpty)
                    ? 'Pick picture'
                    : 'Change picture',
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () {
            Navigator.pop(
              context,
              _FishSrpResult(
                name: nameController.text,
                englishName: englishController.text,
                priceMin: double.tryParse(minController.text.trim()),
                priceMax: double.tryParse(maxController.text.trim()),
                imageUrl: imageUrl,
                pickedBytes: pickedBytes,
                pickedFileName: pickedFileName,
              ),
            );
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}
