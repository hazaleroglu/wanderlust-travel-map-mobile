import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wanderlust_mobile/app/theme/app_theme.dart';
import 'package:wanderlust_mobile/features/content/domain/app_content.dart';
import 'package:wanderlust_mobile/features/lists/presentation/place_list_editor_dialog.dart';
import 'package:wanderlust_mobile/features/lists/presentation/place_lists_controller.dart';

void main() {
  test('parses a list from the API and falls back to the default emoji', () {
    final list = PlaceList.fromJson({
      'id': 'list-1',
      'name': 'Ege yaz tatili',
      'placeIds': ['a', 'b'],
    });

    expect(list.name, 'Ege yaz tatili');
    expect(list.emoji, PlaceList.defaultEmoji);
    expect(list.placeIds, ['a', 'b']);
  });

  testWidgets('editor returns the trimmed name and chosen icon', (
    tester,
  ) async {
    PlaceListDraft? draft;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async => draft = await showPlaceListEditor(
                context,
                content: AppContent.fallback,
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('Yeni liste oluştur'), findsOneWidget);

    final save = find.widgetWithText(FilledButton, 'Kaydet');
    expect(tester.widget<FilledButton>(save).onPressed, isNull);

    await tester.enterText(find.byType(TextField), '  Kış rotaları ');
    await tester.tap(find.text('❄️'));
    await tester.pump();
    await tester.tap(save);
    await tester.pumpAndSettle();

    expect(draft, (name: 'Kış rotaları', emoji: '❄️'));
  });
}
