import 'package:flutter/material.dart';

import '../services/api_client.dart';
import '../theme/app_theme.dart';
import '../utils/json_helpers.dart';

class ModerationScreen extends StatefulWidget {
  const ModerationScreen({required this.api, super.key});

  final CraftHiveApi api;

  @override
  State<ModerationScreen> createState() => _ModerationScreenState();
}

class _ModerationScreenState extends State<ModerationScreen> {
  List<Map<String, dynamic>> _reports = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final response = await widget.api.reports(status: 'open');
      if (mounted) {
        setState(() => _reports = jsonList(response['data']));
      }
    } on ApiException catch (error) {
      if (mounted) {
        setState(() => _error = error.message);
      }
    } on Object {
      if (mounted) {
        setState(() => _error = 'Laporan tidak dapat dimuat.');
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _resolve(
    Map<String, dynamic> report, {
    required bool hideContent,
  }) async {
    try {
      await widget.api.resolveReport(
        report['id'] as int,
        status: hideContent ? 'resolved' : 'rejected',
        hideContent: hideContent,
      );
      await _load();
      _message(
        hideContent
            ? 'Konten disembunyikan dan laporan ditutup.'
            : 'Laporan ditolak.',
      );
    } on ApiException catch (error) {
      _message(error.message);
    } on Object {
      _message('Laporan tidak dapat diperbarui.');
    }
  }

  void _message(String value) {
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(value)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Moderasi komunitas'),
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: _load,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
          children: [
            Text(
              'Laporan terbuka',
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            if (_loading && _reports.isEmpty)
              const Center(child: CircularProgressIndicator())
            else if (_error != null)
              Center(
                child: Column(
                  children: [
                    Text(_error!, textAlign: TextAlign.center),
                    TextButton(
                      onPressed: _load,
                      child: const Text('Coba lagi'),
                    ),
                  ],
                ),
              )
            else if (_reports.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 38),
                child: Column(
                  children: [
                    Icon(
                      Icons.verified_outlined,
                      size: 42,
                      color: AppTheme.forest,
                    ),
                    SizedBox(height: 10),
                    Text('Semua aman. Tidak ada laporan terbuka.'),
                  ],
                ),
              )
            else
              for (final report in _reports)
                _ReportCard(
                  report: report,
                  onDismiss: () => _resolve(report, hideContent: false),
                  onHide: () => _resolve(report, hideContent: true),
                ),
          ],
        ),
      ),
    );
  }
}

class _ReportCard extends StatelessWidget {
  const _ReportCard({
    required this.report,
    required this.onDismiss,
    required this.onHide,
  });

  final Map<String, dynamic> report;
  final VoidCallback onDismiss;
  final VoidCallback onHide;

  @override
  Widget build(BuildContext context) {
    final reporter = jsonMap(report['reporter']);
    final content = jsonMap(report['reportable']);
    final type =
        report['reportable_type']?.toString().split(r'\').last ?? 'Konten';

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.flag_outlined, color: Colors.deepOrange),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Laporan ${report['reason'] ?? ''}',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
                Chip(label: Text(type), visualDensity: VisualDensity.compact),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Dilaporkan oleh ${reporter['name'] ?? 'Anggota'}',
              style: const TextStyle(color: AppTheme.muted, fontSize: 12),
            ),
            if (report['details'] != null) ...[
              const SizedBox(height: 8),
              Text(report['details'].toString()),
            ],
            const Divider(height: 22),
            Text(
              content['title']?.toString() ??
                  content['body']?.toString() ??
                  'Konten tidak lagi tersedia.',
              maxLines: 4,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w600, height: 1.4),
            ),
            const SizedBox(height: 13),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: onDismiss,
                    child: const Text('Tolak laporan'),
                  ),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: FilledButton(
                    onPressed: onHide,
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.deepOrange.shade700,
                    ),
                    child: const Text('Sembunyikan'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
