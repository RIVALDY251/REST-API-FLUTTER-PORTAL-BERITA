import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/user.dart';
import '../models/news.dart';
import '../models/comment.dart';
import '../models/notification.dart';
import '../models/report.dart';
import '../utils/constants.dart';
import '../utils/api_helper.dart';

class ApiService {
  // Auth Methods
  static Future<Map<String, dynamic>> login(
    String email,
    String password,
  ) async {
    try {
      final response = await http.post(
        Uri.parse('${Constants.baseUrl}/auth/login'),
        headers: await ApiHelper.getHeaders(),
        body: json.encode({'email': email, 'password': password}),
      );
      return ApiHelper.handleResponse(response);
    } catch (e) {
      throw Exception(ApiHelper.getErrorMessage(e));
    }
  }

  static Future<Map<String, dynamic>> register(
    String name,
    String email,
    String password,
  ) async {
    try {
      final response = await http.post(
        Uri.parse('${Constants.baseUrl}/auth/register'),
        headers: await ApiHelper.getHeaders(),
        body: json.encode({'name': name, 'email': email, 'password': password}),
      );
      return ApiHelper.handleResponse(response);
    } catch (e) {
      throw Exception(ApiHelper.getErrorMessage(e));
    }
  }

  // News Methods
  static Future<List<News>> getNews({
    String? category,
    int page = 1,
    int limit = 10,
  }) async {
    try {
      String url =
          '${Constants.baseUrl}/news?page=$page&limit=$limit&status=published';
      if (category != null && category != 'All') {
        url += '&category=$category';
      }

      final response = await http.get(
        Uri.parse(url),
        headers: await ApiHelper.getHeaders(),
      );

      final data = await ApiHelper.handleResponse(response);
      final List<dynamic> newsList = data['data'] ?? data;
      return newsList.map((json) => News.fromJson(json)).toList();
    } catch (e) {
      // Untuk demo, return mock data dengan pagination - HANYA PUBLISHED
      final allNews = _getMockNews()
          .where((news) => news.status == 'published')
          .toList();
      if (category != null && category != 'All') {
        allNews.removeWhere((news) => news.category != category);
      }
      final start = (page - 1) * limit;
      final end = start + limit;
      if (start >= allNews.length) return [];
      return allNews.sublist(
        start,
        end > allNews.length ? allNews.length : end,
      );
    }
  }

  static Future<List<News>> getTrendingNews({int limit = 10}) async {
    try {
      final response = await http.get(
        Uri.parse(
          '${Constants.baseUrl}/news/trending?limit=$limit&status=published',
        ),
        headers: await ApiHelper.getHeaders(),
      );
      final data = await ApiHelper.handleResponse(response);
      final List<dynamic> newsList = data['data'] ?? data;
      return newsList.map((json) => News.fromJson(json)).toList();
    } catch (e) {
      // Mock data - return news dengan views tertinggi - HANYA PUBLISHED
      final allNews = _getMockNews()
          .where((news) => news.status == 'published')
          .toList();
      allNews.sort((a, b) => b.views.compareTo(a.views));
      return allNews.take(limit).toList();
    }
  }

  static Future<List<News>> getFeaturedNews({int limit = 5}) async {
    try {
      final response = await http.get(
        Uri.parse(
          '${Constants.baseUrl}/news/featured?limit=$limit&status=published',
        ),
        headers: await ApiHelper.getHeaders(),
      );
      final data = await ApiHelper.handleResponse(response);
      final List<dynamic> newsList = data['data'] ?? data;
      return newsList.map((json) => News.fromJson(json)).toList();
    } catch (e) {
      // Mock data - return news dengan isFeatured = true - HANYA PUBLISHED
      final allNews = _getMockNews()
          .where((news) => news.status == 'published' && news.isFeatured)
          .toList();
      return allNews.take(limit).toList();
    }
  }

