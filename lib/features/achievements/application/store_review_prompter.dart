import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:wanderlust_mobile/core/network/network_providers.dart';
import 'package:wanderlust_mobile/core/storage/app_secure_storage.dart';

/// Asks at most this many times in total; the stores cap prompts anyway.
const maxStoreReviewRequests = 3;

/// Minimum gap between two prompts so a burst of badges asks only once.
const storeReviewInterval = Duration(days: 120);

/// Whether a badge unlocked at [now] may trigger a store review prompt,
/// given when the user was asked before (oldest first).
bool shouldRequestStoreReview(List<DateTime> previous, DateTime now) {
  if (previous.length >= maxStoreReviewRequests) return false;
  if (previous.isEmpty) return true;
  return now.difference(previous.last) >= storeReviewInterval;
}

final storeReviewPrompterProvider = Provider<StoreReviewPrompter>(
  (ref) => StoreReviewPrompter(
    storage: ref.watch(secureStorageProvider),
    isAvailable: InAppReview.instance.isAvailable,
    requestReview: InAppReview.instance.requestReview,
  ),
);

/// Shows the native App Store / Play rating sheet right after a badge
/// celebration, the moment users are most likely to leave a good review.
class StoreReviewPrompter {
  StoreReviewPrompter({
    required AppSecureStorage storage,
    required Future<bool> Function() isAvailable,
    required Future<void> Function() requestReview,
    DateTime Function()? clock,
  })  : _storage = storage,
        _isAvailable = isAvailable,
        _requestReview = requestReview,
        _clock = clock ?? DateTime.now;

  static const storageKey = 'wanderlust_store_review_requests';

  final AppSecureStorage _storage;
  final Future<bool> Function() _isAvailable;
  final Future<void> Function() _requestReview;
  final DateTime Function() _clock;

  /// Requests a review when the throttle allows it. Never throws: a missing
  /// store or a storage error must not disturb the celebration flow.
  Future<bool> maybeRequestAfterBadge() async {
    try {
      final previous = await _readHistory();
      final now = _clock();
      if (!shouldRequestStoreReview(previous, now)) return false;
      if (!await _isAvailable()) return false;
      await _storage.write(
        key: storageKey,
        value: jsonEncode(
          [...previous, now].map((date) => date.toIso8601String()).toList(),
        ),
      );
      await _requestReview();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<List<DateTime>> _readHistory() async {
    final stored = await _storage.read(key: storageKey);
    if (stored == null) return const [];
    try {
      return (jsonDecode(stored) as List<dynamic>)
          .map((value) => DateTime.parse(value as String))
          .toList()
        ..sort();
    } on FormatException {
      return const [];
    }
  }
}
