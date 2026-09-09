import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wanderlust_mobile/app/theme/app_theme.dart';
import 'package:wanderlust_mobile/features/places/domain/place.dart';
import 'package:wanderlust_mobile/features/places/presentation/places_controller.dart';

Future<void> showPlaceDetailsSheet(BuildContext context, Place place) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black54,
    builder: (_) => _PlaceDetailsSheet(place: place),
  );
}

class _PlaceDetailsSheet extends ConsumerWidget {
  const _PlaceDetailsSheet({required this.place});
  final Place place;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repository = ref.read(placeRepositoryProvider);
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: .58,
      minChildSize: .35,
      maxChildSize: .92,
      builder: (context, controller) => Container(
        decoration: const BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          border: Border(top: BorderSide(color: AppColors.border)),
          boxShadow: [BoxShadow(color: Colors.black54, blurRadius: 30)],
        ),
        child: ListView(
          controller: controller,
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 32),
          children: [
            Center(
              child: Container(
                width: 42,
                height: 4,
                margin: const EdgeInsets.only(bottom: 18),
                decoration: BoxDecoration(
                  color: AppColors.textMuted,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: Color(place.category.colorValue),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                  child: Center(
                    child: Text(
                      place.category.emoji,
                      style: const TextStyle(fontSize: 23),
                    ),
                  ),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        place.name,
                        style:
                            Theme.of(context).textTheme.headlineSmall?.copyWith(
                                  color: AppColors.textPrimary,
                                  fontWeight: FontWeight.w800,
                                ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        '${place.category.label} · ${place.city}',
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (place.experience?.isNotEmpty ?? false) ...[
              const SizedBox(height: 18),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                decoration: BoxDecoration(
                  color: const Color(0x14F1C40F),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0x33F1C40F)),
                ),
                child: Text(
                  '🎯 Özel Deneyim: ${place.experience}',
                  style: const TextStyle(
                    color: Color(0xFFF1C40F),
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 18),
            Text(
              place.description,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 14,
                height: 1.6,
              ),
            ),
            if (place.tip?.isNotEmpty ?? false) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border),
                ),
                child: Text(
                  '💡 ${place.tip}',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    height: 1.45,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: FilledButton.tonalIcon(
                    onPressed: () => repository.setFavorite(
                      place.id,
                      value: !place.isFavorite,
                    ),
                    icon: Icon(
                      place.isFavorite ? Icons.favorite : Icons.favorite_border,
                    ),
                    label: Text(place.isFavorite ? 'Favoride' : 'Favori'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.tonalIcon(
                    onPressed: () => repository.setVisited(
                      place.id,
                      value: !place.isVisited,
                    ),
                    icon: Icon(
                      place.isVisited
                          ? Icons.check_circle
                          : Icons.check_circle_outline,
                    ),
                    label: Text(place.isVisited ? 'Gezildi' : 'Gezdim'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
