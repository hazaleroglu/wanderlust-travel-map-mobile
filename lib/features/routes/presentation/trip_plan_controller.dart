import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wanderlust_mobile/core/network/network_providers.dart';
import 'package:wanderlust_mobile/features/content/domain/app_content.dart';

class TripPlanDay {
  const TripPlanDay({
    required this.id,
    required this.name,
    required this.sortOrder,
    required this.placeIds,
  });

  factory TripPlanDay.fromJson(Map<String, dynamic> json) => TripPlanDay(
        id: json['id'] as String,
        name: json['name'] as String,
        sortOrder: json['sortOrder'] as int? ?? 0,
        placeIds: (json['items'] as List<dynamic>? ?? const [])
            .map((item) => (item as Map<String, dynamic>)['placeId'] as String)
            .toList(growable: false),
      );

  final String id;
  final String name;
  final int sortOrder;
  final List<String> placeIds;

  bool get hasAutomaticName =>
      RegExp(r'^\d+\.\s*(Gün|Day)$', caseSensitive: false).hasMatch(name) ||
      RegExp(r'^Day\s+\d+$', caseSensitive: false).hasMatch(name);

  String displayName(AppContent content) => hasAutomaticName
      ? content.format('routes.myPlan.dayName', {'day': sortOrder + 1})
      : name;

  TripPlanDay copyWith({List<String>? placeIds}) => TripPlanDay(
        id: id,
        name: name,
        sortOrder: sortOrder,
        placeIds: placeIds ?? this.placeIds,
      );
}

final tripPlanProvider =
    AsyncNotifierProvider<TripPlanController, List<TripPlanDay>>(
  TripPlanController.new,
);

final selectedTripDayProvider = NotifierProvider<SelectedTripDay, String?>(
  SelectedTripDay.new,
);

class SelectedTripDay extends Notifier<String?> {
  @override
  String? build() => null;

  void select(String dayId) => state = dayId;
}

class TripPlanController extends AsyncNotifier<List<TripPlanDay>> {
  @override
  Future<List<TripPlanDay>> build() => _load();

  Future<List<TripPlanDay>> _load() async {
    final response = await ref.read(apiClientProvider).get('/me/trip-plan');
    return (response.data as List<dynamic>)
        .map((item) => TripPlanDay.fromJson(item as Map<String, dynamic>))
        .toList(growable: false);
  }

  Future<TripPlanDay> addDay() async {
    final response = await ref.read(apiClientProvider).post(
      '/me/trip-plan/days',
      data: const <String, dynamic>{},
    );
    final day = TripPlanDay.fromJson(response.data as Map<String, dynamic>);
    state = AsyncData([...?state.value, day]);
    ref.read(selectedTripDayProvider.notifier).select(day.id);
    return day;
  }

  Future<void> removeDay(String dayId) async {
    final current = [...?state.value];
    final next =
        current.where((day) => day.id != dayId).toList(growable: false);
    state = AsyncData(next);
    if (ref.read(selectedTripDayProvider) == dayId && next.isNotEmpty) {
      ref.read(selectedTripDayProvider.notifier).select(next.first.id);
    }
    try {
      await ref.read(apiClientProvider).delete('/me/trip-plan/days/$dayId');
    } catch (error, stackTrace) {
      state = AsyncData(current);
      Error.throwWithStackTrace(error, stackTrace);
    }
  }

  Future<void> add(String placeId, {String? dayId}) async {
    final days = [...?state.value];
    if (days.isEmpty) return;
    final requestedId = dayId ?? ref.read(selectedTripDayProvider);
    final targetId =
        days.any((day) => day.id == requestedId) ? requestedId! : days.first.id;
    final previous = [...days];
    final next = days
        .map(
          (day) => day.copyWith(
            placeIds: [
              ...day.placeIds.where((id) => id != placeId),
              if (day.id == targetId) placeId,
            ],
          ),
        )
        .toList(growable: false);
    state = AsyncData(next);
    try {
      await ref
          .read(apiClientProvider)
          .put('/me/trip-plan/days/$targetId/places/$placeId');
    } catch (error, stackTrace) {
      state = AsyncData(previous);
      Error.throwWithStackTrace(error, stackTrace);
    }
  }

  Future<void> remove(String dayId, String placeId) async {
    final current = [...?state.value];
    state = AsyncData(
      current
          .map(
            (day) => day.id == dayId
                ? day.copyWith(
                    placeIds: day.placeIds
                        .where((id) => id != placeId)
                        .toList(growable: false),
                  )
                : day,
          )
          .toList(growable: false),
    );
    try {
      await ref
          .read(apiClientProvider)
          .delete('/me/trip-plan/days/$dayId/places/$placeId');
    } catch (error, stackTrace) {
      state = AsyncData(current);
      Error.throwWithStackTrace(error, stackTrace);
    }
  }

  Future<void> reorder(String dayId, int oldIndex, int newIndex) async {
    final current = [...?state.value];
    final dayIndex = current.indexWhere((day) => day.id == dayId);
    if (dayIndex < 0) return;
    final ids = [...current[dayIndex].placeIds];
    final item = ids.removeAt(oldIndex);
    ids.insert(newIndex, item);
    current[dayIndex] = current[dayIndex].copyWith(placeIds: ids);
    state = AsyncData(current);
    try {
      await ref.read(apiClientProvider).put(
        '/me/trip-plan/days/$dayId/reorder',
        data: {'placeIds': ids},
      );
    } catch (error, stackTrace) {
      state = await AsyncValue.guard(_load);
      Error.throwWithStackTrace(error, stackTrace);
    }
  }
}
