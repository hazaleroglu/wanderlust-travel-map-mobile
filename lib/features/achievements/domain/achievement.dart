import 'package:wanderlust_mobile/features/places/domain/place.dart';

enum AchievementId {
  firstDiscovery,
  fivePlaces,
  tenPlaces,
  firstRoute,
  masterPlanner,
  historyExplorer,
  natureExplorer,
  seaExplorer,
  adventurer,
  cityHopper,
  fiveCountries,
  lycianWay,
  carianTrail,
  stPaulTrail,
  phrygianWay,
}

/// Trail badges and the route collection (from /me/missions) each one needs.
const routeAchievements = {
  AchievementId.lycianWay: 'lycian-way',
  AchievementId.carianTrail: 'carian-trail',
  AchievementId.stPaulTrail: 'st-paul-trail',
  AchievementId.phrygianWay: 'phrygian-way',
};

class Achievement {
  const Achievement({
    required this.id,
    required this.titleKey,
    required this.detailKey,
    required this.unlocked,
  });

  final AchievementId id;
  final String titleKey;
  final String detailKey;
  final bool unlocked;
}

/// [routeStages] maps a route collection id to its stage place ids; a trail
/// badge unlocks once every stage is marked visited.
List<Achievement> evaluateAchievements(
  List<Place> places,
  int plannedCount, {
  Map<String, List<String>> routeStages = const {},
}) {
  final visited = places.where((place) => place.isVisited).toList();
  final visitedIds = {for (final place in visited) place.id};
  bool walked(AchievementId id) {
    final stages = routeStages[routeAchievements[id]];
    return stages != null &&
        stages.isNotEmpty &&
        stages.every(visitedIds.contains);
  }

  final categories = visited.map((place) => place.category).toSet();
  final cities = visited.map((place) => place.city).toSet().length;
  final countries = visited.map((place) => place.countryCode).toSet().length;
  bool hasAny(Set<PlaceCategory> expected) => categories.any(expected.contains);

  return [
    Achievement(
      id: AchievementId.firstDiscovery,
      titleKey: 'passport.achievement.firstPlace',
      detailKey: 'passport.achievement.firstPlaceDetail',
      unlocked: visited.isNotEmpty,
    ),
    Achievement(
      id: AchievementId.fivePlaces,
      titleKey: 'passport.achievement.fivePlaces',
      detailKey: 'passport.achievement.fivePlacesDetail',
      unlocked: visited.length >= 5,
    ),
    Achievement(
      id: AchievementId.tenPlaces,
      titleKey: 'passport.achievement.tenPlaces',
      detailKey: 'passport.achievement.tenPlacesDetail',
      unlocked: visited.length >= 10,
    ),
    Achievement(
      id: AchievementId.firstRoute,
      titleKey: 'profile.achievement.firstRoute',
      detailKey: 'passport.achievement.firstRouteDetail',
      unlocked: plannedCount >= 1,
    ),
    Achievement(
      id: AchievementId.masterPlanner,
      titleKey: 'passport.achievement.masterPlanner',
      detailKey: 'passport.achievement.masterPlannerDetail',
      unlocked: plannedCount >= 5,
    ),
    Achievement(
      id: AchievementId.historyExplorer,
      titleKey: 'profile.achievement.historyExplorer',
      detailKey: 'passport.achievement.historyDetail',
      unlocked: hasAny({PlaceCategory.ancient, PlaceCategory.museum}),
    ),
    Achievement(
      id: AchievementId.natureExplorer,
      titleKey: 'passport.achievement.natureExplorer',
      detailKey: 'passport.achievement.natureExplorerDetail',
      unlocked: hasAny({
        PlaceCategory.nature,
        PlaceCategory.waterfall,
        PlaceCategory.trekking,
      }),
    ),
    Achievement(
      id: AchievementId.seaExplorer,
      titleKey: 'passport.achievement.seaExplorer',
      detailKey: 'passport.achievement.seaExplorerDetail',
      unlocked: hasAny({
        PlaceCategory.beach,
        PlaceCategory.boat,
        PlaceCategory.diving,
        PlaceCategory.surf,
      }),
    ),
    Achievement(
      id: AchievementId.adventurer,
      titleKey: 'passport.achievement.adventurer',
      detailKey: 'passport.achievement.adventurerDetail',
      unlocked: hasAny({
        PlaceCategory.adventure,
        PlaceCategory.paragliding,
        PlaceCategory.balloon,
        PlaceCategory.safari,
        PlaceCategory.rafting,
      }),
    ),
    Achievement(
      id: AchievementId.cityHopper,
      titleKey: 'passport.achievement.cityHopper',
      detailKey: 'passport.achievement.cityHopperDetail',
      unlocked: cities >= 5,
    ),
    Achievement(
      id: AchievementId.fiveCountries,
      titleKey: 'profile.achievement.fiveCountries',
      detailKey: 'passport.achievement.countriesDetail',
      unlocked: countries >= 5,
    ),
    for (final MapEntry(key: id) in routeAchievements.entries)
      Achievement(
        id: id,
        titleKey: 'passport.achievement.${id.name}',
        detailKey: 'passport.achievement.${id.name}Detail',
        unlocked: walked(id),
      ),
  ];
}
