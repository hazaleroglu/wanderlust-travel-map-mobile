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

  @override
  Future<void> capture(Object error, StackTrace stackTrace) async {
    final message = sanitizeTelemetryText(error.toString());
    final stack = sanitizeTelemetryText(stackTrace.toString());
    if (kDebugMode) debugPrint('Uncaught error: $message\n$stack');
    try {
      await _dio.post<void>(
        '/telemetry/client-errors',
        data: {
          'platform': Platform.isIOS ? 'ios' : 'android',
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
