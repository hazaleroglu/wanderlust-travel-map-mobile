import 'dart:math' as math;

import 'package:wanderlust_mobile/features/content/domain/app_content.dart';
import 'package:wanderlust_mobile/features/places/domain/place.dart';
import 'package:wanderlust_mobile/features/routes/domain/smart_route.dart';

class RouteGenerator {
  const RouteGenerator();

  static const _averageDrivingSpeed = 65.0;

  List<SmartTravelRoute> generate(
    List<Place> places,
    RouteStart start, [
    AppContent content = AppContent.fallback,
  ]) {
    if (places.isEmpty) return const [];
    final nearby = [...places]..sort(
        (a, b) => _distanceFromStart(start, a)
            .compareTo(_distanceFromStart(start, b)),
      );

    final definitions = <_RouteDefinition>[
      _RouteDefinition(
        id: 'nearby',
        title: content.text('routes.template.nearby.title'),
        description: content.text('routes.template.nearby.description'),
        emoji: '🌟',
        colorValue: 0xFF6366F1,
        categories: null,
        maxHours: 7.5,
      ),
      _RouteDefinition(
        id: 'history',
        title: content.text('routes.template.history.title'),
        description: content.text('routes.template.history.description'),
        emoji: '🏛️',
        colorValue: 0xFFC0392B,
        categories: {
          PlaceCategory.ancient,
          PlaceCategory.museum,
          PlaceCategory.city,
        },
        maxHours: 8,
      ),
      _RouteDefinition(
        id: 'sea',
        title: content.text('routes.template.sea.title'),
        description: content.text('routes.template.sea.description'),
        emoji: '🌊',
        colorValue: 0xFF2980B9,
        categories: {
          PlaceCategory.beach,
          PlaceCategory.boat,
          PlaceCategory.diving,
          PlaceCategory.surf,
        },
        maxHours: 7,
      ),
      _RouteDefinition(
        id: 'nature',
        title: content.text('routes.template.nature.title'),
        description: content.text('routes.template.nature.description'),
        emoji: '🏔️',
        colorValue: 0xFF27AE60,
        categories: {
          PlaceCategory.nature,
          PlaceCategory.waterfall,
          PlaceCategory.trekking,
        },
        maxHours: 8,
      ),
      _RouteDefinition(
        id: 'culture',
        title: content.text('routes.template.culture.title'),
        description: content.text('routes.template.culture.description'),
        emoji: '🏰',
        colorValue: 0xFFD35400,
        categories: {
          PlaceCategory.castle,
          PlaceCategory.mosque,
          PlaceCategory.museum,
          PlaceCategory.city,
        },
        maxHours: 7.5,
      ),
      _RouteDefinition(
        id: 'adventure',
        title: content.text('routes.template.adventure.title'),
        description: content.text('routes.template.adventure.description'),
        emoji: '🧭',
        colorValue: 0xFF8E44AD,
        categories: {
          PlaceCategory.adventure,
          PlaceCategory.paragliding,
          PlaceCategory.balloon,
          PlaceCategory.safari,
          PlaceCategory.rafting,
        },
        maxHours: 8,
      ),
    ];

    return definitions
        .map((definition) => _buildRoute(nearby, start, definition, content))
        .whereType<SmartTravelRoute>()
        .toList(growable: false);
  }

