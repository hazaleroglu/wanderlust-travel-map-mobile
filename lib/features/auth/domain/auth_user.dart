class AuthUser {
  const AuthUser({
    required this.id,
    required this.email,
    required this.displayName,
    required this.avatar,
    this.avatarUrl,
    this.homeCountry,
  });

  final String id;
  final String email;
  final String displayName;
  final String avatar;
  final String? avatarUrl;

  /// ISO 3166-1 alpha-2 country the user lives in; null for accounts made
  /// before sign-up asked for it.
  final String? homeCountry;

  factory AuthUser.fromJson(Map<String, dynamic> json) => AuthUser(
        id: json['id'] as String,
        email: json['email'] as String,
        displayName: json['displayName'] as String,
        avatar: json['avatar'] as String? ?? '🧭',
        avatarUrl: json['avatarUrl'] as String?,
        homeCountry: json['homeCountry'] as String?,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'email': email,
        'displayName': displayName,
        'avatar': avatar,
        'avatarUrl': avatarUrl,
        'homeCountry': homeCountry,
      };
}
