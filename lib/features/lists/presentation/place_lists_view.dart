import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wanderlust_mobile/app/theme/app_theme.dart';
import 'package:wanderlust_mobile/app/widgets/app_notice.dart';
import 'package:wanderlust_mobile/app/widgets/app_widgets.dart';
import 'package:wanderlust_mobile/core/network/api_error_localizer.dart';
import 'package:wanderlust_mobile/features/collection/presentation/collection_screen.dart';
import 'package:wanderlust_mobile/features/content/domain/app_content.dart';
import 'package:wanderlust_mobile/features/content/presentation/content_controller.dart';
import 'package:wanderlust_mobile/features/lists/presentation/place_list_editor_dialog.dart';
import 'package:wanderlust_mobile/features/lists/presentation/place_lists_controller.dart';
import 'package:wanderlust_mobile/features/places/domain/place.dart';
import 'package:wanderlust_mobile/features/places/presentation/place_cover_image.dart';
import 'package:wanderlust_mobile/features/places/presentation/places_controller.dart';

/// The "Listelerim" tab: the user's lists plus a button to create one.
class PlaceListsView extends ConsumerWidget {
  const PlaceListsView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final content = ref.watch(appContentProvider).valueOrFallback;
    final lists = ref.watch(placeListsProvider);
    final places = {
      for (final place in ref.watch(allPlacesProvider).value ?? <Place>[])
        place.id: place,
    };
    return lists.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (_, __) => EmptyState(
        icon: Icons.cloud_off_rounded,
        title: content.text('collection.loadError'),
        message: content.text('collection.loadErrorMessage'),
      ),
      data: (items) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FilledButton.icon(
            onPressed: () => _create(context, ref, content),
            icon: const Icon(Icons.add_rounded),
            label: Text(content.text('lists.new')),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: items.isEmpty
                ? EmptyState(
                    icon: Icons.bookmarks_outlined,
                    title: content.text('lists.empty'),
                    message: content.text('lists.emptyMessage'),
                  )
                : ListView.separated(
                    itemCount: items.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) => _PlaceListTile(
                      list: items[index],
                      cover: items[index]
                          .placeIds
                          .map((id) => places[id])
                          .whereType<Place>()
                          .firstOrNull,
                      content: content,
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Future<void> _create(
    BuildContext context,
    WidgetRef ref,
    AppContent content,
  ) async {
    final draft = await showPlaceListEditor(context, content: content);
    if (draft == null || !context.mounted) return;
    try {
      await ref
          .read(placeListsProvider.notifier)
          .create(draft.name, draft.emoji);
      if (!context.mounted) return;
      showAppNotice(
        context,
        content.format('lists.created', {'name': draft.name}),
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

class _PlaceListTile extends StatelessWidget {
  const _PlaceListTile({
    required this.list,
    required this.cover,
    required this.content,
  });

  final PlaceList list;
  final Place? cover;
  final AppContent content;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return AppCard(
      padding: const EdgeInsets.all(10),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => PlaceListScreen(listId: list.id),
        ),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: SizedBox.square(
              dimension: 64,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (cover != null)
                    PlaceCoverImage(place: cover!)
                  else
                    ColoredBox(color: colors.surfaceContainerHighest),
                  Align(
                    alignment: Alignment.bottomRight,
                    child: Padding(
                      padding: const EdgeInsets.all(3),
                      child: Text(list.emoji, style: AppTypography.emojiSmall),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  list.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.cardTitle,
                ),
                const SizedBox(height: 4),
                Text(
                  content.format('lists.placeCount', {
                    'count': content.number(list.placeIds.length),
                  }),
                  style: AppTypography.supporting.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded),
        ],
      ),
    );
  }
}

/// One list's places, with rename/delete and per-place removal.
class PlaceListScreen extends ConsumerWidget {
  const PlaceListScreen({required this.listId, super.key});

  final String listId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final content = ref.watch(appContentProvider).valueOrFallback;
    final list = ref
        .watch(placeListsProvider)
        .value
        ?.where((item) => item.id == listId)
        .firstOrNull;
    if (list == null) {
      return Scaffold(
        appBar: AppBar(),
        body: EmptyState(
          icon: Icons.bookmarks_outlined,
          title: content.text('lists.empty'),
          message: content.text('lists.emptyMessage'),
        ),
      );
    }
    final byId = {
      for (final place in ref.watch(allPlacesProvider).value ?? <Place>[])
        place.id: place,
    };
    final places = list.placeIds
        .map((id) => byId[id])
        .whereType<Place>()
        .toList(growable: false);
    return Scaffold(
      appBar: AppBar(
        title: Text('${list.emoji}  ${list.name}'),
        actions: [
          IconButton(
            tooltip: content.text('lists.edit'),
            onPressed: () => _edit(context, ref, content, list),
            icon: const Icon(Icons.edit_outlined),
          ),
          IconButton(
            tooltip: content.text('lists.delete'),
            onPressed: () => _delete(context, ref, content, list),
            icon: const Icon(Icons.delete_outline_rounded),
          ),
        ],
      ),
      body: places.isEmpty
          ? EmptyState(
              icon: Icons.bookmark_add_outlined,
              title: content.text('lists.emptyList'),
              message: content.text('lists.emptyListMessage'),
            )
          : GridView.builder(
              padding: EdgeInsets.fromLTRB(
                18,
                8,
                18,
                24 + MediaQuery.viewPaddingOf(context).bottom,
              ),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                childAspectRatio: .76,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
              ),
              itemCount: places.length,
              itemBuilder: (context, index) => CollectionPlaceCard(
                place: places[index],
                onRemove: () =>
                    _removePlace(context, ref, content, list, places[index]),
              ),
            ),
    );
  }

  Future<void> _edit(
    BuildContext context,
    WidgetRef ref,
    AppContent content,
    PlaceList list,
  ) async {
    final draft =
        await showPlaceListEditor(context, content: content, initial: list);
    if (draft == null || !context.mounted) return;
    try {
      await ref
          .read(placeListsProvider.notifier)
          .rename(list.id, draft.name, draft.emoji);
    } catch (error) {
      if (!context.mounted) return;
      showAppNotice(
        context,
        localizedError(error, content),
        tone: AppNoticeTone.error,
      );
    }
  }

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    AppContent content,
    PlaceList list,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(content.text('lists.deleteConfirmTitle')),
        content: Text(
          content.format('lists.deleteConfirm', {'name': list.name}),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(content.text('common.cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(content.text('lists.delete')),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final navigator = Navigator.of(context);
    try {
      await ref.read(placeListsProvider.notifier).delete(list.id);
      if (!context.mounted) return;
      showAppNotice(
        context,
        content.format('lists.deleted', {'name': list.name}),
      );
      navigator.pop();
    } catch (error) {
      if (!context.mounted) return;
      showAppNotice(
        context,
        localizedError(error, content),
        tone: AppNoticeTone.error,
      );
    }
  }

  Future<void> _removePlace(
    BuildContext context,
    WidgetRef ref,
    AppContent content,
    PlaceList list,
    Place place,
  ) async {
    try {
      await ref
          .read(placeListsProvider.notifier)
          .setPlace(list.id, place.id, value: false);
      if (!context.mounted) return;
      showAppNotice(
        context,
        content
            .format('lists.removed', {'name': place.name, 'list': list.name}),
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
