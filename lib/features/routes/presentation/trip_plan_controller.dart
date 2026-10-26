import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wanderlust_mobile/core/network/network_providers.dart';
import 'package:wanderlust_mobile/features/auth/presentation/auth_controller.dart';
import 'package:wanderlust_mobile/features/content/domain/app_content.dart';

class TripPlanDay {
  const TripPlanDay({
    required this.id,
    required this.name,
    required this.sortOrder,
    required this.placeIds,
    this.plannedDate,
  });

  factory TripPlanDay.fromJson(Map<String, dynamic> json) => TripPlanDay(
        id: json['id'] as String,
        name: json['name'] as String,
        sortOrder: json['sortOrder'] as int? ?? 0,
        plannedDate: _parsePlannedDate(json['plannedDate'] as String?),
        placeIds: (json['items'] as List<dynamic>? ?? const [])
            .map((item) => (item as Map<String, dynamic>)['placeId'] as String)
            .toList(growable: false),
      );

  final String id;
  final String name;
  final int sortOrder;
  final List<String> placeIds;
  final DateTime? plannedDate;

  bool get hasAutomaticName =>
      RegExp(r'^\d+\.\s*(Gün|Day)$', caseSensitive: false).hasMatch(name) ||
      RegExp(r'^Day\s+\d+$', caseSensitive: false).hasMatch(name);

  String displayName(AppContent content) => hasAutomaticName
      ? content.format('routes.myPlan.dayName', {'day': sortOrder + 1})
      : name;

  TripPlanDay copyWith({List<String>? placeIds, DateTime? plannedDate}) =>
      TripPlanDay(
        id: id,
        name: name,
        sortOrder: sortOrder,
        placeIds: placeIds ?? this.placeIds,
        plannedDate: plannedDate ?? this.plannedDate,
      );

  static DateTime? _parsePlannedDate(String? value) {
    if (value == null || value.length < 10) return null;
    final parts = value.substring(0, 10).split('-').map(int.tryParse).toList();
    if (parts.length != 3 || parts.any((part) => part == null)) return null;
    final parsed = DateTime(parts[0]!, parts[1]!, parts[2]!);
    return parsed.year == parts[0] &&
            parsed.month == parts[1] &&
            parsed.day == parts[2]
        ? parsed
        : null;
  }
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
  String? build() {
    ref.watch(activeUserIdProvider);
    return null;
  }

  void select(String dayId) => state = dayId;
}

class TripPlanController extends AsyncNotifier<List<TripPlanDay>> {
  @override
  Future<List<TripPlanDay>> build() {
    final userId = ref.watch(activeUserIdProvider);
    if (userId == null) return Future.value(const <TripPlanDay>[]);
    return _load();
  }

  Future<List<TripPlanDay>> _load() async {
    final response = await ref.read(apiClientProvider).get('/me/trip-plan');
    final days = (response.data as List<dynamic>)
        .map((item) => TripPlanDay.fromJson(item as Map<String, dynamic>))
        .toList();
    return _sortDays(days);
  }

  Future<TripPlanDay> addDay(DateTime plannedDate) async {
    final response = await ref.read(apiClientProvider).post(
      '/me/trip-plan/days',
      data: <String, dynamic>{'plannedDate': _dateParameter(plannedDate)},
    );
    final day = TripPlanDay.fromJson(response.data as Map<String, dynamic>);
    state = AsyncData(_sortDays([...?state.value, day]));
    ref.read(selectedTripDayProvider.notifier).select(day.id);
    return day;
  }

  Future<void> updateDate(String dayId, DateTime plannedDate) async {
    final current = [...?state.value];
    final response = await ref.read(apiClientProvider).patch(
      '/me/trip-plan/days/${_segment(dayId)}',
      data: <String, dynamic>{'plannedDate': _dateParameter(plannedDate)},
    );
    final updated = TripPlanDay.fromJson(response.data as Map<String, dynamic>);
    state = AsyncData(
      _sortDays([
        for (final day in current)
          if (day.id == dayId) updated else day,
      ]),
    );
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
      await ref
          .read(apiClientProvider)
          .delete('/me/trip-plan/days/${_segment(dayId)}');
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
      await ref.read(apiClientProvider).put(_placePath(targetId, placeId));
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
      await ref.read(apiClientProvider).delete(_placePath(dayId, placeId));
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
        '/me/trip-plan/days/${_segment(dayId)}/reorder',
        data: {'placeIds': ids},
      );
    } catch (error, stackTrace) {
      state = await AsyncValue.guard(_load);
      Error.throwWithStackTrace(error, stackTrace);
    }
  }

  /// Saves a generated plan's days after the existing ones and selects the
  /// first of them.
  Future<void> applyGenerated(
    List<({String name, List<String> placeIds})> days, {
    DateTime? startDate,
  }) async {
    final response = await ref.read(apiClientProvider).post(
      '/me/trip-plan/generated',
      data: <String, dynamic>{
        if (startDate != null) 'startDate': _dateParameter(startDate),
        'days': [
          for (final day in days)
            <String, dynamic>{'name': day.name, 'placeIds': day.placeIds},
        ],
      },
    );
    final all = _sortDays(
      (response.data as List<dynamic>)
          .map((item) => TripPlanDay.fromJson(item as Map<String, dynamic>)),
    );
    state = AsyncData(all);
    final first = all.where((day) => day.name == days.first.name);
    if (first.isNotEmpty) {
      ref.read(selectedTripDayProvider.notifier).select(first.first.id);
    }
  }

  static List<TripPlanDay> _sortDays(Iterable<TripPlanDay> values) {
    final days = values.toList();
    days.sort((left, right) {
      final leftDate = left.plannedDate;
      final rightDate = right.plannedDate;
      if (leftDate != null && rightDate != null) {
        final comparison = leftDate.compareTo(rightDate);
        if (comparison != 0) return comparison;
      } else if (leftDate != null) {
        return -1;
      } else if (rightDate != null) {
        return 1;
      }
      return left.sortOrder.compareTo(right.sortOrder);
    });
    return List.unmodifiable(days);
  }

  static String _segment(String value) => Uri.encodeComponent(value);

  static String _placePath(String dayId, String placeId) =>
      '/me/trip-plan/days/${_segment(dayId)}/places/${_segment(placeId)}';

  static String _dateParameter(DateTime value) =>
      '${value.year.toString().padLeft(4, '0')}-'
      '${value.month.toString().padLeft(2, '0')}-'
      '${value.day.toString().padLeft(2, '0')}';
}
