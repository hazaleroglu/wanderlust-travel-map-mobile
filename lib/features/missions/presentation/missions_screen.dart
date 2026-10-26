import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wanderlust_mobile/app/theme/app_theme.dart';
import 'package:wanderlust_mobile/app/widgets/app_widgets.dart';
import 'package:wanderlust_mobile/features/content/domain/app_content.dart';
import 'package:wanderlust_mobile/features/content/presentation/content_controller.dart';
import 'package:wanderlust_mobile/features/missions/domain/missions.dart';
import 'package:wanderlust_mobile/features/missions/presentation/missions_controller.dart';
import 'package:wanderlust_mobile/features/places/domain/place.dart';
import 'package:wanderlust_mobile/features/places/presentation/place_category_ui.dart';
import 'package:wanderlust_mobile/features/places/presentation/place_details_sheet.dart';
import 'package:wanderlust_mobile/features/places/presentation/places_controller.dart';

const _streakColor = Color(0xFFF59E0B);
const _gold = Color(0xFFB45309);

/// Profile entry: this month's progress and the streak, opening [MissionsScreen].
class MissionsEntryCard extends ConsumerWidget {
  const MissionsEntryCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final content = ref.watch(appContentProvider).valueOrFallback;
    final snapshot = ref.watch(missionsProvider).value;
    final done =
        snapshot?.monthly.where((mission) => mission.completed).length ?? 0;
    return AppCard(
      onTap: () => Navigator.of(context).push<void>(
        MaterialPageRoute(builder: (_) => const MissionsScreen()),
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: _streakColor.withValues(alpha: .16),
              borderRadius: BorderRadius.circular(14),
            ),
            alignment: Alignment.center,
            child: const Text('🎯', style: AppTypography.emojiMedium),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  content.text('missions.title'),
                  style: AppTypography.cardTitle,
                ),
                const SizedBox(height: 3),
                Text(
                  content.format('missions.entrySummary', {
                    'done': done,
                    'streak': snapshot?.streak.current ?? 0,
                  }),
                  style: AppTypography.supporting.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded),
        ],
      ),
    );
  }
}

class MissionsScreen extends ConsumerWidget {
  const MissionsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final content = ref.watch(appContentProvider).valueOrFallback;
    final missions = ref.watch(missionsProvider);
    final places = {
      for (final place in ref.watch(allPlacesProvider).value ?? <Place>[])
        place.id: place,
    };
    final now = DateTime.now();
    // Today counts, matching the web passport.
    final daysLeft = DateTime(now.year, now.month + 1)
        .difference(DateTime(now.year, now.month, now.day))
        .inDays;

    return Scaffold(
      appBar: AppBar(title: Text(content.text('missions.title'))),
      body: missions.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => EmptyState(
          icon: Icons.cloud_off_rounded,
          title: content.text('missions.loadError'),
          message: content.text('collection.loadErrorMessage'),
        ),
        data: (snapshot) => snapshot == null
            ? const SizedBox.shrink()
            : RefreshIndicator(
                onRefresh: () => ref.refresh(missionsProvider.future),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 32),
                  children: [
                    Text(
                      content.format('missions.subtitle', {'days': daysLeft}),
                      style: AppTypography.supporting.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _StreakCard(streak: snapshot.streak, content: content),
                    const SizedBox(height: 20),
                    Text(
                      content.text('missions.monthly'),
                      style: AppTypography.sectionTitle,
                    ),
                    const SizedBox(height: 10),
                    for (final mission in snapshot.monthly) ...[
                      _MissionCard(
                        mission: mission,
                        places: places,
                        content: content,
                      ),
                      const SizedBox(height: 10),
                    ],
                    const SizedBox(height: 10),
                    Text(
                      content.text('missions.collections'),
                      style: AppTypography.sectionTitle,
                    ),
                    const SizedBox(height: 10),
                    for (final collection in snapshot.collections) ...[
                      _CollectionCard(
                        collection: collection,
                        places: places,
                        content: content,
                      ),
                      const SizedBox(height: 10),
                    ],
                  ],
                ),
              ),
      ),
    );
  }
}

class _StreakCard extends StatelessWidget {
  const _StreakCard({required this.streak, required this.content});

  final MissionStreak streak;
  final AppContent content;

