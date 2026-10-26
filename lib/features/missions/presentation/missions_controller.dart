import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wanderlust_mobile/core/network/network_providers.dart';
import 'package:wanderlust_mobile/features/auth/presentation/auth_controller.dart';
import 'package:wanderlust_mobile/features/content/domain/app_content.dart';
import 'package:wanderlust_mobile/features/content/presentation/content_controller.dart';
import 'package:wanderlust_mobile/features/missions/domain/missions.dart';
import 'package:wanderlust_mobile/features/places/presentation/places_controller.dart';

/// This month's missions, the streak and collections. Refreshes whenever the
/// set of visited places changes.
final missionsProvider = FutureProvider<MissionsSnapshot?>((ref) async {
  final userId = ref.watch(activeUserIdProvider);
  // Re-fetch when a place is marked (un)visited.
  ref.watch(
    allPlacesProvider.select(
      (places) => places.value
          ?.where((place) => place.isVisited)
          .map((place) => place.id)
          .join('|'),
    ),
  );
  if (userId == null) return null;
  final locale = ref.watch(appContentProvider).valueOrFallback.locale;
  final now = DateTime.now();
  final response = await ref.read(apiClientProvider).get(
        '/me/missions?month=${missionMonthKey(now)}'
        '&offset=${-now.timeZoneOffset.inMinutes}'
        '&locale=${locale.startsWith('en') ? 'en-US' : 'tr-TR'}',
      );
  return MissionsSnapshot.fromJson(response.data as Map<String, dynamic>);
});

/// The mission's sentence, e.g. "Bu ay 3 antik kent ya da tarihi yer gez".
String missionTitle(MonthlyMission mission, AppContent content) =>
    switch (mission.type) {
      'visitCategory' => content.format('missions.visitCategory', {
          'count': mission.target,
          'nouns': content.text('missions.nouns.${mission.category}'),
        }),
      'discoverCategory' => content.format('missions.discoverCategory', {
          'noun': content.text('missions.noun.${mission.category}'),
        }),
      _ => content.format('missions.visitAny', {'count': mission.target}),
    };
