import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wanderlust_mobile/app/theme/app_theme.dart';
import 'package:wanderlust_mobile/features/content/domain/app_content.dart';
import 'package:wanderlust_mobile/features/places/domain/place.dart';
import 'package:wanderlust_mobile/features/places/presentation/nearby_places_sheet.dart';

Place _place(String id, String name, double latitude, double longitude) =>
    Place(
      id: id,
      name: name,
      category: PlaceCategory.ancient,
      latitude: latitude,
      longitude: longitude,
      city: 'İstanbul',
      countryCode: 'TR',
      description: '',
      searchText: name.toLowerCase(),
    );

void main() {
  // Sultanahmet Square.
  const latitude = 41.0058;
  const longitude = 28.9768;
  final places = [
    _place('galata', 'Galata Kulesi', 41.025631, 28.974167),
    _place('ayasofya', 'Ayasofya', 41.008583, 28.980175),
    _place('efes', 'Efes', 37.939167, 27.341111),
  ];

  test('sorts places from nearest to farthest with distances', () {
    final nearby = sortPlacesByDistance(
      places,
      latitude: latitude,
      longitude: longitude,
    );

    expect(nearby.map((item) => item.place.id), ['ayasofya', 'galata', 'efes']);
    expect(nearby.first.meters, inInclusiveRange(350, 500));
    expect(nearby[1].meters, inInclusiveRange(2100, 2400));
    expect(nearby.last.meters, greaterThan(300000));
  });

  test('formats distances in the content locale', () {
    const english = AppContent(entries: {}, locale: 'en-US');
    expect(AppContent.fallback.distance(941), '941 m');
    expect(AppContent.fallback.distance(4324), '4,3 km');
    expect(english.distance(4324), '4.3 km');
    expect(AppContent.fallback.distance(10307), '10 km');
  });

  testWidgets('lists nearby places and reports the selected one', (
    tester,
  ) async {
    Place? selected;
    final nearby = sortPlacesByDistance(
      places,
      latitude: latitude,
      longitude: longitude,
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showNearbyPlacesSheet(
                context,
                places: nearby,
                content: AppContent.fallback,
                onSelect: (place) => selected = place,
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    expect(find.text('Yakınımdakiler'), findsOneWidget);
    expect(
      find.text('3 yer, sana en yakından uzağa doğru sıralandı.'),
      findsOneWidget,
    );
    expect(find.text('2,2 km'), findsOneWidget);

    await tester.tap(find.text('Galata Kulesi'));
    expect(selected?.id, 'galata');
  });
}
