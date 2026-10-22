import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wanderlust_mobile/core/network/network_providers.dart';
import 'package:wanderlust_mobile/core/storage/fresh_install_guard.dart';

final onboardingControllerProvider =
    AsyncNotifierProvider<OnboardingController, bool>(
  OnboardingController.new,
);

class OnboardingController extends AsyncNotifier<bool> {
  static const _storageKey = 'wanderlust_onboarding_completed_v1';

  @override
  Future<bool> build() async {
    await ref.watch(freshInstallGuardProvider.future);
    return await ref.read(secureStorageProvider).read(key: _storageKey) ==
        'true';
  }

  Future<void> complete() async {
    if (state.value == true) return;

    // Do not block the auth transition on a Keychain/Keystore write. Some
    // devices can delay or reject the first secure-storage operation.
    state = const AsyncData(true);
    try {
      await ref.read(secureStorageProvider).write(
            key: _storageKey,
            value: 'true',
          );
    } on Object catch (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stackTrace,
          library: 'onboarding',
          context: ErrorDescription(
            'while persisting the onboarding completion state',
          ),
        ),
      );
    }
  }
}
