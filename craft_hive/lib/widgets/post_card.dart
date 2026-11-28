import 'package:flutter/material.dart';

import '../services/api_client.dart';
import '../theme/app_theme.dart';
import '../utils/json_helpers.dart';

class PostCard extends StatefulWidget {
  const PostCard({
    required this.api,
    required this.post,
    required this.onOpen,
    super.key,
  });

  final CraftHiveApi api;
  final Map<String, dynamic> post;
  final VoidCallback onOpen;

  @override
  State<PostCard> createState() => _PostCardState();
}

class _PostCardState extends State<PostCard> {
  late bool _liked;
  late int _likesCount;
  bool _savingLike = false;

  @override
  void initState() {
    super.initState();
    _liked = widget.post['liked_by_user'] == true;
    _likesCount = int.tryParse('${widget.post['likes_count'] ?? 0}') ?? 0;
  }

  @override
  void didUpdateWidget(covariant PostCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.post['id'] != widget.post['id']) {
      _liked = widget.post['liked_by_user'] == true;
      _likesCount = int.tryParse('${widget.post['likes_count'] ?? 0}') ?? 0;
    }
  }

  Future<void> _toggleLike() async {
    if (_savingLike) {
      return;
    }
    setState(() => _savingLike = true);
    try {
      final response = _liked
          ? await widget.api.unlike(widget.post['id'] as int)
          : await widget.api.like(widget.post['id'] as int);
      if (mounted) {
        setState(() {
          _liked = response['liked'] == true;
          _likesCount = int.tryParse('${response['likes_count'] ?? 0}') ?? 0;
        });
      }
    } on ApiException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.message)));
      }
    } finally {
      if (mounted) {
        setState(() => _savingLike = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final author = jsonMap(widget.post['author']);
    final category = jsonMap(widget.post['category']);
    final imageUrl = widget.post['image_url']?.toString();

    return Card(
      child: InkWell(
        onTap: widget.onOpen,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.all(17),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 17,
                    backgroundColor: AppTheme.forest.withValues(alpha: 0.12),
                    child: Text(
                      _initial(author['name']?.toString()),
                      style: const TextStyle(
                        color: AppTheme.forest,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      author['name']?.toString() ?? 'Anggota CraftHive',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppTheme.ink,
                      ),
                    ),
                  ),
                  if (category['name'] != null)
                    _Tag(label: category['name'].toString()),
                ],
              ),
              const SizedBox(height: 15),
              Text(
                widget.post['title']?.toString() ?? '',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: AppTheme.ink,
                  fontWeight: FontWeight.w800,
                  height: 1.2,
                ),
              ),
              if (widget.post['topic'] != null) ...[
                const SizedBox(height: 8),
                Text(
                  '#${widget.post['topic']}',
                  style: const TextStyle(
                    color: AppTheme.forest,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              const SizedBox(height: 9),
              Text(
                widget.post['body']?.toString() ?? '',
                maxLines: 4,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(height: 1.5, color: AppTheme.muted),
              ),
              if (imageUrl != null && imageUrl.isNotEmpty) ...[
                const SizedBox(height: 14),
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Image.network(
                    imageUrl,
                    height: 210,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) =>
                        const SizedBox.shrink(),
                  ),
                ),
              ],
              const SizedBox(height: 15),
              Row(
                children: [
                  _ActionButton(
                    icon: _liked
                        ? Icons.favorite_rounded
                        : Icons.favorite_border_rounded,
                    label: displayCount(_likesCount),
                    color: _liked ? Colors.redAccent : AppTheme.muted,
                    onTap: _toggleLike,
                    busy: _savingLike,
                  ),
                  const SizedBox(width: 18),
                  _ActionButton(
                    icon: Icons.mode_comment_outlined,
                    label: displayCount(widget.post['comments_count']),
                    onTap: widget.onOpen,
                  ),
                  const Spacer(),
                  const Icon(
                    Icons.arrow_outward_rounded,
                    size: 18,
                    color: AppTheme.muted,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _initial(String? name) {
    if (name == null || name.trim().isEmpty) {
      return 'C';
    }
    return name.trim().substring(0, 1).toUpperCase();
  }
}

class _Tag extends StatelessWidget {
  const _Tag({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppTheme.canvas,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 11,
          color: AppTheme.muted,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.color = AppTheme.muted,
    this.busy = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color color;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            if (busy)
              const SizedBox.square(
                dimension: 17,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            else
              Icon(icon, size: 19, color: color),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
