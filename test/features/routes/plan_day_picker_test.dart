import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wanderlust_mobile/app/theme/app_theme.dart';
import 'package:wanderlust_mobile/features/content/domain/app_content.dart';
import 'package:wanderlust_mobile/features/routes/presentation/plan_day_picker_sheet.dart';
import 'package:wanderlust_mobile/features/routes/presentation/trip_plan_controller.dart';

void main() {
  testWidgets('returns the day the user picks', (tester) async {
    final days = [
      TripPlanDay(
        id: 'day-1',
        name: '1. Gün',
        sortOrder: 0,
        placeIds: const [],
        plannedDate: DateTime(2026, 11, 2),
      ),
      const TripPlanDay(
        id: 'day-2',
        name: 'Kapadokya',
        sortOrder: 1,
        placeIds: [],
      ),
    ];
    TripPlanDay? picked;
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.dark,
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () async => picked = await showPlanDayPicker(
                  context,
                  days: days,
                  content: AppContent.fallback,
                  subtitle: 'Ayasofya için bir gezi günü seç.',
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('Hangi güne ekleyelim?'), findsOneWidget);
    expect(find.text('Ayasofya için bir gezi günü seç.'), findsOneWidget);

    await tester.tap(find.text('Kapadokya'));
    await tester.pumpAndSettle();
    expect(picked?.id, 'day-2');
  });
}
