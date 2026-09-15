import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:wanderlust_mobile/app/theme/app_theme.dart';
import 'package:wanderlust_mobile/features/collection/presentation/collection_screen.dart';
import 'package:wanderlust_mobile/features/map/presentation/map_screen.dart';
import 'package:wanderlust_mobile/features/profile/presentation/profile_screen.dart';
import 'package:wanderlust_mobile/features/routes/presentation/routes_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  var _index = 0;

  @override
  Widget build(BuildContext context) {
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
            backgroundColor: AppColors.surface.withValues(alpha: .94),
            indicatorColor: AppColors.cyan.withValues(alpha: .18),
            selectedIndex: _index,
            onDestinationSelected: (value) => setState(() => _index = value),
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.explore_outlined),
                selectedIcon: Icon(Icons.explore, color: AppColors.cyan),
                label: 'Keşfet',
              ),
              NavigationDestination(
                icon: Icon(Icons.map_outlined),
                selectedIcon: Icon(Icons.map, color: AppColors.cyan),
                label: 'Rotalar',
              ),
              NavigationDestination(
                icon: Icon(Icons.favorite_outline),
                selectedIcon: Icon(Icons.favorite, color: AppColors.cyan),
                label: 'Koleksiyonum',
              ),
              NavigationDestination(
                icon: Icon(Icons.person_outline),
                selectedIcon: Icon(Icons.person, color: AppColors.cyan),
                label: 'Profil',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
