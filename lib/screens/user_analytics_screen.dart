import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../services/history_service.dart';
import '../services/bookmark_service.dart';

class UserAnalyticsScreen extends StatefulWidget {
  const UserAnalyticsScreen({super.key});

  @override
  State<UserAnalyticsScreen> createState() => _UserAnalyticsScreenState();
}

class _UserAnalyticsScreenState extends State<UserAnalyticsScreen> {
  Map<String, dynamic> _analytics = {};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadAnalytics();
  }

  Future<void> _loadAnalytics() async {
    setState(() => _isLoading = true);
    try {
      // Get from API
      final analytics = await ApiService.getUserAnalytics();
      
      // Combine with local data
      final history = await HistoryService.getHistory();
      final bookmarks = await BookmarkService.getBookmarks();
      
      // Calculate reading time from history
      int totalReadingTime = 0;
      for (var news in history) {
        totalReadingTime += news.readingTimeMinutes;
      }
      
      if (mounted) {
        setState(() {
          _analytics = {
            ...analytics,
            'total_articles_read': history.length,
            'total_reading_time_minutes': totalReadingTime,
            'total_bookmarks': bookmarks.length,
          };
          _isLoading = false;
        });
      }
    } catch (e) {
      // Fallback to local data only
      final history = await HistoryService.getHistory();
      final bookmarks = await BookmarkService.getBookmarks();
      
      int totalReadingTime = 0;
      for (var news in history) {
        totalReadingTime += news.readingTimeMinutes;
      }
      
      if (mounted) {
        setState(() {
          _analytics = {
            'total_articles_read': history.length,
            'total_reading_time_minutes': totalReadingTime,
            'total_bookmarks': bookmarks.length,
            'total_comments': 0,
            'total_likes_given': 0,
            'reading_streak_days': 0,
            'articles_read_this_week': 0,
            'articles_read_this_month': 0,
            'favorite_categories': [],
          };
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Statistik Saya'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadAnalytics,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Stats Cards
                    GridView.count(
                      crossAxisCount: 2,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisSpacing: 16,
                      mainAxisSpacing: 16,
                      childAspectRatio: 1.3,
                      children: [
                        _StatCard(
                          title: 'Artikel Dibaca',
                          value: '${_analytics['total_articles_read'] ?? 0}',
                          icon: Icons.article,
                          color: Colors.blue,
                        ),
                        _StatCard(
                          title: 'Waktu Membaca',
                          value: '${_analytics['total_reading_time_minutes'] ?? 0} min',
                          icon: Icons.access_time,
                          color: Colors.orange,
                        ),
                        _StatCard(
                          title: 'Bookmark',
                          value: '${_analytics['total_bookmarks'] ?? 0}',
                          icon: Icons.bookmark,
                          color: Colors.purple,
                        ),
                        _StatCard(
                          title: 'Komentar',
                          value: '${_analytics['total_comments'] ?? 0}',
                          icon: Icons.comment,
                          color: Colors.green,
                        ),
                        _StatCard(
                          title: 'Likes Diberikan',
                          value: '${_analytics['total_likes_given'] ?? 0}',
                          icon: Icons.favorite,
                          color: Colors.red,
                        ),
                        _StatCard(
                          title: 'Streak',
                          value: '${_analytics['reading_streak_days'] ?? 0} hari',
                          icon: Icons.local_fire_department,
                          color: Colors.deepOrange,
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    // Reading Activity
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Aktivitas Membaca',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 16),
                            _ActivityItem(
                              icon: Icons.calendar_today,
                              label: 'Minggu Ini',
                              value: '${_analytics['articles_read_this_week'] ?? 0} artikel',
                            ),
                            const Divider(),
                            _ActivityItem(
                              icon: Icons.calendar_month,
                              label: 'Bulan Ini',
                              value: '${_analytics['articles_read_this_month'] ?? 0} artikel',
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    // Favorite Categories
                    if (_analytics['favorite_categories'] != null &&
                        (_analytics['favorite_categories'] as List).isNotEmpty)
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Kategori Favorit',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 16),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: (_analytics['favorite_categories'] as List)
                                    .map<Widget>((category) => Chip(
                                          label: Text(category.toString()),
                                        ))
                                    .toList(),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  const _StatCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 28),
            const SizedBox(height: 8),
            Text(
              value,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActivityItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _ActivityItem({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: Colors.grey[600]),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            label,
            style: TextStyle(color: Colors.grey[700]),
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}