  static Future<List<News>> getRelatedNews(
    String newsId,
    String category, {
    int limit = 5,
  }) async {
    try {
      final response = await http.get(
        Uri.parse(
          '${Constants.baseUrl}/news/$newsId/related?category=$category&limit=$limit&status=published',
        ),
        headers: await ApiHelper.getHeaders(),
      );
      final data = await ApiHelper.handleResponse(response);
      final List<dynamic> newsList = data['data'] ?? data;
      return newsList.map((json) => News.fromJson(json)).toList();
    } catch (e) {
      // Mock data - return news dengan kategori sama - HANYA PUBLISHED
      final allNews = _getMockNews()
          .where(
            (n) =>
                n.id != newsId &&
                n.category == category &&
                n.status == 'published',
          )
          .toList();
      return allNews.take(limit).toList();
    }
  }

  static Future<bool> toggleNewsLike(String newsId) async {
    try {
      final response = await http.post(
        Uri.parse('${Constants.baseUrl}/news/$newsId/like'),
        headers: await ApiHelper.getHeaders(),
      );
      final data = await ApiHelper.handleResponse(response);
      return data['success'] == true;
    } catch (e) {
      // Mock success
      return true;
    }
  }

  static Future<bool> toggleCommentLike(String commentId) async {
    try {
      final response = await http.post(
        Uri.parse('${Constants.baseUrl}/comments/$commentId/like'),
        headers: await ApiHelper.getHeaders(),
      );
      final data = await ApiHelper.handleResponse(response);
      return data['success'] == true;
    } catch (e) {
      // Mock success
      return true;
    }
  }

  static Future<News> getNewsById(String id) async {
    try {
      final response = await http.get(
        Uri.parse('${Constants.baseUrl}/news/$id?status=published'),
        headers: await ApiHelper.getHeaders(),
      );
      final data = await ApiHelper.handleResponse(response);
      return News.fromJson(data['data'] ?? data);
    } catch (e) {
      // Mock data untuk demo - HANYA PUBLISHED
      final news = _getMockNews().firstWhere(
        (news) => news.id == id && news.status == 'published',
        orElse: () => _getMockNews().firstWhere((news) => news.id == id),
      );
      return news;
    }
  }

  static Future<News> createNews({
    required String title,
    required String content,
    required String category,
    String? imageUrl,
    String? channelLink,
    String status = 'published',
  }) async {
    try {
      final response = await http.post(
        Uri.parse('${Constants.baseUrl}/news'),
        headers: await ApiHelper.getHeaders(),
        body: json.encode({
          'title': title,
          'content': content,
          'category': category,
          'image_url': imageUrl,
          'channel_link': channelLink,
          'status': status,
        }),
      );
      final data = await ApiHelper.handleResponse(response);
      return News.fromJson(data['data'] ?? data);
    } catch (e) {
      throw Exception(ApiHelper.getErrorMessage(e));
    }
  }

  // Admin Methods - News Management
  static Future<List<News>> getAllNewsAdmin({
    String? status,
    String? category,
    int page = 1,
    int limit = 20,
  }) async {
    try {
      String url = '${Constants.baseUrl}/admin/news?page=$page&limit=$limit';
      if (status != null) url += '&status=$status';
      if (category != null && category != 'All') url += '&category=$category';

      final response = await http.get(
        Uri.parse(url),
        headers: await ApiHelper.getHeaders(),
      );
      final data = await ApiHelper.handleResponse(response);
      final List<dynamic> newsList = data['data'] ?? data;
      return newsList.map((json) => News.fromJson(json)).toList();
    } catch (e) {
      // Mock data untuk demo
      final allNews = _getMockNews();
      var filtered = allNews;
      if (status != null) {
        filtered = filtered.where((n) => n.status == status).toList();
      }
      if (category != null && category != 'All') {
        filtered = filtered.where((n) => n.category == category).toList();
      }
      final start = (page - 1) * limit;
      final end = start + limit;
      if (start >= filtered.length) return [];
      return filtered.sublist(
        start,
        end > filtered.length ? filtered.length : end,
      );
    }
  }

