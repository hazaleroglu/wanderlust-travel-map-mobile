import 'package:flutter_test/flutter_test.dart';
import 'package:wanderlust_mobile/features/places/domain/place.dart';
import 'package:wanderlust_mobile/features/routes/application/route_generator.dart';
import 'package:wanderlust_mobile/features/routes/domain/smart_route.dart';

void main() {
  const generator = RouteGenerator();
  const places = [
    Place(
      id: 'near-history',
      name: 'Yakın Antik Kent',
      category: PlaceCategory.ancient,
      latitude: 36.62,
      longitude: 29.12,
      city: 'Fethiye',
      countryCode: 'TR',
      description: 'Tarihi alan',
      searchText: 'yakın antik kent',
    ),
    Place(
      id: 'far-history',
      name: 'Uzak Antik Kent',
      category: PlaceCategory.ancient,
      latitude: 37.2,
      longitude: 30.1,
      city: 'Antalya',
      countryCode: 'TR',
      description: 'Tarihi alan',
      searchText: 'uzak antik kent',
    ),
    Place(
      id: 'beach',
      name: 'Yakın Plaj',
      category: PlaceCategory.beach,
      latitude: 36.63,
      longitude: 29.11,
      city: 'Fethiye',
      countryCode: 'TR',
      description: 'Plaj',
      searchText: 'yakın plaj',
    ),
  ];

  test('başlangıca en yakın durağı önce seçer', () {
    const start = RouteStart(
      name: 'Fethiye',
      latitude: 36.6217,
      longitude: 29.1164,
    );
    final routes = generator.generate(places, start);
    final history = routes.firstWhere((route) => route.id == 'history');

    expect(history.places.first.id, 'near-history');
    expect(history.metadata.distanceKm, greaterThan(0));
  });

  test('tema rotası yalnızca uygun kategorileri içerir', () {
    const start = RouteStart(
      name: 'Fethiye',
      latitude: 36.6217,
      longitude: 29.1164,
    );
    final routes = generator.generate(places, start);
    final sea = routes.firstWhere((route) => route.id == 'sea');

    expect(sea.places, isNotEmpty);
    expect(
      sea.places.every((place) => place.category == PlaceCategory.beach),
      isTrue,
    );
  });
}
