import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:wanderlust_mobile/core/storage/app_secure_storage.dart';

class ApiException implements Exception {
  const ApiException(
    this.message, {
    this.code = 'UNKNOWN',
    this.statusCode,
    this.requestId,
  });
  final String message;
  final String code;
  final int? statusCode;
  final String? requestId;

  @override
  String toString() => message;
}

class ApiClient {
  ApiClient(this._storage)
      : _dio = Dio(
          BaseOptions(
            baseUrl: apiBaseUrl(),
            connectTimeout: const Duration(seconds: 10),
            receiveTimeout: const Duration(seconds: 20),
            followRedirects: false,
            maxRedirects: 0,
            headers: {'Accept': 'application/json'},
          ),
        );

  static const _accessKey = 'wanderlust_access_token';
  static const _refreshKey = 'wanderlust_refresh_token';

  final Dio _dio;
  final AppSecureStorage _storage;
  final _sessionExpired = StreamController<void>.broadcast();
  Future<void>? _refreshInProgress;

  /// Emits when the server rejected the stored refresh token and the local
  /// session was cleared, so the UI can return to the sign-in screen.
  Stream<void> get sessionExpired => _sessionExpired.stream;

  Future<bool> get hasSession async =>
      (await _storage.read(key: _refreshKey)) != null;

  Future<Response<dynamic>> get(String path, {bool authenticated = true}) =>
      _request('GET', path, authenticated: authenticated);

  Future<Response<dynamic>> post(
    String path, {
    Object? data,
    bool authenticated = true,
  }) =>
      _request('POST', path, data: data, authenticated: authenticated);

  Future<Response<dynamic>> patch(String path, {Object? data}) =>
      _request('PATCH', path, data: data);

  Future<Response<dynamic>> put(String path, {Object? data}) =>
      _request('PUT', path, data: data);

  Future<Response<dynamic>> delete(String path) => _request('DELETE', path);

  String? absoluteUrl(String? path) {
    if (path == null || path.isEmpty) return null;
    final base = Uri.parse(_dio.options.baseUrl);
    final parsed = Uri.tryParse(path);
    if (parsed == null) return null;
    final resolved = parsed.hasScheme
        ? parsed
        : base.replace(path: path.startsWith('/') ? path : '/$path');
    final isLocalDevelopment = !kReleaseMode &&
        resolved.scheme == 'http' &&
        const {'localhost', '127.0.0.1', '10.0.2.2'}.contains(resolved.host);
    if (resolved.scheme != 'https' && !isLocalDevelopment) return null;
    if (resolved.host != base.host) return null;
    return resolved.toString();
  }

  Future<void> saveSession(Map<String, dynamic> json) async {
    await Future.wait([
      _storage.write(key: _accessKey, value: json['accessToken'] as String),
      _storage.write(key: _refreshKey, value: json['refreshToken'] as String),
    ]);
  }

  Future<void> clearSession() async {
    await Future.wait([
      _storage.delete(key: _accessKey),
      _storage.delete(key: _refreshKey),
    ]);
  }

  Future<void> revokeSession() async {
    final refreshToken = await _storage.read(key: _refreshKey);
    if (refreshToken != null) {
      try {
        await _dio.post<dynamic>(
          '/auth/logout',
          data: {'refreshToken': refreshToken},
        );
      } on DioException {
        // Yerel oturum her durumda kapatılır; ağ yoksa token sunucuda süresi dolana kadar kalır.
      }
    }
    await clearSession();
  }

  Future<Response<dynamic>> _request(
    String method,
    String path, {
    Object? data,
    bool authenticated = true,
    bool retry = true,
  }) async {
    try {
      final token = authenticated ? await _storage.read(key: _accessKey) : null;
      return await _dio.request<dynamic>(
        path,
        data: data,
        options: Options(
          method: method,
          headers: token == null ? null : {'Authorization': 'Bearer $token'},
        ),
      );
    } on DioException catch (error) {
      if (authenticated && retry && error.response?.statusCode == 401) {
        try {
          await _refreshOnce();
        } on DioException catch (refreshError) {
          // Only an explicit server rejection ends the session. Network and
          // server failures keep the tokens so offline users stay signed in.
          if (_isAuthRejection(refreshError)) await _expireSession();
          throw _exceptionFor(error);
        } on ApiException {
          await _expireSession();
          throw _exceptionFor(error);
        }
        return _request(
          method,
          path,
          data: data,
          authenticated: true,
          retry: false,
        );
      }
      throw _exceptionFor(error);
    }
  }

  bool _isAuthRejection(DioException error) {
    final status = error.response?.statusCode;
    return status == 400 || status == 401 || status == 403;
  }

  Future<void> _expireSession() async {
    await clearSession();
    _sessionExpired.add(null);
  }

  Future<void> _refreshOnce() async {
    final active = _refreshInProgress;
    if (active != null) return active;
    final operation = _refresh();
    _refreshInProgress = operation;
    try {
      await operation;
    } finally {
      _refreshInProgress = null;
    }
  }

  Future<void> _refresh() async {
    final refreshToken = await _storage.read(key: _refreshKey);
    if (refreshToken == null) throw const ApiException('Oturum bulunamadı.');
    final response = await _dio.post<dynamic>(
      '/auth/refresh',
      data: {'refreshToken': refreshToken},
    );
    await saveSession(Map<String, dynamic>.from(response.data as Map));
  }

  ApiException _exceptionFor(DioException error) {
    final data = error.response?.data;
    if (data is Map) {
      final message = data['message'];
      return ApiException(
        message is List
            ? message.join('\n')
            : message?.toString() ??
                'İşlem tamamlanamadı. Lütfen tekrar deneyin.',
        code: data['code']?.toString() ??
            'HTTP_${error.response?.statusCode ?? 0}',
        statusCode: error.response?.statusCode,
        requestId: data['requestId']?.toString(),
      );
    }
    if (error.type == DioExceptionType.connectionError ||
        error.type == DioExceptionType.connectionTimeout) {
      return const ApiException(
        'Sunucuya ulaşılamadı. İnternet bağlantınızı kontrol edin.',
        code: 'NETWORK_UNAVAILABLE',
      );
    }
    return ApiException(
      'İşlem tamamlanamadı. Lütfen tekrar deneyin.',
      code: 'HTTP_${error.response?.statusCode ?? 0}',
      statusCode: error.response?.statusCode,
    );
  }
}

String apiBaseUrl() {
  const configured = String.fromEnvironment('API_BASE_URL');
  return resolveApiBaseUrl(
    configured: configured,
    isRelease: kReleaseMode,
    isAndroid: Platform.isAndroid,
  );
}

@visibleForTesting
String resolveApiBaseUrl({
  required String configured,
  required bool isRelease,
  required bool isAndroid,
}) {
  final value = configured.trim();
  if (value.isEmpty) {
    return 'https://api.wanderlusttravelguide.com/api/v1';
  }
  final uri = Uri.tryParse(value);
  if (uri == null || !uri.hasAuthority || uri.host.isEmpty) {
    throw StateError('API_BASE_URL must be an absolute URL.');
  }
  if (isRelease && uri.scheme != 'https') {
    throw StateError('Release builds require an HTTPS API_BASE_URL.');
  }
  if (uri.scheme != 'https' && uri.scheme != 'http') {
    throw StateError('API_BASE_URL must use HTTP or HTTPS.');
  }
  return uri.toString().replaceFirst(RegExp(r'/+$'), '');
}
