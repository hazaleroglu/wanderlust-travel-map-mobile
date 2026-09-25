import 'package:flutter_test/flutter_test.dart';
import 'package:wanderlust_mobile/features/auth/domain/auth_user.dart';

void main() {
  test('parses persisted avatar URL without losing the fallback avatar', () {
    final user = AuthUser.fromJson({
      'id': 'user-1',
      'email': 'traveler@example.com',
      'displayName': 'Gezgin',
      'avatar': '🧭',
      'avatarUrl': '/uploads/avatars/user-1.jpg',
    });

    expect(user.avatarUrl, '/uploads/avatars/user-1.jpg');
    expect(user.avatar, '🧭');
  });

  test('uses a stable avatar fallback when the API omits avatar', () {
    final user = AuthUser.fromJson({
      'id': 'user-1',
      'email': 'traveler@example.com',
      'displayName': 'Gezgin',
    });

    expect(user.avatar, '🧭');
    expect(user.avatarUrl, isNull);
  });
}
