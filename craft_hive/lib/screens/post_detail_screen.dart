import 'package:flutter/material.dart';

import '../services/api_client.dart';
import '../theme/app_theme.dart';
import '../utils/json_helpers.dart';

class PostDetailScreen extends StatefulWidget {
  const PostDetailScreen({required this.api, required this.postId, super.key});

  final CraftHiveApi api;
  final int postId;

  @override
  State<PostDetailScreen> createState() => _PostDetailScreenState();
}

class _PostDetailScreenState extends State<PostDetailScreen> {
  final _commentController = TextEditingController();
  Map<String, dynamic>? _post;
  List<Map<String, dynamic>> _comments = [];
  bool _loading = true;
  bool _sendingComment = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final values = await Future.wait([
        widget.api.post(widget.postId),
        widget.api.comments(widget.postId),
      ]);
      if (mounted) {
        setState(() {
          _post = jsonMap(values.first['data']);
          _comments = jsonList(values.last['data']);
        });
      }
    } on ApiException catch (error) {
      if (mounted) {
        setState(() => _error = error.message);
      }
    } on Object {
      if (mounted) {
        setState(() => _error = 'Postingan tidak dapat dimuat.');
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _sendComment() async {
    final text = _commentController.text.trim();
    if (text.isEmpty || _sendingComment) {
      return;
    }
    setState(() => _sendingComment = true);
    try {
      await widget.api.comment(widget.postId, text);
      _commentController.clear();
      await _load();
    } on ApiException catch (error) {
      _message(error.message);
    } on Object {
      _message('Komentar tidak dapat dikirim.');
    } finally {
      if (mounted) {
        setState(() => _sendingComment = false);
      }
    }
  }

  Future<void> _reportPost() async {
    final reason = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Laporkan postingan',
                style: Theme.of(context).textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              for (final item in const {
                'spam': 'Spam atau promosi',
                'harassment': 'Perundungan atau pelecehan',
                'misinformation': 'Informasi menyesatkan',
                'inappropriate': 'Konten tidak pantas',
                'other': 'Alasan lainnya',
              }.entries)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(item.value),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.pop(context, item.key),
                ),
            ],
          ),
        ),
      ),
    );
    if (reason == null) {
      return;
    }
    try {
      await widget.api.reportPost(widget.postId, reason);
      _message('Laporan terkirim. Terima kasih membantu menjaga komunitas.');
    } on ApiException catch (error) {
      _message(error.message);
    } on Object {
      _message('Laporan tidak dapat dikirim.');
    }
  }

  void _message(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Cerita komunitas'),
        actions: [
          IconButton(
            tooltip: 'Laporkan',
            onPressed: _reportPost,
            icon: const Icon(Icons.flag_outlined),
          ),
        ],
      ),
      body: _loading && _post == null
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(_error!, textAlign: TextAlign.center),
              ),
            )
          : _post == null
          ? const SizedBox.shrink()
          : Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
                    children: [
                      _PostBody(post: _post!),
                      const SizedBox(height: 25),
                      Text(
                        'Percakapan · ${_comments.length}',
                        style: Theme.of(context).textTheme.titleLarge
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 12),
                      if (_comments.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 18),
                          child: Text(
                            'Belum ada komentar. Mulai percakapan yang baik.',
                            style: TextStyle(color: AppTheme.muted),
                          ),
                        ),
                      for (final comment in _comments)
                        _CommentTile(comment: comment),
                    ],
                  ),
                ),
                SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _commentController,
                            minLines: 1,
                            maxLines: 4,
                            decoration: const InputDecoration(
                              hintText: 'Tulis komentar...',
                              contentPadding: EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 13,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton.filled(
                          tooltip: 'Kirim komentar',
                          onPressed: _sendingComment ? null : _sendComment,
                          icon: _sendingComment
                              ? const SizedBox.square(
                                  dimension: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.send_rounded),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

class _PostBody extends StatelessWidget {
  const _PostBody({required this.post});

  final Map<String, dynamic> post;

  @override
  Widget build(BuildContext context) {
    final author = jsonMap(post['author']);
    final category = jsonMap(post['category']);
    final imageUrl = post['image_url']?.toString();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const CircleAvatar(
              backgroundColor: Color(0xFFE7EFEA),
              child: Icon(Icons.person_rounded, color: AppTheme.forest),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    author['name']?.toString() ?? 'Anggota CraftHive',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  Text(
                    _dateLabel(post['created_at']),
                    style: const TextStyle(color: AppTheme.muted, fontSize: 12),
                  ),
                ],
              ),
            ),
            if (category['name'] != null)
              Chip(
                label: Text(category['name'].toString()),
                visualDensity: VisualDensity.compact,
              ),
          ],
        ),
        const SizedBox(height: 20),
        Text(
          post['title']?.toString() ?? '',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w800,
            color: AppTheme.ink,
            height: 1.2,
          ),
        ),
        if (post['topic'] != null) ...[
          const SizedBox(height: 9),
          Text(
            '#${post['topic']}',
            style: const TextStyle(
              color: AppTheme.forest,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
        if (imageUrl != null && imageUrl.isNotEmpty) ...[
          const SizedBox(height: 18),
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Image.network(
              imageUrl,
              width: double.infinity,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => const SizedBox(),
            ),
          ),
        ],
        const SizedBox(height: 17),
        Text(
          post['body']?.toString() ?? '',
          style: const TextStyle(color: AppTheme.ink, height: 1.65),
        ),
        const SizedBox(height: 15),
        Row(
          children: [
            const Icon(
              Icons.favorite_border_rounded,
              size: 19,
              color: AppTheme.forest,
            ),
            const SizedBox(width: 6),
            Text('${post['likes_count'] ?? 0} suka'),
          ],
        ),
      ],
    );
  }

  String _dateLabel(dynamic value) {
    final date = DateTime.tryParse(value?.toString() ?? '');
    if (date == null) {
      return '';
    }
    return '${date.day}/${date.month}/${date.year}';
  }
}

class _CommentTile extends StatelessWidget {
  const _CommentTile({required this.comment});

  final Map<String, dynamic> comment;

  @override
  Widget build(BuildContext context) {
    final author = jsonMap(comment['author']);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const CircleAvatar(
                radius: 16,
                backgroundColor: Color(0xFFE7EFEA),
                child: Icon(
                  Icons.person_rounded,
                  color: AppTheme.forest,
                  size: 18,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      author['name']?.toString() ?? 'Anggota',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      comment['body']?.toString() ?? '',
                      style: const TextStyle(height: 1.45),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
