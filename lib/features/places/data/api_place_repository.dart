import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:wanderlust_mobile/core/database/app_database.dart';
import 'package:wanderlust_mobile/core/network/api_client.dart';
import 'package:wanderlust_mobile/features/places/domain/place.dart' as domain;
import 'package:wanderlust_mobile/features/places/domain/place_repository.dart';

class ApiPlaceRepository implements PlaceRepository {
  ApiPlaceRepository(this._database, this._api, this._locale, this._userId);

  final AppDatabase _database;
  final ApiClient _api;
  final String _locale;
  final String _userId;
  final Map<String, Future<List<domain.PlaceImage>>> _imageCache = {};

  @override
  Future<List<domain.PlaceImage>> getImages(domain.Place place) {
    final cached = _imageCache[place.id];
    if (cached != null) return cached;

    final request = _downloadImages(place);
    _imageCache[place.id] = request;
    request.onError((_, __) {
      // A transient network failure must not poison the in-memory cache.
      if (identical(_imageCache[place.id], request)) {
        _imageCache.remove(place.id);
      }
      return <domain.PlaceImage>[];
    });
    return request;
  }

  Future<List<domain.PlaceImage>> _downloadImages(domain.Place place) async {
    final response = await _api.get(
      '/places/${Uri.encodeComponent(place.id)}/images',
      authenticated: false,
    );
    return (response.data as List)
        .map(
          (item) => domain.PlaceImage.fromJson(item as Map<dynamic, dynamic>),
        )
        .toList(growable: false);
  }

  @override
  Future<void> synchronize() async {
    if (await _database.placeCount() == 0) {
      await _seedBundledFallback();
    }
    try {
      await _downloadPlaces();
      if (_userId.isNotEmpty) await _downloadUserFlags();
    } on ApiException catch (error) {
      // Offline or temporarily unavailable: the local cache stays usable.
      if (error.code != 'NETWORK_UNAVAILABLE') {
        _report(error, StackTrace.current);
      }
    } catch (error, stackTrace) {
      _report(error, stackTrace);
    }
  }

  void _report(Object error, StackTrace stackTrace) {
    FlutterError.reportError(
      FlutterErrorDetails(
        exception: error,
        stack: stackTrace,
        library: 'places',
        context: ErrorDescription('while synchronizing places'),
      ),
    );
  }

  Future<void> _downloadPlaces() async {
    final probeUri = Uri(
      path: '/places',
      queryParameters: {'limit': '1', 'locale': _locale},
    );
    final probeResponse = await _api.get(
      probeUri.toString(),
      authenticated: false,
    );
    final probeItems =
        (probeResponse.data as List).cast<Map<dynamic, dynamic>>();
    if (probeItems.isEmpty) return;

    final remoteVersion = (probeItems.first['dataVersion'] as num?)?.toInt();
    final localVersion = await _database.metadataValue('placesDataVersion');
    final localLocale = await _database.metadataValue('placesLocale');
    if (remoteVersion != null &&
        localVersion == remoteVersion.toString() &&
        localLocale == _locale &&
        await _database.placeCount() > 0) {
      return;
    }

    final remoteIds = <String>{};
    String? cursor;
    do {
      final parameters = <String, String>{'limit': '250', 'locale': _locale};
      if (cursor != null) parameters['cursor'] = cursor;
      final uri = Uri(path: '/places', queryParameters: parameters);
      final response = await _api.get(uri.toString(), authenticated: false);
      final items = (response.data as List).cast<Map<dynamic, dynamic>>();
      if (items.isEmpty) break;

      await _upsertPlaces(items);
      remoteIds.addAll(items.map((item) => item['id'] as String));
      cursor = items.length == 250 ? items.last['id'] as String : null;
    } while (cursor != null);

    // The full catalog was downloaded, so anything else was removed remotely.
    if (remoteIds.isNotEmpty) await _deletePlacesExcept(remoteIds);

    if (remoteVersion != null) {
      await _database.setMetadataValue(
        'placesDataVersion',
        remoteVersion.toString(),
      );
      await _database.setMetadataValue('placesLocale', _locale);
    }
  }

