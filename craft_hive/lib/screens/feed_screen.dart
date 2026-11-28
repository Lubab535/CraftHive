import 'package:flutter/material.dart';

import '../services/api_client.dart';
import '../theme/app_theme.dart';
import '../utils/json_helpers.dart';
import '../widgets/post_card.dart';
import 'home_screen.dart';
import 'post_detail_screen.dart';

class FeedScreen extends StatefulWidget {
  const FeedScreen({required this.api, required this.onCreatePost, super.key});

  final CraftHiveApi api;
  final VoidCallback onCreatePost;

  @override
  State<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends State<FeedScreen> {
  final _searchController = TextEditingController();
  List<Map<String, dynamic>> _posts = [];
  List<Map<String, dynamic>> _categories = [];
  int? _categoryId;
  String _sort = 'trending';
  String? _topic;
  String? _author;
  int? _minLikes;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadCategories();
    _loadPosts();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadCategories() async {
    try {
      final response = await widget.api.categories();
      if (mounted) {
        setState(() => _categories = jsonList(response['data']));
      }
    } on Object {
      // The feed remains usable if category loading fails.
    }
  }

  Future<void> _loadPosts() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final response = await widget.api.posts(
        search: _searchController.text,
        categoryId: _categoryId,
        topic: _topic,
        author: _author,
        minLikes: _minLikes,
        sort: _sort,
      );
      if (mounted) {
        setState(() => _posts = jsonList(response['data']));
      }
    } on ApiException catch (error) {
      if (mounted) {
        setState(() => _error = error.message);
      }
    } on Object {
      if (mounted) {
        setState(
          () => _error = 'Tidak dapat memuat feed. Periksa koneksi API.',
        );
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _openFilters() async {
    final result = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => _FilterSheet(
        topic: _topic ?? '',
        author: _author ?? '',
        minLikes: _minLikes,
      ),
    );
    if (result == null || !mounted) {
      return;
    }
    setState(() {
      _topic = (result['topic'] as String).trim().isEmpty
          ? null
          : (result['topic'] as String).trim();
      _author = (result['author'] as String).trim().isEmpty
          ? null
          : (result['author'] as String).trim();
      _minLikes = result['min_likes'] as int?;
    });
    await _loadPosts();
  }

  void _openPost(Map<String, dynamic> post) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            PostDetailScreen(api: widget.api, postId: post['id'] as int),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _loadPosts,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
        children: [
          ScreenHeading(
            eyebrow: 'Sarang ide dan cerita',
            title: 'Temukan inspirasi.',
            trailing: IconButton.filledTonal(
              tooltip: 'Filter',
              onPressed: _openFilters,
              icon: const Icon(Icons.tune_rounded),
            ),
          ),
          const SizedBox(height: 18),
          TextField(
            controller: _searchController,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _loadPosts(),
            decoration: InputDecoration(
              hintText: 'Cari cerita, topik, atau kreator',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: IconButton(
                tooltip: 'Cari',
                onPressed: _loadPosts,
                icon: const Icon(Icons.arrow_forward_rounded),
              ),
            ),
          ),
          const SizedBox(height: 17),
          SizedBox(
            height: 39,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                _CategoryChip(
                  label: 'Semua',
                  selected: _categoryId == null,
                  onTap: () {
                    setState(() => _categoryId = null);
                    _loadPosts();
                  },
                ),
                for (final category in _categories)
                  _CategoryChip(
                    label: category['name'].toString(),
                    selected: _categoryId == category['id'],
                    onTap: () {
                      setState(() => _categoryId = category['id'] as int);
                      _loadPosts();
                    },
                  ),
              ],
            ),
          ),
          const SizedBox(height: 19),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(
                value: 'trending',
                label: Text('Trending'),
                icon: Icon(Icons.local_fire_department_outlined),
              ),
              ButtonSegment(
                value: 'newest',
                label: Text('Terbaru'),
                icon: Icon(Icons.schedule_rounded),
              ),
            ],
            selected: {_sort},
            onSelectionChanged: (selection) {
              setState(() => _sort = selection.first);
              _loadPosts();
            },
            showSelectedIcon: false,
          ),
          const SizedBox(height: 17),
          if (_loading && _posts.isEmpty)
            const Padding(
              padding: EdgeInsets.all(40),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_error != null)
            _ErrorPanel(message: _error!, onRetry: _loadPosts)
          else if (_posts.isEmpty)
            _EmptyFeed(onCreatePost: widget.onCreatePost)
          else ...[
            for (final post in _posts) ...[
              PostCard(
                api: widget.api,
                post: post,
                onOpen: () => _openPost(post),
              ),
              const SizedBox(height: 13),
            ],
            if (_loading)
              const Padding(
                padding: EdgeInsets.all(16),
                child: Center(child: CircularProgressIndicator()),
              ),
          ],
        ],
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onTap(),
        selectedColor: AppTheme.forest.withValues(alpha: 0.13),
        labelStyle: TextStyle(
          color: selected ? AppTheme.forest : AppTheme.muted,
          fontWeight: FontWeight.w600,
        ),
        side: BorderSide(
          color: selected
              ? AppTheme.forest.withValues(alpha: 0.25)
              : AppTheme.border,
        ),
      ),
    );
  }
}

