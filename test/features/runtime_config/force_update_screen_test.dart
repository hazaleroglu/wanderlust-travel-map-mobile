import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wanderlust_mobile/features/content/domain/app_content.dart';
import 'package:wanderlust_mobile/features/content/presentation/content_controller.dart';
import 'package:wanderlust_mobile/features/runtime_config/presentation/force_update_screen.dart';

void main() {
  testWidgets('offers the store link when one is configured', (tester) async {
    await _pump(tester, storeUrl: 'https://apps.apple.com/app/id1');

    expect(find.text('Güncelleme gerekiyor'), findsOneWidget);
    expect(find.text('Uygulamayı güncelle'), findsOneWidget);
  });

  testWidgets('explains where to update when no store link exists yet',
      (tester) async {
    await _pump(tester, storeUrl: null);

    expect(find.text('Uygulamayı güncelle'), findsNothing);
    expect(
      find.text("Yeni sürümü App Store'dan yükleyebilirsin."),
      findsOneWidget,
    );
  });

  testWidgets('cannot be dismissed with the back gesture', (tester) async {
    await _pump(tester, storeUrl: null);

    final popScope = tester.widget<PopScope<Object?>>(find.byType(PopScope));
    expect(popScope.canPop, isFalse);
  });
}

Future<void> _pump(WidgetTester tester, {required String? storeUrl}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        appContentProvider.overrideWith(_FallbackContentController.new),
      ],
      child: MaterialApp(home: ForceUpdateScreen(storeUrl: storeUrl)),
    ),
  );
  await tester.pumpAndSettle();
}

class _FallbackContentController extends AppContentController {
  @override
  Future<AppContent> build() async => AppContent.fallback;
}
