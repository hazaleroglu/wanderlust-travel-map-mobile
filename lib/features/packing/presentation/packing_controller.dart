import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wanderlust_mobile/core/database/database_provider.dart';
import 'package:wanderlust_mobile/core/network/network_providers.dart';
import 'package:wanderlust_mobile/features/auth/presentation/auth_controller.dart';
import 'package:wanderlust_mobile/features/places/domain/place.dart';
import 'package:wanderlust_mobile/features/places/presentation/places_controller.dart';
import 'package:wanderlust_mobile/features/routes/presentation/trip_plan_controller.dart';

class PackingItem {
  const PackingItem({
    required this.id,
    required this.name,
    required this.tag,
    required this.completed,
    required this.isCustom,
  });

  factory PackingItem.fromJson(Map<String, dynamic> json) => PackingItem(
        id: json['id'] as String,
        name: json['name'] as String,
        tag: json['tag'] as String? ?? '',
        completed: json['completed'] as bool? ?? false,
        isCustom: json['isCustom'] as bool? ?? false,
      );

  final String id;
  final String name;
  final String tag;
  final bool completed;
  final bool isCustom;

  PackingItem copyWith({bool? completed}) => PackingItem(
        id: id,
        name: name,
        tag: tag,
        completed: completed ?? this.completed,
        isCustom: isCustom,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'tag': tag,
        'completed': completed,
        'isCustom': isCustom,
      };
}

final packingTripCategoriesProvider = Provider<Set<PlaceCategory>>((ref) {
  final days = ref.watch(tripPlanProvider).value ?? const <TripPlanDay>[];
  final places = ref.watch(allPlacesProvider).value ?? const <Place>[];
  final byId = {for (final place in places) place.id: place};
  final categories = <PlaceCategory>{
    for (final day in days)
      for (final id in day.placeIds)
        if (byId[id] case final place?) place.category,
  };
  return categories.isEmpty
      ? {PlaceCategory.nature, PlaceCategory.ancient, PlaceCategory.beach}
      : categories;
});

final packingChecklistProvider =
    AsyncNotifierProvider<PackingChecklistController, List<PackingItem>>(
  PackingChecklistController.new,
);

class PackingChecklistController extends AsyncNotifier<List<PackingItem>> {
  @override
  Future<List<PackingItem>> build() async {
    final userId = ref.watch(activeUserIdProvider);
    if (userId == null) return const <PackingItem>[];
    final response =
        await ref.read(apiClientProvider).get('/users/me/packing-checklist');
    final body = Map<String, dynamic>.from(response.data as Map);
    final saved = (body['items'] as List<dynamic>? ?? const [])
        .map(
          (item) =>
              PackingItem.fromJson(Map<String, dynamic>.from(item as Map)),
        )
        .toList(growable: false);
    final database = ref.read(databaseProvider);
    final initializedKey = 'packing.initialized.$userId';
    if (saved.isNotEmpty) {
      await database.setMetadataValue(initializedKey, 'true');
      return saved;
    }
    // The API returns an empty list both for a new account and for a list the
    // user emptied on purpose; only generate suggestions for the former.
    if (await database.metadataValue(initializedKey) != null) return saved;
    // Read, not watch: trip changes must not refetch or regenerate the list.
    final generated = _defaults(ref.read(packingTripCategoriesProvider));
    await _persist(generated);
    await database.setMetadataValue(initializedKey, 'true');
    return generated;
  }

  Future<void> toggle(String id) => _update(
        (items) => items
            .map(
              (item) => item.id == id
                  ? item.copyWith(completed: !item.completed)
                  : item,
            )
            .toList(growable: false),
      );

  Future<void> addCustom(String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    await _update(
      (items) => [
        ...items,
        PackingItem(
          id: 'custom-${DateTime.now().microsecondsSinceEpoch}',
          name: trimmed,
          tag: 'Kişisel',
          completed: false,
          isCustom: true,
        ),
      ],
    );
  }

  Future<void> remove(String id) =>
      _update((items) => items.where((item) => item.id != id).toList());

  Future<void> clearCompleted() => _update(
        (items) => items.where((item) => !item.completed).toList(),
      );

  Future<void> reset() => _update(
        (_) => _defaults(ref.read(packingTripCategoriesProvider)),
      );

  Future<void> _update(
    List<PackingItem> Function(List<PackingItem>) transform,
  ) async {
    final previous = [...?state.value];
    final next = transform(previous);
    state = AsyncData(next);
    try {
      await _persist(next);
    } catch (error, stackTrace) {
      state = AsyncData(previous);
      Error.throwWithStackTrace(error, stackTrace);
    }
  }

  Future<void> _persist(List<PackingItem> items) =>
      ref.read(apiClientProvider).put(
        '/users/me/packing-checklist',
        data: {'items': items.map((item) => item.toJson()).toList()},
      );

  List<PackingItem> _defaults(Set<PlaceCategory> categories) {
    const base = [
      ('base-documents', 'Kimlik / Pasaport & Ehliyet', 'Temel Belge'),
      ('base-powerbank', 'Taşınabilir Şarj Cihazı', 'Elektronik'),
      ('base-health', 'Kişisel İlaç & İlk Yardım', 'Sağlık'),
    ];
    final suggestions = <(String, String, String)>[...base];
    if (categories.any(
      {
        PlaceCategory.beach,
        PlaceCategory.surf,
        PlaceCategory.diving,
      }.contains,
    )) {
      suggestions.addAll(const [
        ('trip-sunscreen', 'Güneş Kremi', 'Bakım'),
        ('trip-swimwear', 'Mayo & Hızlı Kuruyan Havlu', 'Giyim'),
      ]);
    }
    if (categories.any(
      {
        PlaceCategory.nature,
        PlaceCategory.trekking,
        PlaceCategory.waterfall,
      }.contains,
    )) {
      suggestions.addAll(const [
        ('trip-water', 'Matara & Su', 'Ekipman'),
        ('trip-raincoat', 'İnce Yağmurluk', 'Giyim'),
      ]);
    }
    if (categories.any(
      {
        PlaceCategory.ancient,
        PlaceCategory.museum,
        PlaceCategory.castle,
        PlaceCategory.city,
        PlaceCategory.mosque,
      }.contains,
    )) {
      suggestions.add(
        const ('trip-walking-shoes', 'Rahat Yürüyüş Ayakkabısı', 'Giyim'),
      );
    }
    if (categories.any(
      {
        PlaceCategory.adventure,
        PlaceCategory.paragliding,
        PlaceCategory.rafting,
        PlaceCategory.safari,
        PlaceCategory.balloon,
        PlaceCategory.boat,
      }.contains,
    )) {
      suggestions.add(
        const (
          'trip-sport-clothes',
          'Hareket Rahatlığı Sağlayan Kıyafet',
          'Giyim'
        ),
      );
    }
    return {
      for (final item in suggestions) item.$1: item,
    }
        .values
        .map(
          (item) => PackingItem(
            id: item.$1,
            name: item.$2,
            tag: item.$3,
            completed: false,
            isCustom: false,
          ),
        )
        .toList(growable: false);
  }
}
