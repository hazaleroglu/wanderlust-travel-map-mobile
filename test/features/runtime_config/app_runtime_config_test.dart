import 'package:flutter_test/flutter_test.dart';
import 'package:wanderlust_mobile/features/runtime_config/domain/app_runtime_config.dart';

void main() {
  test('global switch keeps every ad format disabled', () {
    final config = AppRuntimeConfig.fromJson({
      'ads': {
        'enabled': false,
        'rewardedEnabled': true,
        'nativeEnabled': true,
        'interstitialEnabled': true,
        'appOpenEnabled': true,
        'minimumActionsBetweenInterstitials': 2,
      },
    });

    expect(config.ads, same(AdsRuntimeConfig.disabled));
  });

  test('valid enabled settings are parsed and frequency is bounded', () {
    final config = AppRuntimeConfig.fromJson({
      'ads': {
        'enabled': true,
        'rewardedEnabled': true,
        'nativeEnabled': false,
        'interstitialEnabled': true,
        'appOpenEnabled': false,
        'minimumActionsBetweenInterstitials': 5000,
      },
    });

    expect(config.ads.enabled, isTrue);
    expect(config.ads.rewardedEnabled, isTrue);
    expect(config.ads.nativeEnabled, isFalse);
    expect(config.ads.minimumActionsBetweenInterstitials, 1000);
  });

  test('malformed responses fall back to ads disabled', () {
    final config = AppRuntimeConfig.fromJson({'ads': 'invalid'});
    expect(config.ads.enabled, isFalse);
  });
}
