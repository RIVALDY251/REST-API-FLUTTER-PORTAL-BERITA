class Comment {
  final String id;
  final String newsId;
  final String userId;
  final String userName;
  final String? userAvatar;
  final String content;
  final DateTime createdAt;
  final DateTime updatedAt;
  final int likes;
  final bool isLiked;
  final String? parentId; // Untuk nested comments
  final List<Comment> replies;
  final String status; // 'pending', 'approved', 'rejected'

  Comment({
    required this.id,
    required this.newsId,
    required this.userId,
    required this.userName,
    this.userAvatar,
    required this.content,
    required this.createdAt,
    required this.updatedAt,
    this.likes = 0,
    this.isLiked = false,
    this.parentId,
    this.replies = const [],
    this.status = 'approved',
  });

  factory Comment.fromJson(Map<String, dynamic> json) {
    return Comment(
      id: json['id']?.toString() ?? '',
      newsId: json['news_id']?.toString() ?? json['newsId'] ?? '',
      userId: json['user_id']?.toString() ?? json['userId'] ?? '',
      userName: json['user_name'] ?? json['userName'] ?? 'Anonymous',
      userAvatar: json['user_avatar'] ?? json['userAvatar'],
      content: json['content'] ?? '',
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'])
          : DateTime.now(),
      updatedAt: json['updated_at'] != null
          ? DateTime.parse(json['updated_at'])
          : DateTime.now(),
      likes: json['likes'] ?? 0,
      isLiked: json['is_liked'] ?? json['isLiked'] ?? false,
      parentId: json['parent_id'] ?? json['parentId'],
      replies: json['replies'] != null
          ? (json['replies'] as List).map((r) => Comment.fromJson(r)).toList()
          : [],
      status: json['status'] ?? 'approved',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'news_id': newsId,
      'user_id': userId,
      'user_name': userName,
      'user_avatar': userAvatar,
      'content': content,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
      'likes': likes,
      'is_liked': isLiked,
      'parent_id': parentId,
      'replies': replies.map((r) => r.toJson()).toList(),
      'status': status,
    };
  }

  Comment copyWith({
    String? id,
    String? newsId,
    String? userId,
    String? userName,
    String? userAvatar,
    String? content,
    DateTime? createdAt,
    DateTime? updatedAt,
    int? likes,
    bool? isLiked,
    String? parentId,
    List<Comment>? replies,
    String? status,
  }) {
    return Comment(
      id: id ?? this.id,
      newsId: newsId ?? this.newsId,
      userId: userId ?? this.userId,
      userName: userName ?? this.userName,
      userAvatar: userAvatar ?? this.userAvatar,
      content: content ?? this.content,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      likes: likes ?? this.likes,
      isLiked: isLiked ?? this.isLiked,
      parentId: parentId ?? this.parentId,
      replies: replies ?? this.replies,
      status: status ?? this.status,
    );
  }
}

