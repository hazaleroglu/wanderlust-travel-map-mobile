import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wanderlust_mobile/app/theme/app_theme.dart';
import 'package:wanderlust_mobile/app/widgets/app_notice.dart';

void main() {
  Future<BuildContext> pumpHost(WidgetTester tester) async {
    late BuildContext captured;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: Scaffold(
          body: Builder(
            builder: (context) {
              captured = context;
              return const SizedBox.expand();
            },
          ),
        ),
      ),
    );
    return captured;
  }

  testWidgets('shows the notice at the top and hides it after its duration', (
    tester,
  ) async {
    final context = await pumpHost(tester);
    showAppNotice(context, 'Saved', tone: AppNoticeTone.success);
    await tester.pumpAndSettle();

    final notice = find.text('Saved');
    expect(notice, findsOneWidget);
    expect(find.byIcon(Icons.check_rounded), findsOneWidget);
    expect(tester.getTopLeft(notice).dy, lessThan(200));

    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
    expect(notice, findsNothing);
  });

  testWidgets('replaces the current notice and runs its action', (
    tester,
  ) async {
    final context = await pumpHost(tester);
    var retried = false;
    showAppNotice(context, 'First');
    await tester.pumpAndSettle();
    showAppNotice(
      context,
      'Location is off',
      tone: AppNoticeTone.warning,
      actionLabel: 'Settings',
      onAction: () => retried = true,
    );
    await tester.pumpAndSettle();

    expect(find.text('First'), findsNothing);
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(retried, isTrue);
    expect(find.text('Location is off'), findsNothing);
  });

  testWidgets('dismisses on tap', (tester) async {
    final context = await pumpHost(tester);
    showAppNotice(
      context,
      'Could not open the link',
      tone: AppNoticeTone.error,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Could not open the link'));
    await tester.pumpAndSettle();
    expect(find.text('Could not open the link'), findsNothing);
  });
}
