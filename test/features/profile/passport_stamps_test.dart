import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wanderlust_mobile/features/content/domain/app_content.dart';
import 'package:wanderlust_mobile/features/places/domain/place.dart';
import 'package:wanderlust_mobile/features/profile/application/passport_stamps.dart';
import 'package:wanderlust_mobile/features/profile/presentation/passport_stamp_view.dart';
import 'package:wanderlust_mobile/features/profile/presentation/passport_stamps_screen.dart';
import 'package:wanderlust_mobile/features/profile/presentation/passport_story_screen.dart';

Place _place(
  String id,
  double latitude,
  double longitude, {
  String city = '',
  String country = 'TR',
  bool visited = true,
}) =>
    Place(
      id: id,
      name: id,
      category: PlaceCategory.ancient,
      latitude: latitude,
      longitude: longitude,
      city: city,
      countryCode: country,
      description: '',
      searchText: id,
      isVisited: visited,
    );

void main() {
  test('uses Turkish casing for Turkish names', () {
    expect(stampCase('Diyarbakır', 'tr-TR'), 'DİYARBAKIR');
    expect(stampCase('İzmir', 'tr-TR'), 'İZMİR');
    expect(stampCase('Italy', 'en-US'), 'ITALY');
  });

  test('earns one stamp per country, dated by the first visit', () {
    final stamps = earnedStamps(
      [
        _place('bodrum', 37.03, 27.43, city: 'Bodrum, Muğla'),
        _place('fethiye', 36.62, 29.11, city: 'Fethiye, Muğla'),
        _place('roma', 41.89, 12.49, country: 'IT'),
        _place('paris', 48.85, 2.35, country: 'FR', visited: false),
      ],
      locale: 'tr-TR',
      visitedDates: {
        'bodrum': DateTime(2026, 8, 12),
        'fethiye': DateTime(2026, 5, 3),
        'roma': DateTime(2026, 6, 9),
      },
    );

    // No province stamps; newest first.
    expect(stamps.map((stamp) => stamp.key), ['IT', 'TR']);
    final turkey = stamps.last;
    expect(turkey.label, 'TÜRKİYE');
    expect(turkey.firstVisit, DateTime(2026, 5, 3));
    expect(turkey.firstPlace, 'fethiye');
    expect(stamps.first.label, 'İTALYA');
    // Each country keeps its own ink.
    expect(stamps.first.colorValue, stampInk('IT'));
  });

  testWidgets('story card fits up to nine stamps and counts the rest',
      (tester) async {
    final stamps = earnedStamps(
      [
        for (final code in [
          'TR', 'IT', 'FR', 'ES', 'DE', 'GR', 'PT', 'NL', 'AT', 'CH', 'JP', //
        ])
          _place(code, 0, 0, country: code),
      ],
      locale: 'tr-TR',
    );
    tester.view
      ..physicalSize = const Size(1080, 1920)
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: PassportStoryCard(
            stamps: stamps,
            name: 'Gezgin',
            content: AppContent.fallback,
          ),
        ),
      ),
    );

    expect(tester.getSize(find.byType(PassportStoryCard)), storySize);
    expect(find.byType(PassportStampView), findsNWidgets(9));
    expect(find.text('11 ülke'), findsOneWidget);
    expect(find.text('+2 damga daha'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('celebration shows the new stamp', (tester) async {
    final stamp = earnedStamps(
      [_place('bodrum', 37.03, 27.43, city: 'Bodrum, Muğla')],
      locale: 'tr-TR',
    ).single;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => showStampCelebration(
              context,
              stamp: stamp,
              stampNumber: 2,
              content: AppContent.fallback,
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    expect(find.text('Yeni damga!'), findsOneWidget);
    expect(find.text('TÜRKİYE pasaportuna eklendi'), findsOneWidget);
    expect(find.text('2. damgan'), findsOneWidget);
    expect(find.byType(PassportStampView), findsOneWidget);
  });
}
