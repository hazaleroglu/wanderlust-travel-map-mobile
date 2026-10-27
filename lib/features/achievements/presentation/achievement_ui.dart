import 'package:flutter/material.dart';
import 'package:wanderlust_mobile/app/theme/app_theme.dart';
import 'package:wanderlust_mobile/features/achievements/domain/achievement.dart';

extension AchievementUi on AchievementId {
  IconData get icon => switch (this) {
        AchievementId.firstDiscovery => Icons.flag_rounded,
        AchievementId.fivePlaces => Icons.explore_rounded,
        AchievementId.tenPlaces => Icons.travel_explore_rounded,
        AchievementId.firstRoute => Icons.route_rounded,
        AchievementId.masterPlanner => Icons.event_available_rounded,
        AchievementId.historyExplorer => Icons.account_balance_rounded,
        AchievementId.natureExplorer => Icons.terrain_rounded,
        AchievementId.seaExplorer => Icons.waves_rounded,
        AchievementId.adventurer => Icons.bolt_rounded,
        AchievementId.cityHopper => Icons.location_city_rounded,
        AchievementId.fiveCountries => Icons.public_rounded,
        AchievementId.lycianWay => Icons.hiking_rounded,
        AchievementId.carianTrail => Icons.forest_rounded,
        AchievementId.stPaulTrail => Icons.directions_walk_rounded,
        AchievementId.phrygianWay => Icons.landscape_rounded,
      };

  Color get color => switch (this) {
        AchievementId.firstDiscovery => AppColors.green,
        AchievementId.fivePlaces => AppColors.cyan,
        AchievementId.tenPlaces => AppColors.violet,
        AchievementId.firstRoute => AppColors.cyan,
        AchievementId.masterPlanner => AppColors.gold,
        AchievementId.historyExplorer => AppColors.gold,
        AchievementId.natureExplorer => AppColors.green,
        AchievementId.seaExplorer => AppColors.cyan,
        AchievementId.adventurer => AppColors.coral,
        AchievementId.cityHopper => AppColors.violet,
        AchievementId.fiveCountries => AppColors.violet,
        AchievementId.lycianWay ||
        AchievementId.carianTrail ||
        AchievementId.stPaulTrail ||
        AchievementId.phrygianWay =>
          AppColors.gold,
      };
}
