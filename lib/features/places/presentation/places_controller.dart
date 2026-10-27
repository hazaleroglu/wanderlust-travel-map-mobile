import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wanderlust_mobile/core/database/database_provider.dart';
import 'package:wanderlust_mobile/core/network/network_providers.dart';
import 'package:wanderlust_mobile/core/search/turkish_search.dart';
import 'package:wanderlust_mobile/features/auth/presentation/auth_controller.dart';
import 'package:wanderlust_mobile/features/places/data/api_place_repository.dart';
import 'package:wanderlust_mobile/features/places/domain/place.dart';
import 'package:wanderlust_mobile/features/places/domain/place_repository.dart';
import 'package:wanderlust_mobile/features/settings/presentation/app_settings_controller.dart';

final placeRepositoryProvider = Provider<PlaceRepository>(
  (ref) {
    final userId = ref.watch(activeUserIdProvider) ?? '';
    return ApiPlaceRepository(
      ref.watch(databaseProvider),
      ref.watch(apiClientProvider),
      ref.watch(activeLocaleCodeProvider),
      userId,
    );
  },
);

class PlaceFilters {
  const PlaceFilters({
    this.query = '',
    this.categories = const {},
    this.favoritesOnly = false,
    this.visitedOnly = false,
  });

  final String query;
  final Set<PlaceCategory> categories;
  final bool favoritesOnly;
  final bool visitedOnly;

  PlaceFilters copyWith({
    String? query,
    Set<PlaceCategory>? categories,
    bool? favoritesOnly,
    bool? visitedOnly,
  }) =>
      PlaceFilters(
        query: query ?? this.query,
        categories: categories ?? this.categories,
        favoritesOnly: favoritesOnly ?? this.favoritesOnly,
        visitedOnly: visitedOnly ?? this.visitedOnly,
      );
}

class PlaceFiltersNotifier extends Notifier<PlaceFilters> {
  @override
  PlaceFilters build() {
    ref.watch(activeUserIdProvider);
    return const PlaceFilters();
  }

  void setQuery(String value) => state = state.copyWith(query: value);

  void toggleCategory(PlaceCategory category) {
    final next = {...state.categories};
    next.contains(category) ? next.remove(category) : next.add(category);
    state = state.copyWith(categories: next);
  }

  void toggleFavorites() =>
      state = state.copyWith(favoritesOnly: !state.favoritesOnly);

  void toggleVisited() =>
      state = state.copyWith(visitedOnly: !state.visitedOnly);

  void clear() => state = const PlaceFilters();
}

final placeFiltersProvider =
    NotifierProvider<PlaceFiltersNotifier, PlaceFilters>(
  PlaceFiltersNotifier.new,
);

/// Completes once the catalog and the user's favourites and visits have been
/// fetched (or the fetch gave up offline). Until then the local list may
/// still lack the user's visits.
final placesSyncProvider = FutureProvider<void>(
  (ref) => ref.watch(placeRepositoryProvider).synchronize(),
);

final allPlacesProvider = StreamProvider<List<Place>>((ref) {
  final repository = ref.watch(placeRepositoryProvider);
  // Starts the sync alongside the local stream without waiting for it.
  ref.listen(placesSyncProvider, (_, __) {});
  return repository.watchPlaces();
});

final filteredPlacesProvider = Provider<AsyncValue<List<Place>>>((ref) {
  final filters = ref.watch(placeFiltersProvider);
  final normalizedQuery = normalizeForSearch(filters.query);
  return ref.watch(allPlacesProvider).whenData(
        (places) => places.where((place) {
          if (normalizedQuery.isNotEmpty &&
              !place.searchText.contains(normalizedQuery)) {
            return false;
          }
          if (filters.categories.isNotEmpty &&
              !filters.categories.contains(place.category)) {
            return false;
          }
          if (filters.favoritesOnly && !place.isFavorite) return false;
          if (filters.visitedOnly && !place.isVisited) return false;
          return true;
        }).toList(growable: false),
      );
});
