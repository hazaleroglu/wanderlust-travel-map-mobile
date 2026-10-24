import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:wanderlust_mobile/app/theme/app_theme.dart';
import 'package:wanderlust_mobile/features/content/domain/app_content.dart';
import 'package:wanderlust_mobile/features/places/domain/place.dart';
import 'package:wanderlust_mobile/features/places/presentation/place_category_ui.dart';

typedef NearbyPlace = ({Place place, int meters});

/// Places ordered from the nearest to the farthest straight-line distance.
List<NearbyPlace> sortPlacesByDistance(
  Iterable<Place> places, {
  required double latitude,
  required double longitude,
}) {
  final nearby = [
    for (final place in places)
      (
        place: place,
        meters: Geolocator.distanceBetween(
          latitude,
          longitude,
          place.latitude,
          place.longitude,
        ).round(),
      ),
  ]..sort((a, b) => a.meters.compareTo(b.meters));
  return nearby;
}

/// Lists [places] around the user, nearest first. The map stays visible above
/// the sheet; [onSelect] focuses a place without closing the list.
Future<void> showNearbyPlacesSheet(
  BuildContext context, {
  required List<NearbyPlace> places,
  required AppContent content,
  required ValueChanged<Place> onSelect,
}) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      barrierColor: Colors.black26,
      builder: (_) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: .55,
        minChildSize: .3,
        maxChildSize: .92,
        builder: (context, scrollController) => _NearbyPlacesList(
          places: places,
          content: content,
          onSelect: onSelect,
          scrollController: scrollController,
        ),
      ),
    );

class _NearbyPlacesList extends StatelessWidget {
  const _NearbyPlacesList({
    required this.places,
    required this.content,
    required this.onSelect,
    required this.scrollController,
  });

  final List<NearbyPlace> places;
  final AppContent content;
  final ValueChanged<Place> onSelect;
  final ScrollController scrollController;

  @override
  Widget build(BuildContext context) {
    final secondary = Theme.of(context).colorScheme.onSurfaceVariant;
    return CustomScrollView(
      controller: scrollController,
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  content.text('map.nearbyTitle'),
                  style: AppTypography.sectionTitle,
                ),
                const SizedBox(height: 4),
                Text(
                  places.isEmpty
                      ? content.text('map.nearbyEmpty')
                      : content.format(
                          'map.nearbySubtitle',
                          {'count': content.number(places.length)},
                        ),
                  style: AppTypography.supporting.copyWith(color: secondary),
                ),
              ],
            ),
          ),
        ),
        SliverPadding(
          padding: EdgeInsets.fromLTRB(
            12,
            0,
            12,
            16 + MediaQuery.viewPaddingOf(context).bottom,
          ),
          sliver: SliverList.builder(
            itemCount: places.length,
            itemBuilder: (context, index) {
              final (:place, :meters) = places[index];
              return ListTile(
                onTap: () => onSelect(place),
                contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                leading: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox.square(
                    dimension: 48,
                    child: PlaceThumbnail(place: place),
                  ),
                ),
                title: Text(
                  place.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.bodyStrong,
                ),
                subtitle: Text(
                  place.city,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: AppColors.cyan.withValues(alpha: .14),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    content.distance(meters),
                    style: AppTypography.labelStrong.copyWith(
                      color: Theme.of(context).brightness == Brightness.dark
                          ? AppColors.cyan
                          : Theme.of(context).colorScheme.primary,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

/// A square place photo, or its category emoji when there is none.
class PlaceThumbnail extends StatelessWidget {
  const PlaceThumbnail({required this.place, super.key});

  final Place place;

  @override
  Widget build(BuildContext context) {
    final fallback = ColoredBox(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: Center(
        child: Text(place.category.emoji, style: AppTypography.emojiMedium),
      ),
    );
    final url = place.thumbnailUrl;
    if (url == null) return fallback;
    return CachedNetworkImage(
      imageUrl: url,
      fit: BoxFit.cover,
      errorWidget: (_, __, ___) => fallback,
    );
  }
}
