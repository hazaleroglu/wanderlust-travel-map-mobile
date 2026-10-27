import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:wanderlust_mobile/app/theme/app_theme.dart';
import 'package:wanderlust_mobile/app/widgets/app_notice.dart';
import 'package:wanderlust_mobile/core/network/api_error_localizer.dart';
import 'package:wanderlust_mobile/features/content/domain/app_content.dart';
import 'package:wanderlust_mobile/features/content/presentation/content_controller.dart';
import 'package:wanderlust_mobile/features/lists/presentation/place_list_picker_sheet.dart';
import 'package:wanderlust_mobile/features/lists/presentation/place_lists_controller.dart';
import 'package:wanderlust_mobile/features/places/domain/place.dart';
import 'package:wanderlust_mobile/features/places/presentation/place_category_ui.dart';
import 'package:wanderlust_mobile/features/places/presentation/place_rating_badge.dart';
import 'package:wanderlust_mobile/features/places/presentation/place_weather_section.dart';
import 'package:wanderlust_mobile/features/places/presentation/places_controller.dart';
import 'package:wanderlust_mobile/features/routes/presentation/plan_day_picker_sheet.dart';
import 'package:wanderlust_mobile/features/routes/presentation/trip_plan_controller.dart';

Future<void> showPlaceDetailsSheet(BuildContext context, Place place) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.transparent,
      clipBehavior: Clip.antiAlias,
      builder: (_) => _PlaceDetailsSheet(initialPlace: place),
    );