  Future<void> _downloadUserFlags() async {
    final responses = await Future.wait([
      _api.get('/me/favorites'),
      _api.get('/me/visited'),
    ]);
    final favorites = (responses[0].data as List)
        .map((item) => (item as Map)['placeId'] as String)
        .toSet();
    final visited = (responses[1].data as List)
        .map((item) => (item as Map)['placeId'] as String)
        .toSet();
    await _database.transaction(() async {
      await (_database.delete(_database.userPlaces)
            ..where((row) => row.userId.equals(_userId)))
          .go();
      final ids = {...favorites, ...visited};
      await _database.batch((batch) {
        batch.insertAll(
          _database.userPlaces,
          ids
              .map(
                (id) => UserPlacesCompanion.insert(
                  userId: _userId,
                  placeId: id,
                  isFavorite: Value(favorites.contains(id)),
                  isVisited: Value(visited.contains(id)),
                  updatedAt: DateTime.now().toUtc(),
                ),
              )
              .toList(growable: false),
        );
      });
    });
  }

  Future<void> _deletePlacesExcept(Set<String> keepIds) async {
    await _database.transaction(() async {
      await (_database.delete(_database.userPlaces)
            ..where((row) => row.placeId.isNotIn(keepIds)))
          .go();
      await (_database.delete(_database.places)
            ..where((row) => row.id.isNotIn(keepIds)))
          .go();
    });
  }

  Future<void> _upsertPlaces(List<Map<dynamic, dynamic>> items) async {
    await _database.transaction(() async {
      await _database.batch((batch) {
        batch.insertAllOnConflictUpdate(
          _database.places,
          items.map(_placeCompanion).toList(growable: false),
        );
      });
    });
  }

  PlacesCompanion _placeCompanion(Map<dynamic, dynamic> json) =>
      PlacesCompanion.insert(
        id: json['id'] as String,
        name: json['name'] as String,
        category: json['category'] as String,
        latitude: double.parse(json['latitude'].toString()),
        longitude: double.parse(json['longitude'].toString()),
        city: json['city'] as String,
        countryCode: Value(json['countryCode'] as String? ?? 'XX'),
        description: json['description'] as String,
        tip: Value(json['tip'] as String?),
        experience: Value(json['experience'] as String?),
        thumbnailUrl: Value(json['thumbnailUrl'] as String?),
        searchText: json['searchText'] as String,
      );

  Future<void> _seedBundledFallback() async {
    final raw = await rootBundle.loadString('assets/data/places.v1.json');
    final document = jsonDecode(raw) as Map<String, dynamic>;
    await _upsertPlaces(
      (document['places'] as List).cast<Map<dynamic, dynamic>>(),
    );
    await _database.setMetadataValue(
      'placesDataVersion',
      (document['version'] as int).toString(),
    );
    await _database.setMetadataValue('placesLocale', 'tr-TR');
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
  Future<void> setFavorite(String placeId, {required bool value}) async {
    await _setRemoteFlag('favorites', placeId, value);
    await _upsertLocalFlag(placeId, isFavorite: value);
  }

  @override
  Future<void> setVisited(String placeId, {required bool value}) async {
    await _setRemoteFlag('visited', placeId, value);
    await _upsertLocalFlag(placeId, isVisited: value);
  }

  Future<void> _setRemoteFlag(
    String resource,
    String placeId,
    bool value,
  ) async {
    if (_userId.isEmpty) {
      throw StateError('An authenticated user is required to change places.');
    }
    final path = '/me/$resource/${Uri.encodeComponent(placeId)}';
    if (value) {
      await _api.put(path);
    } else {
      await _api.delete(path);
    }
  }

  Future<void> _upsertLocalFlag(
    String placeId, {
    bool? isFavorite,
    bool? isVisited,
  }) async {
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
