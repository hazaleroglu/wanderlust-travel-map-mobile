import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:wanderlust_mobile/core/network/api_client.dart';

abstract interface class AppTelemetry {
  Future<void> capture(Object error, StackTrace stackTrace);
}

class HttpAppTelemetry implements AppTelemetry {
  HttpAppTelemetry() : _dio = Dio(BaseOptions(baseUrl: apiBaseUrl()));

  final Dio _dio;
  final _limiter = TelemetryRateLimiter();

  @override
  Future<void> capture(Object error, StackTrace stackTrace) async {
    final message = sanitizeTelemetryText(error.toString());
    final stack = sanitizeTelemetryText(stackTrace.toString());
    if (kDebugMode) debugPrint('Uncaught error: $message\n$stack');
    if (!_limiter.allow('${error.runtimeType}:$message')) return;
    try {
      await _dio.post<void>(
        '/telemetry/client-errors',
        data: {
          'platform': _platformName(),
          'appVersion': const String.fromEnvironment(
            'APP_VERSION',
            defaultValue: 'development',
          ),
          'errorType': error.runtimeType.toString(),
          'message': message.substring(
            0,
            message.length > 1000 ? 1000 : message.length,
          ),
          'stack': stack.substring(
            0,
            stack.length > 4000 ? 4000 : stack.length,
          ),
        },
      );
    } on DioException {
      // Telemetry must never cause a second application failure.
    }
  }
}

String _platformName() {
  if (Platform.isIOS) return 'ios';
  if (Platform.isAndroid) return 'android';
  return 'other';
}

/// Keeps a repeating failure (for example an error thrown on every frame) from
/// flooding the backend: identical errors are sent at most once per window and
/// the whole session is capped.
class TelemetryRateLimiter {
  TelemetryRateLimiter({
    this.window = const Duration(minutes: 5),
    this.sessionLimit = 50,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  final Duration window;
  final int sessionLimit;
  final DateTime Function() _now;
  final _lastSent = <String, DateTime>{};
  var _sent = 0;

  bool allow(String signature) {
    if (_sent >= sessionLimit) return false;
    final now = _now();
    final previous = _lastSent[signature];
    if (previous != null && now.difference(previous) < window) return false;
    _lastSent[signature] = now;
    _sent++;
    return true;
  }
}

@visibleForTesting
String sanitizeTelemetryText(String value) {
  var sanitized = value;
  sanitized = sanitized.replaceAll(
    RegExp(r'Bearer\s+[A-Za-z0-9._~+\-/=]+', caseSensitive: false),
    'Bearer [REDACTED]',
  );
  sanitized = sanitized.replaceAll(
    RegExp(r'eyJ[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+'),
    '[REDACTED_JWT]',
  );
  sanitized = sanitized.replaceAllMapped(
    RegExp(
      r'(password|accessToken|refreshToken|token)\s*["\x27]?\s*[:=]\s*["\x27]?[^,\s}\]]+',
      caseSensitive: false,
    ),
    (match) => '${match.group(1)}=[REDACTED]',
  );
  sanitized = sanitized.replaceAll(
    RegExp(r'\b[A-Z0-9._%+-]+@[A-Z0-9.-]+\.[A-Z]{2,}\b', caseSensitive: false),
    '[REDACTED_EMAIL]',
  );
  return sanitized;
}
