import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wanderlust_mobile/app/theme/app_theme.dart';
import 'package:wanderlust_mobile/core/network/network_providers.dart';
import 'package:wanderlust_mobile/features/content/presentation/content_controller.dart';
import 'package:wanderlust_mobile/features/places/domain/place_rating.dart';
import 'package:wanderlust_mobile/features/settings/presentation/app_settings_controller.dart';

final placeRatingProvider = FutureProvider.autoDispose
    .family<PlaceRating, String>((ref, placeId) async {
  final locale = ref.watch(appSettingsProvider).value?.localeCode ?? 'tr-TR';
  final uri = Uri(
    path: '/places/${Uri.encodeComponent(placeId)}/rating',
    queryParameters: {'locale': locale},
  );
  final response = await ref.watch(apiClientProvider).get(uri.toString());
  return PlaceRating.fromJson(response.data as Map<dynamic, dynamic>);
});

class PlaceRatingBadge extends ConsumerWidget {
  const PlaceRatingBadge({
    required this.placeId,
    this.compact = false,
    super.key,
  });
  final String placeId;
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final content = ref.watch(appContentProvider).valueOrFallback;
    return ref.watch(placeRatingProvider(placeId)).maybeWhen(
          data: (value) {
            if (!value.available || value.rating == null) {
              return const SizedBox.shrink();
            }
            final count = content.format(
              'place.ratingCount',
              {'count': value.ratingCount.toString()},
            );
            return Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.star_rounded, color: AppColors.gold, size: 18),
                const SizedBox(width: 3),
                Text(
                  value.rating!.toStringAsFixed(1),
                  style:
                      compact ? AppTypography.label : AppTypography.bodyLarge,
                ),
                const SizedBox(width: 5),
                Flexible(
                  child: Text(
                    compact
                        ? content.text('place.googleMaps')
                        : '$count · ${content.text('place.googleMaps')}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.caption.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            );
          },
          orElse: () => const SizedBox.shrink(),
        );
  }
}
