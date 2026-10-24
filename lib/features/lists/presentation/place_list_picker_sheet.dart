import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wanderlust_mobile/app/theme/app_theme.dart';
import 'package:wanderlust_mobile/app/widgets/app_notice.dart';
import 'package:wanderlust_mobile/core/network/api_error_localizer.dart';
import 'package:wanderlust_mobile/features/content/domain/app_content.dart';
import 'package:wanderlust_mobile/features/content/presentation/content_controller.dart';
import 'package:wanderlust_mobile/features/lists/presentation/place_list_editor_dialog.dart';
import 'package:wanderlust_mobile/features/lists/presentation/place_lists_controller.dart';
import 'package:wanderlust_mobile/features/places/domain/place.dart';

/// Lets the user tick which of their lists [place] belongs to. Changes are
/// saved immediately; a new list can be created and filled in one step.
Future<void> showPlaceListPicker(BuildContext context, Place place) =>
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => _PlaceListPickerSheet(place: place),
    );

class _PlaceListPickerSheet extends ConsumerWidget {
  const _PlaceListPickerSheet({required this.place});

  final Place place;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final content = ref.watch(appContentProvider).valueOrFallback;
    final lists = ref.watch(placeListsProvider);
    final colors = Theme.of(context).colorScheme;
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: colors.outlineVariant,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              content.text('lists.pickerTitle'),
              style: AppTypography.sectionTitle,
            ),
            const SizedBox(height: 5),
            Text(
              content.format('lists.pickerSubtitle', {'name': place.name}),
              style: AppTypography.supporting.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            lists.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (error, _) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Text(localizedError(error, content)),
              ),
              data: (items) => items.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Text(
                        content.text('lists.emptyMessage'),
                        style: AppTypography.supporting.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    )
                  : ConstrainedBox(
                      constraints: BoxConstraints(
                        maxHeight: MediaQuery.sizeOf(context).height * .45,
                      ),
                      child: ListView(
                        shrinkWrap: true,
                        children: [
                          for (final list in items)
                            CheckboxListTile(
                              value: list.placeIds.contains(place.id),
                              contentPadding: EdgeInsets.zero,
                              activeColor: AppColors.cyan,
                              secondary: Text(
                                list.emoji,
                                style: AppTypography.emojiMedium,
                              ),
                              title: Text(
                                list.name,
                                style: AppTypography.bodyStrong,
                              ),
                              subtitle: Text(
                                content.format('lists.placeCount', {
                                  'count': content.number(list.placeIds.length),
                                }),
                              ),
                              onChanged: (value) => _toggle(
                                context,
                                ref,
                                list,
                                value: value ?? false,
                              ),
                            ),
                        ],
                      ),
                    ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () => _createAndAdd(context, ref, content),
                icon: const Icon(Icons.add_rounded),
                label: Text(content.text('lists.new')),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _toggle(
    BuildContext context,
    WidgetRef ref,
    PlaceList list, {
    required bool value,
  }) async {
    final content = ref.read(appContentProvider).valueOrFallback;
    try {
      await ref
          .read(placeListsProvider.notifier)
          .setPlace(list.id, place.id, value: value);
    } catch (error) {
      if (!context.mounted) return;
      showAppNotice(
        context,
        localizedError(error, content),
        tone: AppNoticeTone.error,
      );
    }
  }

  Future<void> _createAndAdd(
    BuildContext context,
    WidgetRef ref,
    AppContent content,
  ) async {
    final draft = await showPlaceListEditor(context, content: content);
    if (draft == null || !context.mounted) return;
    final controller = ref.read(placeListsProvider.notifier);
    try {
      final list = await controller.create(draft.name, draft.emoji);
      await controller.setPlace(list.id, place.id, value: true);
      if (!context.mounted) return;
      showAppNotice(
        context,
        content.format('lists.added', {'name': place.name, 'list': list.name}),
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
}
