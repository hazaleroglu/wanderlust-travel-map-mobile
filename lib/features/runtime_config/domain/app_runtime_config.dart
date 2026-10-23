import 'package:wanderlust_mobile/features/runtime_config/domain/app_update_policy.dart';

class AppRuntimeConfig {
  const AppRuntimeConfig({
    required this.ads,
    this.iosUpdate = AppUpdatePolicy.none,
    this.androidUpdate = AppUpdatePolicy.none,
    this.updatedAt,
  });

  final AdsRuntimeConfig ads;
  final AppUpdatePolicy iosUpdate;
  final AppUpdatePolicy androidUpdate;
  final DateTime? updatedAt;

  static const safeDefaults = AppRuntimeConfig(
    ads: AdsRuntimeConfig.disabled,
  );

  factory AppRuntimeConfig.fromJson(Map<String, dynamic> json) {
    final rawAds = json['ads'];
    final rawUpdate = json['update'];
    final update = rawUpdate is Map ? rawUpdate : const <String, dynamic>{};
    return AppRuntimeConfig(
      ads: rawAds is Map
          ? AdsRuntimeConfig.fromJson(Map<String, dynamic>.from(rawAds))
          : AdsRuntimeConfig.disabled,
      iosUpdate: AppUpdatePolicy.fromJson(update['ios']),
      androidUpdate: AppUpdatePolicy.fromJson(update['android']),
      updatedAt: DateTime.tryParse(json['updatedAt']?.toString() ?? ''),
    );
  }

  Map<String, dynamic> toJson() => {
        'ads': ads.toJson(),
        'update': {
          'ios': iosUpdate.toJson(),
          'android': androidUpdate.toJson(),
        },
        if (updatedAt != null) 'updatedAt': updatedAt!.toIso8601String(),
      };
}

class AdsRuntimeConfig {
  const AdsRuntimeConfig({
    required this.enabled,
    required this.rewardedEnabled,
    required this.nativeEnabled,
    required this.interstitialEnabled,
    required this.appOpenEnabled,
    required this.minimumActionsBetweenInterstitials,
  });

  static const disabled = AdsRuntimeConfig(
    enabled: false,
    rewardedEnabled: false,
    nativeEnabled: false,
    interstitialEnabled: false,
    appOpenEnabled: false,
    minimumActionsBetweenInterstitials: 0,
  );

  final bool enabled;
  final bool rewardedEnabled;
  final bool nativeEnabled;
  final bool interstitialEnabled;
  final bool appOpenEnabled;
  final int minimumActionsBetweenInterstitials;

  factory AdsRuntimeConfig.fromJson(Map<String, dynamic> json) {
    final enabled = json['enabled'] == true;
    if (!enabled) return disabled;
    final frequency = json['minimumActionsBetweenInterstitials'];
    return AdsRuntimeConfig(
      enabled: true,
      rewardedEnabled: json['rewardedEnabled'] == true,
      nativeEnabled: json['nativeEnabled'] == true,
      interstitialEnabled: json['interstitialEnabled'] == true,
      appOpenEnabled: json['appOpenEnabled'] == true,
      minimumActionsBetweenInterstitials:
          frequency is int ? frequency.clamp(0, 1000) : 0,
    );
  }

  Map<String, dynamic> toJson() => {
        'enabled': enabled,
        'rewardedEnabled': rewardedEnabled,
        'nativeEnabled': nativeEnabled,
        'interstitialEnabled': interstitialEnabled,
        'appOpenEnabled': appOpenEnabled,
        'minimumActionsBetweenInterstitials':
            minimumActionsBetweenInterstitials,
      };
}
