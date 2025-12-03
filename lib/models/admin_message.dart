class AdminMessage {
  final String id;
  final String type; // 'report_reply', 'comment_reply', 'submission_reply', 'general'
  final String targetId; // ID dari report/comment/submission yang di-reply
  final String message;
  final String adminId;
  final String adminName;
  final String? userId; // User yang menerima pesan (null jika broadcast)
  final bool isRead;
  final DateTime createdAt;

  AdminMessage({
    required this.id,
    required this.type,
    required this.targetId,
    required this.message,
    required this.adminId,
    required this.adminName,
    this.userId,
    this.isRead = false,
    required this.createdAt,
  });

  factory AdminMessage.fromJson(Map<String, dynamic> json) {
    return AdminMessage(
      id: json['id']?.toString() ?? '',
      type: json['type'] ?? '',
      targetId: json['target_id'] ?? json['targetId'] ?? '',
      message: json['message'] ?? '',
      adminId: json['admin_id'] ?? json['adminId'] ?? '',
      adminName: json['admin_name'] ?? json['adminName'] ?? 'Admin',
      userId: json['user_id'] ?? json['userId'],
      isRead: json['is_read'] ?? json['isRead'] ?? false,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'])
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'type': type,
      'target_id': targetId,
      'message': message,
      'admin_id': adminId,
      'admin_name': adminName,
      'user_id': userId,
      'is_read': isRead,
      'created_at': createdAt.toIso8601String(),
    };
  }

  AdminMessage copyWith({
    String? id,
    String? type,
    String? targetId,
    String? message,
    String? adminId,
    String? adminName,
    String? userId,
    bool? isRead,
    DateTime? createdAt,
  }) {
    return AdminMessage(
      id: id ?? this.id,
      type: type ?? this.type,
      targetId: targetId ?? this.targetId,
      message: message ?? this.message,
      adminId: adminId ?? this.adminId,
      adminName: adminName ?? this.adminName,
      userId: userId ?? this.userId,
      isRead: isRead ?? this.isRead,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