  static Future<News> updateNews({
    required String newsId,
    String? title,
    String? content,
    String? category,
    String? imageUrl,
    String? channelLink,
    String? status,
    bool? isFeatured,
  }) async {
    try {
      final body = <String, dynamic>{};
      if (title != null) body['title'] = title;
      if (content != null) body['content'] = content;
      if (category != null) body['category'] = category;
      if (imageUrl != null) body['image_url'] = imageUrl;
      if (channelLink != null) body['channel_link'] = channelLink;
      if (status != null) body['status'] = status;
      if (isFeatured != null) body['is_featured'] = isFeatured;

      final response = await http.put(
        Uri.parse('${Constants.baseUrl}/admin/news/$newsId'),
        headers: await ApiHelper.getHeaders(),
        body: json.encode(body),
      );
      final data = await ApiHelper.handleResponse(response);
      return News.fromJson(data['data'] ?? data);
    } catch (e) {
      // Mock success untuk demo
      final news = await getNewsById(newsId);
      return news.copyWith(
        title: title ?? news.title,
        content: content ?? news.content,
        category: category ?? news.category,
        imageUrl: imageUrl ?? news.imageUrl,
        channelLink: channelLink ?? news.channelLink,
        status: status ?? news.status,
        isFeatured: isFeatured ?? news.isFeatured,
      );
    }
  }

  static Future<void> deleteNews(String newsId) async {
    try {
      await http.delete(
        Uri.parse('${Constants.baseUrl}/admin/news/$newsId'),
        headers: await ApiHelper.getHeaders(),
      );
    } catch (e) {
      // Mock success untuk demo
      return;
    }
  }

  // Admin Methods - Comment Management
  static Future<List<Comment>> getAllCommentsAdmin({
    String? status,
    int page = 1,
    int limit = 20,
  }) async {
    try {
      String url =
          '${Constants.baseUrl}/admin/comments?page=$page&limit=$limit';
      if (status != null) url += '&status=$status';

      final response = await http.get(
        Uri.parse(url),
        headers: await ApiHelper.getHeaders(),
      );
      final data = await ApiHelper.handleResponse(response);
      final List<dynamic> commentsList = data['data'] ?? data;
      return commentsList.map((json) => Comment.fromJson(json)).toList();
    } catch (e) {
      // Mock data untuk demo - return empty list
      return [];
    }
  }

  static Future<void> approveComment(String commentId) async {
    try {
      await http.post(
        Uri.parse('${Constants.baseUrl}/admin/comments/$commentId/approve'),
        headers: await ApiHelper.getHeaders(),
      );
    } catch (e) {
      // Mock success untuk demo
      return;
    }
  }

  static Future<void> rejectComment(String commentId) async {
    try {
      await http.post(
        Uri.parse('${Constants.baseUrl}/admin/comments/$commentId/reject'),
        headers: await ApiHelper.getHeaders(),
      );
    } catch (e) {
      // Mock success untuk demo
      return;
    }
  }

  // Admin Methods - Dashboard Stats
  static Future<Map<String, dynamic>> getDashboardStats() async {
    try {
      final response = await http.get(
        Uri.parse('${Constants.baseUrl}/admin/dashboard/stats'),
        headers: await ApiHelper.getHeaders(),
      );
      final data = await ApiHelper.handleResponse(response);
      return data['data'] ?? data;
    } catch (e) {
      // Mock data untuk demo
      final allNews = _getMockNews();
      final allUsers = _getMockUsers();
      return {
        'total_news': allNews.length,
        'published_news': allNews.where((n) => n.status == 'published').length,
        'draft_news': allNews.where((n) => n.status == 'draft').length,
        'total_users': allUsers.length,
        'total_views': allNews.fold<int>(0, (sum, news) => sum + news.views),
        'total_comments': allNews.fold<int>(
          0,
          (sum, news) => sum + news.commentCount,
        ),
        'total_likes': allNews.fold<int>(0, (sum, news) => sum + news.likes),
        'today_views': 1250,
        'today_comments': 45,
      };
    }
  }

