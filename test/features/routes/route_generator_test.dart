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

  test('durak sırasını en kısa açık rota için global olarak optimize eder', () {
    const start = RouteStart(name: 'Başlangıç', latitude: 0, longitude: 0);
    const candidates = [
      Place(
        id: 'south-far',
        name: 'Güney Uç',
        category: PlaceCategory.city,
        latitude: -.03,
        longitude: -.03,
        city: 'Test',
        countryCode: 'TR',
        description: 'Test',
        searchText: 'guney uc',
      ),
      Place(
        id: 'south-middle',
        name: 'Güney Orta',
        category: PlaceCategory.city,
        latitude: -.03,
        longitude: -.02,
        city: 'Test',
        countryCode: 'TR',
        description: 'Test',
        searchText: 'guney orta',
      ),
      Place(
        id: 'south-near',
        name: 'Güney Yakın',
        category: PlaceCategory.city,
        latitude: -.03,
        longitude: -.01,
        city: 'Test',
        countryCode: 'TR',
        description: 'Test',
        searchText: 'guney yakin',
      ),
      Place(
        id: 'north-end',
        name: 'Kuzey Uç',
        category: PlaceCategory.city,
        latitude: -.03,
        longitude: .01,
        city: 'Test',
        countryCode: 'TR',
        description: 'Test',
        searchText: 'kuzey uc',
      ),
    ];

    final nearby = generator
        .generate(candidates, start)
        .firstWhere((route) => route.id == 'nearby');

    expect(
      nearby.places.map((place) => place.id),
      ['north-end', 'south-near', 'south-middle', 'south-far'],
    );
  });
}
