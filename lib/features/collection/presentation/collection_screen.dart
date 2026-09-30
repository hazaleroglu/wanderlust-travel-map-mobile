import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wanderlust_mobile/app/theme/app_theme.dart';
import 'package:wanderlust_mobile/app/widgets/app_widgets.dart';
import 'package:wanderlust_mobile/features/content/presentation/content_controller.dart';
import 'package:wanderlust_mobile/features/places/domain/place.dart';
import 'package:wanderlust_mobile/features/places/presentation/place_category_ui.dart';
import 'package:wanderlust_mobile/features/places/presentation/place_details_sheet.dart';
import 'package:wanderlust_mobile/features/places/presentation/places_controller.dart';

class CollectionScreen extends ConsumerStatefulWidget {
  const CollectionScreen({super.key});

  @override
  ConsumerState<CollectionScreen> createState() => _CollectionScreenState();
}

class _CollectionScreenState extends ConsumerState<CollectionScreen> {
  var _visited = false;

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
              SegmentedButton<bool>(
                segments: [
                  ButtonSegment(
                    value: false,
                    icon: const Icon(Icons.favorite),
                    label: Text(content.text('collection.favorites')),
                  ),
                  ButtonSegment(
                    value: true,
                    icon: const Icon(Icons.check_circle),
                    label: Text(content.text('collection.visited')),
                  ),
                ],
                selected: {_visited},
                onSelectionChanged: (value) =>
                    setState(() => _visited = value.first),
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
                child: places.when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (_, __) => EmptyState(
                    icon: Icons.cloud_off_rounded,
                    title: content.text('collection.loadError'),
                    message: content.text('collection.loadErrorMessage'),
                  ),
                  data: (items) {
                    final filtered = items
                        .where(
                          (place) =>
                              _visited ? place.isVisited : place.isFavorite,
                        )
                        .toList();
                    if (filtered.isEmpty) {
                      return EmptyState(
                        icon: _visited
                            ? Icons.travel_explore
                            : Icons.favorite_border,
                        title: _visited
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
                          _PlaceCard(place: filtered[index]),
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

class _PlaceCard extends ConsumerWidget {
  const _PlaceCard({required this.place});
  final Place place;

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
              child: _PlaceCover(place: place),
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

class _PlaceCover extends ConsumerStatefulWidget {
  const _PlaceCover({required this.place});

  final Place place;

  @override
  ConsumerState<_PlaceCover> createState() => _PlaceCoverState();
}

class _PlaceCoverState extends ConsumerState<_PlaceCover> {
  Future<List<PlaceImage>>? _images;

  @override
  void initState() {
    super.initState();
    _loadImagesIfNeeded();
  }

  @override
  void didUpdateWidget(covariant _PlaceCover oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.place.id != widget.place.id) {
      _images = null;
      _loadImagesIfNeeded();
    }
  }

  void _loadImagesIfNeeded() {
    if (widget.place.thumbnailUrl == null) {
      _images = ref.read(placeRepositoryProvider).getImages(widget.place);
    }
  }

  @override
  Widget build(BuildContext context) {
    final thumbnailUrl = widget.place.thumbnailUrl;
    if (thumbnailUrl != null) return _coverImage(thumbnailUrl);

    return FutureBuilder<List<PlaceImage>>(
      future: _images,
      builder: (context, snapshot) {
        final imageUrl = snapshot.data?.firstOrNull?.previewUrl;
        return imageUrl == null ? _fallback() : _coverImage(imageUrl);
      },
    );
  }

  Widget _coverImage(String imageUrl) => CachedNetworkImage(
        imageUrl: imageUrl,
        fit: BoxFit.cover,
        memCacheWidth: 420,
        maxWidthDiskCache: 640,
        fadeInDuration: const Duration(milliseconds: 140),
        placeholder: (_, __) => _fallback(),
        errorWidget: (_, __, ___) => _fallback(),
      );

  Widget _fallback() => ColoredBox(
        color: Color(widget.place.category.colorValue).withValues(alpha: .22),
        child: Center(
          child: Text(
            widget.place.category.emoji,
            style: AppTypography.emojiLarge,
          ),
        ),
      );
}
