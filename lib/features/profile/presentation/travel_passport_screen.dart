import 'dart:math' as math;

import 'package:countries_world_map/countries_world_map.dart';
import 'package:countries_world_map/data/maps/world_map.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wanderlust_mobile/app/theme/app_theme.dart';
import 'package:wanderlust_mobile/app/widgets/app_notice.dart';
import 'package:wanderlust_mobile/app/widgets/app_widgets.dart';
import 'package:wanderlust_mobile/core/network/network_providers.dart';
import 'package:wanderlust_mobile/features/achievements/domain/achievement.dart';
import 'package:wanderlust_mobile/features/achievements/presentation/achievement_celebration_screen.dart';
import 'package:wanderlust_mobile/features/achievements/presentation/achievement_ui.dart';
import 'package:wanderlust_mobile/features/auth/presentation/auth_controller.dart';
import 'package:wanderlust_mobile/features/content/domain/app_content.dart';
import 'package:wanderlust_mobile/features/content/presentation/content_controller.dart';
import 'package:wanderlust_mobile/features/places/domain/place.dart';
import 'package:wanderlust_mobile/features/places/presentation/place_cover_image.dart';
import 'package:wanderlust_mobile/features/places/presentation/place_details_sheet.dart';
import 'package:wanderlust_mobile/features/places/presentation/places_controller.dart';
import 'package:wanderlust_mobile/features/profile/application/turkey_provinces.dart';
import 'package:wanderlust_mobile/features/routes/presentation/trip_plan_controller.dart';

class TravelPassportScreen extends ConsumerWidget {
  const TravelPassportScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final content = ref.watch(appContentProvider).valueOrFallback;
    final user = ref.watch(authControllerProvider).value;
    final places = ref.watch(allPlacesProvider).value ?? const <Place>[];
    final tripPlan = ref.watch(tripPlanProvider).value ?? const <TripPlanDay>[];
    final visited =
        places.where((place) => place.isVisited).toList(growable: false);
    final visitedCountryCodes = visited
        .map((place) => place.countryCode.trim().toUpperCase())
        .where((code) => code.length == 2)
        .toSet();
    final countries = visitedCountryCodes.length;
    final cities = visited.map((place) => place.city).toSet().length;
    final level = (visited.length ~/ 5) + 1;
    final levelPlaceCount = visited.length % 5;
    final levelProgress = levelPlaceCount / 5;
    final avatarUrl = ref.watch(apiClientProvider).absoluteUrl(user?.avatarUrl);
    final displayName =
        user?.displayName ?? content.text('profile.defaultName');
    final achievements = evaluateAchievements(
      places,
      tripPlan.fold<int>(0, (total, day) => total + day.placeIds.length),
    );
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    final achievementAspectRatio =
        1.08 - ((textScale - 1).clamp(0.0, .6) * .38);

