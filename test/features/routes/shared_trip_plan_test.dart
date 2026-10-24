import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wanderlust_mobile/app/theme/app_theme.dart';
import 'package:wanderlust_mobile/features/content/domain/app_content.dart';
import 'package:wanderlust_mobile/features/places/domain/place.dart';
import 'package:wanderlust_mobile/features/places/presentation/places_controller.dart';
import 'package:wanderlust_mobile/features/routes/presentation/shared_trip_plan.dart';

void main() {
  group('sharedPlanSlugFromUri', () {
    test('reads the app scheme, the web query form and the pretty path', () {
      expect(
        sharedPlanSlugFromUri(Uri.parse('wanderlust://plan/abcdEFGH23')),
        'abcdEFGH23',
      );
      expect(
        sharedPlanSlugFromUri(
          Uri.parse('https://wanderlusttravelguide.com/plan/?p=abcdEFGH23'),
        ),
        'abcdEFGH23',
      );
      expect(
        sharedPlanSlugFromUri(
          Uri.parse('https://www.wanderlusttravelguide.com/plan/abcdEFGH23'),
        ),
        'abcdEFGH23',
      );
    });

    test('rejects other hosts and malformed slugs', () {
      expect(
        sharedPlanSlugFromUri(
          Uri.parse('https://evil.example/plan/?p=abcdEFGH23'),
        ),
        isNull,
      );
      expect(
        sharedPlanSlugFromUri(Uri.parse('wanderlust://plan/short')),
        isNull,
      );
      // Ambiguous characters (0, O, 1, l, I) never appear in generated slugs.
      expect(
        sharedPlanSlugFromUri(Uri.parse('wanderlust://plan/abcdEFGH10')),
        isNull,
      );
      expect(
        sharedPlanSlugFromUri(Uri.parse('wanderlust://other/abcdEFGH23')),
        isNull,
      );
    });
  });

  test('automatic day names are renumbered in the reader language', () {
    const english = AppContent(
      entries: {'routes.myPlan.dayName': 'Day {day}'},
      locale: 'en-US',
    );
    const day = SharedTripPlanDay(name: '4. Gün', stops: []);
    const custom = SharedTripPlanDay(name: 'Kapadokya', stops: []);
    expect(day.displayName(english, 0), 'Day 1');
    expect(custom.displayName(english, 0), 'Kapadokya');
  });

  testWidgets('shows the owner, days and stops of a shared plan', (
    tester,
  ) async {
    final plan = SharedTripPlan.fromJson({
      'ownerName': 'Ayşe',
      'days': [
        {
          'name': '1. Gün',
          'plannedDate': '2026-11-02',
          'places': [
            {
              'id': 'plc_1',
              'name': 'Ayasofya',
              'city': 'Fatih, İstanbul',
              'category': 'mosque',
              'latitude': 41.0,
              'longitude': 28.9,
              'thumbnailUrl': null,
            },
          ],
        },
      ],
    });
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedTripPlanProvider('abcdEFGH23').overrideWith((ref) => plan),
          allPlacesProvider
              .overrideWith((ref) => Stream.value(const <Place>[])),
        ],
        child: MaterialApp(
          theme: AppTheme.dark,
          home: const SharedTripPlanScreen(slug: 'abcdEFGH23'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Ayşe bir gezi planı paylaştı'), findsOneWidget);
    expect(find.text('1 gün · 1 durak'), findsOneWidget);
    expect(find.text('Ayasofya'), findsOneWidget);
    expect(find.text('Fatih, İstanbul'), findsOneWidget);
  });

  testWidgets('explains when the link was revoked', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedTripPlanProvider('abcdEFGH23').overrideWith(
            (ref) =>
                Future<SharedTripPlan>.error(const SharedTripPlanNotFound()),
          ),
          allPlacesProvider
              .overrideWith((ref) => Stream.value(const <Place>[])),
        ],
        child: MaterialApp(
          theme: AppTheme.dark,
          home: const SharedTripPlanScreen(slug: 'abcdEFGH23'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Bu bağlantı artık geçerli değil'), findsOneWidget);
  });
}
