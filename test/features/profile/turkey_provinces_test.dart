import 'package:flutter_test/flutter_test.dart';
import 'package:wanderlust_mobile/features/places/domain/place.dart';
import 'package:wanderlust_mobile/features/profile/application/turkey_provinces.dart';

Place _place(
  String name,
  double latitude,
  double longitude, {
  String city = '',
  String country = 'TR',
  bool visited = true,
}) =>
    Place(
      id: name,
      name: name,
      category: PlaceCategory.ancient,
      latitude: latitude,
      longitude: longitude,
      city: city,
      countryCode: country,
      description: '',
      searchText: name,
      isVisited: visited,
    );

void main() {
  final provinces = TurkeyProvinces.instance;

  test('loads all 81 provinces with Turkish names', () {
    expect(provinces.provinces, hasLength(81));
    expect(provinces.byCode('TR-04')?.name, 'Ağrı');
    expect(provinces.byCode('TR-34')?.name, 'İstanbul');
  });

  test('finds the province from the outlines', () {
    expect(
      provinces.provinceCodeFor(_place('Ayasofya', 41.0086, 28.9802)),
      'TR-34',
    );
    expect(
      provinces.provinceCodeFor(_place('Anıtkabir', 39.925, 32.837)),
      'TR-06',
    );
    expect(provinces.provinceCodeFor(_place('Kaş', 36.2, 29.64)), 'TR-07');
  });

  test('prefers a province named in the city over a blurry border', () {
    // Kuşadası sits on the İzmir/Aydın line of the simplified map.
    final kusadasi = _place('Kuşadası', 37.86, 27.26, city: 'Kuşadası, Aydın');
    expect(provinces.provinceCodeFor(kusadasi), 'TR-09');
  });

  test('snaps coastal spots to the nearest province, ignores other countries',
      () {
    expect(provinces.provinceCodeFor(_place('Gökçeada', 40.19, 25.9)), 'TR-17');
    expect(
      provinces.provinceCodeFor(_place('Roma', 41.9, 12.49, country: 'IT')),
      isNull,
    );
  });

  test('counts only visited places per province', () {
    final counts = provinces.visitedCounts([
      _place('Ayasofya', 41.0086, 28.9802),
      _place('Galata', 41.0256, 28.9741),
      _place('Efes', 37.94, 27.34, city: 'Selçuk, İzmir'),
      _place('Kapadokya', 38.64, 34.83, visited: false),
    ]);
    expect(counts, {'TR-34': 2, 'TR-35': 1});
  });
}
