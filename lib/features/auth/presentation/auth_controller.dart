import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wanderlust_mobile/core/network/api_client.dart';
import 'package:wanderlust_mobile/core/network/network_providers.dart';
import 'package:wanderlust_mobile/features/auth/domain/auth_user.dart';

final authControllerProvider = AsyncNotifierProvider<AuthController, AuthUser?>(
  AuthController.new,
);

class AuthController extends AsyncNotifier<AuthUser?> {
  ApiClient get _api => ref.read(apiClientProvider);

  @override
  Future<AuthUser?> build() async {
    if (!await _api.hasSession) return null;
    try {
      final response = await _api.get('/users/me');
      return AuthUser.fromJson(Map<String, dynamic>.from(response.data as Map));
    } on ApiException {
      await _api.clearSession();
      return null;
    }
  }

  Future<void> login({required String email, required String password}) =>
      _authenticate(
        '/auth/login',
        {'email': email.trim(), 'password': password},
      );

  Future<void> register({
    required String email,
    required String password,
    required String displayName,
  }) =>
      _authenticate('/auth/register', {
        'email': email.trim(),
        'password': password,
        'displayName': displayName.trim(),
        'avatar': '🧭',
      });

  Future<void> _authenticate(String path, Map<String, dynamic> body) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final response = await _api.post(path, data: body, authenticated: false);
      final json = Map<String, dynamic>.from(response.data as Map);
      await _api.saveSession(json);
      return AuthUser.fromJson(Map<String, dynamic>.from(json['user'] as Map));
    });
  }

  Future<void> logout() async {
    state = const AsyncLoading();
    await _api.revokeSession();
    state = const AsyncData(null);
  }
}
