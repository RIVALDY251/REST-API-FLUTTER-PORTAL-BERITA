import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import '../widgets/custom_text_field.dart';
import '../widgets/custom_button.dart';
import '../services/submission_service.dart';
import '../services/auth_service.dart';
import '../utils/constants.dart';
import '../utils/validators.dart';

class UserSubmissionScreen extends StatefulWidget {
  const UserSubmissionScreen({super.key});

  @override
  State<UserSubmissionScreen> createState() => _UserSubmissionScreenState();
}

class _UserSubmissionScreenState extends State<UserSubmissionScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _contentController = TextEditingController();
  final ImagePicker _picker = ImagePicker();
  File? _selectedImage;
  String? _selectedCategory;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final picked = await _picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1200,
      imageQuality: 85,
    );

    if (picked != null) {
      setState(() {
        _selectedImage = File(picked.path);
      });
    }
  }

  Future<void> _submitNews() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedCategory == null || _selectedCategory == 'All') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pilih kategori berita')),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final currentUser = await AuthService.getCurrentUser();
      if (currentUser == null) {
        throw Exception('User harus login');
      }

      // Cek apakah user banned/suspended
      if (currentUser.isBanned) {
        throw Exception('Akun Anda telah di-ban. Tidak bisa submit berita.');
      }

      if (currentUser.isSuspended) {
        if (currentUser.suspensionUntil != null &&
            currentUser.suspensionUntil!.isAfter(DateTime.now())) {
          throw Exception(
            'Akun Anda sedang di-suspend hingga ${currentUser.suspensionUntil}',
          );
        }
      }

      String? imageUrl;
      if (_selectedImage != null) {
        // Untuk demo, gunakan default image
        // Di production, upload ke server dan dapatkan URL
        imageUrl = Constants.defaultNewsImage;
      }

      final submission = await SubmissionService.submitNews(
        title: _titleController.text.trim(),
        content: _contentController.text.trim(),
        category: _selectedCategory!,
        imageUrl: imageUrl,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              submission.status == 'approved'
                  ? 'Berita berhasil dipublish langsung!'
                  : 'Berita berhasil dikirim. Menunggu review admin.',
            ),
            backgroundColor: Colors.green,
          ),
        );

        // Reset form
        _titleController.clear();
        _contentController.clear();
        setState(() {
          _selectedImage = null;
          _selectedCategory = null;
        });

        // Kembali ke halaman sebelumnya setelah 2 detik
        Future.delayed(const Duration(seconds: 2), () {
          if (mounted) {
            Navigator.pop(context);
          }
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Submit Berita'),
        automaticallyImplyLeading: false,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Info box
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.blue[50],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.blue[200]!),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info_outline, color: Colors.blue[700]),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Berita yang Anda submit akan direview oleh admin sebelum dipublish.',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.blue[900],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Title
              CustomTextField(
                label: 'Judul Berita',
                hint: 'Masukkan judul berita',
                controller: _titleController,
                validator: (value) =>
                    Validators.validateRequired(value, 'Judul berita'),
              ),
              const SizedBox(height: 20),

              // Content
              CustomTextField(
                label: 'Isi Berita',
                hint: 'Tulis isi berita...',
                controller: _contentController,
                maxLines: 10,
                validator: (value) =>
                    Validators.validateRequired(value, 'Isi berita'),
              ),
              const SizedBox(height: 20),

              // Category
              DropdownButtonFormField<String>(
                decoration: InputDecoration(
                  labelText: 'Kategori',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  filled: true,
                  fillColor: Colors.grey[50],
                ),
                initialValue: _selectedCategory,
                items: Constants.categories
                    .where((cat) => cat != 'All')
                    .map(
                      (category) => DropdownMenuItem(
                        value: category,
                        child: Text(category),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  setState(() {
                    _selectedCategory = value;
                  });
                },
                validator: (value) {
                  if (value == null || value == 'All') {
                    return 'Pilih kategori';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 20),

              // Image
              const Text(
                'Gambar Berita (Opsional)',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              GestureDetector(
                onTap: _pickImage,
                child: Container(
                  height: 200,
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey[300]!),
                    borderRadius: BorderRadius.circular(8),
                    color: Colors.grey[50],
                  ),
                  child: _selectedImage != null
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.file(
                            _selectedImage!,
                            fit: BoxFit.cover,
                            width: double.infinity,
                          ),
                        )
                      : Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.add_photo_alternate_outlined,
                              size: 48,
                              color: Colors.grey[400],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Tap untuk memilih gambar',
                              style: TextStyle(color: Colors.grey[600]),
                            ),
                          ],
                        ),
                ),
              ),
              if (_selectedImage != null) ...[
                const SizedBox(height: 8),
                TextButton.icon(
                  onPressed: () {
                    setState(() {
                      _selectedImage = null;
                    });
                  },
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Hapus gambar'),
                ),
              ],
              const SizedBox(height: 32),

              // Submit Button
              CustomButton(
                text: 'Kirim untuk Review',
                onPressed: _submitNews,
                isLoading: _isSubmitting,
              ),
              const SizedBox(height: 16),

              // Cancel Button
              OutlinedButton(
                onPressed: _isSubmitting
                    ? null
                    : () {
                        Navigator.pop(context);
                      },
                child: const Text('Batal'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

