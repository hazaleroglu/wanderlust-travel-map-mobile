import 'package:flutter/material.dart';
import 'package:wanderlust_mobile/app/theme/app_theme.dart';
import 'package:wanderlust_mobile/features/content/domain/app_content.dart';
import 'package:wanderlust_mobile/features/lists/presentation/place_lists_controller.dart';

const placeListEmojis = [
  '📍',
  '🏖️',
  '❄️',
  '🏔️',
  '🏛️',
  '🌿',
  '🏙️',
  '🍽️',
  '🚗',
  '✈️',
  '❤️',
  '⭐',
];

typedef PlaceListDraft = ({String name, String emoji});

/// Asks for a list name and icon; pass [initial] to edit an existing list.
Future<PlaceListDraft?> showPlaceListEditor(
  BuildContext context, {
  required AppContent content,
  PlaceList? initial,
}) =>
    showDialog<PlaceListDraft>(
      context: context,
      builder: (_) => _PlaceListEditor(content: content, initial: initial),
    );

class _PlaceListEditor extends StatefulWidget {
  const _PlaceListEditor({required this.content, this.initial});

  final AppContent content;
  final PlaceList? initial;

  @override
  State<_PlaceListEditor> createState() => _PlaceListEditorState();
}

class _PlaceListEditorState extends State<_PlaceListEditor> {
  late final _name = TextEditingController(text: widget.initial?.name);
  late var _emoji = widget.initial?.emoji ?? PlaceList.defaultEmoji;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _name.text.trim();
    if (name.isEmpty) return;
    Navigator.pop(context, (name: name, emoji: _emoji));
  }

  @override
  Widget build(BuildContext context) {
    final content = widget.content;
    final colors = Theme.of(context).colorScheme;
    return AlertDialog(
      title: Text(
        content.text(
          widget.initial == null ? 'lists.createTitle' : 'lists.editTitle',
        ),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _name,
            autofocus: true,
            maxLength: 60,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              labelText: content.text('lists.nameLabel'),
              hintText: content.text('lists.namePlaceholder'),
            ),
            onChanged: (_) => setState(() {}),
            onSubmitted: (_) => _submit(),
          ),
          const SizedBox(height: 8),
          Text(
            content.text('lists.emojiLabel'),
            style: AppTypography.label.copyWith(color: colors.onSurfaceVariant),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final emoji in placeListEmojis)
                ChoiceChip(
                  label: Text(emoji, style: AppTypography.emojiSmall),
                  selected: emoji == _emoji,
                  showCheckmark: false,
                  selectedColor: AppColors.cyan.withValues(alpha: .24),
                  onSelected: (_) => setState(() => _emoji = emoji),
                ),
            ],
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(content.text('common.cancel')),
        ),
        FilledButton(
          onPressed: _name.text.trim().isEmpty ? null : _submit,
          child: Text(content.text('lists.save')),
        ),
      ],
    );
  }
}
