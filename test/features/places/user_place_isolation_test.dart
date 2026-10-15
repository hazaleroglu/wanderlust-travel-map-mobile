import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wanderlust_mobile/core/database/app_database.dart';
import 'package:wanderlust_mobile/core/network/api_client.dart';
import 'package:wanderlust_mobile/core/storage/app_secure_storage.dart';
import 'package:wanderlust_mobile/features/places/data/api_place_repository.dart';

void main() {
  late AppDatabase database;
  late ApiClient api;

  setUp(() {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    api = ApiClient(const AppSecureStorage(FlutterSecureStorage()));
  });

  tearDown(() => database.close());

  test('favorite and visited flags are isolated by user id', () async {
    await database.into(database.places).insert(
          PlacesCompanion.insert(
            id: 'shared-place',
            name: 'Shared Place',
            category: 'museum',
            latitude: 41,
            longitude: 29,
            city: 'Istanbul',
            description: 'Test place',
            searchText: 'shared place',
          ),
        );
    await database.into(database.userPlaces).insert(
          UserPlacesCompanion.insert(
            userId: 'user-a',
            placeId: 'shared-place',
            isFavorite: const Value(true),
            isVisited: const Value(true),
            updatedAt: DateTime.utc(2026, 10, 16),
          ),
        );
    await database.into(database.userPlaces).insert(
          UserPlacesCompanion.insert(
            userId: 'user-b',
            placeId: 'shared-place',
            isFavorite: const Value(false),
            isVisited: const Value(true),
            updatedAt: DateTime.utc(2026, 10, 16),
          ),
        );

    final userAPlaces = await ApiPlaceRepository(
      database,
      api,
      'tr-TR',
      'user-a',
    ).watchPlaces().first;
    final userBPlaces = await ApiPlaceRepository(
      database,
      api,
      'tr-TR',
      'user-b',
    ).watchPlaces().first;
    final signedOutPlaces = await ApiPlaceRepository(
      database,
      api,
      'tr-TR',
      '',
    ).watchPlaces().first;

    expect(userAPlaces.single.isFavorite, isTrue);
    expect(userAPlaces.single.isVisited, isTrue);
    expect(userBPlaces.single.isFavorite, isFalse);
    expect(userBPlaces.single.isVisited, isTrue);
    expect(signedOutPlaces.single.isFavorite, isFalse);
    expect(signedOutPlaces.single.isVisited, isFalse);
  });
}
