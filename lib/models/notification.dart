class Notification {
  final String id;
  final String type; // 'comment', 'like', 'report', 'news_approved', etc.
  final String title;
  final String body;
  final String? newsId;
  final String? commentId;
  final String? userId;
  final bool isRead;
  final DateTime createdAt;

  Notification({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    this.newsId,
    this.commentId,
    this.userId,
    this.isRead = false,
    required this.createdAt,
  });

  factory Notification.fromJson(Map<String, dynamic> json) {
    return Notification(
      id: json['id']?.toString() ?? '',
      type: json['type'] ?? '',
      title: json['title'] ?? '',
      body: json['body'] ?? '',
      newsId: json['news_id'] ?? json['newsId'],
      commentId: json['comment_id'] ?? json['commentId'],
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
      'title': title,
      'body': body,
      'news_id': newsId,
      'comment_id': commentId,
      'user_id': userId,
      'is_read': isRead,
      'created_at': createdAt.toIso8601String(),
    };
  }

  Notification copyWith({
    String? id,
    String? type,
    String? title,
    String? body,
    String? newsId,
    String? commentId,
    String? userId,
    bool? isRead,
    DateTime? createdAt,
  }) {
    return Notification(
      id: id ?? this.id,
      type: type ?? this.type,
      title: title ?? this.title,
      body: body ?? this.body,
      newsId: newsId ?? this.newsId,
      commentId: commentId ?? this.commentId,
      userId: userId ?? this.userId,
      isRead: isRead ?? this.isRead,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

