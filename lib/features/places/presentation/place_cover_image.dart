import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wanderlust_mobile/app/theme/app_theme.dart';
import 'package:wanderlust_mobile/features/places/domain/place.dart';
import 'package:wanderlust_mobile/features/places/presentation/place_category_ui.dart';
import 'package:wanderlust_mobile/features/places/presentation/places_controller.dart';

class PlaceCoverImage extends ConsumerStatefulWidget {
  const PlaceCoverImage({
    required this.place,
    this.memCacheWidth = 420,
    this.maxWidthDiskCache = 640,
    super.key,
  });

  final Place place;
  final int memCacheWidth;
  final int maxWidthDiskCache;

  @override
  ConsumerState<PlaceCoverImage> createState() => _PlaceCoverImageState();
}

class _PlaceCoverImageState extends ConsumerState<PlaceCoverImage> {
  Future<List<PlaceImage>>? _images;

  @override
  void initState() {
    super.initState();
    _loadImagesIfNeeded();
  }

  @override
  void didUpdateWidget(covariant PlaceCoverImage oldWidget) {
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
        memCacheWidth: widget.memCacheWidth,
        maxWidthDiskCache: widget.maxWidthDiskCache,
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
