import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wanderlust_mobile/core/database/database_provider.dart';
import 'package:wanderlust_mobile/core/network/network_providers.dart';
import 'package:wanderlust_mobile/features/content/data/api_content_repository.dart';
import 'package:wanderlust_mobile/features/content/domain/app_content.dart';
import 'package:wanderlust_mobile/features/content/domain/content_repository.dart';
import 'package:wanderlust_mobile/features/settings/presentation/app_settings_controller.dart';

final contentRepositoryProvider = Provider<ContentRepository>(
  (ref) => ApiContentRepository(
    ref.watch(databaseProvider),
    ref.watch(apiClientProvider),
  ),
);

final appContentProvider =
    AsyncNotifierProvider<AppContentController, AppContent>(
  AppContentController.new,
);

class AppContentController extends AsyncNotifier<AppContent> {
  @override
  Future<AppContent> build() async {
    final repository = ref.watch(contentRepositoryProvider);
    final locale = ref.watch(appSettingsProvider).value?.localeCode ?? 'tr-TR';
    final bundled = await _bundled(locale);
    final cached = await repository.cached(locale: locale);
    if (cached != null) {
      unawaited(Future<void>(refresh));
      return _merge(bundled, cached);
    }
    return _merge(bundled, await repository.load(locale: locale));
  }

  Future<void> refresh() async {
    state = await AsyncValue.guard(
      () {
        final locale =
            ref.read(appSettingsProvider).value?.localeCode ?? 'tr-TR';
        return ref.read(contentRepositoryProvider).load(locale: locale).then(
              (remote) async => _merge(await _bundled(locale), remote),
            );
      },
    );
  }

  Future<AppContent> _bundled(String locale) async {
    final raw = await rootBundle.loadString(
      'assets/content/content.$locale.json',
    );
    return AppContent.fromRemote(
      entries: Map<String, dynamic>.from(jsonDecode(raw) as Map),
      version: 'bundled:$locale',
      locale: locale,
    );
  }

  AppContent _merge(AppContent bundled, AppContent remote) => AppContent(
        entries: {...bundled.entries, ...remote.entries},
        version: remote.version,
        locale: bundled.locale,
      );
}

extension AppContentValue on AsyncValue<AppContent> {
  AppContent get valueOrFallback => value ?? AppContent.fallback;
}
