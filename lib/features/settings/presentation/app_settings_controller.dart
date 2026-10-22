import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wanderlust_mobile/core/database/database_provider.dart';

class AppSettings {
  const AppSettings({
    this.themeMode = ThemeMode.dark,
    this.notificationsEnabled = true,
    this.localeCode = 'tr-TR',
  });

  final ThemeMode themeMode;
  final bool notificationsEnabled;
  final String localeCode;

  Locale get locale => Locale(localeCode.split('-').first);

  AppSettings copyWith({
    ThemeMode? themeMode,
    bool? notificationsEnabled,
    String? localeCode,
  }) =>
      AppSettings(
        themeMode: themeMode ?? this.themeMode,
        notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
        localeCode: localeCode ?? this.localeCode,
      );
}

/// The active content locale. Watching only the code keeps locale-dependent
/// providers from rebuilding when unrelated settings such as the theme change.
/// Until settings load it uses the same system-based default as [build], so a
/// first launch does not synchronize data for a locale it will not keep.
final activeLocaleCodeProvider = Provider<String>((ref) {
  return ref.watch(appSettingsProvider.select((s) => s.value?.localeCode)) ??
      _systemLocaleCode();
});

String _systemLocaleCode() =>
    WidgetsBinding.instance.platformDispatcher.locale.languageCode == 'en'
        ? 'en-US'
        : 'tr-TR';

final appSettingsProvider =
    AsyncNotifierProvider<AppSettingsController, AppSettings>(
  AppSettingsController.new,
);

class AppSettingsController extends AsyncNotifier<AppSettings> {
  static const _themeKey = 'settings.themeMode';
  static const _notificationsKey = 'settings.notificationsEnabled';
  static const _localeKey = 'settings.locale';

  @override
  Future<AppSettings> build() async {
    final database = ref.watch(databaseProvider);
    final theme = await database.metadataValue(_themeKey);
    final notifications = await database.metadataValue(_notificationsKey);
    final savedLocale = await database.metadataValue(_localeKey);
    return AppSettings(
      themeMode: switch (theme) {
        'light' => ThemeMode.light,
        'system' => ThemeMode.system,
        _ => ThemeMode.dark,
      },
      notificationsEnabled: notifications != 'false',
      localeCode: savedLocale ?? _systemLocaleCode(),
    );
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    final current = state.value ?? const AppSettings();
    state = AsyncData(current.copyWith(themeMode: mode));
    await ref.read(databaseProvider).setMetadataValue(_themeKey, mode.name);
  }

  Future<void> setNotificationsEnabled(bool enabled) async {
    final current = state.value ?? const AppSettings();
    state = AsyncData(current.copyWith(notificationsEnabled: enabled));
    await ref
        .read(databaseProvider)
        .setMetadataValue(_notificationsKey, enabled.toString());
  }

  Future<void> setLocale(String localeCode) async {
    if (localeCode != 'tr-TR' && localeCode != 'en-US') return;
    final current = state.value ?? const AppSettings();
    state = AsyncData(current.copyWith(localeCode: localeCode));
    await ref.read(databaseProvider).setMetadataValue(_localeKey, localeCode);
  }
}
