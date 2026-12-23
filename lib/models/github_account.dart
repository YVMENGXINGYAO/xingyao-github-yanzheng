class GitHubAccount {
  final String id;
  final String username;
  final String secret;
  final String? avatarUrl;
  final DateTime createdAt;
  bool isActive;

  GitHubAccount({
    required this.id,
    required this.username,
    required this.secret,
    this.avatarUrl,
    required this.createdAt,
    this.isActive = true,
  });

  /// 从 JSON 创建 GitHubAccount
  factory GitHubAccount.fromJson(Map<String, dynamic> json) {
    return GitHubAccount(
      id: json['id'] as String,
      username: json['username'] as String,
      secret: json['secret'] as String,
      avatarUrl: json['avatarUrl'] as String?,
      createdAt: DateTime.parse(json['createdAt'] as String),
      isActive: json['isActive'] as bool? ?? true,
    );
  }

  /// 转换为 JSON
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'username': username,
      'secret': secret,
      'avatarUrl': avatarUrl,
      'createdAt': createdAt.toIso8601String(),
      'isActive': isActive,
    };
  }

  /// 复制并更新
  GitHubAccount copyWith({
    String? id,
    String? username,
    String? secret,
    String? avatarUrl,
    DateTime? createdAt,
    bool? isActive,
  }) {
    return GitHubAccount(
      id: id ?? this.id,
      username: username ?? this.username,
      secret: secret ?? this.secret,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      createdAt: createdAt ?? this.createdAt,
      isActive: isActive ?? this.isActive,
    );
  }
}
