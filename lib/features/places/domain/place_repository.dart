import 'package:wanderlust_mobile/features/places/domain/place.dart';

abstract interface class PlaceRepository {
  Stream<List<Place>> watchPlaces();
  Future<void> synchronize();
  Future<void> setFavorite(String placeId, {required bool value});
  Future<void> setVisited(String placeId, {required bool value});
}
