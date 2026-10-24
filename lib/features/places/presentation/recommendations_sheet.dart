import 'package:flutter/material.dart';
import 'package:wanderlust_mobile/app/theme/app_theme.dart';
import 'package:wanderlust_mobile/features/content/domain/app_content.dart';
import 'package:wanderlust_mobile/features/places/application/place_recommendations.dart';
import 'package:wanderlust_mobile/features/places/domain/place.dart';
import 'package:wanderlust_mobile/features/places/presentation/nearby_places_sheet.dart';
import 'package:wanderlust_mobile/features/places/presentation/place_category_ui.dart';

/// "Sana özel": suggestions grouped by the categories the user loves.
Future<void> showRecommendationsSheet(
  BuildContext context, {
  required List<RecommendationGroup> groups,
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
        initialChildSize: .6,
        minChildSize: .3,
        maxChildSize: .92,
        builder: (context, scrollController) => _RecommendationsList(
          groups: groups,
          content: content,
          onSelect: onSelect,
          scrollController: scrollController,
        ),
      ),
    );

class _RecommendationsList extends StatelessWidget {
  const _RecommendationsList({
    required this.groups,
    required this.content,
    required this.onSelect,
    required this.scrollController,
  });

  final List<RecommendationGroup> groups;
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
                  content.text('recommend.title'),
                  style: AppTypography.sectionTitle,
                ),
                const SizedBox(height: 4),
                Text(
                  content.text(
                    groups.isEmpty
                        ? 'recommend.emptyMessage'
                        : 'recommend.subtitle',
                  ),
                  style: AppTypography.supporting.copyWith(color: secondary),
                ),
              ],
            ),
          ),
        ),
        for (final group in groups) ...[
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 4),
            sliver: SliverToBoxAdapter(
              child: Text(
                '${group.category.emoji}  ${content.format(
                  'recommend.groupReason',
                  {
                    'love': content.text(
                      'recommend.love.${group.category.name}',
                    ),
                  },
                )}',
                style: AppTypography.bodyStrong.copyWith(
                  color: Color(group.category.colorValue),
                ),
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            sliver: SliverList.list(
              children: [
                for (final (:place, :anchor, :meters) in group.places)
                  ListTile(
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
                      content.format('recommend.near', {
                        'place': anchor.name,
                        'distance': content.distance(meters),
                      }),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                  ),
              ],
            ),
          ),
        ],
        SliverToBoxAdapter(
          child:
              SizedBox(height: 16 + MediaQuery.viewPaddingOf(context).bottom),
        ),
      ],
    );
  }
}
