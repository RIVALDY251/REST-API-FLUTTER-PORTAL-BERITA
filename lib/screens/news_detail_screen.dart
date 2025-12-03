import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:share_plus/share_plus.dart';
import '../models/news.dart';
import '../models/comment.dart';
import '../models/user.dart';
import '../services/api_service.dart';
import '../widgets/comment_item.dart';
import '../widgets/custom_text_field.dart';
import '../widgets/custom_button.dart';
import '../utils/constants.dart';
import '../services/auth_service.dart';
import '../services/bookmark_service.dart';
import '../services/notification_service.dart';
import '../services/like_service.dart';
import '../services/history_service.dart';
import '../services/report_service.dart';
import '../widgets/news_card.dart';

class NewsDetailScreen extends StatefulWidget {
  final String newsId;

  const NewsDetailScreen({super.key, required this.newsId});

  @override
  State<NewsDetailScreen> createState() => _NewsDetailScreenState();
}

class _NewsDetailScreenState extends State<NewsDetailScreen> {
  News? _news;
  List<Comment> _comments = [];
  final _commentController = TextEditingController();
  final Map<String, TextEditingController> _editControllers = {};
  bool _isLoading = true;
  bool _isAddingComment = false;
  bool _isBookmarked = false;
  bool _isLiked = false;
  List<News> _relatedNews = [];

  @override
  void initState() {
    super.initState();
    _loadNewsDetail();
    _loadComments();
    _checkBookmark();
    _checkLike();
  }

