import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wanderlust_mobile/core/network/network_providers.dart';
import 'package:wanderlust_mobile/features/auth/presentation/auth_controller.dart';

/// A user's own named collection of places, e.g. "Ege yaz tatili".
class PlaceList {
  const PlaceList({
    required this.id,
    required this.name,
    required this.emoji,
    required this.placeIds,
  });

  factory PlaceList.fromJson(Map<String, dynamic> json) => PlaceList(
        id: json['id'] as String,
        name: json['name'] as String,
        emoji: json['emoji'] as String? ?? defaultEmoji,
        placeIds: (json['placeIds'] as List<dynamic>? ?? const [])
            .cast<String>()
            .toList(growable: false),
      );

  static const defaultEmoji = '📍';

  final String id;
  final String name;
  final String emoji;
  final List<String> placeIds;

  PlaceList copyWith({List<String>? placeIds}) => PlaceList(
        id: id,
        name: name,
        emoji: emoji,
        placeIds: placeIds ?? this.placeIds,
      );
}

final placeListsProvider =
    AsyncNotifierProvider<PlaceListsController, List<PlaceList>>(
  PlaceListsController.new,
);

class PlaceListsController extends AsyncNotifier<List<PlaceList>> {
  @override
  Future<List<PlaceList>> build() async {
    final userId = ref.watch(activeUserIdProvider);
    if (userId == null) return const <PlaceList>[];
    final response = await ref.read(apiClientProvider).get('/me/lists');
    return (response.data as List<dynamic>)
        .map((item) => PlaceList.fromJson(item as Map<String, dynamic>))
        .toList(growable: false);
  }

  Future<PlaceList> create(String name, String emoji) async {
    final response = await ref.read(apiClientProvider).post(
      '/me/lists',
      data: <String, dynamic>{'name': name.trim(), 'emoji': emoji},
    );
    final list = PlaceList.fromJson(response.data as Map<String, dynamic>);
    state = AsyncData([...?state.value, list]);
    return list;
  }

  Future<void> rename(String listId, String name, String emoji) async {
    final response = await ref.read(apiClientProvider).patch(
      _listPath(listId),
      data: <String, dynamic>{'name': name.trim(), 'emoji': emoji},
    );
    _replace(PlaceList.fromJson(response.data as Map<String, dynamic>));
  }

  Future<void> delete(String listId) async {
    final current = [...?state.value];
    state = AsyncData(
      current.where((list) => list.id != listId).toList(growable: false),
    );
    try {
      await ref.read(apiClientProvider).delete(_listPath(listId));
    } catch (error, stackTrace) {
      state = AsyncData(current);
      Error.throwWithStackTrace(error, stackTrace);
    }
  }

  /// Adds or removes [placeId] optimistically, rolling back on failure.
  Future<void> setPlace(
    String listId,
    String placeId, {
    required bool value,
  }) async {
    final current = [...?state.value];
    state = AsyncData([
      for (final list in current)
        if (list.id == listId)
          list.copyWith(
            placeIds: [
              ...list.placeIds.where((id) => id != placeId),
              if (value) placeId,
            ],
          )
        else
          list,
    ]);
    final path = '${_listPath(listId)}/places/${Uri.encodeComponent(placeId)}';
    try {
      final api = ref.read(apiClientProvider);
      if (value) {
        await api.put(path);
      } else {
        await api.delete(path);
      }
    } catch (error, stackTrace) {
      state = AsyncData(current);
      Error.throwWithStackTrace(error, stackTrace);
    }
  }

  void _replace(PlaceList updated) {
    state = AsyncData([
      for (final list in [...?state.value])
        if (list.id == updated.id) updated else list,
    ]);
  }

  String _listPath(String listId) => '/me/lists/${Uri.encodeComponent(listId)}';
}
