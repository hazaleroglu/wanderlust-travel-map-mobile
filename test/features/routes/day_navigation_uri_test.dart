import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wanderlust_mobile/features/places/domain/place.dart';
import 'package:wanderlust_mobile/features/routes/application/day_navigation_uri.dart';
import 'package:wanderlust_mobile/features/routes/domain/smart_route.dart';

void main() {
  test('başlangıç ve tüm günlük durakları sırasıyla Google Maps rotasına ekler',
      () {
    const start =
        RouteStart(name: 'Başlangıç', latitude: 38.40, longitude: 27.10);
    final stops = [
      _place('ilk', 38.41, 27.11),
      _place('ara', 38.42, 27.12),
      _place('son', 38.43, 27.13),
    ];

    final uri = buildDayNavigationUri(
      start: start,
      stops: stops,
      platform: TargetPlatform.android,
    );

    expect(uri.queryParameters['origin'], '38.4,27.1');
    expect(
      uri.queryParameters['waypoints'],
      '38.41,27.11|38.42,27.12',
    );
    expect(uri.queryParameters['destination'], '38.43,27.13');
    expect(uri.queryParameters, isNot(contains('dir_action')));
  });

  test('iOS için tüm durakları Apple Maps çok duraklı rotasına ekler', () {
    const start = RouteStart(
      name: 'Başlangıç',
      latitude: 38.40,
      longitude: 27.10,
    );
    final stops = [
      _place('ilk', 38.41, 27.11),
      _place('ara', 38.42, 27.12),
      _place('son', 38.43, 27.13),
    ];

    final uri = buildDayNavigationUri(
      start: start,
      stops: stops,
      platform: TargetPlatform.iOS,
    );

    expect(uri.host, 'maps.apple.com');
    expect(uri.path, '/directions');
    expect(uri.queryParameters['source'], '38.4,27.1 (Başlangıç)');
    expect(
      uri.queryParametersAll['waypoint'],
      ['38.41,27.11 (ilk, İzmir, TR)', '38.42,27.12 (ara, İzmir, TR)'],
    );
    expect(
      uri.queryParameters['destination'],
      '38.43,27.13 (son, İzmir, TR)',
    );
    expect(uri.queryParameters['mode'], 'driving');
  });
}

Place _place(String id, double latitude, double longitude) => Place(
      id: id,
      name: id,
      category: PlaceCategory.ancient,
      latitude: latitude,
      longitude: longitude,
      city: 'İzmir',
      countryCode: 'TR',
      description: '',
      searchText: id,
      isFavorite: false,
      isVisited: false,
    );
