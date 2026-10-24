import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wanderlust_mobile/app/home_shell.dart';
import 'package:wanderlust_mobile/app/theme/app_theme.dart';
import 'package:wanderlust_mobile/app/widgets/app_widgets.dart';
import 'package:wanderlust_mobile/features/auth/presentation/auth_controller.dart';
import 'package:wanderlust_mobile/features/auth/presentation/auth_screen.dart';
import 'package:wanderlust_mobile/features/onboarding/presentation/onboarding_controller.dart';
import 'package:wanderlust_mobile/features/onboarding/presentation/onboarding_screen.dart';
import 'package:wanderlust_mobile/features/routes/presentation/shared_trip_plan.dart';
import 'package:wanderlust_mobile/features/runtime_config/presentation/app_update_controller.dart';
import 'package:wanderlust_mobile/features/runtime_config/presentation/force_update_screen.dart';
import 'package:wanderlust_mobile/features/runtime_config/presentation/runtime_config_controller.dart';
import 'package:wanderlust_mobile/features/settings/presentation/app_settings_controller.dart';

class WanderlustApp extends ConsumerStatefulWidget {
  const WanderlustApp({super.key});

  @override
  ConsumerState<WanderlustApp> createState() => _WanderlustAppState();
}

class _WanderlustAppState extends ConsumerState<WanderlustApp> {
  var _openRegister = false;
  late final AppLifecycleListener _lifecycle;
  final _navigatorKey = GlobalKey<NavigatorState>();
  StreamSubscription<Uri>? _incomingLinks;
  ({String slug, DateTime at})? _lastOpenedLink;

  @override
  void initState() {
    super.initState();
    // Shared plan links (wanderlust://plan/<slug>) open a read-only plan view,
    // whether they cold-start the app or arrive while it is running.
    try {
      _incomingLinks = AppLinks().uriLinkStream.listen(
            _openIncomingLink,
            onError: (Object _) {},
          );
    } on Object {
      // Platforms without the link plugin (tests, desktop) simply ignore links.
    }
    // A minimum version raised while the app sat in the background must
    // apply as soon as the user returns to it.
    _lifecycle = AppLifecycleListener(
      onResume: () => ref.read(runtimeConfigProvider.notifier).refresh(),
    );
  }

  void _openIncomingLink(Uri uri) {
    final slug = sharedPlanSlugFromUri(uri);
    if (slug == null) return;
    // The platform can deliver the same link twice (initial link + stream).
    final now = DateTime.now();
    final last = _lastOpenedLink;
    if (last != null &&
        last.slug == slug &&
        now.difference(last.at) < const Duration(seconds: 3)) {
      return;
    }
    _lastOpenedLink = (slug: slug, at: now);
    void open() => _navigatorKey.currentState?.push(
          MaterialPageRoute<void>(
            builder: (_) => SharedTripPlanScreen(slug: slug),
          ),
        );
    if (_navigatorKey.currentState != null) {
      open();
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) => open());
    }
  }

  @override
  void dispose() {
    _incomingLinks?.cancel();
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authControllerProvider);
    final onboarding = ref.watch(onboardingControllerProvider);
    final settings =
        ref.watch(appSettingsProvider).value ?? const AppSettings();
    final requiredUpdate = ref.watch(requiredUpdateProvider);
    return MaterialApp(
      navigatorKey: _navigatorKey,
      title: 'Wanderlust: Travel Guide',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: settings.themeMode,
      locale: settings.locale,
      supportedLocales: const [Locale('tr'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: requiredUpdate != null
          ? ForceUpdateScreen(storeUrl: requiredUpdate.storeUrl)
          : auth.when(
              loading: () => const _SplashScreen(),
              error: (_, __) => AuthScreen(initialRegister: _openRegister),
              data: (user) {
                if (user != null) return const HomeShell();
                return onboarding.when(
                  loading: () => const _SplashScreen(),
                  error: (_, __) => AuthScreen(initialRegister: _openRegister),
                  data: (completed) => completed
                      ? AuthScreen(initialRegister: _openRegister)
                      : OnboardingScreen(
                          onCreateAccount: () =>
                              _finishOnboarding(register: true),
                          onLogin: () => _finishOnboarding(register: false),
                        ),
                );
              },
            ),
    );
  }

  Future<void> _finishOnboarding({required bool register}) async {
    setState(() => _openRegister = register);
    await ref.read(onboardingControllerProvider.notifier).complete();
  }
}

class _SplashScreen extends StatelessWidget {
  const _SplashScreen();

  @override
  Widget build(BuildContext context) => const Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              WanderlustMark(size: 64),
              SizedBox(height: 18),
              CircularProgressIndicator(),
            ],
          ),
        ),
      );
}
