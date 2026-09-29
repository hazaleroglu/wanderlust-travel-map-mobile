import 'package:wanderlust_mobile/core/search/turkish_search.dart';
import 'package:wanderlust_mobile/features/places/domain/place.dart';

List<Place> searchPlaces(
  Iterable<Place> places, {
  String query = '',
  PlaceCategory? category,
}) {
  final normalizedQuery = normalizeForSearch(query);
  return places.where((place) {
    if (category != null && place.category != category) return false;
    return normalizedQuery.isEmpty ||
        place.searchText.contains(normalizedQuery);
  }).toList(growable: false);
}
