import 'package:flutter/material.dart';

import '../services/api_client.dart';
import '../theme/app_theme.dart';
import '../utils/json_helpers.dart';
import 'admin_tools_screen.dart';
import 'home_screen.dart';
import 'moderation_screen.dart';
import 'post_detail_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({
    required this.api,
    required this.user,
    required this.onLogout,
    super.key,
  });

  final CraftHiveApi api;
  final Map<String, dynamic> user;
  final Future<void> Function() onLogout;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  Map<String, dynamic> _profile = {};
  List<Map<String, dynamic>> _history = [];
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
      final values = await Future.wait([
        widget.api.profile(widget.user['id'] as int),
        widget.api.dashboard(),
      ]);
      final dashboard = jsonMap(values.last['data']);
      if (mounted) {
        setState(() {
          _profile = jsonMap(values.first['data']);
          _history = jsonList(dashboard['recent_activity']);
        });
      }
    } on ApiException catch (error) {
      if (mounted) {
        setState(() => _error = error.message);
      }
    } on Object {
      if (mounted) {
        setState(() => _error = 'Profil tidak dapat dimuat.');
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _openPost(int id) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PostDetailScreen(api: widget.api, postId: id),
      ),
    );
  }

  Future<void> _logout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Keluar dari CraftHive?'),
        content: const Text('Kamu perlu masuk lagi untuk berinteraksi.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await widget.onLogout();
    }
  }

  @override
  Widget build(BuildContext context) {
    final name = widget.user['name']?.toString() ?? 'Anggota';
    final role = widget.user['role']?.toString() ?? 'member';
    final isAdmin = role == 'admin';
    final isModerator = role == 'moderator';

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
        children: [
          const ScreenHeading(eyebrow: 'Akun CraftHive', title: 'Profil'),
          const SizedBox(height: 18),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 32,
                    backgroundColor: AppTheme.forest.withValues(alpha: 0.12),
                    child: Text(
                      name.isEmpty ? 'C' : name.substring(0, 1).toUpperCase(),
                      style: const TextStyle(
                        color: AppTheme.forest,
                        fontSize: 23,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(width: 15),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          widget.user['email']?.toString() ?? '',
                          style: const TextStyle(color: AppTheme.muted),
                        ),
                        const SizedBox(height: 7),
                        _RoleBadge(role: role),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (_error != null)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(15),
                child: Text(_error!),
              ),
            )
          else if (_loading)
            const Padding(
              padding: EdgeInsets.all(20),
              child: Center(child: CircularProgressIndicator()),
            )
          else
            Row(
              children: [
                _StatCard(
                  label: 'Postingan',
                  value: '${_profile['posts_count'] ?? 0}',
                ),
                const SizedBox(width: 9),
                _StatCard(
                  label: 'Pengikut',
                  value: '${_profile['followers_count'] ?? 0}',
                ),
                const SizedBox(width: 9),
                _StatCard(
                  label: 'Mengikuti',
                  value: '${_profile['following_count'] ?? 0}',
                ),
              ],
            ),
          if (isAdmin || isModerator) ...[
            const SizedBox(height: 18),
            Text(
              'Ruang kerja',
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 9),
            if (isAdmin)
              _ProfileAction(
                icon: Icons.admin_panel_settings_outlined,
                title: 'Kelola anggota dan kategori',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => AdminToolsScreen(
                      api: widget.api,
                      currentUserId: widget.user['id'] as int,
                    ),
                  ),
                ),
              ),
            if (isModerator || isAdmin)
              _ProfileAction(
                icon: Icons.fact_check_outlined,
                title: 'Tinjau laporan komunitas',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => ModerationScreen(api: widget.api),
                  ),
                ),
              ),
          ],
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Riwayat dibaca',
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
              ),
              IconButton(
                tooltip: 'Muat ulang',
                onPressed: _load,
                icon: const Icon(Icons.refresh_rounded),
              ),
            ],
          ),
          if (!_loading && _history.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 15),
              child: Text(
                'Postingan yang kamu kunjungi akan muncul di sini.',
                style: TextStyle(color: AppTheme.muted),
              ),
            ),
          for (final item in _history)
            _HistoryTile(
              item: item,
              onTap: () {
                final post = jsonMap(item['post']);
                final id = post['id'];
                if (id is int) {
                  _openPost(id);
                }
              },
            ),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: _logout,
            icon: const Icon(Icons.logout_rounded),
            label: const Text('Keluar'),
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.red.shade700,
            ),
          ),
        ],
      ),
    );
  }
}

class _RoleBadge extends StatelessWidget {
  const _RoleBadge({required this.role});

  final String role;

  @override
  Widget build(BuildContext context) {
    final label = switch (role) {
      'admin' => 'ADMIN',
      'moderator' => 'MODERATOR',
      _ => 'ANGGOTA',
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: AppTheme.forest.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: AppTheme.forest,
          fontSize: 10,
          letterSpacing: 0.6,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 8),
          child: Column(
            children: [
              Text(
                value,
                style: const TextStyle(
                  color: AppTheme.forest,
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                label,
                style: const TextStyle(color: AppTheme.muted, fontSize: 11),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileAction extends StatelessWidget {
  const _ProfileAction({
    required this.icon,
    required this.title,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Icon(icon, color: AppTheme.forest),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: onTap,
      ),
    );
  }
}

class _HistoryTile extends StatelessWidget {
  const _HistoryTile({required this.item, required this.onTap});

  final Map<String, dynamic> item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final post = jsonMap(item['post']);
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        title: Text(
          post['title']?.toString() ?? 'Postingan',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Text(
          'Dibaca ${_date(item['viewed_at'])}',
          style: const TextStyle(color: AppTheme.muted, fontSize: 12),
        ),
        trailing: const Icon(Icons.arrow_forward_rounded, size: 18),
        onTap: onTap,
      ),
    );
  }

  String _date(dynamic value) {
    final date = DateTime.tryParse(value?.toString() ?? '')?.toLocal();
    if (date == null) {
      return 'baru-baru ini';
    }
    return '${date.day}/${date.month}/${date.year}';
  }
}
