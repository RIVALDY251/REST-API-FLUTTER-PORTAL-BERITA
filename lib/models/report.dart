class Report {
  final String id;
  final String type; // 'news', 'comment', 'user'
  final String targetId; // newsId, commentId, atau userId
  final String reporterId;
  final String reporterName;
  final String reason;
  final String? description;
  final String status; // 'pending', 'reviewed', 'resolved', 'dismissed'
  final DateTime createdAt;
  final DateTime? reviewedAt;
  final String? reviewedBy;

  Report({
    required this.id,
    required this.type,
    required this.targetId,
    required this.reporterId,
    required this.reporterName,
    required this.reason,
    this.description,
    this.status = 'pending',
    required this.createdAt,
    this.reviewedAt,
    this.reviewedBy,
  });

  factory Report.fromJson(Map<String, dynamic> json) {
    return Report(
      id: json['id']?.toString() ?? '',
      type: json['type'] ?? '',
      targetId: json['target_id']?.toString() ?? json['targetId'] ?? '',
      reporterId: json['reporter_id']?.toString() ?? json['reporterId'] ?? '',
      reporterName: json['reporter_name'] ?? json['reporterName'] ?? '',
      reason: json['reason'] ?? '',
      description: json['description'],
      status: json['status'] ?? 'pending',
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'])
          : DateTime.now(),
      reviewedAt: json['reviewed_at'] != null
          ? DateTime.parse(json['reviewed_at'])
          : null,
      reviewedBy: json['reviewed_by'] ?? json['reviewedBy'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'type': type,
      'target_id': targetId,
      'reporter_id': reporterId,
      'reporter_name': reporterName,
      'reason': reason,
      'description': description,
      'status': status,
      'created_at': createdAt.toIso8601String(),
      'reviewed_at': reviewedAt?.toIso8601String(),
      'reviewed_by': reviewedBy,
    };
  }
}

