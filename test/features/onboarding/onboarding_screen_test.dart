import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wanderlust_mobile/features/content/domain/app_content.dart';
import 'package:wanderlust_mobile/features/content/presentation/content_controller.dart';
import 'package:wanderlust_mobile/features/onboarding/presentation/onboarding_screen.dart';

void main() {
  testWidgets('login action leaves onboarding immediately', (tester) async {
    var loginRequested = false;
    await _pumpOnboarding(
      tester,
      onLogin: () => loginRequested = true,
    );

    await tester.tap(find.text('Zaten hesabım var'));

    expect(loginRequested, isTrue);
  });

  testWidgets('final primary action requests account creation', (tester) async {
    var registrationRequested = false;
    await _pumpOnboarding(
      tester,
      onCreateAccount: () => registrationRequested = true,
    );

    await tester.tap(find.text('Devam et'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Devam et'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Keşfetmeye başla'));

    expect(registrationRequested, isTrue);
  });
}

Future<void> _pumpOnboarding(
  WidgetTester tester, {
  VoidCallback? onCreateAccount,
  VoidCallback? onLogin,
}) async {
  tester.view.physicalSize = const Size(430, 932);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        appContentProvider.overrideWith(_FallbackContentController.new),
      ],
      child: MaterialApp(
        home: OnboardingScreen(
          onCreateAccount: onCreateAccount ?? () {},
          onLogin: onLogin ?? () {},
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

class _FallbackContentController extends AppContentController {
  @override
  Future<AppContent> build() async => AppContent.fallback;
}