class _PlaceDetailsSheet extends ConsumerWidget {
  const _PlaceDetailsSheet({required this.initialPlace});
  final Place initialPlace;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final place = ref.watch(allPlacesProvider).maybeWhen(
          data: (places) => places.firstWhere(
            (item) => item.id == initialPlace.id,
            orElse: () => initialPlace,
          ),
          orElse: () => initialPlace,
        );
    final repository = ref.read(placeRepositoryProvider);
    final content = ref.watch(appContentProvider).valueOrFallback;
    final tripPlan = ref.watch(tripPlanProvider).value ?? const <TripPlanDay>[];
    final plannedDay = tripPlan.where((day) => day.placeIds.contains(place.id));
    final isPlanned = plannedDay.isNotEmpty;
    final listCount = (ref.watch(placeListsProvider).value ?? const [])
        .where((list) => list.placeIds.contains(place.id))
        .length;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final sheetColor = isDark ? AppColors.background : Colors.white;
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: .78,
      minChildSize: .45,
      maxChildSize: .96,
      builder: (context, controller) => Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: sheetColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        ),
        child: ListView(
          controller: controller,
          padding: EdgeInsets.zero,
          children: [
            SizedBox(
              height: 270,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  _PlaceGallery(
                    place: place,
                    images: repository.getImages(place),
                  ),
                  IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.black26,
                            Colors.transparent,
                            sheetColor,
                          ],
                          stops: [0, .48, 1],
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 12,
                    left: 0,
                    right: 0,
                    child: Center(
                      child: Container(
                        width: 42,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.white70,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 30,
                    right: 16,
                    child: Row(
                      children: [
                        _RoundAction(
                          icon: place.isFavorite
                              ? Icons.favorite
                              : Icons.favorite_border,
                          color:
                              place.isFavorite ? AppColors.coral : Colors.white,
                          onPressed: () => repository.setFavorite(
                            place.id,
                            value: !place.isFavorite,
                          ),
                        ),
                        const SizedBox(width: 9),
                        _RoundAction(
                          icon: listCount > 0
                              ? Icons.bookmark_rounded
                              : Icons.bookmark_add_outlined,
                          color: listCount > 0 ? AppColors.cyan : Colors.white,
                          tooltip: content.text('place.addToList'),
                          onPressed: () => showPlaceListPicker(context, place),
                        ),
                        const SizedBox(width: 9),
                        _RoundAction(
                          icon: Icons.ios_share_rounded,
                          onPressed: () => SharePlus.instance.share(
                            ShareParams(
                              text: content.format(
                                'place.share',
                                {'name': place.name, 'city': place.city},
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 36),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    place.name,
                    style: AppTypography.display,
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(
                        Icons.location_on,
                        size: 17,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        '${place.city} · ${place.countryCode}',
                        style: AppTypography.body.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  PlaceRatingBadge(placeId: place.id),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _Tag(
                        icon: place.category.emoji,
                        label: place.category.label(content),
                        color: Color(place.category.colorValue),
                      ),
                      if (place.isVisited)
                        _Tag(
                          icon: '✓',
                          label: content.text('place.visited'),
                          color: AppColors.green,
                        ),
                      if (place.isFavorite)
                        _Tag(
                          icon: '♥',
                          label: content.text('place.favorite'),
                          color: AppColors.coral,
                        ),
                      if (listCount > 0)
                        _Tag(
                          icon: '🔖',
                          label: content.format(
                            'place.inLists',
                            {'count': content.number(listCount)},
                          ),
                          color: AppColors.cyan,
                        ),
                    ],
                  ),
                  PlaceWeatherSection(placeId: place.id),
                  if (place.experience?.isNotEmpty ?? false) ...[
                    const SizedBox(height: 18),
                    _InfoCard(
                      icon: Icons.auto_awesome,
                      title: content.text('place.experience'),
                      body: place.experience!,
                      color: AppColors.gold,
                    ),
                  ],
                  const SizedBox(height: 20),
                  Text(
                    place.description,
                    style: AppTypography.bodyLarge.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                  if (place.tip?.isNotEmpty ?? false) ...[
                    const SizedBox(height: 18),
                    _InfoCard(
                      icon: Icons.lightbulb_outline_rounded,
                      title: content.text('place.travelerTip'),
                      body: place.tip!,
                      color: AppColors.cyan,
                    ),
                  ],
                  const SizedBox(height: 22),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => repository.setVisited(
                            place.id,
                            value: !place.isVisited,
                          ),
                          icon: Icon(
                            place.isVisited
                                ? Icons.check_circle
                                : Icons.check_circle_outline,
                          ),
                          label: Text(
                            place.isVisited
                                ? content.text('place.visited')
                                : content.text('place.markVisited'),
                          ),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 52),
                            foregroundColor:
                                Theme.of(context).colorScheme.onSurface,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: () => isPlanned
                              ? _removeFromPlan(
                                  context,
                                  ref,
                                  place,
                                  plannedDay.first.id,
                                )
                              : _addToPlan(context, ref, place, tripPlan),
                          icon: Icon(
                            isPlanned
                                ? Icons.playlist_remove
                                : Icons.playlist_add,
                          ),
                          label: Text(
                            content.text(
                              isPlanned
                                  ? 'place.removeFromRoute'
                                  : 'place.addToRoute',
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _addToPlan(
    BuildContext context,
    WidgetRef ref,
    Place place,
    List<TripPlanDay> days,
  ) async {
    final content = ref.read(appContentProvider).valueOrFallback;
    final day = await showPlanDayPicker(
      context,
      days: days,
      content: content,
      subtitle: content.format(
        'place.choosePlanDaySubtitle',
        {'name': place.name},
      ),
    );
    if (day == null || !context.mounted) return;
    try {
      await ref.read(tripPlanProvider.notifier).add(place.id, dayId: day.id);
      if (!context.mounted) return;
      showAppNotice(
        context,
        content.format('place.addedToPlan', {
          'name': place.name,
          'day': _dayLabel(context, day, content),
        }),
        tone: AppNoticeTone.success,
      );
    } catch (error) {
      if (!context.mounted) return;
      showAppNotice(
        context,
        localizedError(error, content),
        tone: AppNoticeTone.error,
      );
    }
  }

  Future<void> _removeFromPlan(
    BuildContext context,
    WidgetRef ref,
    Place place,
    String dayId,
  ) async {
    final content = ref.read(appContentProvider).valueOrFallback;
    try {
      await ref.read(tripPlanProvider.notifier).remove(dayId, place.id);
      if (!context.mounted) return;
      showAppNotice(
        context,
        content.format('place.removedFromRoute', {'name': place.name}),
      );
    } catch (error) {
      if (!context.mounted) return;
      showAppNotice(
        context,
        localizedError(error, content),
        tone: AppNoticeTone.error,
      );
    }
  }

  /// Days are known by their date in the plan; undated days by their name.
  String _dayLabel(BuildContext context, TripPlanDay day, AppContent content) {
    final date = day.plannedDate;
    return date == null
        ? day.displayName(content)
        : MaterialLocalizations.of(context).formatMediumDate(date);
  }
}

class _HeroFallback extends StatelessWidget {
  const _HeroFallback({required this.place});
  final Place place;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(place.category.colorValue), AppColors.surface],
          ),
        ),
        child: Center(
          child: Text(
            place.category.emoji,
            style: AppTypography.emojiHero,
          ),
        ),
      );
}

class _PlaceGallery extends StatefulWidget {
  const _PlaceGallery({required this.place, required this.images});

  final Place place;
  final Future<List<PlaceImage>> images;

  @override
  State<_PlaceGallery> createState() => _PlaceGalleryState();
}

class _PlaceGalleryState extends State<_PlaceGallery> {
  var _index = 0;

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        child: FutureBuilder<List<PlaceImage>>(
          future: widget.images,
          builder: (context, snapshot) {
            final images = snapshot.data ?? const <PlaceImage>[];
            if (images.isEmpty) {
              if (widget.place.thumbnailUrl == null) {
                return _HeroFallback(place: widget.place);
              }
              return CachedNetworkImage(
                imageUrl: widget.place.thumbnailUrl!,
                fit: BoxFit.cover,
                memCacheWidth: 1080,
                maxWidthDiskCache: 1080,
                fadeInDuration: const Duration(milliseconds: 160),
                errorWidget: (_, __, ___) => _HeroFallback(place: widget.place),
              );
            }
            final active = images[_index.clamp(0, images.length - 1)];
            return Stack(
              fit: StackFit.expand,
              children: [
                PageView.builder(
                  itemCount: images.length,
                  onPageChanged: (value) => setState(() => _index = value),
                  itemBuilder: (context, index) => CachedNetworkImage(
                    imageUrl: images[index].galleryUrl,
                    fit: BoxFit.cover,
                    memCacheWidth: 750,
                    maxWidthDiskCache: 750,
                    fadeInDuration: const Duration(milliseconds: 160),
                    placeholder: (_, __) => _HeroFallback(place: widget.place),
                    errorWidget: (_, __, ___) =>
                        _HeroFallback(place: widget.place),
                  ),
                ),
                Positioned(
                  left: 14,
                  bottom: 28,
                  child: TextButton.icon(
                    onPressed: () => launchUrl(
                      Uri.parse(active.sourcePageUrl),
                      mode: LaunchMode.externalApplication,
                    ),
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.white,
                      backgroundColor: Colors.black54,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                    ),
                    icon: const Icon(Icons.open_in_new_rounded, size: 13),
                    label: Text(
                      _credit(active),
                      style: AppTypography.caption,
                    ),
                  ),
                ),
                if (images.length > 1)
                  Positioned(
                    right: 14,
                    bottom: 32,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black54,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '${_index + 1}/${images.length}',
                        style: AppTypography.label.copyWith(
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      );

  String _credit(PlaceImage image) {
    final author = image.authorName?.trim();
    final license = image.licenseName?.trim();
    if (author?.isNotEmpty ?? false) {
      return license?.isNotEmpty ?? false
          ? '$author · $license'
          : '$author · Wikimedia';
    }
    return license?.isNotEmpty ?? false ? 'Wikimedia · $license' : 'Wikimedia';
  }
}

class _RoundAction extends StatelessWidget {
  const _RoundAction({
    required this.icon,
    required this.onPressed,
    this.color = Colors.white,
    this.tooltip,
  });
  final IconData icon;
  final VoidCallback onPressed;
  final Color color;
  final String? tooltip;

  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(
          color: AppColors.background.withValues(alpha: .8),
          shape: BoxShape.circle,
        ),
        child: IconButton(
          onPressed: onPressed,
          tooltip: tooltip,
          icon: Icon(icon, color: color),
        ),
      );
}

class _Tag extends StatelessWidget {
  const _Tag({required this.icon, required this.label, required this.color});
  final String icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: color.withValues(alpha: .13),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withValues(alpha: .7)),
        ),
        child: Text(
          '$icon  $label',
          style: AppTypography.labelStrong.copyWith(
            color: color,
          ),
        ),
      );
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.icon,
    required this.title,
    required this.body,
    required this.color,
  });
  final IconData icon;
  final String title;
  final String body;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: color.withValues(alpha: .08),
          border: Border.all(color: color.withValues(alpha: .25)),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 21),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTypography.cardTitle.copyWith(color: color),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    body,
                    style: AppTypography.body.copyWith(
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
