import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter/services.dart';
import 'package:wanderlust_mobile/core/database/app_database.dart';
import 'package:wanderlust_mobile/features/places/domain/place.dart' as domain;
import 'package:wanderlust_mobile/features/places/domain/place_repository.dart';

class DriftPlaceRepository implements PlaceRepository {
  DriftPlaceRepository(this._database, this._userId);

  final AppDatabase _database;
  final String _userId;

  @override
  Future<List<domain.PlaceImage>> getImages(domain.Place place) async => [];

  @override
  Future<void> synchronize() async {
    if (await _database.placeCount() > 0) return;

    final raw = await rootBundle.loadString('assets/data/places.v1.json');
    final document = jsonDecode(raw) as Map<String, Object?>;
    final version = document['version'] as int;
    final items = document['places']! as List<dynamic>;

    await _database.transaction(() async {
      await _database.batch((batch) {
        batch.insertAll(
          _database.places,
          items.map((item) {
            final json = item as Map<String, dynamic>;
            return PlacesCompanion.insert(
              id: json['id'] as String,
              name: json['name'] as String,
              category: json['category'] as String,
              latitude: (json['latitude'] as num).toDouble(),
              longitude: (json['longitude'] as num).toDouble(),
              city: json['city'] as String,
              countryCode: Value(json['countryCode'] as String? ?? 'XX'),
              description: json['description'] as String,
              tip: Value(json['tip'] as String?),
              experience: Value(json['experience'] as String?),
              thumbnailUrl: Value(json['thumbnailUrl'] as String?),
              searchText: json['searchText'] as String,
            );
          }).toList(growable: false),
        );
      });
      await _database.into(_database.appMetadata).insert(
            AppMetadataCompanion.insert(
              key: 'placesDataVersion',
              value: version.toString(),
            ),
          );
    });
  }

  @override
  Stream<List<domain.Place>> watchPlaces() {
    final query = _database.select(_database.places).join([
      leftOuterJoin(
        _database.userPlaces,
        _database.userPlaces.placeId.equalsExp(_database.places.id) &
            _database.userPlaces.userId.equals(_userId),
      ),
    ]);
    return query.watch().map(
          (rows) => rows.map((row) {
            final place = row.readTable(_database.places);
            final user = row.readTableOrNull(_database.userPlaces);
            return domain.Place(
              id: place.id,
              name: place.name,
              category: domain.PlaceCategory.fromWire(place.category),
              latitude: place.latitude,
              longitude: place.longitude,
              city: place.city,
              countryCode: place.countryCode,
              description: place.description,
              searchText: place.searchText,
              tip: place.tip,
              experience: place.experience,
              thumbnailUrl: place.thumbnailUrl,
              isFavorite: user?.isFavorite ?? false,
              isVisited: user?.isVisited ?? false,
            );
          }).toList(growable: false),
        );
  }

  @override
  Future<void> setFavorite(String placeId, {required bool value}) =>
      _upsertUserPlace(placeId, isFavorite: value);

  @override
  Future<void> setVisited(String placeId, {required bool value}) =>
      _upsertUserPlace(placeId, isVisited: value);

  Future<void> _upsertUserPlace(
    String placeId, {
    bool? isFavorite,
    bool? isVisited,
  }) async {
    if (_userId.isEmpty) {
      throw StateError('An authenticated user is required to change places.');
    }
    final existing = await (_database.select(_database.userPlaces)
          ..where(
            (row) => row.userId.equals(_userId) & row.placeId.equals(placeId),
          ))
        .getSingleOrNull();
    await _database.into(_database.userPlaces).insertOnConflictUpdate(
          UserPlacesCompanion.insert(
            userId: _userId,
            placeId: placeId,
            isFavorite: Value(isFavorite ?? existing?.isFavorite ?? false),
            isVisited: Value(isVisited ?? existing?.isVisited ?? false),
            updatedAt: DateTime.now().toUtc(),
          ),
        );
  }
}
