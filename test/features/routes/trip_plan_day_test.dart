import 'package:flutter_test/flutter_test.dart';
import 'package:wanderlust_mobile/features/content/domain/app_content.dart';
import 'package:wanderlust_mobile/features/routes/presentation/trip_plan_controller.dart';

void main() {
  const turkish = AppContent(
    locale: 'tr-TR',
    entries: {'routes.myPlan.dayName': '{day}. Gün'},
  );
  const english = AppContent(
    locale: 'en-US',
    entries: {'routes.myPlan.dayName': 'Day {day}'},
  );

  test('automatic trip day names follow the active locale', () {
    const day = TripPlanDay(
      id: 'day-2',
      name: '2. Gün',
      sortOrder: 1,
      placeIds: [],
    );

    expect(day.displayName(turkish), '2. Gün');
    expect(day.displayName(english), 'Day 2');
  });

  test('custom trip day names are not translated', () {
    const day = TripPlanDay(
      id: 'custom',
      name: 'Efes gezisi',
      sortOrder: 0,
      placeIds: [],
    );

    expect(day.displayName(english), 'Efes gezisi');
  });

  test('parses a backend date as a local calendar day', () {
    final day = TripPlanDay.fromJson({
      'id': 'dated-day',
      'name': '1. Gün',
      'sortOrder': 0,
      'plannedDate': '2026-10-12T00:00:00.000Z',
      'items': <dynamic>[],
    });

    expect(day.plannedDate, DateTime(2026, 10, 12));
    expect(day.plannedDate!.isUtc, isFalse);
  });

  test('ignores an invalid backend calendar date safely', () {
    final day = TripPlanDay.fromJson({
      'id': 'invalid-date',
      'name': '1. Gün',
      'sortOrder': 0,
      'plannedDate': '2026-02-31',
      'items': <dynamic>[],
    });

    expect(day.plannedDate, isNull);
  });
}
