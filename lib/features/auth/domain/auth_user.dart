class AuthUser {
  const AuthUser({
    required this.id,
    required this.email,
    required this.displayName,
    required this.avatar,
  });

  final String id;
  final String email;
  final String displayName;
  final String avatar;

  factory AuthUser.fromJson(Map<String, dynamic> json) => AuthUser(
        id: json['id'] as String,
        email: json['email'] as String,
        displayName: json['displayName'] as String,
        avatar: json['avatar'] as String? ?? '🧭',
      );
}
