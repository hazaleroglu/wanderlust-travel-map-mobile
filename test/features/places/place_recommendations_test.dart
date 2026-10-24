import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wanderlust_mobile/app/theme/app_theme.dart';
import 'package:wanderlust_mobile/features/content/domain/app_content.dart';
import 'package:wanderlust_mobile/features/places/application/place_recommendations.dart';
import 'package:wanderlust_mobile/features/places/domain/place.dart';
import 'package:wanderlust_mobile/features/places/presentation/recommendations_sheet.dart';

Place _place(
  String id,
  PlaceCategory category,
  double latitude,
  double longitude, {
  bool visited = false,
  bool favorite = false,
}) =>
    Place(
      id: id,
      name: id,
      category: category,
      latitude: latitude,
      longitude: longitude,
      city: 'Test',
      countryCode: 'TR',
      description: '',
      searchText: id,
      isVisited: visited,
      isFavorite: favorite,
    );

void main() {
  final catalog = [
    // Visited: two ancient sites around İzmir, one beach far away.
    _place('Efes', PlaceCategory.ancient, 37.9394, 27.3417, visited: true),
    _place('Bergama', PlaceCategory.ancient, 39.1322, 27.1840, visited: true),
    _place('Patara Plajı', PlaceCategory.beach, 36.26, 29.30, favorite: true),
    // Candidates.
    _place('Priene', PlaceCategory.ancient, 37.6594, 27.2978),
    _place('Hierapolis', PlaceCategory.ancient, 37.9255, 29.1258),
    _place('Kaputaş', PlaceCategory.beach, 36.2289, 29.4497),
    _place('Ayasofya Müzesi', PlaceCategory.museum, 41.0086, 28.9802),
  ];

  test('suggests unvisited places in loved categories, nearest first', () {
    final groups = recommendPlaces(catalog);

    expect(groups, hasLength(1));
    expect(groups.single.category, PlaceCategory.ancient);
    final suggestions = groups.single.places;
    expect(
      suggestions.map((item) => item.place.name),
      ['Priene', 'Hierapolis'],
    );
    expect(suggestions.first.anchor.name, 'Efes');
    expect(suggestions.first.meters, inInclusiveRange(30000, 33000));
  });

  test('skips parts of a site already seen and spreads suggestions', () {
    final groups = recommendPlaces([
      ...catalog,
      _place('Celsus Kütüphanesi', PlaceCategory.ancient, 37.9393, 27.3407),
      _place('Magnesia', PlaceCategory.ancient, 37.8550, 27.5270),
    ]);
    final names = groups.single.places.map((item) => item.place.name);
    expect(names, isNot(contains('Celsus Kütüphanesi')));
    // Efes anchors at most two suggestions: Magnesia and Priene.
    expect(names, ['Magnesia', 'Priene']);
  });

  test('a single favorite is not enough to build a category', () {
    final groups = recommendPlaces(catalog);
    expect(
      groups.map((group) => group.category),
      isNot(contains(PlaceCategory.beach)),
    );
  });

  test('needs enough signal before suggesting anything', () {
    final fresh = [
      _place('Efes', PlaceCategory.ancient, 37.9394, 27.3417, visited: true),
      _place('Priene', PlaceCategory.ancient, 37.6594, 27.2978),
    ];
    expect(recommendPlaces(fresh), isEmpty);
  });

  testWidgets('sheet explains the reason and reports the selection', (
    tester,
  ) async {
    Place? selected;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showRecommendationsSheet(
                context,
                groups: recommendPlaces(catalog),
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

    expect(find.text('Sana özel öneriler'), findsOneWidget);
    expect(
      find.textContaining(
        'Antik kentleri ve tarihi yerleri seviyorsun, şunlar da ilgini',
      ),
      findsOneWidget,
    );
    expect(find.text('Efes yakınında · 31 km'), findsOneWidget);

    await tester.tap(find.text('Priene'));
    expect(selected?.name, 'Priene');
  });
}
