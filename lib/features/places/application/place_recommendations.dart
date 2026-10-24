import 'package:geolocator/geolocator.dart';
import 'package:wanderlust_mobile/features/places/domain/place.dart';

/// A suggested place and the visited/saved place it is closest to.
typedef PlaceRecommendation = ({Place place, Place anchor, int meters});

/// Suggestions for one category the user keeps coming back to.
typedef RecommendationGroup = ({
  PlaceCategory category,
  List<PlaceRecommendation> places,
});

/// Interest needed before suggesting anything: two visits, or a visit and
/// two favorites. Fewer signals would make the guesses feel random.
const minimumRecommendationSignal = 2.0;

/// Closer than this is usually part of a site already seen (Efes → Celsus).
const _sameSiteMeters = 3000;

/// Spread suggestions out instead of listing six spots around one town.
const _perAnchor = 2;

const _visitedWeight = 1.0;
const _favoriteWeight = .6;

/// Picks the user's favorite categories from what they visited (and, more
/// lightly, saved), then suggests unvisited places in those categories,
/// nearest to somewhere they have already been first.
List<RecommendationGroup> recommendPlaces(
  List<Place> places, {
  int maxGroups = 3,
  int perGroup = 6,
}) {
  final signals = places
      .where((place) => place.isVisited || place.isFavorite)
      .toList(growable: false);
  final scores = <PlaceCategory, double>{};
  for (final place in signals) {
    scores[place.category] = (scores[place.category] ?? 0) +
        (place.isVisited ? _visitedWeight : _favoriteWeight);
  }
  final total = scores.values.fold<double>(0, (sum, score) => sum + score);
  if (total < minimumRecommendationSignal) return const [];

  final ranked = scores.entries.toList()
    ..sort((a, b) => b.value.compareTo(a.value));
  final top = ranked.first.value;
  final groups = <RecommendationGroup>[];
  for (final entry in ranked) {
    if (groups.length == maxGroups) break;
    // Skip one-off visits that are far behind the user's main interests.
    if (entry.value < _visitedWeight || entry.value < top * .25) continue;
    final candidates = [
      for (final place in places)
        if (place.category == entry.key &&
            !place.isVisited &&
            !place.isFavorite)
          _nearestAnchor(place, signals),
    ].where((item) => item.meters >= _sameSiteMeters).toList()
      ..sort((a, b) => a.meters.compareTo(b.meters));
    final perAnchor = <String, int>{};
    final suggestions = <PlaceRecommendation>[];
    for (final item in candidates) {
      if (suggestions.length == perGroup) break;
      final used = perAnchor[item.anchor.id] ?? 0;
      if (used >= _perAnchor) continue;
      perAnchor[item.anchor.id] = used + 1;
      suggestions.add(item);
    }
    if (suggestions.isEmpty) continue;
    groups.add((category: entry.key, places: suggestions));
  }
  return groups;
}

PlaceRecommendation _nearestAnchor(Place place, List<Place> signals) {
  var anchor = signals.first;
  var best = double.infinity;
  for (final signal in signals) {
    final meters = Geolocator.distanceBetween(
      place.latitude,
      place.longitude,
      signal.latitude,
      signal.longitude,
    );
    if (meters < best) {
      best = meters;
      anchor = signal;
    }
  }
  return (place: place, anchor: anchor, meters: best.round());
}
