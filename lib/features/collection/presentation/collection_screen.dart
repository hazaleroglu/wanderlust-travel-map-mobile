import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wanderlust_mobile/app/theme/app_theme.dart';
import 'package:wanderlust_mobile/app/widgets/app_widgets.dart';
import 'package:wanderlust_mobile/features/content/presentation/content_controller.dart';
import 'package:wanderlust_mobile/features/lists/presentation/place_lists_view.dart';
import 'package:wanderlust_mobile/features/places/domain/place.dart';
import 'package:wanderlust_mobile/features/places/presentation/place_category_ui.dart';
import 'package:wanderlust_mobile/features/places/presentation/place_cover_image.dart';
import 'package:wanderlust_mobile/features/places/presentation/place_details_sheet.dart';
import 'package:wanderlust_mobile/features/places/presentation/places_controller.dart';

class CollectionScreen extends ConsumerStatefulWidget {
  const CollectionScreen({super.key});

  @override
  ConsumerState<CollectionScreen> createState() => _CollectionScreenState();
}

enum _CollectionTab { favorites, visited, lists }

class _CollectionScreenState extends ConsumerState<CollectionScreen> {
  var _tab = _CollectionTab.favorites;

  @override
  Widget build(BuildContext context) {
    final places = ref.watch(allPlacesProvider);
    final content = ref.watch(appContentProvider).valueOrFallback;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 90),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppPageHeader(
                title: content.text('collection.title'),
                subtitle: content.text('collection.subtitle'),
              ),
              const SizedBox(height: 22),
              SegmentedButton<_CollectionTab>(
                segments: [
                  ButtonSegment(
                    value: _CollectionTab.favorites,
                    icon: const Icon(Icons.favorite),
                    label: _SegmentLabel(content.text('collection.favorites')),
                  ),
                  ButtonSegment(
                    value: _CollectionTab.visited,
                    icon: const Icon(Icons.check_circle),
                    label: _SegmentLabel(content.text('collection.visited')),
                  ),
                  ButtonSegment(
                    value: _CollectionTab.lists,
                    icon: const Icon(Icons.bookmarks_rounded),
                    label: _SegmentLabel(content.text('collection.lists')),
                  ),
                ],
                selected: {_tab},
                onSelectionChanged: (value) =>
                    setState(() => _tab = value.first),
                showSelectedIcon: false,
                style: ButtonStyle(
                  foregroundColor: WidgetStateProperty.resolveWith(
                    (states) => states.contains(WidgetState.selected)
                        ? const Color(0xFF061525)
                        : Theme.of(context).colorScheme.onSurface,
                  ),
                  backgroundColor: WidgetStateProperty.resolveWith(
                    (states) => states.contains(WidgetState.selected)
                        ? AppColors.cyan
                        : Theme.of(context).colorScheme.surfaceContainerHighest,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Expanded(
                child: _tab == _CollectionTab.lists
                    ? const PlaceListsView()
                    : places.when(
                        loading: () =>
                            const Center(child: CircularProgressIndicator()),
                        error: (_, __) => EmptyState(
                          icon: Icons.cloud_off_rounded,
                          title: content.text('collection.loadError'),
                          message: content.text('collection.loadErrorMessage'),
                        ),
                        data: (items) {
                          final visited = _tab == _CollectionTab.visited;
                          final filtered = items
                              .where(
                                (place) => visited
                                    ? place.isVisited
                                    : place.isFavorite,
                              )
                              .toList();
                          if (filtered.isEmpty) {
                            return EmptyState(
                              icon: visited
                                  ? Icons.travel_explore
                                  : Icons.favorite_border,
                              title: visited
                                  ? content.text('collection.emptyVisited')
                                  : content.text('collection.emptyFavorites'),
                              message: content.text('collection.emptyMessage'),
                            );
                          }
                          return GridView.builder(
                            gridDelegate:
                                const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              childAspectRatio: .76,
                              crossAxisSpacing: 12,
                              mainAxisSpacing: 12,
                            ),
                            itemCount: filtered.length,
                            itemBuilder: (_, index) =>
                                CollectionPlaceCard(place: filtered[index]),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SegmentLabel extends StatelessWidget {
  const _SegmentLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) =>
      Text(text, maxLines: 1, overflow: TextOverflow.ellipsis);
}

/// A place tile for collection grids; [onRemove] adds a remove button.
class CollectionPlaceCard extends ConsumerWidget {
  const CollectionPlaceCard({required this.place, this.onRemove, super.key});
  final Place place;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final content = ref.watch(appContentProvider).valueOrFallback;
    return AppCard(
      padding: EdgeInsets.zero,
      onTap: () => showPlaceDetailsSheet(context, place),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(19),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  PlaceCoverImage(place: place),
                  if (onRemove != null)
                    Positioned(
                      top: 6,
                      right: 6,
                      child: IconButton.filledTonal(
                        visualDensity: VisualDensity.compact,
                        tooltip: content.text('lists.removePlace'),
                        onPressed: onRemove,
                        icon: const Icon(Icons.close_rounded, size: 18),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    place.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.cardTitle,
                  ),
                  const SizedBox(height: 5),
                  Text(
                    place.city,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.supporting.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${place.category.emoji}  ${place.category.label(content)}',
                    style: AppTypography.label.copyWith(
                      color: Color(place.category.colorValue),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
