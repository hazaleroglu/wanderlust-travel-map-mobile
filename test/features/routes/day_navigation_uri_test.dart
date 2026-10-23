import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wanderlust_mobile/core/platform/apple_maps_support.dart';
import 'package:wanderlust_mobile/features/places/domain/place.dart';
import 'package:wanderlust_mobile/features/routes/application/day_navigation_uri.dart';
import 'package:wanderlust_mobile/features/routes/domain/road_route.dart';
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

  test('eski iOS sürümlerinde klasik Apple Maps bağlantısını kullanır', () {
    const start = RouteStart(
      name: 'Başlangıç',
      latitude: 38.40,
      longitude: 27.10,
    );
    final stops = [
      _place('ilk', 38.41, 27.11),
      _place('son', 38.43, 27.13),
    ];

    final uri = buildDayNavigationUri(
      start: start,
      stops: stops,
      platform: TargetPlatform.iOS,
      appleDirectionsUrl: false,
    );

    expect(uri.host, 'maps.apple.com');
    expect(uri.path, '/');
    expect(uri.queryParameters['saddr'], '38.4,27.1');
    expect(uri.queryParameters['daddr'], '38.43,27.13');
    expect(uri.queryParameters['dirflg'], 'd');
  });

  test('yürüyüş modunu tüm harita bağlantılarına taşır', () {
    final stops = [
      _place('ilk', 41.0054, 28.9768),
      _place('son', 41.0084, 28.9779),
    ];

    Uri build(TargetPlatform platform, {bool modern = true}) =>
        buildDayNavigationUri(
          start: null,
          stops: stops,
          platform: platform,
          appleDirectionsUrl: modern,
          mode: RouteTravelMode.walking,
        );

    expect(
      build(TargetPlatform.android).queryParameters['travelmode'],
      'walking',
    );
    expect(build(TargetPlatform.iOS).queryParameters['mode'], 'walking');
    expect(
      build(TargetPlatform.iOS, modern: false).queryParameters['dirflg'],
      'w',
    );
  });

  test('Apple Maps çok duraklı bağlantı desteğini iOS 18.4 ile başlatır', () {
    expect(iosSupportsDirectionsUrl('Version 16.7 (Build 20H19)'), isFalse);
    expect(iosSupportsDirectionsUrl('Version 18.3.2 (Build 22D82)'), isFalse);
    expect(iosSupportsDirectionsUrl('Version 18.4 (Build 22E240)'), isTrue);
    expect(iosSupportsDirectionsUrl('Version 26.0 (Build 23A341)'), isTrue);
    expect(iosSupportsDirectionsUrl('unknown'), isFalse);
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
