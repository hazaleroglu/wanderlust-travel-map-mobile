import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:wanderlust_mobile/features/runtime_config/domain/app_runtime_config.dart';
import 'package:wanderlust_mobile/features/runtime_config/presentation/runtime_config_controller.dart';

const _playStoreUrl =
    'https://play.google.com/store/apps/details?id=com.wanderlusttravelguide.app';

/// The installed `major.minor.patch` version, e.g. `1.0.0`.
final installedAppVersionProvider = FutureProvider<String>(
  (ref) async => (await PackageInfo.fromPlatform()).version,
);

class AppUpdateRequirement {
  const AppUpdateRequirement({this.storeUrl});

  /// Where to update; null when no store link is configured yet.
  final String? storeUrl;
}

/// Non-null while this install is below the remotely configured minimum
/// version. Missing config or version information never blocks the app.
final requiredUpdateProvider = Provider<AppUpdateRequirement?>((ref) {
  final config = ref.watch(runtimeConfigProvider).value;
  final version = ref.watch(installedAppVersionProvider).value;
  if (config == null || version == null) return null;
  return requiredUpdateFor(config, version, defaultTargetPlatform);
});

@visibleForTesting
AppUpdateRequirement? requiredUpdateFor(
  AppRuntimeConfig config,
  String installedVersion,
  TargetPlatform platform,
) {
  final isIOS = platform == TargetPlatform.iOS;
  final policy = isIOS ? config.iosUpdate : config.androidUpdate;
  if (!policy.requiresUpdate(installedVersion)) return null;
  return AppUpdateRequirement(
    storeUrl: policy.storeUrl ?? (isIOS ? null : _playStoreUrl),
  );
}
