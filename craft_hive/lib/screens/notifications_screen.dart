import 'package:flutter/material.dart';

import '../services/api_client.dart';
import '../theme/app_theme.dart';
import '../utils/json_helpers.dart';
import 'home_screen.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({required this.api, super.key});

  final CraftHiveApi api;

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  List<Map<String, dynamic>> _notifications = [];
  int _unreadCount = 0;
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
      final response = await widget.api.notifications();
      if (mounted) {
        setState(() {
          _notifications = jsonList(response['data']);
          _unreadCount = int.tryParse('${response['unread_count'] ?? 0}') ?? 0;
        });
      }
    } on ApiException catch (error) {
      if (mounted) {
        setState(() => _error = error.message);
      }
    } on Object {
      if (mounted) {
        setState(() => _error = 'Notifikasi tidak dapat dimuat.');
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _markRead(Map<String, dynamic> item) async {
    if (item['read_at'] != null) {
      return;
    }
    try {
      await widget.api.markNotificationRead(item['id'].toString());
      await _load();
    } on ApiException catch (error) {
      _message(error.message);
    } on Object {
      _message('Notifikasi tidak dapat diperbarui.');
    }
  }

  Future<void> _markAllRead() async {
    try {
      await widget.api.markAllNotificationsRead();
      await _load();
    } on ApiException catch (error) {
      _message(error.message);
    } on Object {
      _message('Notifikasi tidak dapat diperbarui.');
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
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
        children: [
          ScreenHeading(
            eyebrow: 'Tetap terhubung',
            title: 'Aktivitasmu',
            trailing: _unreadCount > 0
                ? TextButton(
                    onPressed: _markAllRead,
                    child: const Text('Tandai dibaca'),
                  )
                : null,
          ),
          const SizedBox(height: 17),
          if (_loading && _notifications.isEmpty)
            const Padding(
              padding: EdgeInsets.all(38),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_error != null)
            _MessagePanel(message: _error!, onRetry: _load)
          else if (_notifications.isEmpty)
            const _MessagePanel(
              message: 'Belum ada notifikasi. Aktivitas komunitas akan muncul di sini.',
            )
          else
            for (final item in _notifications)
              _NotificationTile(item: item, onTap: () => _markRead(item)),
        ],
      ),
    );
  }
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({required this.item, required this.onTap});

  final Map<String, dynamic> item;
  final VoidCallback onTap;

  IconData _iconFor(String activity) => switch (activity) {
    'like' => Icons.favorite_rounded,
    'follow' => Icons.person_add_alt_1_rounded,
    'new_post' => Icons.auto_awesome_rounded,
    'comment' => Icons.mode_comment_rounded,
    'login' => Icons.lock_open_rounded,
    _ => Icons.notifications_active_outlined,
  };

  @override
  Widget build(BuildContext context) {
    final data = jsonMap(item['data']);
    final unread = item['read_at'] == null;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: AppTheme.forest.withValues(alpha: 0.1),
                child: Icon(
                  _iconFor(data['activity']?.toString() ?? ''),
                  color: AppTheme.forest,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      data['message']?.toString() ?? 'Aktivitas baru',
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      _dateLabel(item['created_at']),
                      style: const TextStyle(
                        color: AppTheme.muted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              if (unread)
                Container(
                  width: 9,
                  height: 9,
                  decoration: const BoxDecoration(
                    color: AppTheme.forest,
                    shape: BoxShape.circle,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  String _dateLabel(dynamic value) {
    final date = DateTime.tryParse(value?.toString() ?? '')?.toLocal();
    if (date == null) {
      return '';
    }
    return '${date.day}/${date.month}/${date.year} · '
        '${date.hour.toString().padLeft(2, '0')}:'
        '${date.minute.toString().padLeft(2, '0')}';
  }
}

class _MessagePanel extends StatelessWidget {
  const _MessagePanel({required this.message, this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 38),
      child: Column(
        children: [
          const Icon(
            Icons.notifications_none_rounded,
            size: 40,
            color: AppTheme.forest,
          ),
          const SizedBox(height: 10),
          Text(message, textAlign: TextAlign.center),
          if (onRetry != null)
            TextButton(onPressed: onRetry, child: const Text('Coba lagi')),
        ],
      ),
    );
  }
}
