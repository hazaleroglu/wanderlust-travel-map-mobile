import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wanderlust_mobile/app/theme/app_theme.dart';
import 'package:wanderlust_mobile/app/widgets/app_widgets.dart';
import 'package:wanderlust_mobile/features/content/presentation/content_controller.dart';
import 'package:wanderlust_mobile/features/places/application/place_search.dart';
import 'package:wanderlust_mobile/features/places/domain/place.dart';
import 'package:wanderlust_mobile/features/places/presentation/place_category_ui.dart';
import 'package:wanderlust_mobile/features/places/presentation/places_controller.dart';

class PlaceSearchScreen extends ConsumerStatefulWidget {
  const PlaceSearchScreen({super.key});

  @override
  ConsumerState<PlaceSearchScreen> createState() => _PlaceSearchScreenState();
}

class _PlaceSearchScreenState extends ConsumerState<PlaceSearchScreen> {
  final _controller = TextEditingController();
  PlaceCategory? _category;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final content = ref.watch(appContentProvider).valueOrFallback;
    final places = ref.watch(allPlacesProvider);
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 18, 0),
              child: Row(
                children: [
                  IconButton(
                    tooltip: content.text('search.back'),
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.arrow_back_ios_new_rounded),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      content.text('search.title'),
                      style: AppTypography.screenTitle,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 0),
              child: TextField(
                controller: _controller,
                autofocus: true,
                textInputAction: TextInputAction.search,
                style: AppTypography.body,
                decoration: InputDecoration(
                  hintText: content.text('search.hint'),
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _controller.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: content.text('map.clearSearch'),
                          onPressed: () {
                            _controller.clear();
                            setState(() {});
                          },
                          icon: const Icon(Icons.close_rounded),
                        ),
                ),
                onChanged: (_) => setState(() {}),
              ),
            ),
            SizedBox(
              height: 60,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 8),
                scrollDirection: Axis.horizontal,
                children: [
                  ChoiceChip(
                    label: Text(content.text('map.all')),
                    selected: _category == null,
                    onSelected: (_) => setState(() => _category = null),
                  ),
                  const SizedBox(width: 8),
                  ...PlaceCategory.values.map(
                    (category) => Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        avatar: Text(category.emoji),
                        label: Text(category.label(content)),
                        selected: _category == category,
                        onSelected: (_) => setState(() {
                          _category = _category == category ? null : category;
                        }),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: places.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (_, __) => EmptyState(
                  icon: Icons.cloud_off_rounded,
                  title: content.text('search.loadError'),
                  message: content.text('collection.loadErrorMessage'),
                ),
                data: (items) {
                  final results = searchPlaces(
                    items,
                    query: _controller.text,
                    category: _category,
                  );
                  if (results.isEmpty) {
                    return EmptyState(
                      icon: Icons.travel_explore_rounded,
                      title: content.text('search.emptyTitle'),
                      message: content.text('search.emptyMessage'),
                    );
                  }
                  return ListView.separated(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: const EdgeInsets.fromLTRB(18, 8, 18, 110),
                    itemCount: results.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (_, index) => _SearchResultCard(
                      place: results[index],
                      onTap: () => Navigator.pop(context, results[index]),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SearchResultCard extends ConsumerWidget {
  const _SearchResultCard({required this.place, required this.onTap});

  final Place place;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final content = ref.watch(appContentProvider).valueOrFallback;
    final accent = Color(place.category.colorValue);
    return AppCard(
      padding: EdgeInsets.zero,
      onTap: onTap,
      child: SizedBox(
        height: 92,
        child: Row(
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.horizontal(
                left: Radius.circular(19),
              ),
              child: SizedBox(
                width: 96,
                height: 92,
                child: place.thumbnailUrl == null
                    ? ColoredBox(
                        color: accent.withValues(alpha: .18),
                        child: Center(
                          child: Text(
                            place.category.emoji,
                            style: AppTypography.emojiLarge,
                          ),
                        ),
                      )
                    : CachedNetworkImage(
                        imageUrl: place.thumbnailUrl!,
                        fit: BoxFit.cover,
                        memCacheWidth: 320,
                        maxWidthDiskCache: 480,
                        fadeInDuration: const Duration(milliseconds: 140),
                        errorWidget: (_, __, ___) => ColoredBox(
                          color: accent.withValues(alpha: .18),
                          child: Center(child: Text(place.category.emoji)),
                        ),
                      ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 11, 6, 11),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      place.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.cardTitle,
                    ),
                    const SizedBox(height: 5),
                    Text(
                      '${place.city} · ${place.category.label(content)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.supporting.copyWith(color: accent),
                    ),
                  ],
                ),
              ),
            ),
            const Padding(
              padding: EdgeInsets.only(right: 10),
              child: Icon(Icons.chevron_right_rounded),
            ),
          ],
        ),
      ),
    );
  }
}
