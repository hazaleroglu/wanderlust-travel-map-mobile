import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wanderlust_mobile/app/theme/app_theme.dart';
import 'package:wanderlust_mobile/app/widgets/app_widgets.dart';
import 'package:wanderlust_mobile/core/network/network_providers.dart';
import 'package:wanderlust_mobile/features/auth/presentation/auth_controller.dart';
import 'package:wanderlust_mobile/features/content/domain/app_content.dart';
import 'package:wanderlust_mobile/features/content/presentation/content_controller.dart';
import 'package:wanderlust_mobile/features/places/domain/place.dart';
import 'package:wanderlust_mobile/features/places/presentation/place_cover_image.dart';
import 'package:wanderlust_mobile/features/places/presentation/place_details_sheet.dart';
import 'package:wanderlust_mobile/features/places/presentation/places_controller.dart';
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
    final countries = visited.map((place) => place.countryCode).toSet().length;
    final cities = visited.map((place) => place.city).toSet().length;
    final level = (visited.length ~/ 5) + 1;
    final levelPlaceCount = visited.length % 5;
    final levelProgress = levelPlaceCount / 5;
    final avatarUrl = ref.watch(apiClientProvider).absoluteUrl(user?.avatarUrl);
    final displayName =
        user?.displayName ?? content.text('profile.defaultName');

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
            _WorldProgressCard(countries: countries, content: content),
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
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              childAspectRatio: 1.28,
              crossAxisSpacing: 11,
              mainAxisSpacing: 11,
              children: [
                _AchievementCard(
                  icon: Icons.flag_rounded,
                  title: content.text('passport.achievement.firstPlace'),
                  detail: content.text('passport.achievement.firstPlaceDetail'),
                  color: AppColors.green,
                  unlocked: visited.isNotEmpty,
                ),
                _AchievementCard(
                  icon: Icons.route_rounded,
                  title: content.text('profile.achievement.firstRoute'),
                  detail: content.text('passport.achievement.firstRouteDetail'),
                  color: AppColors.cyan,
                  unlocked: tripPlan.any((day) => day.placeIds.isNotEmpty),
                ),
                _AchievementCard(
                  icon: Icons.account_balance_rounded,
                  title: content.text('profile.achievement.historyExplorer'),
                  detail: content.text('passport.achievement.historyDetail'),
                  color: AppColors.gold,
                  unlocked: visited.any(
                    (place) => place.category == PlaceCategory.ancient,
                  ),
                ),
                _AchievementCard(
                  icon: Icons.language_rounded,
                  title: content.text('profile.achievement.fiveCountries'),
                  detail: content.text('passport.achievement.countriesDetail'),
                  color: AppColors.violet,
                  unlocked: countries >= 5,
                ),
              ],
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
  const _WorldProgressCard({required this.countries, required this.content});

  final int countries;
  final AppContent content;

  @override
  Widget build(BuildContext context) {
    final progress = (countries / 195).clamp(0.0, 1.0);
    final percent = (progress * 100).round();
    return Container(
      height: 172,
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
              child: CustomPaint(
                painter: _WorldMapPainter(
                  mapColor: Theme.of(context).colorScheme.onSurfaceVariant,
                  accent: AppColors.green,
                  highlightedRegions: countries,
                ),
              ),
            ),
          ),
          Expanded(
            flex: 4,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(4, 18, 16, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox.square(
                    dimension: 64,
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
                  const SizedBox(height: 10),
                  Text(
                    content.text('passport.worldProgress'),
                    style: AppTypography.cardTitle,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    content.text('passport.worldProgressMessage'),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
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
  });

  final IconData icon;
  final String title;
  final String detail;
  final Color color;
  final bool unlocked;

  @override
  Widget build(BuildContext context) {
    final resolvedColor = unlocked ? color : Theme.of(context).disabledColor;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: unlocked
              ? color.withValues(alpha: .42)
              : Theme.of(context).colorScheme.outlineVariant,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 52,
            decoration: BoxDecoration(
              color: resolvedColor.withValues(alpha: .15),
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: resolvedColor.withValues(alpha: .55)),
            ),
            child: Icon(
              unlocked ? icon : Icons.lock_outline_rounded,
              color: resolvedColor,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.label,
                ),
                const SizedBox(height: 4),
                Text(
                  detail,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.caption.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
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

class _WorldMapPainter extends CustomPainter {
  const _WorldMapPainter({
    required this.mapColor,
    required this.accent,
    required this.highlightedRegions,
  });

  final Color mapColor;
  final Color accent;
  final int highlightedRegions;

  @override
  void paint(Canvas canvas, Size size) {
    final base = Paint()..color = mapColor.withValues(alpha: .20);
    final active = Paint()..color = accent.withValues(alpha: .86);
    final shapes = <RRect>[
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          size.width * .04,
          size.height * .22,
          size.width * .25,
          size.height * .23,
        ),
        const Radius.circular(18),
      ),
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          size.width * .22,
          size.height * .49,
          size.width * .13,
          size.height * .34,
        ),
        const Radius.circular(15),
      ),
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          size.width * .42,
          size.height * .24,
          size.width * .18,
          size.height * .18,
        ),
        const Radius.circular(16),
      ),
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          size.width * .48,
          size.height * .43,
          size.width * .18,
          size.height * .34,
        ),
        const Radius.circular(18),
      ),
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          size.width * .60,
          size.height * .22,
          size.width * .34,
          size.height * .26,
        ),
        const Radius.circular(20),
      ),
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          size.width * .79,
          size.height * .64,
          size.width * .17,
          size.height * .18,
        ),
        const Radius.circular(16),
      ),
    ];
    for (var index = 0; index < shapes.length; index++) {
      canvas.drawRRect(
        shapes[index],
        index < math.min(highlightedRegions, shapes.length) ? active : base,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _WorldMapPainter oldDelegate) =>
      oldDelegate.mapColor != mapColor ||
      oldDelegate.accent != accent ||
      oldDelegate.highlightedRegions != highlightedRegions;
}
