import 'package:flutter/material.dart';
import '../models/news.dart';
import '../services/api_service.dart';
import '../widgets/news_card.dart';
import '../widgets/featured_news_slider.dart';
import '../utils/constants.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'news_detail_screen.dart';
import 'profile_screen.dart';
import 'admin_screen.dart';
import 'bookmarks_screen.dart';
import 'history_screen.dart';
import 'advanced_search_screen.dart';
import 'notifications_screen.dart';
import 'user_submission_screen.dart';
import '../services/auth_service.dart';
import '../services/in_app_notification_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<News> _newsList = [];
  List<News> _filteredNewsList = [];
  List<News> _featuredNews = [];
  List<News> _trendingNews = [];
  String _selectedCategory = 'All';
  bool _isLoading = true;
  bool _isLoadingMore = false;
  int _currentPage = 1;
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();
  bool _isSearching = false;

  @override
  void initState() {
    super.initState();
    _loadNews();
    _loadFeaturedNews();
    _loadTrendingNews();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent * 0.9) {
      _loadMoreNews();
    }
  }

  Future<void> _loadNews({bool refresh = false}) async {
    if (refresh) {
      setState(() {
        _currentPage = 1;
        _newsList = [];
      });
    }

    setState(() => _isLoading = true);
    try {
      final news = await ApiService.getNews(
        category: _selectedCategory == 'All' ? null : _selectedCategory,
        page: _currentPage,
      );
      if (mounted) {
        setState(() {
          if (refresh) {
            _newsList = news;
          } else {
            _newsList.addAll(news);
          }
          _filteredNewsList = _newsList;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        _showError('Error: $e');
      }
    }
  }

  Future<void> _loadMoreNews() async {
    if (_isLoadingMore) return;

    setState(() {
      _isLoadingMore = true;
      _currentPage++;
    });

    try {
      final news = await ApiService.getNews(
        category: _selectedCategory == 'All' ? null : _selectedCategory,
        page: _currentPage,
      );
      if (mounted) {
        setState(() {
          _newsList.addAll(news);
          _filteredNewsList = _newsList;
          _isLoadingMore = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoadingMore = false);
        _currentPage--;
      }
    }
  }

  void _filterNews(String query) {
    setState(() {
      if (query.isEmpty) {
        _filteredNewsList = _newsList;
      } else {
        _filteredNewsList = _newsList
            .where(
              (news) =>
                  news.title.toLowerCase().contains(query.toLowerCase()) ||
                  news.content.toLowerCase().contains(query.toLowerCase()) ||
                  news.category.toLowerCase().contains(query.toLowerCase()),
            )
            .toList();
      }
    });
  }

  Future<void> _loadFeaturedNews() async {
    try {
      final featured = await ApiService.getFeaturedNews(limit: 5);
      if (mounted) {
        setState(() {
          _featuredNews = featured;
        });
      }
    } catch (e) {
      // Handle error silently
    }
  }

  Future<void> _loadTrendingNews() async {
    try {
      final trending = await ApiService.getTrendingNews(limit: 5);
      if (mounted) {
        setState(() {
          _trendingNews = trending;
        });
      }
    } catch (e) {
      // Handle error silently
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

  PreferredSizeWidget _buildAppBar(BuildContext context) {
    return AppBar(
      title: _isSearching
          ? TextField(
              controller: _searchController,
              autofocus: true,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(
                hintText: 'Cari berita...',
                hintStyle: TextStyle(color: Colors.white70),
                border: InputBorder.none,
              ),
              onChanged: _filterNews,
            )
          : const Text(
              'Portal Berita',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
      elevation: 0,
      actions: [
        IconButton(
          icon: Icon(_isSearching ? Icons.close : Icons.search),
          onPressed: () {
            setState(() {
              _isSearching = !_isSearching;
              if (!_isSearching) {
                _searchController.clear();
                _filteredNewsList = _newsList;
              }
            });
          },
          tooltip: _isSearching ? 'Tutup Pencarian' : 'Cari',
        ),
        IconButton(
          icon: const Icon(Icons.tune),
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AdvancedSearchScreen()),
            );
          },
          tooltip: 'Pencarian Lanjutan',
        ),
        FutureBuilder<int>(
          future: InAppNotificationService.getUnreadCount(),
          builder: (context, snapshot) {
            final unreadCount = snapshot.data ?? 0;
            return Stack(
              children: [
                IconButton(
                  icon: const Icon(Icons.notifications_outlined),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const NotificationsScreen(),
                      ),
                    );
                  },
                  tooltip: 'Notifikasi',
                ),
                if (unreadCount > 0)
                  Positioned(
                    right: 8,
                    top: 8,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(
                        color: Colors.red,
                        shape: BoxShape.circle,
                      ),
                      constraints: const BoxConstraints(
                        minWidth: 16,
                        minHeight: 16,
                      ),
                      child: Text(
                        unreadCount > 99 ? '99+' : '$unreadCount',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
        IconButton(
          icon: const Icon(Icons.bookmark_outline),
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const BookmarksScreen()),
            );
          },
          tooltip: 'Bookmark',
        ),
        IconButton(
          icon: const Icon(Icons.history),
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const HistoryScreen()),
            );
          },
          tooltip: 'Riwayat',
        ),
        FutureBuilder(
          future: AuthService.getCurrentUser(),
          builder: (context, snapshot) {
            final user = snapshot.data;
            if (user?.role == 'admin') {
              return IconButton(
                icon: const Icon(Icons.admin_panel_settings),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const AdminScreen()),
                  );
                },
                tooltip: 'Admin Panel',
              );
            }
            return const SizedBox.shrink();
          },
        ),
        IconButton(
          icon: const Icon(Icons.person),
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ProfileScreen()),
            );
          },
          tooltip: 'Profile',
        ),
      ],
    );
  }

  Widget _buildTrendingHeader() {
    if (_trendingNews.isEmpty || _isSearching || _selectedCategory != 'All') {
      return const SizedBox.shrink();
    }

    return Container(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Row(
              children: [
                Icon(Icons.trending_up, color: Colors.red[700]),
                const SizedBox(width: 8),
                const Text(
                  'Trending',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
          SizedBox(
            height: 190,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _trendingNews.length,
              itemBuilder: (context, index) {
                final news = _trendingNews[index];
                return GestureDetector(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => NewsDetailScreen(newsId: news.id),
                      ),
                    ).then((_) => _loadNews(refresh: true));
                  },
                  child: Container(
                    width: 220,
                    margin: const EdgeInsets.only(right: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: CachedNetworkImage(
                            imageUrl:
                                news.imageUrl ?? Constants.defaultNewsImage,
                            height: 120,
                            width: double.infinity,
                            fit: BoxFit.cover,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            // ignore: deprecated_member_use
                            color: Theme.of(
                              context,
                              // ignore: deprecated_member_use
                            ).primaryColor.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            news.category,
                            style: TextStyle(
                              fontSize: 11,
                              color: Theme.of(context).primaryColor,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Flexible(
                          child: Text(
                            news.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              height: 1.2,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: _buildAppBar(context),
      floatingActionButton: FutureBuilder(
        future: AuthService.getCurrentUser(),
        builder: (context, snapshot) {
          final user = snapshot.data;
          if (user?.role == 'admin' || _isSearching) {
            return const SizedBox.shrink();
          }
          return FloatingActionButton.extended(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const UserSubmissionScreen()),
              ).then((_) => _loadNews(refresh: true));
            },
            icon: const Icon(Icons.add),
            label: const Text('Submit Berita'),
            backgroundColor: Theme.of(context).primaryColor,
          );
        },
      ),
      body: RefreshIndicator(
        onRefresh: () => _loadNews(refresh: true),
        child: CustomScrollView(
          controller: _scrollController,
          slivers: [
            // Featured News Slider
            if (_featuredNews.isNotEmpty && !_isSearching)
              SliverToBoxAdapter(
                child: Column(
                  children: [
                    FeaturedNewsSlider(
                      featuredNews: _featuredNews,
                      onTap: (news) {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => NewsDetailScreen(newsId: news.id),
                          ),
                        ).then((_) => _loadNews(refresh: true));
                      },
                    ),
                    const SizedBox(height: 8),
                  ],
                ),
              ),

            // Category Filter
            SliverToBoxAdapter(
              child: Container(
                height: 50,
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: Constants.categories.length,
                  itemBuilder: (context, index) {
                    final category = Constants.categories[index];
                    final isSelected = category == _selectedCategory;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: FilterChip(
                        label: Text(category),
                        selected: isSelected,
                        onSelected: (selected) {
                          setState(() {
                            _selectedCategory = category;
                          });
                          _loadNews(refresh: true);
                        },
                        // ignore: deprecated_member_use
                        selectedColor: Theme.of(
                          context,
                          // ignore: deprecated_member_use
                        ).primaryColor.withOpacity(0.2),
                        checkmarkColor: Theme.of(context).primaryColor,
                      ),
                    );
                  },
                ),
              ),
            ),

            // Trending Section (Sticky - tetap di atas saat scroll)
            if (_trendingNews.isNotEmpty &&
                !_isSearching &&
                _selectedCategory == 'All')
              SliverPersistentHeader(
                pinned: true,
                delegate: _StickyTrendingDelegate(
                  child: _buildTrendingHeader(),
                  minHeight: 250,
                  maxHeight: 250,
                ),
              ),

            // News List
            _isLoading && _newsList.isEmpty
                ? const SliverFillRemaining(
                    child: Center(child: CircularProgressIndicator()),
                  )
                : _filteredNewsList.isEmpty
                ? SliverFillRemaining(
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.newspaper_outlined,
                            size: 64,
                            color: Colors.grey[400],
                          ),
                          const SizedBox(height: 16),
                          Text(
                            _isSearching
                                ? 'Tidak ada hasil pencarian'
                                : 'Tidak ada berita',
                            style: TextStyle(color: Colors.grey[600]),
                          ),
                        ],
                      ),
                    ),
                  )
                : SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        if (index == _filteredNewsList.length) {
                          if (_isLoadingMore) {
                            return const Center(
                              child: Padding(
                                padding: EdgeInsets.all(16.0),
                                child: CircularProgressIndicator(),
                              ),
                            );
                          }
                          return const SizedBox.shrink();
                        }
                        final news = _filteredNewsList[index];
                        return NewsCard(
                          news: news,
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    NewsDetailScreen(newsId: news.id),
                              ),
                            ).then((_) => _loadNews(refresh: true));
                          },
                        );
                      },
                      childCount:
                          _filteredNewsList.length + (_isLoadingMore ? 1 : 0),
                    ),
                  ),
          ],
        ),
      ),
    );
  }
}

// Helper class untuk membuat Sticky Header
class _StickyTrendingDelegate extends SliverPersistentHeaderDelegate {
  final Widget child;
  final double minHeight;
  final double maxHeight;

  _StickyTrendingDelegate({
    required this.child,
    required this.minHeight,
    required this.maxHeight,
  });

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return child;
  }

  @override
  double get maxExtent => maxHeight;

  @override
  double get minExtent => minHeight;

  @override
  bool shouldRebuild(_StickyTrendingDelegate oldDelegate) {
    return oldDelegate.child != child ||
        oldDelegate.minHeight != minHeight ||
        oldDelegate.maxHeight != maxHeight;
  }
}
