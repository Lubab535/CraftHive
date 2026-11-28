import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../services/api_client.dart';
import '../theme/app_theme.dart';
import '../utils/json_helpers.dart';

class CreatePostScreen extends StatefulWidget {
  const CreatePostScreen({required this.api, super.key});

  final CraftHiveApi api;

  @override
  State<CreatePostScreen> createState() => _CreatePostScreenState();
}

class _CreatePostScreenState extends State<CreatePostScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _bodyController = TextEditingController();
  final _topicController = TextEditingController();
  final _picker = ImagePicker();
  List<Map<String, dynamic>> _categories = [];
  int? _categoryId;
  XFile? _image;
  bool _loadingCategories = true;
  bool _submitting = false;
  String? _categoryError;

  @override
  void initState() {
    super.initState();
    _loadCategories();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _bodyController.dispose();
    _topicController.dispose();
    super.dispose();
  }

  Future<void> _loadCategories() async {
    try {
      final response = await widget.api.categories();
      if (mounted) {
        setState(() => _categories = jsonList(response['data']));
      }
    } on ApiException catch (error) {
      if (mounted) {
        setState(() => _categoryError = error.message);
      }
    } finally {
      if (mounted) {
        setState(() => _loadingCategories = false);
      }
    }
  }

  Future<void> _pickImage() async {
    final image = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
      maxWidth: 1800,
    );
    if (image != null && mounted) {
      setState(() => _image = image);
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate() || _submitting) {
      return;
    }
    setState(() => _submitting = true);
    try {
      await widget.api.createPost(
        title: _titleController.text.trim(),
        body: _bodyController.text.trim(),
        topic: _topicController.text.trim(),
        categoryId: _categoryId,
        image: _image,
      );
      if (mounted) {
        Navigator.pop(context, true);
      }
    } on ApiException catch (error) {
      _message(error.message);
    } on Object {
      _message('Postingan tidak dapat dikirim. Coba lagi.');
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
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
      appBar: AppBar(title: const Text('Bagikan cerita')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 10, 18, 28),
            children: [
              Text(
                'Apa yang ingin kamu bagikan?',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: AppTheme.ink,
                ),
              ),
              const SizedBox(height: 7),
              const Text(
                'Sebuah cerita, temuan, atau ide bisa menginspirasi banyak orang.',
                style: TextStyle(color: AppTheme.muted, height: 1.4),
              ),
              const SizedBox(height: 22),
              TextFormField(
                controller: _titleController,
                maxLength: 255,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Judul',
                  hintText: 'Buat judul yang menarik',
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Judul perlu diisi.'
                    : null,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _bodyController,
                minLines: 7,
                maxLines: 14,
                maxLength: 50000,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Ceritakan lebih lanjut',
                  alignLabelWithHint: true,
                  hintText: 'Mulai menulis di sini...',
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Isi cerita perlu diisi.'
                    : null,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _topicController,
                maxLength: 100,
                decoration: const InputDecoration(
                  labelText: 'Topik (opsional)',
                  prefixText: '# ',
                  hintText: 'mis. berkebun',
                ),
              ),
              const SizedBox(height: 8),
              if (_loadingCategories)
                const LinearProgressIndicator()
              else if (_categories.isNotEmpty)
                DropdownButtonFormField<int>(
                  initialValue: _categoryId,
                  decoration: const InputDecoration(
                    labelText: 'Kategori',
                    prefixIcon: Icon(Icons.category_outlined),
                  ),
                  items: [
                    const DropdownMenuItem<int>(
                      value: null,
                      child: Text('Tanpa kategori'),
                    ),
                    for (final category in _categories)
                      DropdownMenuItem<int>(
                        value: category['id'] as int,
                        child: Text(category['name'].toString()),
                      ),
                  ],
                  onChanged: (value) => setState(() => _categoryId = value),
                )
              else if (_categoryError != null)
                Text(
                  'Kategori tidak dapat dimuat: $_categoryError',
                  style: const TextStyle(color: Colors.red),
                ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: _pickImage,
                icon: const Icon(Icons.add_photo_alternate_outlined),
                label: Text(
                  _image == null ? 'Tambahkan gambar' : 'Ganti gambar',
                ),
              ),
              if (_image != null) ...[
                const SizedBox(height: 12),
                FutureBuilder<Uint8List>(
                  future: _image!.readAsBytes(),
                  builder: (context, snapshot) {
                    if (!snapshot.hasData) {
                      return const SizedBox(
                        height: 180,
                        child: Center(child: CircularProgressIndicator()),
                      );
                    }
                    return ClipRRect(
                      borderRadius: BorderRadius.circular(15),
                      child: Image.memory(
                        snapshot.data!,
                        height: 210,
                        fit: BoxFit.cover,
                      ),
                    );
                  },
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: () => setState(() => _image = null),
                    icon: const Icon(Icons.delete_outline_rounded),
                    label: const Text('Hapus gambar'),
                  ),
                ),
              ],
              const SizedBox(height: 18),
              FilledButton(
                onPressed: _submitting ? null : _submit,
                child: _submitting
                    ? const SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text('Terbitkan postingan'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
