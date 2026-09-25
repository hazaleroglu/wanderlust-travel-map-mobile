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
    if (kDebugMode) debugPrint('Uncaught error: $error\n$stackTrace');
    final message = error.toString();
    final stack = stackTrace.toString();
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
