import 'dart:math' as math;

import 'package:wanderlust_mobile/features/places/domain/place.dart';

/// Places drawn as one marker at the current zoom: a single place, or a
/// cluster of nearby ones shown as "Fethiye +30 tane daha".
class PlaceCluster {
  PlaceCluster(this.places)
      : assert(places.isNotEmpty),
        latitude =
            places.map((place) => place.latitude).reduce(_sum) / places.length,
        longitude =
            places.map((place) => place.longitude).reduce(_sum) / places.length;

  /// The first member is the one the cluster is named after.
  final List<Place> places;
  final double latitude;
  final double longitude;

  bool get isSingle => places.length == 1;
  Place get representative => places.first;

  /// Stable id: a cluster keeps it while its seed place stays the same.
  String get id => isSingle
      ? representative.id
      : 'cluster:${representative.id}:${places.length}';

  /// The most common category; ties go to the one seen first.
  PlaceCategory get dominantCategory {
    final counts = <PlaceCategory, int>{};
    for (final place in places) {
      counts[place.category] = (counts[place.category] ?? 0) + 1;
    }
    return counts.entries
        .reduce((best, next) => next.value > best.value ? next : best)
        .key;
  }

  /// Corners of the area the members cover, as (south, west, north, east).
  ({double south, double west, double north, double east}) get bounds => (
        south: places.map((place) => place.latitude).reduce(math.min),
        west: places.map((place) => place.longitude).reduce(math.min),
        north: places.map((place) => place.latitude).reduce(math.max),
        east: places.map((place) => place.longitude).reduce(math.max),
      );

  static double _sum(double a, double b) => a + b;
}

/// From this zoom on every place gets its own marker.
const clusterMaxZoom = 18.0;

/// Groups places whose markers would overlap at [zoom]: each place in turn
/// (in the given order) collects the not-yet-grouped places within [radius]
/// screen points, measured in Web Mercator like Google Maps draws them.
List<PlaceCluster> clusterPlaces(
  List<Place> places, {
  required double zoom,
  double radius = 56,
}) {
  if (zoom >= clusterMaxZoom) {
    return places.map((place) => PlaceCluster([place])).toList();
  }
  final worldSize = 256 * math.pow(2, zoom).toDouble();
  final points = [
    for (final place in places) _project(place, worldSize),
  ];

  // Buckets of radius-sized cells, so each place only checks its neighbours.
  final cells = <(int, int), List<int>>{};
  (int, int) cellOf(math.Point<double> point) =>
      ((point.x / radius).floor(), (point.y / radius).floor());
  for (var index = 0; index < points.length; index++) {
    cells.putIfAbsent(cellOf(points[index]), () => []).add(index);
  }

  final taken = List<bool>.filled(places.length, false);
  final clusters = <PlaceCluster>[];
  for (var seed = 0; seed < places.length; seed++) {
    if (taken[seed]) continue;
    taken[seed] = true;
    final members = [places[seed]];
    final (cellX, cellY) = cellOf(points[seed]);
    for (var dx = -1; dx <= 1; dx++) {
      for (var dy = -1; dy <= 1; dy++) {
        for (final other in cells[(cellX + dx, cellY + dy)] ?? const <int>[]) {
          if (taken[other]) continue;
          if (_distance(points[seed], points[other]) <= radius) {
            taken[other] = true;
            members.add(places[other]);
          }
        }
      }
    }
    clusters.add(PlaceCluster(members));
  }
  return clusters;
}

math.Point<double> _project(Place place, double worldSize) {
  final latitude = place.latitude.clamp(-85.05112878, 85.05112878);
  final sine = math.sin(latitude * math.pi / 180);
  return math.Point(
    (place.longitude + 180) / 360 * worldSize,
    (0.5 - math.log((1 + sine) / (1 - sine)) / (4 * math.pi)) * worldSize,
  );
}

double _distance(math.Point<double> a, math.Point<double> b) =>
    math.sqrt(math.pow(a.x - b.x, 2) + math.pow(a.y - b.y, 2));
