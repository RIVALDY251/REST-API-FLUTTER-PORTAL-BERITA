import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../models/user.dart';
import '../services/auth_service.dart';
import '../services/admin_communication_service.dart';
import '../services/notification_service.dart';
import '../services/in_app_notification_service.dart';
import '../models/notification.dart' as notif_model;

class UserManagementService {
  static const String _usersKey = 'all_users_data';

  // Admin: Ban user
  static Future<void> banUser(String userId, {required String reason}) async {
    final currentUser = await AuthService.getCurrentUser();
    
    if (currentUser == null || currentUser.role != 'admin') {
      throw Exception('Hanya admin yang bisa ban user');
    }

    final user = await _getUserById(userId);
    if (user == null) {
      throw Exception('User tidak ditemukan');
    }

    final updatedUser = user.copyWith(
      isBanned: true,
      isSuspended: false,
      suspensionUntil: null,
    );

    await _updateUser(updatedUser);
    await AuthService.saveUser(updatedUser);

    // Kirim notifikasi ke user
    await _notifyUserBanned(user, reason);

    // Kirim pesan admin ke user
    await AdminCommunicationService.sendMessage(
      type: 'general',
      targetId: userId,
      message: 'Akun Anda telah di-ban. Alasan: $reason',
      userId: userId,
    );
  }

  // Admin: Unban user
  static Future<void> unbanUser(String userId) async {
    final currentUser = await AuthService.getCurrentUser();
    
    if (currentUser == null || currentUser.role != 'admin') {
      throw Exception('Hanya admin yang bisa unban user');
    }

    final user = await _getUserById(userId);
    if (user == null) {
      throw Exception('User tidak ditemukan');
    }

    final updatedUser = user.copyWith(isBanned: false);
    await _updateUser(updatedUser);
    await AuthService.saveUser(updatedUser);

    // Kirim notifikasi ke user
    await _notifyUserUnbanned(user);
  }

  // Admin: Suspend user
  static Future<void> suspendUser(
    String userId, {
    required int days,
    required String reason,
  }) async {
    final currentUser = await AuthService.getCurrentUser();
    
    if (currentUser == null || currentUser.role != 'admin') {
      throw Exception('Hanya admin yang bisa suspend user');
    }

    final user = await _getUserById(userId);
    if (user == null) {
      throw Exception('User tidak ditemukan');
    }

    final suspensionUntil = DateTime.now().add(Duration(days: days));
    final updatedUser = user.copyWith(
      isSuspended: true,
      suspensionUntil: suspensionUntil,
    );

    await _updateUser(updatedUser);
    await AuthService.saveUser(updatedUser);

    // Kirim notifikasi ke user
    await _notifyUserSuspended(user, days, reason);

    // Kirim pesan admin ke user
    await AdminCommunicationService.sendMessage(
      type: 'general',
      targetId: userId,
      message: 'Akun Anda di-suspend selama $days hari. Alasan: $reason',
      userId: userId,
    );
  }

  // Admin: Unsuspend user
  static Future<void> unsuspendUser(String userId) async {
    final currentUser = await AuthService.getCurrentUser();
    
    if (currentUser == null || currentUser.role != 'admin') {
      throw Exception('Hanya admin yang bisa unsuspend user');
    }

    final user = await _getUserById(userId);
    if (user == null) {
      throw Exception('User tidak ditemukan');
    }

    final updatedUser = user.copyWith(
      isSuspended: false,
      suspensionUntil: null,
    );

    await _updateUser(updatedUser);
    await AuthService.saveUser(updatedUser);

    // Kirim notifikasi ke user
    await _notifyUserUnsuspended(user);
  }

  // Admin: Kirim warning ke user
  static Future<void> sendWarning(String userId, {required String reason}) async {
    final currentUser = await AuthService.getCurrentUser();
    
    if (currentUser == null || currentUser.role != 'admin') {
      throw Exception('Hanya admin yang bisa kirim warning');
    }

    final user = await _getUserById(userId);
    if (user == null) {
      throw Exception('User tidak ditemukan');
    }

    final updatedUser = user.copyWith(warnings: user.warnings + 1);
    await _updateUser(updatedUser);
    await AuthService.saveUser(updatedUser);

    // Kirim notifikasi ke user
    await _notifyUserWarning(user, reason, updatedUser.warnings);

    // Kirim pesan admin ke user
    await AdminCommunicationService.sendMessage(
      type: 'general',
      targetId: userId,
      message: 'Peringatan: $reason (Warning ke-${updatedUser.warnings})',
      userId: userId,
    );
  }

  // Admin: Set user sebagai trusted
  static Future<void> setTrustedUser(String userId, bool isTrusted) async {
    final currentUser = await AuthService.getCurrentUser();
    
    if (currentUser == null || currentUser.role != 'admin') {
      throw Exception('Hanya admin yang bisa set trusted user');
    }

    final user = await _getUserById(userId);
    if (user == null) {
      throw Exception('User tidak ditemukan');
    }

    final updatedUser = user.copyWith(isTrusted: isTrusted);
    await _updateUser(updatedUser);
    await AuthService.saveUser(updatedUser);

    // Kirim notifikasi ke user
    if (isTrusted) {
      await _notifyUserTrusted(user);
    }
  }

