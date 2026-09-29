import 'package:flutter_test/flutter_test.dart';
import 'package:wanderlust_mobile/core/search/turkish_search.dart';
import 'package:wanderlust_mobile/features/places/application/place_search.dart';
import 'package:wanderlust_mobile/features/places/domain/place.dart';

void main() {
  final places = [
    _place('1', 'Ölüdeniz Plajı', 'Fethiye', PlaceCategory.beach),
    _place('2', 'Efes Antik Kenti', 'İzmir', PlaceCategory.ancient),
  ];

  test('searches names and cities without Turkish diacritic sensitivity', () {
    expect(searchPlaces(places, query: 'oludeniz').single.id, '1');
    expect(searchPlaces(places, query: 'izmir').single.id, '2');
  });

  test('combines text and category filters', () {
    expect(
      searchPlaces(
        places,
        query: 'fethiye',
        category: PlaceCategory.ancient,
      ),
      isEmpty,
    );
  });
}

Place _place(
  String id,
  String name,
  String city,
  PlaceCategory category,
) =>
    Place(
      id: id,
      name: name,
      category: category,
      latitude: 0,
      longitude: 0,
      city: city,
      countryCode: 'TR',
      description: '',
      searchText: normalizeForSearch('$name $city'),
    );
