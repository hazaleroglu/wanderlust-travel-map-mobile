import 'package:flutter_test/flutter_test.dart';
import 'package:wanderlust_mobile/features/content/domain/app_content.dart';
import 'package:wanderlust_mobile/features/missions/domain/missions.dart';
import 'package:wanderlust_mobile/features/missions/presentation/missions_controller.dart';

Map<String, dynamic> _json() => {
      'month': '2026-10',
      'monthly': [
        {
          'id': '2026-10:visitCategory:ancient',
          'type': 'visitCategory',
          'category': 'ancient',
          'target': 3,
          'progress': 3,
          'completed': true,
          'suggestions': <String>[],
        },
        {
          'id': '2026-10:discoverCategory:waterfall',
          'type': 'discoverCategory',
          'category': 'waterfall',
          'target': 1,
          'progress': 0,
          'completed': false,
          'suggestions': ['p1', 'p2'],
        },
        {
          'id': '2026-10:visitAny:any',
          'type': 'visitAny',
          'category': null,
          'target': 5,
          'progress': 4,
          'completed': false,
          'suggestions': <String>[],
        },
      ],
      'streak': {
        'current': 3,
        'best': 4,
        'activeThisMonth': true,
        'recent': [false, true, false, true, true, true],
      },
      'collections': [
        {
          'id': 'phrygian-way',
          'icon': '🗿',
          'title': 'Frig Yolu',
          'description': 'Frig uygarlığının izinde.',
          'placeIds': ['a', 'b', 'c'],
          'visitedIds': ['a', 'b', 'c'],
          'completed': true,
        },
      ],
    };

void main() {
  test('parses missions, streak and collections', () {
    final snapshot = MissionsSnapshot.fromJson(_json());
    expect(snapshot.monthly, hasLength(3));
    expect(snapshot.monthly[1].suggestions, ['p1', 'p2']);
    expect(snapshot.streak.current, 3);
    expect(snapshot.streak.recent.last, isTrue);
    expect(
      snapshot.completedIds,
      {'2026-10:visitCategory:ancient'},
    );
    expect(snapshot.routeStages.keys, contains('phrygian-way'));
  });

  test('words missions in Turkish and English', () {
    final missions = MissionsSnapshot.fromJson(_json()).monthly;
    const turkish = AppContent.fallback;
    expect(
      missionTitle(missions[0], turkish),
      'Bu ay 3 antik kent ya da tarihi yer gez',
    );
    expect(
      missionTitle(missions[1], turkish),
      'Yeni bir şelale ya da göl keşfet',
    );
    expect(missionTitle(missions[2], turkish), 'Bu ay 5 yer gez');

    const english = AppContent(
      locale: 'en-US',
      entries: {
        'missions.visitCategory': 'Visit {count} {nouns} this month',
        'missions.nouns.ancient': 'ancient sites',
      },
    );
    expect(
      missionTitle(missions[0], english),
      'Visit 3 ancient sites this month',
    );
  });

  test('builds the month key the API expects', () {
    expect(missionMonthKey(DateTime(2026, 3, 9)), '2026-03');
  });
}
