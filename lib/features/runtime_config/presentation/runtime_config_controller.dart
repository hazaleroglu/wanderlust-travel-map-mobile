import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wanderlust_mobile/core/network/network_providers.dart';
import 'package:wanderlust_mobile/features/runtime_config/domain/app_runtime_config.dart';

final runtimeConfigProvider =
    AsyncNotifierProvider<RuntimeConfigController, AppRuntimeConfig>(
  RuntimeConfigController.new,
);

class RuntimeConfigController extends AsyncNotifier<AppRuntimeConfig> {
  static const _cacheKey = 'wanderlust_runtime_config_v1';

  @override
  Future<AppRuntimeConfig> build() async {
    final cached = await _readCache();
    if (cached != null) {
      unawaited(refresh());
      return cached;
    }
    return _loadRemote();
  }

  Future<void> refresh() async {
    final config = await _loadRemote();
    if (ref.mounted) state = AsyncData(config);
  }

  Future<AppRuntimeConfig> _loadRemote() async {
    try {
      final response = await ref.read(apiClientProvider).get(
            '/config',
            authenticated: false,
          );
      final config = AppRuntimeConfig.fromJson(
        Map<String, dynamic>.from(response.data as Map),
      );
      await ref.read(secureStorageProvider).write(
            key: _cacheKey,
            value: jsonEncode(config.toJson()),
          );
      return config;
    } catch (_) {
      return await _readCache() ?? AppRuntimeConfig.safeDefaults;
    }
  }

  Future<AppRuntimeConfig?> _readCache() async {
    try {
      final raw = await ref.read(secureStorageProvider).read(key: _cacheKey);
      if (raw == null) return null;
      return AppRuntimeConfig.fromJson(
        Map<String, dynamic>.from(jsonDecode(raw) as Map),
      );
    } catch (_) {
      return null;
    }
  }
}
