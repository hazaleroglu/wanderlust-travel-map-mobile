import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wanderlust_mobile/core/network/api_client.dart';
import 'package:wanderlust_mobile/core/network/network_providers.dart';
import 'package:wanderlust_mobile/features/auth/domain/auth_user.dart';

final authControllerProvider = AsyncNotifierProvider<AuthController, AuthUser?>(
  AuthController.new,
);

/// Stable account identity used to scope all user-owned providers and caches.
/// Selecting only the id avoids rebuilding them for profile-only changes.
final activeUserIdProvider = Provider<String?>((ref) {
  return ref.watch(
    authControllerProvider.select((auth) => auth.value?.id),
  );
});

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

  Future<void> requestPasswordReset(String email) async {
    await _api.post(
      '/auth/forgot-password',
      data: {'email': email.trim()},
      authenticated: false,
    );
  }

  Future<void> resetPassword({
    required String email,
    required String code,
    required String password,
  }) async {
    await _api.post(
      '/auth/reset-password',
      data: {
        'email': email.trim(),
        'code': code.trim(),
        'password': password,
      },
      authenticated: false,
    );
  }

  Future<void> register({
    required String email,
    required String password,
    required String displayName,
    Uint8List? avatarBytes,
    String? avatarFilename,
  }) async {
    state = await AsyncValue.guard(() async {
      final response = await _api.post(
        '/auth/register',
        data: {
          'email': email.trim(),
          'password': password,
          'displayName': displayName.trim(),
          'avatar': '🧭',
        },
        authenticated: false,
      );
      final json = Map<String, dynamic>.from(response.data as Map);
      await _api.saveSession(json);
      var user = AuthUser.fromJson(
        Map<String, dynamic>.from(json['user'] as Map),
      );
      if (avatarBytes != null) {
        try {
          final avatarResponse = await _api.post(
            '/users/me/avatar',
            data: FormData.fromMap({
              'file': MultipartFile.fromBytes(
                avatarBytes,
                filename: avatarFilename ?? 'profile.jpg',
              ),
            }),
          );
          user = AuthUser.fromJson(
            Map<String, dynamic>.from(avatarResponse.data as Map),
          );
        } on ApiException {
          // The account is already created. An optional avatar failure must not
          // invalidate the new authenticated session.
        }
      }
      return user;
    });
  }

  Future<void> uploadAvatar(Uint8List bytes, {required String filename}) async {
    final currentUser = state.value;
    if (currentUser == null) {
      throw const ApiException(
        'Active session required.',
        code: 'AUTH_SESSION_REQUIRED',
      );
    }
    try {
      final response = await _api.post(
        '/users/me/avatar',
        data: FormData.fromMap({
          'file': MultipartFile.fromBytes(bytes, filename: filename),
        }),
      );
      state = AsyncData(
        AuthUser.fromJson(Map<String, dynamic>.from(response.data as Map)),
      );
    } catch (error, stackTrace) {
      // Profile mutations must never turn an authenticated session into an
      // auth error state; the screen can report the upload error locally.
      state = AsyncData(currentUser);
      Error.throwWithStackTrace(error, stackTrace);
    }
  }

  Future<void> updateDisplayName(String displayName) async {
    final currentUser = state.value;
    if (currentUser == null) {
      throw const ApiException(
        'Active session required.',
        code: 'AUTH_SESSION_REQUIRED',
      );
    }
    final normalizedName = displayName.trim();
    if (normalizedName == currentUser.displayName.trim()) return;
    try {
      final response = await _api.patch(
        '/users/me',
        data: {'displayName': normalizedName},
      );
      state = AsyncData(
        AuthUser.fromJson(Map<String, dynamic>.from(response.data as Map)),
      );
    } catch (error, stackTrace) {
      state = AsyncData(currentUser);
      Error.throwWithStackTrace(error, stackTrace);
    }
  }

  Future<void> _authenticate(String path, Map<String, dynamic> body) async {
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

  Future<void> deleteAccount() async {
    await _api.delete('/users/me');
    await _api.clearSession();
    state = const AsyncData(null);
  }
}
