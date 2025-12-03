import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../models/admin_message.dart';
import '../services/auth_service.dart';
import '../services/notification_service.dart';
import '../services/in_app_notification_service.dart';
import '../models/notification.dart' as notif_model;

class AdminCommunicationService {
  static const String _messagesKey = 'admin_messages';
  static const int _maxMessages = 500;

  // Admin: Kirim pesan ke user
  static Future<void> sendMessage({
    required String type, // 'report_reply', 'comment_reply', 'submission_reply', 'general'
    required String targetId,
    required String message,
    String? userId, // null jika broadcast
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final currentUser = await AuthService.getCurrentUser();
    
    if (currentUser == null || currentUser.role != 'admin') {
      throw Exception('Hanya admin yang bisa mengirim pesan');
    }

    final adminMessage = AdminMessage(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      type: type,
      targetId: targetId,
      message: message,
      adminId: currentUser.id,
      adminName: currentUser.name,
      userId: userId,
      isRead: false,
      createdAt: DateTime.now(),
    );

    final messages = await getMessages();
    messages.insert(0, adminMessage);

    // Limit messages
    if (messages.length > _maxMessages) {
      messages.removeRange(_maxMessages, messages.length);
    }

    final jsonList = messages.map((m) => m.toJson()).toList();
    await prefs.setString(_messagesKey, json.encode(jsonList));

    // Kirim notifikasi ke user
    if (userId != null) {
      await _sendNotificationToUser(
        userId: userId,
        title: 'Pesan dari Admin',
        body: message,
        type: 'admin_message',
        targetId: targetId,
      );
    } else {
      // Broadcast message - kirim ke semua user
      await _sendBroadcastNotification(
        title: 'Pengumuman dari Admin',
        body: message,
      );
    }
  }

  // User/Admin: Ambil semua pesan
  static Future<List<AdminMessage>> getMessages({String? userId}) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonString = prefs.getString(_messagesKey);

    if (jsonString == null) return [];

    try {
      final jsonList = json.decode(jsonString) as List;
      final messages = jsonList
          .map((json) => AdminMessage.fromJson(json))
          .toList();

      // Filter berdasarkan userId jika diberikan
      if (userId != null) {
        return messages.where((m) => m.userId == userId || m.userId == null).toList();
      }

      return messages;
    } catch (e) {
      return [];
    }
  }

  // User: Ambil pesan untuk user tertentu
  static Future<List<AdminMessage>> getUserMessages(String userId) async {
    return getMessages(userId: userId);
  }

  // User: Tandai pesan sebagai sudah dibaca
  static Future<void> markAsRead(String messageId) async {
    final prefs = await SharedPreferences.getInstance();
    final messages = await getMessages();
    
    final index = messages.indexWhere((m) => m.id == messageId);
    if (index != -1) {
      messages[index] = messages[index].copyWith(isRead: true);
      final jsonList = messages.map((m) => m.toJson()).toList();
      await prefs.setString(_messagesKey, json.encode(jsonList));
    }
  }

  // User: Tandai semua pesan sebagai sudah dibaca
  static Future<void> markAllAsRead(String userId) async {
    final prefs = await SharedPreferences.getInstance();
    final messages = await getMessages();
    
    for (int i = 0; i < messages.length; i++) {
      if (messages[i].userId == userId && !messages[i].isRead) {
        messages[i] = messages[i].copyWith(isRead: true);
      }
    }
    
    final jsonList = messages.map((m) => m.toJson()).toList();
    await prefs.setString(_messagesKey, json.encode(jsonList));
  }

  // Helper: Kirim notifikasi ke user tertentu
  static Future<void> _sendNotificationToUser({
    required String userId,
    required String title,
    required String body,
    required String type,
    required String targetId,
  }) async {
    final notification = notif_model.Notification(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      type: type,
      title: title,
      body: body,
      userId: userId,
      isRead: false,
      createdAt: DateTime.now(),
    );

    await InAppNotificationService.addNotification(notification);
    await NotificationService.showNotification(
      title: title,
      body: body,
      id: notification.id.hashCode,
    );
  }

  // Helper: Kirim broadcast notification
  static Future<void> _sendBroadcastNotification({
    required String title,
    required String body,
  }) async {
    final notification = notif_model.Notification(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      type: 'broadcast',
      title: title,
      body: body,
      isRead: false,
      createdAt: DateTime.now(),
    );

    await InAppNotificationService.addNotification(notification);
    await NotificationService.showNotification(
      title: title,
      body: body,
      id: notification.id.hashCode,
    );
  }

  // Admin: Ambil unread count untuk user tertentu
  static Future<int> getUnreadCount(String userId) async {
    final messages = await getUserMessages(userId);
    return messages.where((m) => !m.isRead).length;
  }
}

