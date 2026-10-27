import 'package:flutter_test/flutter_test.dart';
import 'package:wanderlust_mobile/features/achievements/domain/achievement.dart';
import 'package:wanderlust_mobile/features/places/domain/place.dart';

void main() {
  test('unlocks category, count, city and planning achievements', () {
    final places = [
      for (var index = 0; index < 10; index++)
        Place(
          id: 'place-$index',
          name: 'Place $index',
          category: index == 0
              ? PlaceCategory.ancient
              : index == 1
                  ? PlaceCategory.nature
                  : PlaceCategory.beach,
          latitude: 36,
          longitude: 29,
          city: 'City $index',
          countryCode: index < 5 ? 'TR' : 'US',
          description: 'Description',
          searchText: 'place $index',
          isVisited: true,
        ),
    ];

    final unlocked = evaluateAchievements(places, 5)
        .where((achievement) => achievement.unlocked)
        .map((achievement) => achievement.id)
        .toSet();

    expect(
      unlocked,
      containsAll({
        AchievementId.firstDiscovery,
        AchievementId.fivePlaces,
        AchievementId.tenPlaces,
        AchievementId.firstRoute,
        AchievementId.masterPlanner,
        AchievementId.historyExplorer,
        AchievementId.natureExplorer,
        AchievementId.seaExplorer,
        AchievementId.cityHopper,
      }),
    );
    expect(unlocked, isNot(contains(AchievementId.fiveCountries)));
  });

  test('trail badges unlock once every stage is visited', () {
    Place stage(String id, {bool visited = true}) => Place(
          id: id,
          name: id,
          category: PlaceCategory.trekking,
          latitude: 36,
          longitude: 29,
          city: '',
          countryCode: 'TR',
          description: '',
          searchText: id,
          isVisited: visited,
        );
    Set<AchievementId> unlocked(List<Place> places) => evaluateAchievements(
          places,
          0,
          routeStages: const {
            'phrygian-way': ['a', 'b', 'c'],
            'lycian-way': ['d', 'e'],
          },
        )
            .where((achievement) => achievement.unlocked)
            .map((achievement) => achievement.id)
            .toSet();

    final walked = unlocked([stage('a'), stage('b'), stage('c'), stage('d')]);
    expect(walked, contains(AchievementId.phrygianWay));
    expect(walked, isNot(contains(AchievementId.lycianWay)));
    expect(
      unlocked([stage('a'), stage('b'), stage('c', visited: false)]),
      isNot(contains(AchievementId.phrygianWay)),
    );
    // Without route data (missions not loaded) no trail badge unlocks.
    expect(
      evaluateAchievements([stage('a')], 0)
          .where((achievement) => routeAchievements.containsKey(achievement.id))
          .every((achievement) => !achievement.unlocked),
      isTrue,
    );
  });
}
