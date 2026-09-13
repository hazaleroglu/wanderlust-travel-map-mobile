import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wanderlust_mobile/core/network/network_providers.dart';

final onboardingControllerProvider =
    AsyncNotifierProvider<OnboardingController, bool>(
  OnboardingController.new,
);

class OnboardingController extends AsyncNotifier<bool> {
  static const _storageKey = 'wanderlust_onboarding_completed_v1';

  @override
  Future<bool> build() async =>
      await ref.read(secureStorageProvider).read(key: _storageKey) == 'true';

  Future<void> complete() async {
    await ref.read(secureStorageProvider).write(
          key: _storageKey,
          value: 'true',
        );
    state = const AsyncData(true);
  }
}
