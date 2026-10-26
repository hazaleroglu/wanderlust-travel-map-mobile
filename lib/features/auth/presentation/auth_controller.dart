import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wanderlust_mobile/core/network/api_client.dart';
import 'package:wanderlust_mobile/core/network/network_providers.dart';
import 'package:wanderlust_mobile/core/storage/fresh_install_guard.dart';
import 'package:wanderlust_mobile/features/auth/domain/auth_user.dart';

final authControllerProvider = AsyncNotifierProvider<AuthController, AuthUser?>(
  AuthController.new,
  // A failed session restore (server down, no cached profile) must show the
  // sign-in screen right away instead of retrying behind the splash screen.
  retry: (_, __) => null,
);

/// Stable account identity used to scope all user-owned providers and caches.
/// Selecting only the id avoids rebuilding them for profile-only changes.
final activeUserIdProvider = Provider<String?>((ref) {
  return ref.watch(
    authControllerProvider.select((auth) => auth.value?.id),
  );
});

class RegistrationChallenge {
  const RegistrationChallenge({
    required this.email,
    required this.expiresIn,
    this.devCode,
  });

  final String email;
  final int expiresIn;
  final String? devCode;

  factory RegistrationChallenge.fromJson(Map<String, dynamic> json) =>
      RegistrationChallenge(
        email: json['email'] as String,
        expiresIn: json['expiresIn'] as int? ?? 900,
        devCode: json['devCode'] as String?,
      );
}

class AuthController extends AsyncNotifier<AuthUser?> {
  static const _cachedUserKey = 'wanderlust_cached_user';

  ApiClient get _api => ref.read(apiClientProvider);

  @override
  Future<AuthUser?> build() async {
    final subscription = _api.sessionExpired.listen((_) {
      unawaited(_deleteCachedUser());
      state = const AsyncData(null);
    });
    ref.onDispose(subscription.cancel);

    await ref.watch(freshInstallGuardProvider.future);
    if (!await _api.hasSession) return null;
    try {
      final response = await _api.get('/users/me');
      return await _remember(
        AuthUser.fromJson(Map<String, dynamic>.from(response.data as Map)),
      );
    } on ApiException catch (error) {
      if (_isSessionRejected(error)) {
        await _api.clearSession();
        await _deleteCachedUser();
        return null;
      }
      // Offline launch or a temporary server failure: keep the session and
      // continue with the last known profile when one is available.
      final cached = await _readCachedUser();
      if (cached != null) return cached;
      rethrow;
    }
  }

  bool _isSessionRejected(ApiException error) =>
      error.statusCode == 401 ||
      error.statusCode == 403 ||
      error.statusCode == 404;

  Future<AuthUser> _remember(AuthUser user) async {
    try {
      await ref.read(secureStorageProvider).write(
            key: _cachedUserKey,
            value: jsonEncode(user.toJson()),
          );
    } on Object {
      // The profile cache only improves offline launches.
    }
    return user;
  }

  Future<AuthUser?> _readCachedUser() async {
    try {
      final raw = await ref.read(secureStorageProvider).read(
            key: _cachedUserKey,
          );
      if (raw == null) return null;
      return AuthUser.fromJson(
        Map<String, dynamic>.from(jsonDecode(raw) as Map),
      );
    } on Object {
      return null;
    }
  }

  Future<void> _deleteCachedUser() async {
    try {
      await ref.read(secureStorageProvider).delete(key: _cachedUserKey);
    } on Object {
      // A stale cache is ignored once no session exists.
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

  Future<RegistrationChallenge> requestRegistration({
    required String email,
    required String password,
    required String displayName,
    required String homeCountry,
  }) async {
    final response = await _api.post(
      '/auth/register',
      data: {
        'email': email.trim(),
        'password': password,
        'displayName': displayName.trim(),
        'avatar': '🧭',
        'homeCountry': homeCountry,
      },
      authenticated: false,
    );
    return RegistrationChallenge.fromJson(
      Map<String, dynamic>.from(response.data as Map),
    );
  }

  Future<RegistrationChallenge> resendRegistrationCode(String email) async {
    final response = await _api.post(
      '/auth/resend-registration-code',
      data: {'email': email.trim()},
      authenticated: false,
    );
    return RegistrationChallenge.fromJson(
      Map<String, dynamic>.from(response.data as Map),
    );
  }

  Future<void> verifyRegistration({
    required String email,
    required String code,
    Uint8List? avatarBytes,
    String? avatarFilename,
  }) async {
    try {
      final response = await _api.post(
        '/auth/verify-registration',
        data: {'email': email.trim(), 'code': code.trim()},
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
          // The verified account and session remain valid if an optional
          // profile photo cannot be uploaded.
        }
      }
      state = AsyncData(await _remember(user));
    } catch (error, stackTrace) {
      Error.throwWithStackTrace(error, stackTrace);
    }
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
        await _remember(
          AuthUser.fromJson(Map<String, dynamic>.from(response.data as Map)),
        ),
      );
    } catch (error, stackTrace) {
      // Profile mutations must never turn an authenticated session into an
      // auth error state; the screen can report the upload error locally.
      state = AsyncData(currentUser);
      Error.throwWithStackTrace(error, stackTrace);
    }
  }

  Future<void> updateHomeCountry(String code) async {
    final currentUser = state.value;
    if (currentUser == null) {
      throw const ApiException(
        'Active session required.',
        code: 'AUTH_SESSION_REQUIRED',
      );
    }
    if (code == currentUser.homeCountry) return;
    final response = await _api.patch(
      '/users/me',
      data: {'homeCountry': code},
    );
    state = AsyncData(
      await _remember(
        AuthUser.fromJson(Map<String, dynamic>.from(response.data as Map)),
      ),
    );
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
        await _remember(
          AuthUser.fromJson(Map<String, dynamic>.from(response.data as Map)),
        ),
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
      return _remember(
        AuthUser.fromJson(Map<String, dynamic>.from(json['user'] as Map)),
      );
    });
  }

  Future<void> logout() async {
    state = const AsyncLoading();
    try {
      await _api.revokeSession();
    } finally {
      await _deleteCachedUser();
      state = const AsyncData(null);
    }
  }

  Future<void> deleteAccount() async {
    await _api.delete('/users/me');
    await _api.clearSession();
    await _deleteCachedUser();
    state = const AsyncData(null);
  }
}
