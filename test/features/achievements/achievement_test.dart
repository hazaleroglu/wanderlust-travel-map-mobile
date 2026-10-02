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
}
