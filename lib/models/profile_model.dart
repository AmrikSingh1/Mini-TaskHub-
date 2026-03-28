class Profile {
  final String id;
  final String username;
  final String? fullName;
  final String? avatarUrl;
  final DateTime? lastSeen;

  Profile({
    required this.id,
    required this.username,
    this.fullName,
    this.avatarUrl,
    this.lastSeen,
  });

  factory Profile.fromJson(Map<String, dynamic> json) {
    return Profile(
      id: json['id'] as String,
      username: json['username'] as String,
      fullName: json['full_name'] as String?,
      avatarUrl: json['avatar_url'] as String?,
      lastSeen: json['last_seen'] != null
          ? DateTime.tryParse(json['last_seen'].toString())
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'username': username,
      'full_name': fullName,
      'avatar_url': avatarUrl,
    };
  }
}
