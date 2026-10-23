import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wanderlust_mobile/features/runtime_config/domain/app_runtime_config.dart';
import 'package:wanderlust_mobile/features/runtime_config/domain/app_update_policy.dart';
import 'package:wanderlust_mobile/features/runtime_config/presentation/app_update_controller.dart';

void main() {
  test('compares versions numerically, not alphabetically', () {
    const policy = AppUpdatePolicy(minimumVersion: '1.10.0');

    expect(policy.requiresUpdate('1.9.9'), isTrue);
    expect(policy.requiresUpdate('1.10.0'), isFalse);
    expect(policy.requiresUpdate('1.10.0+42'), isFalse);
    expect(policy.requiresUpdate('2.0.0'), isFalse);
  });

  test('missing or malformed versions never block the app', () {
    expect(AppUpdatePolicy.none.requiresUpdate('0.0.1'), isFalse);
    expect(
      const AppUpdatePolicy(minimumVersion: '2.0.0').requiresUpdate('dev'),
      isFalse,
    );
    expect(
      AppUpdatePolicy.fromJson({'minimumVersion': 'latest'}).minimumVersion,
      isNull,
    );
  });

  test('parses the per-platform policy and ignores non-HTTPS store links', () {
    final config = AppRuntimeConfig.fromJson({
      'update': {
        'ios': {
          'minimumVersion': '1.2.0',
          'storeUrl': 'https://apps.apple.com/app/id1',
        },
        'android': {'minimumVersion': '1.1.0', 'storeUrl': 'http://x.test'},
      },
    });

    expect(config.iosUpdate.minimumVersion, '1.2.0');
    expect(config.iosUpdate.storeUrl, 'https://apps.apple.com/app/id1');
    expect(config.androidUpdate.storeUrl, isNull);
    expect(
      AppRuntimeConfig.fromJson(config.toJson()).iosUpdate.minimumVersion,
      '1.2.0',
    );
  });

  test('requires an update only on the platform whose minimum is higher', () {
    final config = AppRuntimeConfig.fromJson({
      'update': {
        'ios': {'minimumVersion': '1.1.0'},
        'android': {'minimumVersion': '1.0.0'},
      },
    });

    final ios = requiredUpdateFor(config, '1.0.0', TargetPlatform.iOS);
    expect(ios, isNotNull);
    expect(ios!.storeUrl, isNull);
    expect(requiredUpdateFor(config, '1.0.0', TargetPlatform.android), isNull);
  });

  test('Android falls back to the Play Store listing', () {
    final config = AppRuntimeConfig.fromJson({
      'update': {
        'android': {'minimumVersion': '9.0.0'},
      },
    });

    expect(
      requiredUpdateFor(config, '1.0.0', TargetPlatform.android)?.storeUrl,
      contains('id=com.wanderlusttravelguide.app'),
    );
  });
}