    return Scaffold(
      appBar: AppBar(
        title: Text(content.text('passport.title')),
        leading: IconButton(
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
        ),
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 32),
          children: [
            Text(
              content.text('passport.subtitle'),
              style: AppTypography.body.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 18),
            _PassportIdentity(
              displayName: displayName,
              avatarUrl: avatarUrl,
              fallback: user?.avatar ?? '🧭',
              level: level,
              levelProgress: levelProgress,
              currentXp: levelPlaceCount * 100,
              content: content,
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _PassportStat(
                    icon: Icons.public_rounded,
                    value: '$countries',
                    label: content.text('profile.country'),
                    color: AppColors.cyan,
                  ),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: _PassportStat(
                    icon: Icons.location_city_rounded,
                    value: '$cities',
                    label: content.text('profile.city'),
                    color: AppColors.green,
                  ),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: _PassportStat(
                    icon: Icons.location_on_rounded,
                    value: '${visited.length}',
                    label: content.text('profile.place'),
                    color: AppColors.violet,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            _WorldProgressCard(
              visitedCountryCodes: visitedCountryCodes,
              content: content,
            ),
            // The province map is for people living in Türkiye; accounts from
            // before sign-up asked for a country keep seeing it.
            if (user?.homeCountry == null || user?.homeCountry == 'TR') ...[
              const SizedBox(height: 14),
              _TurkeyProgressCard(visited: visited, content: content),
            ],
            const SizedBox(height: 24),
            _SectionTitle(title: content.text('passport.stamps')),
            const SizedBox(height: 12),
            if (visited.isEmpty)
              _PassportEmptyState(content: content)
            else
              SizedBox(
                height: 190,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: math.min(visited.length, 6),
                  separatorBuilder: (_, __) => const SizedBox(width: 11),
                  itemBuilder: (context, index) {
                    final place = visited[index];
                    return _PassportStampCard(
                      place: place,
                      onTap: () => showPlaceDetailsSheet(context, place),
                    );
                  },
                ),
              ),
            const SizedBox(height: 24),
            _SectionTitle(title: content.text('passport.achievements')),
            const SizedBox(height: 12),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: achievements.length,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
                childAspectRatio: achievementAspectRatio,
              ),
              itemBuilder: (context, index) {
                final achievement = achievements[index];
                return _AchievementCard(
                  icon: achievement.id.icon,
                  title: content.text(achievement.titleKey),
                  detail: content.text(achievement.detailKey),
                  color: achievement.id.color,
                  unlocked: achievement.unlocked,
                  onTap: achievement.unlocked
                      ? () => Navigator.of(context).push<void>(
                            MaterialPageRoute(
                              fullscreenDialog: true,
                              builder: (_) => AchievementCelebrationScreen(
                                achievement: achievement,
                                content: content,
                                displayName: displayName,
                                avatarFallback: user?.avatar ?? '🧭',
                                avatarUrl: avatarUrl,
                              ),
                            ),
                          )
                      : null,
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _PassportIdentity extends StatelessWidget {
  const _PassportIdentity({
    required this.displayName,
    required this.avatarUrl,
    required this.fallback,
    required this.level,
    required this.levelProgress,
    required this.currentXp,
    required this.content,
  });

  final String displayName;
  final String? avatarUrl;
  final String fallback;
  final int level;
  final double levelProgress;
  final int currentXp;
  final AppContent content;

  @override
  Widget build(BuildContext context) => Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF0B2942), Color(0xFF061525)],
          ),
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: AppColors.gold.withValues(alpha: .55)),
          boxShadow: [
            BoxShadow(
              color: AppColors.cyan.withValues(alpha: .10),
              blurRadius: 24,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Stack(
          children: [
            Positioned(
              right: -14,
              top: -12,
              bottom: -14,
              child: Transform.rotate(
                angle: -.08,
                child: Container(
                  width: 112,
                  decoration: BoxDecoration(
                    color: const Color(0xFF0D3553),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: AppColors.gold.withValues(alpha: .32),
                    ),
                  ),
                  child: const Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.explore_rounded,
                        color: AppColors.gold,
                        size: 38,
                      ),
                      SizedBox(height: 12),
                      Icon(
                        Icons.public_rounded,
                        color: AppColors.gold,
                        size: 44,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 20, 96, 20),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(3),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                    child: UserAvatar(
                      radius: 35,
                      imageUrl: avatarUrl,
                      fallback: fallback,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          displayName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.sectionTitle.copyWith(
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          content.text('passport.rank'),
                          style: AppTypography.supporting.copyWith(
                            color: Colors.white70,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.violet.withValues(alpha: .24),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: AppColors.violet),
                              ),
                              child: Text(
                                content.format(
                                  'passport.level',
                                  {'level': level},
                                ),
                                style: AppTypography.caption.copyWith(
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 9),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: LinearProgressIndicator(
                            value: levelProgress,
                            minHeight: 7,
                            color: AppColors.cyan,
                            backgroundColor: Colors.white12,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          content.format(
                            'passport.xp',
                            {'current': currentXp, 'target': 500},
                          ),
                          style: AppTypography.caption.copyWith(
                            color: Colors.white60,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
}

class _PassportStat extends StatelessWidget {
  const _PassportStat({
    required this.icon,
    required this.value,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(18),
          border:
              Border.all(color: Theme.of(context).colorScheme.outlineVariant),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 25),
            const SizedBox(height: 5),
            Text(value, style: AppTypography.sectionTitle),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.caption.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      );
}

class _WorldProgressCard extends StatelessWidget {
  const _WorldProgressCard({
    required this.visitedCountryCodes,
    required this.content,
  });

  final Set<String> visitedCountryCodes;
  final AppContent content;

  @override
  Widget build(BuildContext context) {
    final countries = visitedCountryCodes.length;
    final progress = (countries / 195).clamp(0.0, 1.0);
    final percent = (progress * 100).round();
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    final cardHeight = 190.0 + ((textScale - 1).clamp(0.0, .6) * 70);
    final mapColor = Theme.of(context).colorScheme.onSurfaceVariant;
    final visitedColors = <String, Color>{
      for (final code in visitedCountryCodes)
        code.toLowerCase(): AppColors.green,
    };
    return Container(
      height: cardHeight,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: Row(
        children: [
          Expanded(
            flex: 5,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: RepaintBoundary(
                child: Semantics(
                  label: content.format(
                    'passport.visitedCountriesSemantics',
                    {'count': countries},
                  ),
                  image: true,
                  child: SimpleMap(
                    instructions: SMapWorld.instructions,
                    defaultColor: mapColor.withValues(alpha: .22),
                    colors: visitedColors,
                    countryBorder: CountryBorder(
                      color:
                          Theme.of(context).colorScheme.surfaceContainerHighest,
                      width: .7,
                    ),
                    fit: BoxFit.contain,
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            flex: 4,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(4, 14, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox.square(
                    dimension: 56,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        CircularProgressIndicator(
                          value: progress,
                          strokeWidth: 7,
                          color: AppColors.cyan,
                          backgroundColor:
                              Theme.of(context).colorScheme.outlineVariant,
                        ),
                        Center(
                          child: Text(
                            '$percent%',
                            style: AppTypography.cardTitle,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    content.text('passport.worldProgress'),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.cardTitle,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    content.text('passport.worldProgressMessage'),
                    maxLines: 4,
                    style: AppTypography.caption.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PassportStampCard extends StatelessWidget {
  const _PassportStampCard({required this.place, required this.onTap});

  final Place place;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 168,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(20),
            child: Ink(
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: Theme.of(context).colorScheme.outlineVariant,
                ),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(19),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: PlaceCoverImage(place: place)),
                    Padding(
                      padding: const EdgeInsets.all(10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            place.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.cardTitle,
                          ),
                          const SizedBox(height: 3),
                          Text(
                            place.city,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.caption.copyWith(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
}

class _AchievementCard extends StatelessWidget {
  const _AchievementCard({
    required this.icon,
    required this.title,
    required this.detail,
    required this.color,
    required this.unlocked,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String detail;
  final Color color;
  final bool unlocked;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final resolvedColor = unlocked ? color : Theme.of(context).disabledColor;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Ink(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: unlocked
                  ? color.withValues(alpha: .42)
                  : Theme.of(context).colorScheme.outlineVariant,
            ),
          ),
          child: Stack(
            fit: StackFit.expand,
            alignment: Alignment.center,
            children: [
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: resolvedColor.withValues(alpha: .15),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: resolvedColor.withValues(alpha: .55),
                        ),
                      ),
                      child: Icon(
                        unlocked ? icon : Icons.lock_outline_rounded,
                        color: resolvedColor,
                        size: 19,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: AppTypography.labelStrong.copyWith(
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    detail,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: AppTypography.caption.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              if (unlocked)
                const Positioned(
                  top: 0,
                  right: 0,
                  child: Icon(
                    Icons.ios_share_rounded,
                    size: 14,
                    color: AppColors.cyan,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) => Text(
        title,
        style: AppTypography.sectionTitle,
      );
}

class _PassportEmptyState extends StatelessWidget {
  const _PassportEmptyState({required this.content});

  final AppContent content;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          children: [
            const Icon(Icons.explore_outlined, color: AppColors.cyan),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                content.text('passport.emptyStamps'),
                style: AppTypography.body,
              ),
            ),
          ],
        ),
      );
}

/// Turkey's 81 provinces, painted as the user visits places in them.
class _TurkeyProgressCard extends StatelessWidget {
  const _TurkeyProgressCard({required this.visited, required this.content});

  final List<Place> visited;
  final AppContent content;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final provinces = TurkeyProvinces.instance;
    final counts = provinces.visitedCounts(visited);
    final progress = counts.length / 81;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  content.text('passport.turkeyTitle'),
                  style: AppTypography.cardTitle,
                ),
              ),
              Text(
                '${(progress * 100).round()}%',
                style: AppTypography.cardTitle.copyWith(color: AppColors.cyan),
              ),
            ],
          ),
          const SizedBox(height: 10),
          AspectRatio(
            aspectRatio: 792.6 / 334.6,
            child: RepaintBoundary(
              child: Semantics(
                image: true,
                label: content.format(
                  'passport.turkeyProgress',
                  {'count': counts.length},
                ),
                child: SimpleMap(
                  instructions: SMapTurkey.instructions,
                  defaultColor: scheme.onSurfaceVariant.withValues(alpha: .2),
                  colors: {
                    for (final code in counts.keys) code: AppColors.green,
                  },
                  countryBorder: CountryBorder(
                    color: scheme.surfaceContainerHighest,
                    width: .6,
                  ),
                  fit: BoxFit.contain,
                  callback: (code, _, __) {
                    final name = provinces.byCode(code)?.name ?? code;
                    final count = counts[code] ?? 0;
                    showAppNotice(
                      context,
                      count == 0
                          ? content.format(
                              'passport.provinceNotVisited',
                              {'province': name},
                            )
                          : content.format('passport.provinceVisited', {
                              'province': name,
                              'count': count,
                            }),
                      duration: const Duration(seconds: 2),
                    );
                  },
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 7,
              color: AppColors.green,
              backgroundColor: scheme.outlineVariant,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            counts.isEmpty
                ? content.text('passport.turkeyEmpty')
                : content.format(
                    'passport.turkeyProgress',
                    {'count': counts.length},
                  ),
            style: AppTypography.caption.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
