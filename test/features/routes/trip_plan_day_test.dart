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
}
