import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wanderlust_mobile/core/storage/app_secure_storage.dart';
import 'package:wanderlust_mobile/features/achievements/application/store_review_prompter.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('shouldRequestStoreReview', () {
    final now = DateTime(2026, 10, 24);

    test('asks on the first badge', () {
      expect(shouldRequestStoreReview(const [], now), isTrue);
    });

    test('waits for the interval between prompts', () {
      expect(
        shouldRequestStoreReview([now.subtract(const Duration(days: 30))], now),
        isFalse,
      );
      expect(
        shouldRequestStoreReview([now.subtract(storeReviewInterval)], now),
        isTrue,
      );
    });

    test('stops after the maximum number of prompts', () {
      final previous = [
        for (var i = maxStoreReviewRequests; i > 0; i--)
          now.subtract(Duration(days: 400 * i)),
      ];
      expect(shouldRequestStoreReview(previous, now), isFalse);
    });
  });

  group('StoreReviewPrompter', () {
    late int requests;
    late DateTime now;
    late bool available;

    StoreReviewPrompter prompter() => StoreReviewPrompter(
          storage: const AppSecureStorage(FlutterSecureStorage()),
          isAvailable: () async => available,
          requestReview: () async => requests++,
          clock: () => now,
        );

    setUp(() {
      FlutterSecureStorage.setMockInitialValues({});
      requests = 0;
      now = DateTime(2026, 10, 24);
      available = true;
    });

    test('asks once for a burst of badges, again after the interval', () async {
      expect(await prompter().maybeRequestAfterBadge(), isTrue);
      now = now.add(const Duration(days: 2));
      expect(await prompter().maybeRequestAfterBadge(), isFalse);
      now = now.add(storeReviewInterval);
      expect(await prompter().maybeRequestAfterBadge(), isTrue);
      expect(requests, 2);
    });

    test('does not record a prompt when the store is unavailable', () async {
      available = false;
      expect(await prompter().maybeRequestAfterBadge(), isFalse);
      available = true;
      expect(await prompter().maybeRequestAfterBadge(), isTrue);
      expect(requests, 1);
    });

    test('never throws when the store call fails', () async {
      final failing = StoreReviewPrompter(
        storage: const AppSecureStorage(FlutterSecureStorage()),
        isAvailable: () async => true,
        requestReview: () async => throw StateError('no store'),
        clock: () => now,
      );
      expect(await failing.maybeRequestAfterBadge(), isFalse);
    });
  });
}
