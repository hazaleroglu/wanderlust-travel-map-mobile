import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wanderlust_mobile/core/database/app_database.dart' hide Place;
import 'package:wanderlust_mobile/core/network/network_providers.dart';
import 'package:wanderlust_mobile/core/search/turkish_search.dart';
import 'package:wanderlust_mobile/features/places/data/api_place_repository.dart';
import 'package:wanderlust_mobile/features/places/domain/place.dart';
import 'package:wanderlust_mobile/features/places/domain/place_repository.dart';

final databaseProvider = Provider<AppDatabase>((ref) {
  final database = AppDatabase();
  ref.onDispose(() {
    database.close();
  });
  return database;
});

final placeRepositoryProvider = Provider<PlaceRepository>(
  (ref) => ApiPlaceRepository(
    ref.watch(databaseProvider),
    ref.watch(apiClientProvider),
  ),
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
  PlaceFilters build() => const PlaceFilters();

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

final allPlacesProvider = StreamProvider<List<Place>>((ref) async* {
  final repository = ref.watch(placeRepositoryProvider);
  await repository.synchronize();
  yield* repository.watchPlaces();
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
