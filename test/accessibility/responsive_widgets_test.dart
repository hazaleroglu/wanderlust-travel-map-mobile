import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wanderlust_mobile/app/theme/app_theme.dart';
import 'package:wanderlust_mobile/app/widgets/app_widgets.dart';

void main() {
  testWidgets('empty state remains readable on a small screen with large text',
      (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: const TextScaler.linear(2)),
          child: child!,
        ),
        home: const Scaffold(
          body: EmptyState(
            icon: Icons.map_outlined,
            title: 'Bu bölgede rota bulunamadı',
            message: 'Başka bir başlangıç noktası seçmeyi deneyin.',
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.text('Bu bölgede rota bulunamadı'), findsOneWidget);
    expect(
      find.text('Başka bir başlangıç noktası seçmeyi deneyin.'),
      findsOneWidget,
    );
  });
}
