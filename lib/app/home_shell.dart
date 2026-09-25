import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wanderlust_mobile/app/theme/app_theme.dart';
import 'package:wanderlust_mobile/features/collection/presentation/collection_screen.dart';
import 'package:wanderlust_mobile/features/content/presentation/content_controller.dart';
import 'package:wanderlust_mobile/features/map/presentation/map_screen.dart';
import 'package:wanderlust_mobile/features/profile/presentation/profile_screen.dart';
import 'package:wanderlust_mobile/features/routes/presentation/routes_screen.dart';

class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key});

  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> {
  var _index = 0;

  @override
  Widget build(BuildContext context) {
    final content = ref.watch(appContentProvider).valueOrFallback;
    final pages = [
      MapScreen(onOpenProfile: () => setState(() => _index = 3)),
      const RoutesScreen(),
      const CollectionScreen(),
      const ProfileScreen(),
    ];
    return Scaffold(
      extendBody: true,
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: NavigationBar(
            height: 76,
            backgroundColor: Theme.of(context)
                .navigationBarTheme
                .backgroundColor
                ?.withValues(alpha: .94),
            indicatorColor: Theme.of(context).navigationBarTheme.indicatorColor,
            selectedIndex: _index,
            onDestinationSelected: (value) => setState(() => _index = value),
            destinations: [
              NavigationDestination(
                icon: const Icon(Icons.explore_outlined),
                selectedIcon: const Icon(
                  Icons.explore,
                  color: AppColors.cyan,
                ),
                label: content.text('navigation.explore'),
              ),
              NavigationDestination(
                icon: const Icon(Icons.map_outlined),
                selectedIcon: const Icon(Icons.map, color: AppColors.cyan),
                label: content.text('navigation.routes'),
              ),
              NavigationDestination(
                icon: const Icon(Icons.favorite_outline),
                selectedIcon: const Icon(
                  Icons.favorite,
                  color: AppColors.cyan,
                ),
                label: content.text('navigation.collection'),
              ),
              NavigationDestination(
                icon: const Icon(Icons.person_outline),
                selectedIcon: const Icon(Icons.person, color: AppColors.cyan),
                label: content.text('navigation.profile'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
