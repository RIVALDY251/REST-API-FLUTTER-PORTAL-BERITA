class News {
  final String id;
  final String title;
  final String content;
  final String? imageUrl;
  final String category;
  final String authorId;
  final String authorName;
  final String? channelLink;
  final DateTime createdAt;
  final DateTime updatedAt;
  final int views;
  final int commentCount;
  final int likes;
  final bool isLiked;
  final bool isFeatured;
  final List<String> tags;
  final String status; // 'draft', 'published', 'archived'

  News({
    required this.id,
    required this.title,
    required this.content,
    this.imageUrl,
    required this.category,
    required this.authorId,
    required this.authorName,
    this.channelLink,
    required this.createdAt,
    required this.updatedAt,
    this.views = 0,
    this.commentCount = 0,
    this.likes = 0,
    this.isLiked = false,
    this.isFeatured = false,
    this.tags = const [],
    this.status = 'published',
  });

  factory News.fromJson(Map<String, dynamic> json) {
    return News(
      id: json['id']?.toString() ?? '',
      title: json['title'] ?? '',
      content: json['content'] ?? '',
      imageUrl: json['image_url'] ?? json['imageUrl'],
      category: json['category'] ?? 'General',
      authorId: json['author_id']?.toString() ?? json['authorId'] ?? '',
      authorName: json['author_name'] ?? json['authorName'] ?? 'Anonymous',
      channelLink: json['channel_link'] ?? json['channelLink'],
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'])
          : DateTime.now(),
      updatedAt: json['updated_at'] != null
          ? DateTime.parse(json['updated_at'])
          : DateTime.now(),
      views: json['views'] ?? 0,
      commentCount: json['comment_count'] ?? json['commentCount'] ?? 0,
      likes: json['likes'] ?? 0,
      isLiked: json['is_liked'] ?? json['isLiked'] ?? false,
      isFeatured: json['is_featured'] ?? json['isFeatured'] ?? false,
      tags: json['tags'] != null 
          ? List<String>.from(json['tags']) 
          : [],
      status: json['status'] ?? 'published',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'content': content,
      'image_url': imageUrl,
      'category': category,
      'author_id': authorId,
      'author_name': authorName,
      'channel_link': channelLink,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
      'views': views,
      'comment_count': commentCount,
      'likes': likes,
      'is_liked': isLiked,
      'is_featured': isFeatured,
      'tags': tags,
      'status': status,
    };
  }

  String get shortContent {
    if (content.length <= 150) return content;
    return '${content.substring(0, 150)}...';
  }

  // Estimasi waktu baca (rata-rata 200 kata per menit)
  int get readingTimeMinutes {
    final wordCount = content.split(' ').length;
    return (wordCount / 200).ceil();
  }

  News copyWith({
    String? id,
    String? title,
    String? content,
    String? imageUrl,
    String? category,
    String? authorId,
    String? authorName,
    String? channelLink,
    DateTime? createdAt,
    DateTime? updatedAt,
    int? views,
    int? commentCount,
    int? likes,
    bool? isLiked,
    bool? isFeatured,
    List<String>? tags,
    String? status,
  }) {
    return News(
      id: id ?? this.id,
      title: title ?? this.title,
      content: content ?? this.content,
      imageUrl: imageUrl ?? this.imageUrl,
      category: category ?? this.category,
      authorId: authorId ?? this.authorId,
      authorName: authorName ?? this.authorName,
      channelLink: channelLink ?? this.channelLink,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      views: views ?? this.views,
      commentCount: commentCount ?? this.commentCount,
      likes: likes ?? this.likes,
      isLiked: isLiked ?? this.isLiked,
      isFeatured: isFeatured ?? this.isFeatured,
      tags: tags ?? this.tags,
      status: status ?? this.status,
    );
  }
}

