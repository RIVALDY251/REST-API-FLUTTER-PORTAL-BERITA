import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/notification.dart' as model;
import '../services/api_service.dart';
import '../services/in_app_notification_service.dart';
import 'news_detail_screen.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  List<model.Notification> _notifications = [];
  bool _isLoading = true;
  String _filterType = 'All';

  @override
  void initState() {
    super.initState();
    _loadNotifications();
    // Auto-refresh setiap 5 detik untuk real-time updates
    _startAutoRefresh();
  }

  void _startAutoRefresh() {
    Future.delayed(const Duration(seconds: 5), () {
      if (mounted) {
        _loadNotifications();
        _startAutoRefresh(); // Loop
      }
    });
  }

  @override
  void dispose() {
    super.dispose();
  }

  Future<void> _loadNotifications() async {
    setState(() => _isLoading = true);
    try {
      // Load from both API and local storage
      final apiNotifications = await ApiService.getNotifications();
      final localNotifications =
          await InAppNotificationService.getNotifications();

      // Combine and deduplicate
      final allNotifications = <model.Notification>[];
      final seenIds = <String>{};

      for (var notif in [...apiNotifications, ...localNotifications]) {
        if (!seenIds.contains(notif.id)) {
          allNotifications.add(notif);
          seenIds.add(notif.id);
        }
      }

      // Sort by date (newest first)
      allNotifications.sort((a, b) => b.createdAt.compareTo(a.createdAt));

      if (mounted) {
        setState(() {
          _notifications = allNotifications;
          _isLoading = false;
        });
      }
    } catch (e) {
      // Fallback to local only
      final localNotifications =
          await InAppNotificationService.getNotifications();
      if (mounted) {
        setState(() {
          _notifications = localNotifications;
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _markAsRead(model.Notification notification) async {
    if (notification.isRead) return;

    await InAppNotificationService.markAsRead(notification.id);
    await ApiService.markNotificationAsRead(notification.id);

    setState(() {
      final index = _notifications.indexWhere((n) => n.id == notification.id);
      if (index != -1) {
        _notifications[index] = notification.copyWith(isRead: true);
      }
    });
  }

  Future<void> _markAllAsRead() async {
    await InAppNotificationService.markAllAsRead();
    await ApiService.markAllNotificationsAsRead();

    setState(() {
      _notifications = _notifications
          .map((n) => n.copyWith(isRead: true))
          .toList();
    });

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Semua notifikasi ditandai sebagai dibaca'),
        ),
      );
    }
  }

  Future<void> _deleteNotification(model.Notification notification) async {
    await InAppNotificationService.deleteNotification(notification.id);
    setState(() {
      _notifications.removeWhere((n) => n.id == notification.id);
    });
  }

  void _handleNotificationTap(model.Notification notification) {
    _markAsRead(notification);

    if (notification.newsId != null) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => NewsDetailScreen(newsId: notification.newsId!),
        ),
      );
    }
  }

  IconData _getNotificationIcon(String type) {
    switch (type) {
      case 'comment':
        return Icons.comment;
      case 'like':
        return Icons.favorite;
      case 'report':
        return Icons.flag;
      case 'news_approved':
      case 'comment_approved':
        return Icons.check_circle;
      case 'submission_created':
      case 'submission_approved':
      case 'submission_rejected':
        return Icons.article;
      case 'admin_message':
        return Icons.message;
      case 'broadcast':
        return Icons.broadcast_on_personal;
      case 'user_banned':
      case 'user_suspended':
      case 'user_warning':
        return Icons.warning;
      case 'user_unbanned':
      case 'user_unsuspended':
      case 'user_trusted':
        return Icons.check_circle;
      default:
        return Icons.notifications;
    }
  }

  Color _getNotificationColor(String type) {
    switch (type) {
      case 'comment':
        return Colors.blue;
      case 'like':
        return Colors.red;
      case 'report':
        return Colors.orange;
      case 'news_approved':
      case 'comment_approved':
      case 'submission_approved':
      case 'user_unbanned':
      case 'user_unsuspended':
      case 'user_trusted':
        return Colors.green;
      case 'submission_rejected':
      case 'user_banned':
        return Colors.red;
      case 'user_suspended':
      case 'user_warning':
        return Colors.orange;
      case 'admin_message':
      case 'broadcast':
        return Colors.purple;
      case 'submission_created':
        return Colors.blue;
      default:
        return Colors.grey;
    }
  }

  List<model.Notification> get _filteredNotifications {
    if (_filterType == 'All') return _notifications;
    if (_filterType == 'Unread') {
      return _notifications.where((n) => !n.isRead).toList();
    }
    return _notifications.where((n) => n.type == _filterType).toList();
  }

  @override
  Widget build(BuildContext context) {
    final unreadCount = _notifications.where((n) => !n.isRead).length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifikasi'),
        actions: [
          if (unreadCount > 0)
            TextButton.icon(
              onPressed: _markAllAsRead,
              icon: const Icon(Icons.done_all, size: 20),
              label: const Text('Tandai Semua'),
              style: TextButton.styleFrom(foregroundColor: Colors.white),
            ),
        ],
      ),
      body: Column(
        children: [
          // Filter
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            color: Colors.grey[100],
            child: Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _filterType,
                    decoration: InputDecoration(
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                    ),
                    items: const [
                      DropdownMenuItem(value: 'All', child: Text('Semua')),
                      DropdownMenuItem(
                        value: 'Unread',
                        child: Text('Belum Dibaca'),
                      ),
                      DropdownMenuItem(
                        value: 'comment',
                        child: Text('Komentar'),
                      ),
                      DropdownMenuItem(value: 'like', child: Text('Like')),
                      DropdownMenuItem(value: 'report', child: Text('Laporan')),
                      DropdownMenuItem(
                        value: 'submission_created',
                        child: Text('Submission'),
                      ),
                      DropdownMenuItem(
                        value: 'admin_message',
                        child: Text('Pesan Admin'),
                      ),
                      DropdownMenuItem(
                        value: 'broadcast',
                        child: Text('Broadcast'),
                      ),
                    ],
                    onChanged: (value) {
                      setState(() {
                        _filterType = value ?? 'All';
                      });
                    },
                  ),
                ),
              ],
            ),
          ),
          // Notifications List
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _filteredNotifications.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.notifications_none,
                          size: 64,
                          color: Colors.grey[400],
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Tidak ada notifikasi',
                          style: TextStyle(color: Colors.grey[600]),
                        ),
                      ],
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: _loadNotifications,
                    child: ListView.builder(
                      padding: const EdgeInsets.all(8),
                      itemCount: _filteredNotifications.length,
                      itemBuilder: (context, index) {
                        final notification = _filteredNotifications[index];
                        return Dismissible(
                          key: Key(notification.id),
                          direction: DismissDirection.endToStart,
                          background: Container(
                            alignment: Alignment.centerRight,
                            padding: const EdgeInsets.only(right: 20),
                            color: Colors.red,
                            child: const Icon(
                              Icons.delete,
                              color: Colors.white,
                            ),
                          ),
                          onDismissed: (_) => _deleteNotification(notification),
                          child: Card(
                            margin: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            color: notification.isRead
                                ? null
                                : Theme.of(context).primaryColor
                                  // ignore: deprecated_member_use
                                  .withOpacity(0.05),
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: _getNotificationColor(
                                  notification.type,
                                  // ignore: deprecated_member_use
                                ).withOpacity(0.1),
                                child: Icon(
                                  _getNotificationIcon(notification.type),
                                  color: _getNotificationColor(
                                    notification.type,
                                  ),
                                ),
                              ),
                              title: Text(
                                notification.title,
                                style: TextStyle(
                                  fontWeight: notification.isRead
                                      ? FontWeight.normal
                                      : FontWeight.bold,
                                ),
                              ),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const SizedBox(height: 4),
                                  Text(notification.body),
                                  const SizedBox(height: 4),
                                  Text(
                                    DateFormat(
                                      'dd MMM yyyy, HH:mm',
                                    ).format(notification.createdAt),
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: Colors.grey[600],
                                    ),
                                  ),
                                ],
                              ),
                              trailing: notification.isRead
                                  ? null
                                  : Container(
                                      width: 8,
                                      height: 8,
                                      decoration: const BoxDecoration(
                                        color: Colors.blue,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                              onTap: () => _handleNotificationTap(notification),
                              onLongPress: () {
                                if (!notification.isRead) {
                                  _markAsRead(notification);
                                }
                              },
                            ),
                          ),
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
