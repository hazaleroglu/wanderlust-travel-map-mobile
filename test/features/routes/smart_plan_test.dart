import 'package:flutter_test/flutter_test.dart';
import 'package:wanderlust_mobile/features/routes/presentation/smart_plan_sheet.dart';

void main() {
  test('parses a generated plan from the API', () {
    final plan = GeneratedPlan.fromJson({
      'destination': {'label': 'Fethiye', 'latitude': 36.6, 'longitude': 29.1},
      'days': [
        {
          'placeIds': ['a', 'b', 'c'],
          'totalKm': 12.4,
        },
        {
          'placeIds': ['d'],
          'totalKm': 0,
        },
      ],
    });

    expect(plan.label, 'Fethiye');
    expect(plan.days, hasLength(2));
    expect(plan.days.first.placeIds, ['a', 'b', 'c']);
    expect(plan.days.first.totalKm, 12.4);
    expect(plan.placeCount, 4);
  });

  test('pace sets how many stops a day holds', () {
    expect(
      PlanPace.values.map((pace) => pace.stopsPerDay),
      [3, 4, 6],
    );
  });

  test('finds the first planned date a new range would land on', () {
    final taken = {DateTime(2026, 10, 21), DateTime(2026, 10, 28)};

    expect(
      firstDateClash(taken, DateTime(2026, 10, 26), 3),
      DateTime(2026, 10, 28),
    );
    expect(firstDateClash(taken, DateTime(2026, 10, 22), 3), isNull);
    // Ranges cross month ends correctly.
    expect(
      firstDateClash({DateTime(2026, 11, 1)}, DateTime(2026, 10, 30), 3),
      DateTime(2026, 11, 1),
    );
  });
}