  // Admin: Kirim broadcast message ke semua user
  static Future<void> sendBroadcastMessage({
    required String title,
    required String message,
  }) async {
    final currentUser = await AuthService.getCurrentUser();
    
    if (currentUser == null || currentUser.role != 'admin') {
      throw Exception('Hanya admin yang bisa kirim broadcast');
    }

    // Kirim broadcast notification
    final notification = notif_model.Notification(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      type: 'broadcast',
      title: title,
      body: message,
      isRead: false,
      createdAt: DateTime.now(),
    );

    await InAppNotificationService.addNotification(notification);
    await NotificationService.showNotification(
      title: title,
      body: message,
      id: notification.id.hashCode,
    );

    // Kirim broadcast message via AdminCommunicationService
    await AdminCommunicationService.sendMessage(
      type: 'general',
      targetId: 'broadcast',
      message: message,
      userId: null, // null = broadcast
    );
  }

  // Helper: Get user by ID
  static Future<User?> _getUserById(String userId) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonString = prefs.getString(_usersKey);

    if (jsonString == null) {
      // Fallback: coba dari current user atau API
      final currentUser = await AuthService.getCurrentUser();
      if (currentUser != null && currentUser.id == userId) {
        return currentUser;
      }
      return null;
    }

    try {
      final jsonList = json.decode(jsonString) as List;
      final users = jsonList.map((json) => User.fromJson(json)).toList();
      return users.firstWhere(
        (u) => u.id == userId,
        orElse: () => throw Exception('User not found'),
      );
    } catch (e) {
      return null;
    }
  }

  // Helper: Update user
  static Future<void> _updateUser(User user) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonString = prefs.getString(_usersKey);

    List<User> users = [];
    if (jsonString != null) {
      try {
        final jsonList = json.decode(jsonString) as List;
        users = jsonList.map((json) => User.fromJson(json)).toList();
      } catch (e) {
        users = [];
      }
    }

    final index = users.indexWhere((u) => u.id == user.id);
    if (index != -1) {
      users[index] = user;
    } else {
      users.add(user);
    }

    final jsonList = users.map((u) => u.toJson()).toList();
    await prefs.setString(_usersKey, json.encode(jsonList));
  }

  // Helper: Notify user banned
  static Future<void> _notifyUserBanned(User user, String reason) async {
    final notification = notif_model.Notification(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      type: 'user_banned',
      title: 'Akun Anda Di-Ban',
      body: 'Akun Anda telah di-ban. Alasan: $reason',
      userId: user.id,
      isRead: false,
      createdAt: DateTime.now(),
    );

    await InAppNotificationService.addNotification(notification);
    await NotificationService.showNotification(
      title: notification.title,
      body: notification.body,
      id: notification.id.hashCode,
    );
  }

  // Helper: Notify user unbanned
  static Future<void> _notifyUserUnbanned(User user) async {
    final notification = notif_model.Notification(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      type: 'user_unbanned',
      title: 'Akun Anda Di-Unban',
      body: 'Akun Anda telah di-unban. Anda bisa menggunakan aplikasi kembali.',
      userId: user.id,
      isRead: false,
      createdAt: DateTime.now(),
    );

    await InAppNotificationService.addNotification(notification);
  }

  // Helper: Notify user suspended
  static Future<void> _notifyUserSuspended(User user, int days, String reason) async {
    final notification = notif_model.Notification(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      type: 'user_suspended',
      title: 'Akun Anda Di-Suspend',
      body: 'Akun Anda di-suspend selama $days hari. Alasan: $reason',
      userId: user.id,
      isRead: false,
      createdAt: DateTime.now(),
    );

    await InAppNotificationService.addNotification(notification);
    await NotificationService.showNotification(
      title: notification.title,
      body: notification.body,
      id: notification.id.hashCode,
    );
  }

  // Helper: Notify user unsuspended
  static Future<void> _notifyUserUnsuspended(User user) async {
    final notification = notif_model.Notification(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      type: 'user_unsuspended',
      title: 'Akun Anda Di-Unsuspend',
      body: 'Akun Anda telah di-unsuspend. Anda bisa menggunakan aplikasi kembali.',
      userId: user.id,
      isRead: false,
      createdAt: DateTime.now(),
    );

    await InAppNotificationService.addNotification(notification);
  }

  // Helper: Notify user warning
  static Future<void> _notifyUserWarning(User user, String reason, int warningCount) async {
    final notification = notif_model.Notification(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      type: 'user_warning',
      title: 'Peringatan',
      body: 'Anda mendapat peringatan: $reason (Warning ke-$warningCount)',
      userId: user.id,
      isRead: false,
      createdAt: DateTime.now(),
    );

    await InAppNotificationService.addNotification(notification);
    await NotificationService.showNotification(
      title: notification.title,
      body: notification.body,
      id: notification.id.hashCode,
    );
  }

  // Helper: Notify user trusted
  static Future<void> _notifyUserTrusted(User user) async {
    final notification = notif_model.Notification(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      type: 'user_trusted',
      title: 'Status Terpercaya',
      body: 'Anda sekarang adalah User Terpercaya! Berita yang Anda submit akan langsung dipublish.',
      userId: user.id,
      isRead: false,
      createdAt: DateTime.now(),
    );

    await InAppNotificationService.addNotification(notification);
  }
}

