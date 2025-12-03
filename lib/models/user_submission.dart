class UserSubmission {
  final String id;
  final String userId;
  final String userName;
  final String title;
  final String content;
  final String? imageUrl;
  final String category;
  final String status; // 'pending', 'approved', 'rejected'
  final String? adminNote; // Alasan approve/reject dari admin
  final String? adminId;
  final DateTime createdAt;
  final DateTime? reviewedAt;

  UserSubmission({
    required this.id,
    required this.userId,
    required this.userName,
    required this.title,
    required this.content,
    this.imageUrl,
    required this.category,
    required this.status,
    this.adminNote,
    this.adminId,
    required this.createdAt,
    this.reviewedAt,
  });

  factory UserSubmission.fromJson(Map<String, dynamic> json) {
    return UserSubmission(
      id: json['id']?.toString() ?? '',
      userId: json['user_id'] ?? json['userId'] ?? '',
      userName: json['user_name'] ?? json['userName'] ?? '',
      title: json['title'] ?? '',
      content: json['content'] ?? '',
      imageUrl: json['image_url'] ?? json['imageUrl'],
      category: json['category'] ?? '',
      status: json['status'] ?? 'pending',
      adminNote: json['admin_note'] ?? json['adminNote'],
      adminId: json['admin_id'] ?? json['adminId'],
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'])
          : DateTime.now(),
      reviewedAt: json['reviewed_at'] != null
          ? DateTime.parse(json['reviewed_at'])
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'user_name': userName,
      'title': title,
      'content': content,
      'image_url': imageUrl,
      'category': category,
      'status': status,
      'admin_note': adminNote,
      'admin_id': adminId,
      'created_at': createdAt.toIso8601String(),
      'reviewed_at': reviewedAt?.toIso8601String(),
    };
  }

  UserSubmission copyWith({
    String? id,
    String? userId,
    String? userName,
    String? title,
    String? content,
    String? imageUrl,
    String? category,
    String? status,
    String? adminNote,
    String? adminId,
    DateTime? createdAt,
    DateTime? reviewedAt,
  }) {
    return UserSubmission(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      userName: userName ?? this.userName,
      title: title ?? this.title,
      content: content ?? this.content,
      imageUrl: imageUrl ?? this.imageUrl,
      category: category ?? this.category,
      status: status ?? this.status,
      adminNote: adminNote ?? this.adminNote,
      adminId: adminId ?? this.adminId,
      createdAt: createdAt ?? this.createdAt,
      reviewedAt: reviewedAt ?? this.reviewedAt,
    );
  }
}

