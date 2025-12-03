class User {
  final String id;
  final String name;
  final String email;
  final String? avatar;
  final String? phone;
  final String role; // 'user' or 'admin'
  final DateTime createdAt;
  final bool isBanned;
  final bool isSuspended;
  final DateTime? suspensionUntil;
  final int warnings; // Jumlah warning yang diterima
  final bool isTrusted; // User terpercaya bisa auto-publish

  User({
    required this.id,
    required this.name,
    required this.email,
    this.avatar,
    this.phone,
    required this.role,
    required this.createdAt,
    this.isBanned = false,
    this.isSuspended = false,
    this.suspensionUntil,
    this.warnings = 0,
    this.isTrusted = false,
  });

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id']?.toString() ?? '',
      name: json['name'] ?? '',
      email: json['email'] ?? '',
      avatar: json['avatar'],
      phone: json['phone'],
      role: json['role'] ?? 'user',
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'])
          : DateTime.now(),
      isBanned: json['is_banned'] ?? json['isBanned'] ?? false,
      isSuspended: json['is_suspended'] ?? json['isSuspended'] ?? false,
      suspensionUntil: json['suspension_until'] != null
          ? DateTime.parse(json['suspension_until'])
          : json['suspensionUntil'] != null
          ? DateTime.parse(json['suspensionUntil'])
          : null,
      warnings: json['warnings'] ?? 0,
      isTrusted: json['is_trusted'] ?? json['isTrusted'] ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'avatar': avatar,
      'phone': phone,
      'role': role,
      'created_at': createdAt.toIso8601String(),
      'is_banned': isBanned,
      'is_suspended': isSuspended,
      'suspension_until': suspensionUntil?.toIso8601String(),
      'warnings': warnings,
      'is_trusted': isTrusted,
    };
  }

  User copyWith({
    String? id,
    String? name,
    String? email,
    String? avatar,
    String? phone,
    String? role,
    DateTime? createdAt,
    bool? isBanned,
    bool? isSuspended,
    DateTime? suspensionUntil,
    int? warnings,
    bool? isTrusted,
  }) {
    return User(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      avatar: avatar ?? this.avatar,
      phone: phone ?? this.phone,
      role: role ?? this.role,
      createdAt: createdAt ?? this.createdAt,
      isBanned: isBanned ?? this.isBanned,
      isSuspended: isSuspended ?? this.isSuspended,
      suspensionUntil: suspensionUntil ?? this.suspensionUntil,
      warnings: warnings ?? this.warnings,
      isTrusted: isTrusted ?? this.isTrusted,
    );
  }
}