  @override
  void dispose() {
    _commentController.dispose();
    for (var controller in _editControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _checkBookmark() async {
    final bookmarked = await BookmarkService.isBookmarked(widget.newsId);
    if (mounted) {
      setState(() {
        _isBookmarked = bookmarked;
      });
    }
  }

  Future<void> _checkLike() async {
    final liked = await LikeService.isNewsLiked(widget.newsId);
    if (mounted) {
      setState(() {
        _isLiked = liked;
      });
    }
  }

  Future<void> _toggleLike() async {
    if (_news == null) return;

    await LikeService.toggleNewsLike(widget.newsId);
    await ApiService.toggleNewsLike(widget.newsId);

    _checkLike();

    if (mounted) {
      setState(() {
        if (_isLiked) {
          _news = _news!.copyWith(likes: _news!.likes - 1);
        } else {
          _news = _news!.copyWith(likes: _news!.likes + 1);
        }
      });
    }
  }

  Future<void> _toggleBookmark() async {
    if (_news == null) return;

    if (_isBookmarked) {
      await BookmarkService.removeBookmark(widget.newsId);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Bookmark dihapus')));
      }
    } else {
      await BookmarkService.addBookmark(_news!);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Ditambahkan ke bookmark')),
        );
      }
    }
    _checkBookmark();
  }

  Future<void> _shareNews() async {
    if (_news == null) return;

    await Share.share(
      '${_news!.title}\n\n${_news!.shortContent}\n\nBaca selengkapnya di Portal Berita',
      subject: _news!.title,
    );
  }

  Future<void> _reportContent() async {
    if (_news == null) return;

    final reason = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Laporkan Konten'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Pilih alasan pelaporan:'),
            const SizedBox(height: 16),
            ListTile(
              title: const Text('Spam'),
              onTap: () => Navigator.pop(context, 'Spam'),
            ),
            ListTile(
              title: const Text('Konten Tidak Pantas'),
              onTap: () => Navigator.pop(context, 'Konten Tidak Pantas'),
            ),
            ListTile(
              title: const Text('Informasi Palsu'),
              onTap: () => Navigator.pop(context, 'Informasi Palsu'),
            ),
            ListTile(
              title: const Text('Pelanggaran Hak Cipta'),
              onTap: () => Navigator.pop(context, 'Pelanggaran Hak Cipta'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
        ],
      ),
    );

    if (reason != null) {
      final description = await showDialog<String>(
        // ignore: use_build_context_synchronously
        context: context,
        builder: (context) {
          final controller = TextEditingController();
          return AlertDialog(
            title: const Text('Deskripsi (Opsional)'),
            content: TextField(
              controller: controller,
              decoration: const InputDecoration(
                hintText: 'Tambahkan detail tambahan...',
                border: OutlineInputBorder(),
              ),
              maxLines: 3,
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Lewati'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, controller.text),
                child: const Text('Kirim'),
              ),
            ],
          );
        },
      );

      try {
        await ApiService.submitReport(
          type: 'news',
          targetId: _news!.id,
          reason: reason,
          description: description,
        );

        // Also save locally
        await ReportService.submitReport(
          type: 'news',
          targetId: _news!.id,
          reason: reason,
          description: description,
        );

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Terima kasih, laporan Anda telah diterima'),
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('Error: $e')));
        }
      }
    }
  }

  Future<void> _loadNewsDetail() async {
    setState(() => _isLoading = true);
    try {
      final news = await ApiService.getNewsById(widget.newsId);
      if (mounted) {
        setState(() {
          _news = news;
          _isLoading = false;
        });
        // Add to reading history
        await HistoryService.addToHistory(news);
        // Load related news
        _loadRelatedNews();
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        _showError('Error: $e');
      }
    }
  }

  Future<void> _loadRelatedNews() async {
    if (_news == null) return;
    try {
      final related = await ApiService.getRelatedNews(
        widget.newsId,
        _news!.category,
        limit: 5,
      );
      if (mounted) {
        setState(() {
          _relatedNews = related;
        });
      }
    } catch (e) {
      // Handle error silently
    }
  }

  Future<void> _loadComments() async {
    try {
      final comments = await ApiService.getComments(widget.newsId);
      if (mounted) {
        setState(() {
          _comments = comments;
        });
      }
    } catch (e) {
      // Handle error
    }
  }

  Future<void> _addComment({String? parentId}) async {
    if (_commentController.text.trim().isEmpty) return;

    final user = await AuthService.getCurrentUser();
    if (user == null) {
      // ignore: use_build_context_synchronously
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Silakan login untuk menambahkan komentar'),
        ),
      );
      return;
    }

    setState(() => _isAddingComment = true);

    try {
      await ApiService.addComment(
        widget.newsId,
        _commentController.text.trim(),
        parentId: parentId,
      );
      _commentController.clear();
      // Don't reload comments immediately since it's pending approval
      // _loadComments();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Komentar Anda telah ditambahkan dan menunggu persetujuan admin',
            ),
            duration: Duration(seconds: 3),
          ),
        );
      }
      // Show notification
      await NotificationService.showNotification(
        title: 'Komentar Baru',
        body: 'Komentar Anda telah ditambahkan dan menunggu persetujuan',
      );
    } catch (e) {
      if (mounted) {
        _showError('Error: $e');
      }
    } finally {
      if (mounted) {
        setState(() => _isAddingComment = false);
      }
    }
  }

  Future<void> _toggleCommentLike(Comment comment) async {
    await LikeService.toggleCommentLike(comment.id);
    await ApiService.toggleCommentLike(comment.id);
    _loadComments();
  }

  Future<void> _editComment(Comment comment) async {
    final controller =
        _editControllers[comment.id] ??
        TextEditingController(text: comment.content);
    if (!_editControllers.containsKey(comment.id)) {
      _editControllers[comment.id] = controller;
    }

    final newContent = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit Komentar'),
        content: TextField(
          controller: controller,
          maxLines: 3,
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );

    if (newContent != null && newContent.trim().isNotEmpty) {
      try {
        await ApiService.updateComment(comment.id, newContent.trim());
        _loadComments();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Komentar berhasil diedit')),
          );
        }
      } catch (e) {
        if (mounted) {
          _showError('Error: $e');
        }
      }
    }
  }

  Future<void> _deleteComment(Comment comment) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus Komentar'),
        content: const Text('Apakah Anda yakin ingin menghapus komentar ini?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        await ApiService.deleteComment(comment.id);
        _loadComments();
        if (_news != null && mounted) {
          setState(() {
            _news = _news!.copyWith(commentCount: _news!.commentCount - 1);
          });
        }
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Komentar berhasil dihapus')),
          );
        }
      } catch (e) {
        if (mounted) {
          _showError('Error: $e');
        }
      }
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _openChannelLink() async {
    if (_news?.channelLink != null) {
      final uri = Uri.parse(_news!.channelLink!);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _news == null
          ? const Center(child: Text('Berita tidak ditemukan'))
          : CustomScrollView(
              slivers: [
                // App Bar dengan Image
                SliverAppBar(
                  expandedHeight: 300,
                  pinned: true,
                  flexibleSpace: FlexibleSpaceBar(
                    background: CachedNetworkImage(
                      imageUrl: _news!.imageUrl ?? Constants.defaultNewsImage,
                      fit: BoxFit.cover,
                      placeholder: (context, url) => Container(
                        color: Colors.grey[300],
                        child: const Center(child: CircularProgressIndicator()),
                      ),
                      errorWidget: (context, url, error) => Container(
                        color: Colors.grey[300],
                        child: const Icon(Icons.error, size: 50),
                      ),
                    ),
                  ),
                  actions: [
                    IconButton(
                      icon: Icon(
                        _isBookmarked ? Icons.bookmark : Icons.bookmark_border,
                      ),
                      onPressed: _toggleBookmark,
                      tooltip: _isBookmarked
                          ? 'Hapus Bookmark'
                          : 'Tambah Bookmark',
                    ),
                    IconButton(
                      icon: const Icon(Icons.share),
                      onPressed: _shareNews,
                      tooltip: 'Bagikan',
                    ),
                    IconButton(
                      icon: const Icon(Icons.flag_outlined),
                      onPressed: _reportContent,
                      tooltip: 'Laporkan',
                    ),
                  ],
                ),

                // Content
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Category Badge
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            // ignore: deprecated_member_use
                            color: Theme.of(
                              context,
                              // ignore: deprecated_member_use
                            ).primaryColor.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            _news!.category,
                            style: TextStyle(
                              color: Theme.of(context).primaryColor,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),

                        const SizedBox(height: 16),

                        // Title
                        Text(
                          _news!.title,
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            height: 1.3,
                          ),
                        ),

                        const SizedBox(height: 16),

                        // Meta Info
                        Wrap(
                          spacing: 20,
                          runSpacing: 8,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.person_outline,
                                  size: 18,
                                  color: Colors.grey[600],
                                ),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    _news!.authorName,
                                    style: TextStyle(color: Colors.grey[600]),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.schedule,
                                  size: 18,
                                  color: Colors.grey[600],
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  DateFormat(
                                    'dd MMMM yyyy, HH:mm',
                                  ).format(_news!.createdAt),
                                  style: TextStyle(color: Colors.grey[600]),
                                ),
                              ],
                            ),
                          ],
                        ),

                        const SizedBox(height: 8),

                        Wrap(
                          spacing: 20,
                          runSpacing: 8,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.visibility,
                                  size: 18,
                                  color: Colors.grey[600],
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  '${_news!.views} views',
                                  style: TextStyle(color: Colors.grey[600]),
                                ),
                              ],
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.comment,
                                  size: 18,
                                  color: Colors.grey[600],
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  '${_news!.commentCount} comments',
                                  style: TextStyle(color: Colors.grey[600]),
                                ),
                              ],
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.favorite,
                                  size: 18,
                                  color: _isLiked
                                      ? Colors.red
                                      : Colors.grey[600],
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  '${_news!.likes} likes',
                                  style: TextStyle(color: Colors.grey[600]),
                                ),
                              ],
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.access_time,
                                  size: 18,
                                  color: Colors.grey[600],
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  '${_news!.readingTimeMinutes} min',
                                  style: TextStyle(color: Colors.grey[600]),
                                ),
                              ],
                            ),
                          ],
                        ),

                        const SizedBox(height: 16),

                        // Like Button
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: _toggleLike,
                                icon: Icon(
                                  _isLiked
                                      ? Icons.favorite
                                      : Icons.favorite_border,
                                  color: _isLiked ? Colors.red : null,
                                ),
                                label: Text(
                                  _isLiked ? 'Disukai' : 'Suka',
                                  style: TextStyle(
                                    color: _isLiked ? Colors.red : null,
                                  ),
                                ),
                                style: OutlinedButton.styleFrom(
                                  side: BorderSide(
                                    color: _isLiked
                                        ? Colors.red
                                        : Colors.grey[300]!,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),

                        // Channel Link
                        if (_news!.channelLink != null) ...[
                          const SizedBox(height: 16),
                          InkWell(
                            onTap: _openChannelLink,
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.red[50],
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: Colors.red[200]!),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.play_circle_outline,
                                    color: Colors.red[700],
                                  ),
                                  const SizedBox(width: 12),
                                  const Expanded(
                                    child: Text(
                                      'Tonton di Channel',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w600,
                                        color: Colors.red,
                                      ),
                                    ),
                                  ),
                                  Icon(
                                    Icons.arrow_forward_ios,
                                    size: 16,
                                    color: Colors.red[700],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],

                        const SizedBox(height: 24),

                        // Content
                        Text(
                          _news!.content,
                          style: const TextStyle(fontSize: 16, height: 1.8),
                        ),

                        const SizedBox(height: 32),

                        // Comments Section
                        const Divider(),
                        const SizedBox(height: 16),

                        const Text(
                          'Komentar',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),

                        const SizedBox(height: 16),

                        // Add Comment
                        CustomTextField(
                          label: 'Tambah Komentar',
                          hint: 'Tulis komentar Anda...',
                          controller: _commentController,
                          maxLines: 3,
                        ),

                        const SizedBox(height: 12),

                        CustomButton(
                          text: 'Kirim Komentar',
                          onPressed: _addComment,
                          isLoading: _isAddingComment,
                        ),

                        const SizedBox(height: 24),

                        // Comments List
                        if (_comments.isEmpty)
                          Padding(
                            padding: const EdgeInsets.all(32),
                            child: Center(
                              child: Column(
                                children: [
                                  Icon(
                                    Icons.comment_outlined,
                                    size: 48,
                                    color: Colors.grey[400],
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    'Belum ada komentar',
                                    style: TextStyle(color: Colors.grey[600]),
                                  ),
                                ],
                              ),
                            ),
                          )
                        else
                          ..._comments.map(
                            (comment) => FutureBuilder(
                              future: Future.wait([
                                AuthService.getCurrentUser(),
                                LikeService.isCommentLiked(comment.id),
                              ]),
                              builder: (context, snapshot) {
                                if (!snapshot.hasData) {
                                  return const SizedBox.shrink();
                                }
                                final results = snapshot.data as List;
                                final user = results[0] as User?;
                                final isLiked = results[1] as bool;
                                final canEdit = user?.id == comment.userId;

                                return CommentItem(
                                  comment: comment,
                                  canEdit: canEdit,
                                  isLiked: isLiked,
                                  onEdit: () => _editComment(comment),
                                  onDelete: () => _deleteComment(comment),
                                  onLike: () => _toggleCommentLike(comment),
                                  onReply: () =>
                                      _addComment(parentId: comment.id),
                                );
                              },
                            ),
                          ),

                        // Related News Section
                        if (_relatedNews.isNotEmpty) ...[
                          const SizedBox(height: 32),
                          const Divider(),
                          const SizedBox(height: 16),
                          const Text(
                            'Berita Terkait',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 16),
                          ..._relatedNews.map(
                            (news) => NewsCard(
                              news: news,
                              onTap: () {
                                Navigator.pushReplacement(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        NewsDetailScreen(newsId: news.id),
                                  ),
                                );
                              },
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}