  @override
  Widget build(BuildContext context) {
    final message = streak.activeThisMonth
        ? 'missions.streakActive'
        : streak.current > 0
            ? 'missions.streakPending'
            : 'missions.streakNone';
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  content.format(
                    'missions.streakTitle',
                    {'count': streak.current},
                  ),
                  style: AppTypography.cardTitle,
                ),
              ),
              Text(
                content.format('missions.streakBest', {'count': streak.best}),
                style: AppTypography.label.copyWith(color: _streakColor),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              for (final (index, active) in streak.recent.indexed) ...[
                if (index > 0) const SizedBox(width: 5),
                Expanded(
                  child: Container(
                    height: 8,
                    decoration: BoxDecoration(
                      color: active
                          ? _streakColor
                          : Theme.of(context).colorScheme.outlineVariant,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 10),
          Text(
            content.text(message),
            style: AppTypography.supporting.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _MissionCard extends StatelessWidget {
  const _MissionCard({
    required this.mission,
    required this.places,
    required this.content,
  });

  final MonthlyMission mission;
  final Map<String, Place> places;
  final AppContent content;

  @override
  Widget build(BuildContext context) {
    final category = mission.category == null
        ? null
        : PlaceCategory.fromWire(mission.category!);
    final color =
        category == null ? AppColors.cyan : Color(category.colorValue);
    final suggestions = mission.suggestions
        .map((id) => places[id])
        .whereType<Place>()
        .toList(growable: false);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                category?.emoji ?? '🧭',
                style: AppTypography.emojiSmall,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  missionTitle(mission, content),
                  style: AppTypography.bodyStrong,
                ),
              ),
              if (mission.completed)
                const Icon(Icons.check_circle_rounded, color: AppColors.green)
              else
                Text(
                  content.format('missions.progress', {
                    'progress': mission.progress,
                    'target': mission.target,
                  }),
                  style: AppTypography.label.copyWith(color: color),
                ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: mission.progress / mission.target,
              minHeight: 6,
              color: mission.completed ? AppColors.green : color,
              backgroundColor: Theme.of(context).colorScheme.outlineVariant,
            ),
          ),
          if (!mission.completed && suggestions.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final place in suggestions)
                  ActionChip(
                    avatar: Text(place.category.emoji),
                    label: Text(place.name),
                    onPressed: () => showPlaceDetailsSheet(context, place),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _CollectionCard extends StatelessWidget {
  const _CollectionCard({
    required this.collection,
    required this.places,
    required this.content,
  });

  final MissionCollection collection;
  final Map<String, Place> places;
  final AppContent content;

  @override
  Widget build(BuildContext context) {
    final done = collection.visitedIds.toSet();
    final total = collection.placeIds.length;
    return AppCard(
      child: Theme(
        // The tile's own dividers would double the card border.
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: EdgeInsets.zero,
          childrenPadding: EdgeInsets.zero,
          leading: Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: collection.completed
                    ? _gold
                    : Theme.of(context).colorScheme.outlineVariant,
                width: collection.completed ? 3 : 1,
              ),
            ),
            child: Text(collection.icon, style: AppTypography.emojiSmall),
          ),
          title: Text(collection.title, style: AppTypography.cardTitle),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 4),
              Text(
                collection.completed
                    ? content.text('missions.collectionDone')
                    : content.format('missions.collectionProgress', {
                        'done': done.length,
                        'total': total,
                      }),
                style: AppTypography.supporting.copyWith(
                  color: collection.completed
                      ? _gold
                      : Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: done.length / total,
                  minHeight: 5,
                  color: collection.completed ? _gold : AppColors.cyan,
                  backgroundColor: Theme.of(context).colorScheme.outlineVariant,
                ),
              ),
            ],
          ),
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 4, bottom: 6),
              child: Text(
                collection.description,
                style: AppTypography.supporting.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            for (final id in collection.placeIds)
              if (places[id] case final place?)
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    done.contains(id)
                        ? Icons.check_circle_rounded
                        : Icons.radio_button_unchecked_rounded,
                    color: done.contains(id)
                        ? AppColors.green
                        : Theme.of(context).colorScheme.outlineVariant,
                  ),
                  title: Text(place.name, style: AppTypography.body),
                  onTap: () => showPlaceDetailsSheet(context, place),
                ),
          ],
        ),
      ),
    );
  }
}