  // Comment Methods
  static Future<List<Comment>> getComments(String newsId) async {
    try {
      final response = await http.get(
        Uri.parse('${Constants.baseUrl}/news/$newsId/comments?status=approved'),
        headers: await ApiHelper.getHeaders(),
      );
      final data = await ApiHelper.handleResponse(response);
      final List<dynamic> commentsList = data['data'] ?? data;
      return commentsList.map((json) => Comment.fromJson(json)).toList();
    } catch (e) {
      // Mock data untuk demo - HANYA APPROVED COMMENTS
      return [];
    }
  }

  static Future<Comment> addComment(
    String newsId,
    String content, {
    String? parentId,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('${Constants.baseUrl}/news/$newsId/comments'),
        headers: await ApiHelper.getHeaders(),
        body: json.encode({
          'content': content,
          'parent_id': parentId,
          'status': 'pending', // User comments start as pending for moderation
        }),
      );
      final data = await ApiHelper.handleResponse(response);
      return Comment.fromJson(data['data'] ?? data);
    } catch (e) {
      // Mock success untuk demo - status pending
      throw Exception(ApiHelper.getErrorMessage(e));
    }
  }

  static Future<Comment> updateComment(String commentId, String content) async {
    try {
      final response = await http.put(
        Uri.parse('${Constants.baseUrl}/comments/$commentId'),
        headers: await ApiHelper.getHeaders(),
        body: json.encode({'content': content}),
      );
      final data = await ApiHelper.handleResponse(response);
      return Comment.fromJson(data['data'] ?? data);
    } catch (e) {
      // Mock success untuk demo
      final comments = await getComments('');
      final comment = comments.firstWhere((c) => c.id == commentId);
      return comment.copyWith(content: content);
    }
  }

  static Future<void> deleteComment(String commentId) async {
    try {
      await http.delete(
        Uri.parse('${Constants.baseUrl}/comments/$commentId'),
        headers: await ApiHelper.getHeaders(),
      );
    } catch (e) {
      // Mock success untuk demo
      return;
    }
  }

  // User Methods
  static Future<User> getUserProfile(String userId) async {
    try {
      final response = await http.get(
        Uri.parse('${Constants.baseUrl}/users/$userId'),
        headers: await ApiHelper.getHeaders(),
      );
      final data = await ApiHelper.handleResponse(response);
      return User.fromJson(data['data'] ?? data);
    } catch (e) {
      throw Exception(ApiHelper.getErrorMessage(e));
    }
  }

  static Future<List<User>> getAllUsers() async {
    try {
      final response = await http.get(
        Uri.parse('${Constants.baseUrl}/users'),
        headers: await ApiHelper.getHeaders(),
      );
      final data = await ApiHelper.handleResponse(response);
      final List<dynamic> usersList = data['data'] ?? data;
      return usersList.map((json) => User.fromJson(json)).toList();
    } catch (e) {
      // Mock data untuk demo
      return _getMockUsers();
    }
  }

  static Future<bool> updateUserStatus(String userId, bool isActive) async {
    try {
      final response = await http.put(
        Uri.parse('${Constants.baseUrl}/users/$userId/status'),
        headers: await ApiHelper.getHeaders(),
        body: json.encode({'is_active': isActive}),
      );
      final data = await ApiHelper.handleResponse(response);
      return data['success'] == true;
    } catch (e) {
      throw Exception(ApiHelper.getErrorMessage(e));
    }
  }

  // Mock users untuk demo
  static List<User> _getMockUsers() {
    return [
      User(
        id: '1',
        name: 'John Doe',
        email: 'john@example.com',
        role: 'user',
        createdAt: DateTime.now().subtract(const Duration(days: 30)),
      ),
      User(
        id: '2',
        name: 'Jane Smith',
        email: 'jane@example.com',
        role: 'admin',
        createdAt: DateTime.now().subtract(const Duration(days: 60)),
      ),
      User(
        id: '3',
        name: 'Admin User',
        email: 'admin@news.com',
        role: 'admin',
        createdAt: DateTime.now().subtract(const Duration(days: 90)),
      ),
    ];
  }

  // Mock data untuk demo (jika API belum tersedia)
  static List<News> _getMockNews() {
    return [
      News(
        id: '1',
        title: 'Teknologi AI Meningkatkan Produktivitas Perusahaan',
        content:
            'Perusahaan-perusahaan di Indonesia mulai mengadopsi teknologi Artificial Intelligence (AI) untuk meningkatkan produktivitas. Penelitian menunjukkan bahwa implementasi AI dapat meningkatkan efisiensi hingga 40%.',
        imageUrl:
            'https://images.unsplash.com/photo-1677442136019-21780ecad995?w=800',
        category: 'Teknologi',
        authorId: '1',
        authorName: 'Admin',
        channelLink: 'https://youtube.com/channel/example',
        createdAt: DateTime.now().subtract(const Duration(hours: 2)),
        updatedAt: DateTime.now().subtract(const Duration(hours: 2)),
        views: 1250,
        commentCount: 15,
        status: 'published',
      ),
      News(
        id: '2',
        title: 'Ekonomi Indonesia Tumbuh Positif di Kuartal Ini',
        content:
            'Pertumbuhan ekonomi Indonesia menunjukkan tren positif dengan peningkatan 5.2% pada kuartal ini. Sektor manufaktur dan jasa menjadi kontributor utama pertumbuhan ekonomi nasional.',
        imageUrl:
            'https://images.unsplash.com/photo-1460925895917-afdab827c52f?w=800',
        category: 'Ekonomi',
        authorId: '1',
        authorName: 'Admin',
        channelLink: 'https://youtube.com/channel/example',
        createdAt: DateTime.now().subtract(const Duration(hours: 5)),
        updatedAt: DateTime.now().subtract(const Duration(hours: 5)),
        views: 890,
        commentCount: 8,
        likes: 45,
        isLiked: false,
        isFeatured: true,
        tags: ['Ekonomi', 'Indonesia', 'Pertumbuhan'],
        status: 'published',
      ),
      News(
        id: '3',
        title: 'Timnas Indonesia Siap Hadapi Piala Asia',
        content:
            'Tim nasional Indonesia melakukan persiapan intensif untuk menghadapi turnamen Piala Asia. Pelatih mengumumkan daftar 23 pemain yang akan membela Merah Putih di turnamen tersebut.',
        imageUrl:
            'https://images.unsplash.com/photo-1574629810360-7efbbe195018?w=800',
        category: 'Olahraga',
        authorId: '1',
        authorName: 'Admin',
        channelLink: 'https://youtube.com/channel/example',
        createdAt: DateTime.now().subtract(const Duration(hours: 8)),
        updatedAt: DateTime.now().subtract(const Duration(hours: 8)),
        views: 2100,
        commentCount: 32,
        likes: 156,
        isLiked: false,
        isFeatured: false,
        status: 'published',
        tags: ['Olahraga', 'Timnas', 'Piala Asia'],
      ),
      News(
        id: '4',
        title: 'Update Kebijakan Kesehatan Terbaru',
        content:
            'Pemerintah mengumumkan kebijakan kesehatan baru untuk meningkatkan akses layanan kesehatan bagi seluruh masyarakat Indonesia. Program ini akan diluncurkan di seluruh provinsi.',
        imageUrl:
            'https://images.unsplash.com/photo-1576091160399-112ba8d25d1f?w=800',
        category: 'Kesehatan',
        authorId: '1',
        authorName: 'Admin',
        channelLink: 'https://youtube.com/channel/example',
        createdAt: DateTime.now().subtract(const Duration(days: 1)),
        updatedAt: DateTime.now().subtract(const Duration(days: 1)),
        views: 560,
        commentCount: 12,
        likes: 34,
        isLiked: false,
        isFeatured: false,
        tags: ['Kesehatan', 'Kebijakan', 'Pemerintah'],
        status: 'draft',
      ),
      News(
        id: '5',
        title: 'Festival Film Internasional Kembali Digelar',
        content:
            'Festival film internasional tahunan kembali digelar dengan menghadirkan berbagai film terbaik dari berbagai negara. Event ini akan berlangsung selama satu minggu di Jakarta.',
        imageUrl:
            'https://images.unsplash.com/photo-1489599849927-2ee91cede3ba?w=800',
        category: 'Hiburan',
        authorId: '1',
        authorName: 'Admin',
        channelLink: 'https://youtube.com/channel/example',
        createdAt: DateTime.now().subtract(const Duration(days: 2)),
        updatedAt: DateTime.now().subtract(const Duration(days: 2)),
        views: 750,
        commentCount: 20,
        likes: 67,
        isLiked: false,
        isFeatured: false,
        tags: ['Hiburan', 'Film', 'Festival'],
        status: 'published',
      ),
    ];
  }

  // Notification Methods
  static Future<List<Notification>> getNotifications({
    int page = 1,
    int limit = 20,
  }) async {
    try {
      final response = await http.get(
        Uri.parse('${Constants.baseUrl}/notifications?page=$page&limit=$limit'),
        headers: await ApiHelper.getHeaders(),
      );
      final data = await ApiHelper.handleResponse(response);
      final List<dynamic> notificationsList = data['data'] ?? data;
      return notificationsList
          .map((json) => Notification.fromJson(json))
          .toList();
    } catch (e) {
      // Mock data untuk demo
      return [];
    }
  }

  static Future<void> markNotificationAsRead(String notificationId) async {
    try {
      await http.put(
        Uri.parse('${Constants.baseUrl}/notifications/$notificationId/read'),
        headers: await ApiHelper.getHeaders(),
      );
    } catch (e) {
      // Mock success untuk demo
      return;
    }
  }

  static Future<void> markAllNotificationsAsRead() async {
    try {
      await http.put(
        Uri.parse('${Constants.baseUrl}/notifications/read-all'),
        headers: await ApiHelper.getHeaders(),
      );
    } catch (e) {
      // Mock success untuk demo
      return;
    }
  }

  // Report Methods
  static Future<void> submitReport({
    required String type,
    required String targetId,
    required String reason,
    String? description,
  }) async {
    try {
      await http.post(
        Uri.parse('${Constants.baseUrl}/reports'),
        headers: await ApiHelper.getHeaders(),
        body: json.encode({
          'type': type,
          'target_id': targetId,
          'reason': reason,
          'description': description,
        }),
      );
    } catch (e) {
      // Mock success untuk demo
      return;
    }
  }

  // Admin Methods - Reports
  static Future<List<Report>> getAllReportsAdmin({
    String? status,
    String? type,
    int page = 1,
    int limit = 20,
  }) async {
    try {
      String url = '${Constants.baseUrl}/admin/reports?page=$page&limit=$limit';
      if (status != null) url += '&status=$status';
      if (type != null) url += '&type=$type';

      final response = await http.get(
        Uri.parse(url),
        headers: await ApiHelper.getHeaders(),
      );
      final data = await ApiHelper.handleResponse(response);
      final List<dynamic> reportsList = data['data'] ?? data;
      return reportsList.map((json) => Report.fromJson(json)).toList();
    } catch (e) {
      // Mock data untuk demo
      return _getMockReports();
    }
  }

  static Future<void> updateReportStatus(String reportId, String status) async {
    try {
      await http.put(
        Uri.parse('${Constants.baseUrl}/admin/reports/$reportId'),
        headers: await ApiHelper.getHeaders(),
        body: json.encode({'status': status}),
      );
    } catch (e) {
      // Mock success untuk demo
      return;
    }
  }

  // User Analytics Methods
  static Future<Map<String, dynamic>> getUserAnalytics() async {
    try {
      final response = await http.get(
        Uri.parse('${Constants.baseUrl}/user/analytics'),
        headers: await ApiHelper.getHeaders(),
      );
      final data = await ApiHelper.handleResponse(response);
      return data['data'] ?? data;
    } catch (e) {
      // Mock data untuk demo
      return {
        'total_articles_read': 45,
        'total_reading_time_minutes': 180,
        'favorite_categories': ['Teknologi', 'Ekonomi', 'Olahraga'],
        'total_comments': 12,
        'total_likes_given': 28,
        'total_bookmarks': 15,
        'reading_streak_days': 7,
        'articles_read_this_week': 8,
        'articles_read_this_month': 22,
      };
    }
  }

  // Advanced Search
  static Future<List<News>> advancedSearch({
    String? query,
    String? category,
    String? authorId,
    DateTime? startDate,
    DateTime? endDate,
    List<String>? tags,
    int page = 1,
    int limit = 20,
  }) async {
    try {
      String url = '${Constants.baseUrl}/news/search?page=$page&limit=$limit';
      if (query != null) url += '&q=${Uri.encodeComponent(query)}';
      if (category != null) url += '&category=$category';
      if (authorId != null) url += '&author_id=$authorId';
      if (startDate != null) {
        url += '&start_date=${startDate.toIso8601String()}';
      }
      if (endDate != null) {
        url += '&end_date=${endDate.toIso8601String()}';
      }
      if (tags != null && tags.isNotEmpty) {
        url += '&tags=${tags.join(',')}';
      }

      final response = await http.get(
        Uri.parse(url),
        headers: await ApiHelper.getHeaders(),
      );
      final data = await ApiHelper.handleResponse(response);
      final List<dynamic> newsList = data['data'] ?? data;
      return newsList.map((json) => News.fromJson(json)).toList();
    } catch (e) {
      // Mock data untuk demo - filter dari mock news
      final allNews = _getMockNews()
          .where((news) => news.status == 'published')
          .toList();

      var filtered = allNews;

      if (query != null && query.isNotEmpty) {
        final queryLower = query.toLowerCase();
        filtered = filtered
            .where(
              (news) =>
                  news.title.toLowerCase().contains(queryLower) ||
                  news.content.toLowerCase().contains(queryLower),
            )
            .toList();
      }

      if (category != null && category != 'All') {
        filtered = filtered.where((news) => news.category == category).toList();
      }

      if (startDate != null) {
        filtered = filtered
            .where((news) => news.createdAt.isAfter(startDate))
            .toList();
      }

      if (endDate != null) {
        filtered = filtered
            .where((news) => news.createdAt.isBefore(endDate))
            .toList();
      }

      final start = (page - 1) * limit;
      final end = start + limit;
      if (start >= filtered.length) return [];
      return filtered.sublist(
        start,
        end > filtered.length ? filtered.length : end,
      );
    }
  }

  // Mock Reports untuk demo
  static List<Report> _getMockReports() {
    return [
      Report(
        id: '1',
        type: 'news',
        targetId: '1',
        reporterId: '2',
        reporterName: 'John Doe',
        reason: 'Konten Tidak Pantas',
        description: 'Konten mengandung informasi yang tidak pantas',
        status: 'pending',
        createdAt: DateTime.now().subtract(const Duration(hours: 2)),
      ),
      Report(
        id: '2',
        type: 'comment',
        targetId: '1',
        reporterId: '3',
        reporterName: 'Jane Smith',
        reason: 'Spam',
        status: 'reviewed',
        createdAt: DateTime.now().subtract(const Duration(days: 1)),
        reviewedAt: DateTime.now().subtract(const Duration(hours: 12)),
        reviewedBy: 'admin',
      ),
    ];
  }
}
