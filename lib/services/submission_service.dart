import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/foundation.dart';
import 'dart:convert';
import '../models/user_submission.dart';
import '../services/auth_service.dart';
import '../services/api_service.dart';
import '../services/admin_communication_service.dart';
import '../services/notification_service.dart';
import '../services/in_app_notification_service.dart';
import '../models/notification.dart' as notif_model;
import '../utils/constants.dart';

class SubmissionService {
  static const String _submissionsKey = 'user_submissions';
  static const int _maxSubmissions = 1000;

  // User: Submit berita baru
  static Future<UserSubmission> submitNews({
    required String title,
    required String content,
    required String category,
    String? imageUrl,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final currentUser = await AuthService.getCurrentUser();

    if (currentUser == null) {
      throw Exception('User harus login untuk submit berita');
    }

    // Cek apakah user banned/suspended
    if (currentUser.isBanned) {
      throw Exception('Akun Anda telah di-ban. Tidak bisa submit berita.');
    }

    if (currentUser.isSuspended) {
      if (currentUser.suspensionUntil != null &&
          currentUser.suspensionUntil!.isAfter(DateTime.now())) {
        throw Exception(
          'Akun Anda sedang di-suspend. Coba lagi setelah ${currentUser.suspensionUntil}',
        );
      }
    }

    final submission = UserSubmission(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      userId: currentUser.id,
      userName: currentUser.name,
      title: title,
      content: content,
      imageUrl: imageUrl ?? Constants.defaultNewsImage,
      category: category,
      status: currentUser.isTrusted
          ? 'approved'
          : 'pending', // Auto-approve untuk trusted user
      createdAt: DateTime.now(),
    );

    final submissions = await getSubmissions();
    submissions.insert(0, submission);

    // Limit submissions
    if (submissions.length > _maxSubmissions) {
      submissions.removeRange(_maxSubmissions, submissions.length);
    }

    final jsonList = submissions.map((s) => s.toJson()).toList();
    await prefs.setString(_submissionsKey, json.encode(jsonList));

    // Jika trusted user, langsung publish sebagai news
    if (currentUser.isTrusted && submission.status == 'approved') {
      await _publishSubmissionAsNews(submission);
    } else {
      // Kirim notifikasi ke admin (jika ada sistem notifikasi admin)
      await _notifyAdminNewSubmission(submission);
    }

    // Kirim notifikasi ke user
    await _notifyUserSubmission(submission);

    return submission;
  }

  // Admin: Ambil semua submission
  static Future<List<UserSubmission>> getSubmissions({
    String? status,
    String? userId,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonString = prefs.getString(_submissionsKey);

    if (jsonString == null) return [];

    try {
      final jsonList = json.decode(jsonString) as List;
      var submissions = jsonList
          .map((json) => UserSubmission.fromJson(json))
          .toList();

      // Filter berdasarkan status
      if (status != null && status != 'All') {
        submissions = submissions.where((s) => s.status == status).toList();
      }

      // Filter berdasarkan userId
      if (userId != null) {
        submissions = submissions.where((s) => s.userId == userId).toList();
      }

      // Sort by created date (newest first)
      submissions.sort((a, b) => b.createdAt.compareTo(a.createdAt));

      return submissions;
    } catch (e) {
      return [];
    }
  }

  // User: Ambil submission milik user
  static Future<List<UserSubmission>> getUserSubmissions(String userId) async {
    return getSubmissions(userId: userId);
  }

  // Admin: Approve submission
  static Future<void> approveSubmission(
    String submissionId, {
    String? adminNote,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final currentUser = await AuthService.getCurrentUser();

    if (currentUser == null || currentUser.role != 'admin') {
      throw Exception('Hanya admin yang bisa approve submission');
    }

    final submissions = await getSubmissions();
    final index = submissions.indexWhere((s) => s.id == submissionId);

    if (index == -1) {
      throw Exception('Submission tidak ditemukan');
    }

    final submission = submissions[index];
    submissions[index] = submission.copyWith(
      status: 'approved',
      adminNote: adminNote ?? 'Berita telah disetujui',
      adminId: currentUser.id,
      reviewedAt: DateTime.now(),
    );

    final jsonList = submissions.map((s) => s.toJson()).toList();
    await prefs.setString(_submissionsKey, json.encode(jsonList));

    // Publish sebagai news
    await _publishSubmissionAsNews(submissions[index]);

    // Kirim notifikasi ke user
    await _notifyUserSubmissionApproved(submissions[index]);

    // Kirim pesan admin ke user
    if (adminNote != null) {
      await AdminCommunicationService.sendMessage(
        type: 'submission_reply',
        targetId: submissionId,
        message: adminNote,
        userId: submission.userId,
      );
    }
  }

  // Admin: Reject submission
  static Future<void> rejectSubmission(
    String submissionId, {
    required String reason,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final currentUser = await AuthService.getCurrentUser();

    if (currentUser == null || currentUser.role != 'admin') {
      throw Exception('Hanya admin yang bisa reject submission');
    }

    final submissions = await getSubmissions();
    final index = submissions.indexWhere((s) => s.id == submissionId);

    if (index == -1) {
      throw Exception('Submission tidak ditemukan');
    }

    final submission = submissions[index];
    submissions[index] = submission.copyWith(
      status: 'rejected',
      adminNote: reason,
      adminId: currentUser.id,
      reviewedAt: DateTime.now(),
    );

    final jsonList = submissions.map((s) => s.toJson()).toList();
    await prefs.setString(_submissionsKey, json.encode(jsonList));

    // Kirim notifikasi ke user
    await _notifyUserSubmissionRejected(submission, reason);

    // Kirim pesan admin ke user
    await AdminCommunicationService.sendMessage(
      type: 'submission_reply',
      targetId: submissionId,
      message: 'Berita Anda ditolak: $reason',
      userId: submission.userId,
    );
  }

  // Helper: Publish submission sebagai news
  static Future<void> _publishSubmissionAsNews(
    UserSubmission submission,
  ) async {
    try {
      await ApiService.createNews(
        title: submission.title,
        content: submission.content,
        category: submission.category,
        imageUrl: submission.imageUrl,
        status: 'published',
      );
    } catch (e) {
      // Jika API gagal, tetap simpan submission sebagai approved
      if (kDebugMode) {
        print('Error publishing news: $e');
      }
    }
  }

  // Helper: Notify admin tentang submission baru
  static Future<void> _notifyAdminNewSubmission(
    UserSubmission submission,
  ) async {
    // Bisa ditambahkan notifikasi khusus untuk admin jika diperlukan
  }

  // Helper: Notify user tentang submission
  static Future<void> _notifyUserSubmission(UserSubmission submission) async {
    final notification = notif_model.Notification(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      type: 'submission_created',
      title: 'Berita Berhasil Dikirim',
      body: submission.status == 'approved'
          ? 'Berita "${submission.title}" telah langsung dipublish!'
          : 'Berita "${submission.title}" sedang dalam review admin.',
      isRead: false,
      createdAt: DateTime.now(),
    );

    await InAppNotificationService.addNotification(notification);
  }

  // Helper: Notify user submission approved
  static Future<void> _notifyUserSubmissionApproved(
    UserSubmission submission,
  ) async {
    final notification = notif_model.Notification(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      type: 'submission_approved',
      title: 'Berita Disetujui!',
      body: 'Berita "${submission.title}" telah disetujui dan dipublish.',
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

  // Helper: Notify user submission rejected
  static Future<void> _notifyUserSubmissionRejected(
    UserSubmission submission,
    String reason,
  ) async {
    final notification = notif_model.Notification(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      type: 'submission_rejected',
      title: 'Berita Ditolak',
      body: 'Berita "${submission.title}" ditolak: $reason',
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
}
