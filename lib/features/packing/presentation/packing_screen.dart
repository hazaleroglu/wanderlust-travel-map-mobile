import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wanderlust_mobile/app/theme/app_theme.dart';
import 'package:wanderlust_mobile/app/widgets/app_widgets.dart';
import 'package:wanderlust_mobile/core/network/api_error_localizer.dart';
import 'package:wanderlust_mobile/features/content/domain/app_content.dart';
import 'package:wanderlust_mobile/features/content/presentation/content_controller.dart';
import 'package:wanderlust_mobile/features/packing/presentation/packing_controller.dart';
import 'package:wanderlust_mobile/features/places/presentation/place_category_ui.dart';

class PackingChecklistScreen extends ConsumerWidget {
  const PackingChecklistScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final content = ref.watch(appContentProvider).valueOrFallback;
    final checklist = ref.watch(packingChecklistProvider);
    final categories = ref.watch(packingTripCategoriesProvider);
    return Scaffold(
      appBar: AppBar(title: Text(content.text('packing.title'))),
      body: checklist.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(
          child: EmptyState(
            icon: Icons.luggage_outlined,
            title: content.text('packing.loadError'),
            message: localizedError(error, content),
          ),
        ),
        data: (items) {
          final completed = items.where((item) => item.completed).length;
          final progress = items.isEmpty ? 0.0 : completed / items.length;
          return ListView(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 36),
            children: [
              Text(
                content.text('packing.subtitle'),
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 16),
              AppCard(
                color: AppColors.cyan.withValues(alpha: .08),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      content.text('packing.routeCategories'),
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: categories
                          .map(
                            (category) => Chip(
                              label: Text(
                                '${category.emoji} ${category.label(content)}',
                              ),
                            ),
                          )
                          .toList(),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      content.text('packing.progress'),
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                  Text(
                    content.format('packing.progressValue', {
                      'percent': (progress * 100).round(),
                      'done': completed,
                      'total': items.length,
                    }),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              LinearProgressIndicator(
                value: progress,
                minHeight: 9,
                borderRadius: BorderRadius.circular(9),
              ),
              const SizedBox(height: 18),
              FilledButton.icon(
                onPressed: () => _add(context, ref, content),
                icon: const Icon(Icons.add_rounded),
                label: Text(content.text('packing.addItem')),
              ),
              const SizedBox(height: 12),
              for (final item in items)
                Padding(
                  padding: const EdgeInsets.only(bottom: 9),
                  child: AppCard(
                    onTap: () => ref
                        .read(packingChecklistProvider.notifier)
                        .toggle(item.id),
                    color:
                        Theme.of(context).colorScheme.surfaceContainerHighest,
                    child: Row(
                      children: [
                        Icon(
                          item.completed
                              ? Icons.check_circle_rounded
                              : Icons.radio_button_unchecked_rounded,
                          color:
                              item.completed ? AppColors.green : AppColors.cyan,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _itemName(item, content),
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  decoration: item.completed
                                      ? TextDecoration.lineThrough
                                      : null,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                _itemTag(item, content),
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (item.isCustom)
                          IconButton(
                            onPressed: () => ref
                                .read(packingChecklistProvider.notifier)
                                .remove(item.id),
                            icon: const Icon(Icons.delete_outline_rounded),
                          ),
                      ],
                    ),
                  ),
                ),
              Row(
                children: [
                  Expanded(
                    child: TextButton.icon(
                      onPressed: () =>
                          ref.read(packingChecklistProvider.notifier).reset(),
                      icon: const Icon(Icons.refresh_rounded),
                      label: Text(content.text('packing.reset')),
                    ),
                  ),
                  Expanded(
                    child: TextButton.icon(
                      onPressed: completed == 0
                          ? null
                          : () => ref
                              .read(packingChecklistProvider.notifier)
                              .clearCompleted(),
                      icon: const Icon(Icons.cleaning_services_outlined),
                      label: Text(content.text('packing.clearCompleted')),
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _add(
    BuildContext context,
    WidgetRef ref,
    AppContent content,
  ) async {
    final controller = TextEditingController();
    final value = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(content.text('packing.addItem')),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLength: 160,
          decoration: InputDecoration(
            hintText: content.text('packing.addHint'),
          ),
          onSubmitted: (value) => Navigator.pop(context, value),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(content.text('common.cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: Text(content.text('packing.add')),
          ),
        ],
      ),
    );
    controller.dispose();
    if (value?.trim().isNotEmpty ?? false) {
      await ref.read(packingChecklistProvider.notifier).addCustom(value!);
    }
  }

  String _itemName(PackingItem item, AppContent content) {
    if (item.isCustom) return item.name;
    final key = 'packing.item.${item.id}';
    final localized = content.text(key);
    return localized == key ? item.name : localized;
  }

  String _itemTag(PackingItem item, AppContent content) {
    if (item.isCustom) return content.text('packing.tag.personal');
    final key = 'packing.tag.${item.id}';
    final localized = content.text(key);
    return localized == key ? item.tag : localized;
  }
}
