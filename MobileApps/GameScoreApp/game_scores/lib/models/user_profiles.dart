
class UserProfile {
  final String id;
  final String username; 
  final DateTime? createdAt;

  const UserProfile({
    required this.id,
    required this.username,
    this.createdAt,
  });

  factory UserProfile.fromMap(Map<String, dynamic> json) {
    return UserProfile(
      id: json['id'] as String,
      username: json['username'] as String,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : null,
    );
  }
}

