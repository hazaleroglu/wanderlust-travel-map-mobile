import 'package:flutter_test/flutter_test.dart';
import 'package:wanderlust_mobile/features/map/application/place_clusters.dart';
import 'package:wanderlust_mobile/features/places/domain/place.dart';

Place _place(
  String id,
  double latitude,
  double longitude, [
  PlaceCategory category = PlaceCategory.ancient,
]) =>
    Place(
      id: id,
      name: id,
      category: category,
      latitude: latitude,
      longitude: longitude,
      city: '',
      countryCode: 'TR',
      description: '',
      searchText: id,
    );

void main() {
  final places = [
    _place('fethiye', 36.62, 29.11),
    _place('oludeniz', 36.55, 29.12, PlaceCategory.beach),
    _place('kelebek', 36.53, 29.10, PlaceCategory.nature),
    _place('saklikent', 36.47, 29.40, PlaceCategory.nature),
    _place('istanbul', 41.01, 28.98, PlaceCategory.mosque),
  ];

  test('groups nearby places at a country-wide zoom', () {
    final clusters = clusterPlaces(places, zoom: 6);

    expect(clusters, hasLength(2));
    final fethiye = clusters.first;
    expect(fethiye.representative.id, 'fethiye');
    expect(fethiye.places, hasLength(4));
    expect(fethiye.isSingle, isFalse);
    expect(clusters.last.isSingle, isTrue);
    expect(clusters.last.id, 'istanbul');
  });

  test('splits clusters apart as the map zooms in', () {
    expect(clusterPlaces(places, zoom: 9), hasLength(3));
    expect(clusterPlaces(places, zoom: 14), hasLength(5));
    expect(clusterPlaces(places, zoom: clusterMaxZoom), hasLength(5));
  });

  test('every place lands in exactly one cluster', () {
    for (final zoom in [3.0, 6.0, 9.5, 12.0]) {
      final ids = [
        for (final cluster in clusterPlaces(places, zoom: zoom))
          ...cluster.places.map((place) => place.id),
      ];
      expect(ids.toSet(), places.map((place) => place.id).toSet());
      expect(ids, hasLength(places.length));
    }
  });

  test('takes the most common category and covers its members', () {
    final cluster = clusterPlaces(places, zoom: 6).first;

    expect(cluster.dominantCategory, PlaceCategory.nature);
    final bounds = cluster.bounds;
    expect(bounds.south, 36.47);
    expect(bounds.north, 36.62);
    expect(bounds.west, 29.10);
    expect(bounds.east, 29.40);
    expect(cluster.latitude, closeTo(36.5425, 1e-9));
  });
}
