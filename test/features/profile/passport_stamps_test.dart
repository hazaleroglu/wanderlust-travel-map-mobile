import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wanderlust_mobile/features/content/domain/app_content.dart';
import 'package:wanderlust_mobile/features/places/domain/place.dart';
import 'package:wanderlust_mobile/features/profile/application/passport_stamps.dart';
import 'package:wanderlust_mobile/features/profile/presentation/passport_stamp_view.dart';
import 'package:wanderlust_mobile/features/profile/presentation/passport_stamps_screen.dart';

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
  test('every province belongs to exactly one region', () {
    final total = TurkeyRegion.values.fold<int>(
      0,
      (sum, region) => sum + provinceCountInRegion(region),
    );
    expect(total, 81);
    expect(regionOfProvince('TR-48'), TurkeyRegion.ege);
    expect(regionOfProvince('TR-34'), TurkeyRegion.marmara);
    expect(regionOfProvince('TR-21'), TurkeyRegion.guneydogu);
  });

  test('uses Turkish casing for Turkish names', () {
    expect(stampCase('Diyarbakır', 'tr-TR'), 'DİYARBAKIR');
    expect(stampCase('İzmir', 'tr-TR'), 'İZMİR');
    expect(stampCase('Italy', 'en-US'), 'ITALY');
  });

  test('earns one stamp per province and country, dated by the first visit',
      () {
    final stamps = earnedStamps(
      [
        _place('bodrum', 37.03, 27.43, city: 'Bodrum, Muğla'),
        _place('fethiye', 36.62, 29.11, city: 'Fethiye, Muğla'),
        _place('roma', 41.89, 12.49, country: 'IT'),
        _place('kas', 36.2, 29.64, city: 'Kaş, Antalya', visited: false),
      ],
      locale: 'tr-TR',
      visitedDates: {
        'bodrum': DateTime(2026, 8, 12),
        'fethiye': DateTime(2026, 5, 3),
        'roma': DateTime(2026, 6, 9),
      },
    );

    // Newest first; TR and TR-48 share Fethiye's date, so only IT's place is fixed.
    expect(stamps.first.key, 'IT');
    expect(stamps.map((stamp) => stamp.key).toSet(), {'IT', 'TR', 'TR-48'});
    final mugla = stamps.firstWhere((stamp) => stamp.key == 'TR-48');
    expect(mugla.label, 'MUĞLA');
    expect(mugla.badge, '48');
    expect(mugla.firstVisit, DateTime(2026, 5, 3));
    expect(mugla.firstPlace, 'fethiye');
    expect(stamps.firstWhere((stamp) => stamp.key == 'IT').label, 'İTALYA');
  });

  test('lists all 81 province slots, keeping earned ones', () {
    final earned = earnedStamps(
      [_place('bodrum', 37.03, 27.43, city: 'Bodrum, Muğla')],
      locale: 'tr-TR',
    );
    final slots = provinceSlots(earned);
    expect(slots, hasLength(81));
    expect(slots.where((slot) => slot.firstPlace != null), hasLength(1));
  });

  testWidgets('celebration shows the new stamp', (tester) async {
    final stamp = earnedStamps(
      [_place('bodrum', 37.03, 27.43, city: 'Bodrum, Muğla')],
      locale: 'tr-TR',
    ).firstWhere((item) => item.kind == StampKind.province);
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
    expect(find.text('MUĞLA pasaportuna eklendi'), findsOneWidget);
    expect(find.text('2. damgan'), findsOneWidget);
    expect(find.byType(PassportStampView), findsOneWidget);
  });
}
