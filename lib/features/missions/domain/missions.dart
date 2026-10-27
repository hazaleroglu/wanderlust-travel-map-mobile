/// One of the month's three missions.
class MonthlyMission {
  const MonthlyMission({
    required this.id,
    required this.type,
    required this.category,
    required this.target,
    required this.progress,
    required this.completed,
    required this.suggestions,
  });

  factory MonthlyMission.fromJson(Map<String, dynamic> json) => MonthlyMission(
        id: json['id'] as String,
        type: json['type'] as String,
        category: json['category'] as String?,
        target: json['target'] as int,
        progress: json['progress'] as int,
        completed: json['completed'] as bool,
        suggestions:
            (json['suggestions'] as List<dynamic>? ?? const []).cast<String>(),
      );

  final String id;

  /// visitCategory, discoverCategory or visitAny.
  final String type;
  final String? category;
  final int target;
  final int progress;
  final bool completed;

  /// Place ids worth trying for this mission.
  final List<String> suggestions;
}

/// Consecutive months with at least one visit.
class MissionStreak {
  const MissionStreak({
    required this.current,
    required this.best,
    required this.activeThisMonth,
    required this.recent,
  });

  factory MissionStreak.fromJson(Map<String, dynamic> json) => MissionStreak(
        current: json['current'] as int,
        best: json['best'] as int,
        activeThisMonth: json['activeThisMonth'] as bool,
        recent: (json['recent'] as List<dynamic>).cast<bool>(),
      );

  final int current;
  final int best;
  final bool activeThisMonth;

  /// The last six months, oldest first, ending with this one.
  final List<bool> recent;
}

/// A hand-picked set of places, such as the stages of the Lycian Way.
class MissionCollection {
  const MissionCollection({
    required this.id,
    required this.icon,
    required this.title,
    required this.description,
    required this.placeIds,
    required this.visitedIds,
    required this.completed,
  });

  factory MissionCollection.fromJson(Map<String, dynamic> json) =>
      MissionCollection(
        id: json['id'] as String,
        icon: json['icon'] as String,
        title: json['title'] as String,
        description: json['description'] as String,
        placeIds: (json['placeIds'] as List<dynamic>).cast<String>(),
        visitedIds: (json['visitedIds'] as List<dynamic>).cast<String>(),
        completed: json['completed'] as bool,
      );

  final String id;
  final String icon;
  final String title;
  final String description;
  final List<String> placeIds;
  final List<String> visitedIds;
  final bool completed;
}

class MissionsSnapshot {
  const MissionsSnapshot({
    required this.month,
    required this.monthly,
    required this.streak,
    required this.collections,
  });

  factory MissionsSnapshot.fromJson(Map<String, dynamic> json) =>
      MissionsSnapshot(
        month: json['month'] as String,
        monthly: [
          for (final item in json['monthly'] as List<dynamic>)
            MonthlyMission.fromJson(item as Map<String, dynamic>),
        ],
        streak: MissionStreak.fromJson(json['streak'] as Map<String, dynamic>),
        collections: [
          for (final item in json['collections'] as List<dynamic>)
            MissionCollection.fromJson(item as Map<String, dynamic>),
        ],
      );

  final String month;
  final List<MonthlyMission> monthly;
  final MissionStreak streak;
  final List<MissionCollection> collections;

  /// Ids of finished monthly missions, for spotting newly completed ones.
  /// Route collections are celebrated as badges instead.
  Set<String> get completedIds => {
        for (final mission in monthly)
          if (mission.completed) mission.id,
      };

  /// Stage place ids per route collection, for the trail badges.
  Map<String, List<String>> get routeStages => {
        for (final collection in collections)
          collection.id: collection.placeIds,
      };
}

/// "2026-10" for [now].
String missionMonthKey(DateTime now) =>
    '${now.year}-${now.month.toString().padLeft(2, '0')}';