class _EmptyFeed extends StatelessWidget {
  const _EmptyFeed({required this.onCreatePost});

  final VoidCallback onCreatePost;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 45),
      child: Column(
        children: [
          const Icon(Icons.forum_outlined, size: 44, color: AppTheme.forest),
          const SizedBox(height: 12),
          const Text(
            'Belum ada cerita di sini.',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17),
          ),
          const SizedBox(height: 6),
          const Text(
            'Jadilah yang pertama berbagi inspirasi.',
            style: TextStyle(color: AppTheme.muted),
          ),
          const SizedBox(height: 17),
          FilledButton.tonal(
            onPressed: onCreatePost,
            child: const Text('Tulis postingan'),
          ),
        ],
      ),
    );
  }
}

class _ErrorPanel extends StatelessWidget {
  const _ErrorPanel({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          children: [
            const Icon(Icons.wifi_off_rounded, color: AppTheme.muted, size: 34),
            const SizedBox(height: 10),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            TextButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Coba lagi'),
            ),
          ],
        ),
      ),
    );
  }
}

class _FilterSheet extends StatefulWidget {
  const _FilterSheet({
    required this.topic,
    required this.author,
    required this.minLikes,
  });

  final String topic;
  final String author;
  final int? minLikes;

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late final _topicController = TextEditingController(text: widget.topic);
  late final _authorController = TextEditingController(text: widget.author);
  late final _likesController = TextEditingController(
    text: widget.minLikes?.toString() ?? '',
  );

  @override
  void dispose() {
    _topicController.dispose();
    _authorController.dispose();
    _likesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          8,
          20,
          MediaQuery.viewInsetsOf(context).bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Filter postingan',
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 17),
            TextField(
              controller: _topicController,
              decoration: const InputDecoration(
                labelText: 'Topik',
                prefixIcon: Icon(Icons.tag_rounded),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _authorController,
              decoration: const InputDecoration(
                labelText: 'Nama kreator',
                prefixIcon: Icon(Icons.person_search_outlined),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _likesController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Minimal jumlah suka',
                prefixIcon: Icon(Icons.favorite_border_rounded),
              ),
            ),
            const SizedBox(height: 17),
            FilledButton(
              onPressed: () {
                Navigator.pop(context, {
                  'topic': _topicController.text,
                  'author': _authorController.text,
                  'min_likes': int.tryParse(_likesController.text),
                });
              },
              child: const Text('Terapkan filter'),
            ),
            Center(
              child: TextButton(
                onPressed: () => Navigator.pop(context, {
                  'topic': '',
                  'author': '',
                  'min_likes': null,
                }),
                child: const Text('Hapus filter'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