  SmartTravelRoute? _buildRoute(
    List<Place> nearby,
    RouteStart start,
    _RouteDefinition definition,
    AppContent content,
  ) {
    final pool = nearby
        .where(
          (place) =>
              _distanceFromStart(start, place) > .05 &&
              (definition.categories?.contains(place.category) ?? true),
        )
        .take(18)
        .toList();
    if (pool.isEmpty) return null;

    final selected = <Place>[];
    var latitude = start.latitude;
    var longitude = start.longitude;
    var elapsedHours = 0.0;

    while (pool.isNotEmpty && selected.length < 6) {
      pool.sort(
        (a, b) =>
            _haversine(latitude, longitude, a.latitude, a.longitude).compareTo(
          _haversine(latitude, longitude, b.latitude, b.longitude),
        ),
      );
      final next = pool.removeAt(0);
      final legDistance =
          _haversine(latitude, longitude, next.latitude, next.longitude) * 1.3;
      final addedHours =
          legDistance / _averageDrivingSpeed + _visitDuration(next.category);
      if (selected.length >= 2 &&
          elapsedHours + addedHours > definition.maxHours + 1) {
        break;
      }
      selected.add(next);
      elapsedHours += addedHours;
      latitude = next.latitude;
      longitude = next.longitude;
    }
    if (selected.isEmpty) return null;
    final optimized = _optimizeVisitOrder(start, selected);

    return SmartTravelRoute(
      id: definition.id,
      title: definition.title,
      subtitle: content.format('routes.generatedSubtitle', {
        'start': start.name,
        'description': definition.description.toLowerCase(),
      }),
      emoji: definition.emoji,
      colorValue: definition.colorValue,
      start: start,
      places: optimized,
      metadata: _metadata(start, optimized),
    );
  }

  List<Place> _optimizeVisitOrder(RouteStart start, List<Place> places) {
    if (places.length < 3) return List.unmodifiable(places);
    var shortestDistance = double.infinity;
    var bestOrder = List<Place>.of(places);

    void search(
      double latitude,
      double longitude,
      List<Place> remaining,
      List<Place> order,
      double distance,
    ) {
      if (distance >= shortestDistance) return;
      if (remaining.isEmpty) {
        shortestDistance = distance;
        bestOrder = List<Place>.of(order);
        return;
      }
      for (var index = 0; index < remaining.length; index++) {
        final next = remaining[index];
        final nextDistance = distance +
            _haversine(
              latitude,
              longitude,
              next.latitude,
              next.longitude,
            );
        search(
          next.latitude,
          next.longitude,
          [...remaining]..removeAt(index),
          [...order, next],
          nextDistance,
        );
      }
    }

    search(
      start.latitude,
      start.longitude,
      List<Place>.of(places),
      const [],
      0,
    );
    return List.unmodifiable(bestOrder);
  }

  SmartRouteMetadata _metadata(RouteStart start, List<Place> places) {
    var distance = 0.0;
    var visitHours = 0.0;
    var latitude = start.latitude;
    var longitude = start.longitude;
    for (final place in places) {
      distance +=
          _haversine(latitude, longitude, place.latitude, place.longitude) *
              1.3;
      visitHours += _visitDuration(place.category);
      latitude = place.latitude;
      longitude = place.longitude;
    }
    return SmartRouteMetadata(
      distanceKm: distance.round(),
      visitHours: visitHours,
      drivingHours: distance / _averageDrivingSpeed,
    );
  }

  double _distanceFromStart(RouteStart start, Place place) => _haversine(
        start.latitude,
        start.longitude,
        place.latitude,
        place.longitude,
      );

  double _visitDuration(PlaceCategory category) => switch (category) {
        PlaceCategory.ancient || PlaceCategory.museum => 2,
        PlaceCategory.beach || PlaceCategory.nature => 2.5,
        PlaceCategory.castle ||
        PlaceCategory.city ||
        PlaceCategory.mosque =>
          1.5,
        PlaceCategory.waterfall || PlaceCategory.boat => 2,
        PlaceCategory.trekking ||
        PlaceCategory.rafting ||
        PlaceCategory.diving =>
          3,
        _ => 1.5,
      };

  double _haversine(double lat1, double lon1, double lat2, double lon2) {
    const earthRadius = 6371.0;
    final dLat = _radians(lat2 - lat1);
    final dLon = _radians(lon2 - lon1);
    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(_radians(lat1)) *
            math.cos(_radians(lat2)) *
            math.sin(dLon / 2) *
            math.sin(dLon / 2);
    return earthRadius * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
  }

  double _radians(double degree) => degree * math.pi / 180;
}

class _RouteDefinition {
  const _RouteDefinition({
    required this.id,
    required this.title,
    required this.description,
    required this.emoji,
    required this.colorValue,
    required this.categories,
    required this.maxHours,
  });

  final String id;
  final String title;
  final String description;
  final String emoji;
  final int colorValue;
  final Set<PlaceCategory>? categories;
  final double maxHours;
}
