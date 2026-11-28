import 'package:flutter/material.dart';

import '../services/api_client.dart';
import '../theme/app_theme.dart';
import '../utils/json_helpers.dart';

class AdminToolsScreen extends StatefulWidget {
  const AdminToolsScreen({
    required this.api,
    required this.currentUserId,
    super.key,
  });

  final CraftHiveApi api;
  final int currentUserId;

  @override
  State<AdminToolsScreen> createState() => _AdminToolsScreenState();
}

class _AdminToolsScreenState extends State<AdminToolsScreen> {
  List<Map<String, dynamic>> _users = [];
  List<Map<String, dynamic>> _categories = [];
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
        widget.api.users(),
        widget.api.categories(),
      ]);
      if (mounted) {
        setState(() {
          _users = jsonList(values.first['data']);
          _categories = jsonList(values.last['data']);
        });
      }
    } on ApiException catch (error) {
      if (mounted) {
        setState(() => _error = error.message);
      }
    } on Object {
      if (mounted) {
        setState(() => _error = 'Data admin tidak dapat dimuat.');
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _changeRole(Map<String, dynamic> user, String role) async {
    try {
      await widget.api.updateUser(user['id'] as int, role: role);
      await _load();
    } on ApiException catch (error) {
      _message(error.message);
    } on Object {
      _message('Peran anggota tidak dapat diperbarui.');
    }
  }

  Future<void> _changeStatus(Map<String, dynamic> user, bool isActive) async {
    try {
      await widget.api.updateUser(user['id'] as int, isActive: isActive);
      await _load();
    } on ApiException catch (error) {
      _message(error.message);
    } on Object {
      _message('Status anggota tidak dapat diperbarui.');
    }
  }

  Future<void> _createCategory() async {
    final nameController = TextEditingController();
    final descriptionController = TextEditingController();
    final values = await showDialog<Map<String, String>>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Kategori baru'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              autofocus: true,
              decoration: const InputDecoration(labelText: 'Nama kategori'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: descriptionController,
              decoration: const InputDecoration(
                labelText: 'Deskripsi (opsional)',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, {
              'name': nameController.text.trim(),
              'description': descriptionController.text.trim(),
            }),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    nameController.dispose();
    descriptionController.dispose();
    if (values == null || values['name']!.isEmpty) {
      return;
    }
    try {
      await widget.api.createCategory(
        name: values['name']!,
        description: values['description'],
      );
      await _load();
    } on ApiException catch (error) {
      _message(error.message);
    } on Object {
      _message('Kategori tidak dapat dibuat.');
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
      appBar: AppBar(title: const Text('Kelola CraftHive')),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
          children: [
            Text(
              'Anggota',
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 10),
            if (_loading && _users.isEmpty)
              const Center(child: CircularProgressIndicator())
            else if (_error != null)
              Text(_error!, style: const TextStyle(color: Colors.red))
            else if (_users.isEmpty)
              const Text('Belum ada data anggota.')
            else
              for (final user in _users)
                _UserManagementCard(
                  user: user,
                  isCurrentUser: user['id'] == widget.currentUserId,
                  onRoleChanged: (role) => _changeRole(user, role),
                  onStatusChanged: (active) => _changeStatus(user, active),
                ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Kategori postingan',
                    style: Theme.of(context).textTheme.titleLarge
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                ),
                IconButton.filledTonal(
                  tooltip: 'Tambah kategori',
                  onPressed: _createCategory,
                  icon: const Icon(Icons.add_rounded),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (_categories.isEmpty)
              const Text('Belum ada kategori.')
            else
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final category in _categories)
                    Chip(
                      avatar: const Icon(
                        Icons.sell_outlined,
                        size: 16,
                        color: AppTheme.forest,
                      ),
                      label: Text(category['name'].toString()),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _UserManagementCard extends StatelessWidget {
  const _UserManagementCard({
    required this.user,
    required this.isCurrentUser,
    required this.onRoleChanged,
    required this.onStatusChanged,
  });

  final Map<String, dynamic> user;
  final bool isCurrentUser;
  final ValueChanged<String> onRoleChanged;
  final ValueChanged<bool> onStatusChanged;

  @override
  Widget build(BuildContext context) {
    final role = user['role']?.toString() ?? 'member';
    final isActive = user['is_active'] == true;
    return Card(
      margin: const EdgeInsets.only(bottom: 9),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              user['name']?.toString() ?? 'Anggota',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 3),
            Text(
              user['email']?.toString() ?? '',
              style: const TextStyle(color: AppTheme.muted, fontSize: 12),
            ),
            const SizedBox(height: 9),
            Row(
              children: [
                Expanded(
                  child: DropdownButton<String>(
                    value: role,
                    isExpanded: true,
                    underline: const SizedBox.shrink(),
                    items: const [
                      DropdownMenuItem(value: 'member', child: Text('Anggota')),
                      DropdownMenuItem(
                        value: 'moderator',
                        child: Text('Moderator'),
                      ),
                      DropdownMenuItem(value: 'admin', child: Text('Admin')),
                    ],
                    onChanged: isCurrentUser || !isActive
                        ? null
                        : (value) {
                            if (value != null && value != role) {
                              onRoleChanged(value);
                            }
                          },
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  isActive ? 'Aktif' : 'Nonaktif',
                  style: TextStyle(
                    fontSize: 12,
                    color: isActive ? AppTheme.forest : AppTheme.muted,
                  ),
                ),
                Switch.adaptive(
                  value: isActive,
                  onChanged: isCurrentUser ? null : onStatusChanged,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
