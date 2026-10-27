import 'dart:async';
import 'dart:convert';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wanderlust_mobile/app/theme/app_theme.dart';
import 'package:wanderlust_mobile/app/widgets/app_notice.dart';
import 'package:wanderlust_mobile/core/network/network_providers.dart';
import 'package:wanderlust_mobile/features/achievements/application/store_review_prompter.dart';
import 'package:wanderlust_mobile/features/achievements/domain/achievement.dart';
import 'package:wanderlust_mobile/features/achievements/presentation/achievement_celebration_screen.dart';
import 'package:wanderlust_mobile/features/auth/presentation/auth_controller.dart';
import 'package:wanderlust_mobile/features/collection/presentation/collection_screen.dart';
import 'package:wanderlust_mobile/features/content/presentation/content_controller.dart';
import 'package:wanderlust_mobile/features/map/presentation/map_screen.dart';
import 'package:wanderlust_mobile/features/missions/domain/missions.dart';
import 'package:wanderlust_mobile/features/missions/presentation/missions_controller.dart';
import 'package:wanderlust_mobile/features/places/presentation/places_controller.dart';
import 'package:wanderlust_mobile/features/profile/application/passport_stamps.dart';
import 'package:wanderlust_mobile/features/profile/presentation/passport_stamps_screen.dart';
import 'package:wanderlust_mobile/features/profile/presentation/profile_screen.dart';
import 'package:wanderlust_mobile/features/routes/presentation/routes_screen.dart';
import 'package:wanderlust_mobile/features/routes/presentation/trip_plan_controller.dart';
import 'package:wanderlust_mobile/features/runtime_config/presentation/runtime_config_controller.dart';

class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key});

  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> {
  var _index = 0;
  var _achievementReady = false;
  var _stampsReady = false;
  var _checkingAchievements = false;
  String? _achievementSignature;
  var _checkingStamps = false;
  String? _missionSignature;
  String? _stampSignature;
  ({List<PassportStamp> stamps, String userId})? _pendingStamps;

  @override
  Widget build(BuildContext context) {
    ref.watch(runtimeConfigProvider);
    final content = ref.watch(appContentProvider).valueOrFallback;
    final places = ref.watch(allPlacesProvider).value;
    final plan = ref.watch(tripPlanProvider).value;
    final user = ref.watch(authControllerProvider).value;
    // Before the user's visits are synced every earned badge and stamp would
    // look new, so nothing is compared until then.
    final sync = ref.watch(placesSyncProvider);
    final synced = sync.hasValue && !sync.isLoading;
    if (synced && places != null && plan != null && user != null) {
      final plannedCount = plan.fold<int>(
        0,
        (total, day) => total + day.placeIds.length,
      );
      final achievements = evaluateAchievements(places, plannedCount);
      final signature = achievements
          .where((achievement) => achievement.unlocked)
          .map((achievement) => achievement.id.name)
          .join('|');
      if (signature != _achievementSignature) {
        _achievementSignature = signature;
        WidgetsBinding.instance.addPostFrameCallback(
          (_) => _checkAchievements(achievements, user.id, user.displayName),
        );
      }
    }
    // The catalog must be loaded, or every existing stamp would look new.
    if (synced && places != null && places.isNotEmpty && user != null) {
      final stamps = earnedStamps(places, locale: content.locale);
      final signature = stamps.map((stamp) => stamp.key).join('|');
      if (signature != _stampSignature) {
        _stampSignature = signature;
        WidgetsBinding.instance.addPostFrameCallback(
          (_) => _checkStamps(stamps, user.id),
        );
      }
    }
    final missions = ref.watch(missionsProvider).value;
    if (missions != null && user != null) {
      final signature = (missions.completedIds.toList()..sort()).join('|');
      if (signature != _missionSignature) {
        _missionSignature = signature;
        WidgetsBinding.instance.addPostFrameCallback(
          (_) => _announceMissions(missions, user.id),
        );
      }
    }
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

  Future<void> _checkAchievements(
    List<Achievement> achievements,
    String userId,
    String displayName,
  ) async {
    if (_checkingAchievements || !mounted) return;
    _checkingAchievements = true;
    try {
      final storage = ref.read(secureStorageProvider);
      final key = 'wanderlust_seen_achievements_$userId';
      final stored = await storage.read(key: key);
      final unlocked = achievements
          .where((achievement) => achievement.unlocked)
          .toList(growable: false);
      final seen = stored == null
          ? <String>{}
          : (jsonDecode(stored) as List<dynamic>).cast<String>().toSet();
      // Badges already earned when the app opens (on this or another device)
      // are only recorded; celebrations are for ones earned in this session.
      if (!_achievementReady) {
        await storage.write(
          key: key,
          value: jsonEncode(
            {...seen, ...unlocked.map((achievement) => achievement.id.name)}
                .toList(),
          ),
        );
        _achievementReady = true;
        return;
      }
      final newlyUnlocked = unlocked
          .where((achievement) => !seen.contains(achievement.id.name))
          .toList(growable: false);
      for (final achievement in newlyUnlocked) {
        seen.add(achievement.id.name);
        await storage.write(key: key, value: jsonEncode(seen.toList()));
        if (!mounted) return;
        final content = ref.read(appContentProvider).valueOrFallback;
        await Navigator.of(context).push<void>(
          MaterialPageRoute(
            fullscreenDialog: true,
            builder: (_) => AchievementCelebrationScreen(
              achievement: achievement,
              content: content,
              displayName: displayName,
              avatarFallback:
                  ref.read(authControllerProvider).value?.avatar ?? '🧭',
              avatarUrl: ref.read(apiClientProvider).absoluteUrl(
                    ref.read(authControllerProvider).value?.avatarUrl,
                  ),
            ),
          ),
        );
      }
      // Right after the user closes a fresh badge celebration is the happiest
      // moment to ask for a store rating; the prompter throttles repeats.
      if (newlyUnlocked.isNotEmpty && mounted) {
        await ref.read(storeReviewPrompterProvider).maybeRequestAfterBadge();
      }
    } on FormatException {
      // Corrupt local state is safely replaced on the next achievement update.
      _achievementReady = false;
    } finally {
      _checkingAchievements = false;
      // A stamp that arrived during a badge celebration shows after it.
      if (_pendingStamps case (:final stamps, :final userId)) {
        _pendingStamps = null;
        unawaited(_checkStamps(stamps, userId));
      }
    }
  }

  /// A notice for each mission or collection finished since the last check.
  /// The first run on a device only records what is already done.
  Future<void> _announceMissions(
    MissionsSnapshot missions,
    String userId,
  ) async {
    final storage = ref.read(secureStorageProvider);
    final key = 'wanderlust_done_missions_$userId';
    try {
      final stored = await storage.read(key: key);
      final done = missions.completedIds;
      final seen = stored == null
          ? null
          : (jsonDecode(stored) as List<dynamic>).cast<String>().toSet();
      await storage.write(
        key: key,
        value: jsonEncode({...?seen, ...done}.toList()),
      );
      if (seen == null || !mounted) return;
      final content = ref.read(appContentProvider).valueOrFallback;
      for (final collection in missions.collections) {
        if (collection.completed &&
            !seen.contains('collection:${collection.id}')) {
          showAppNotice(
            context,
            content.format(
              'missions.collectionCompletedNotice',
              {'collection': collection.title},
            ),
            tone: AppNoticeTone.success,
          );
          return;
        }
      }
      for (final mission in missions.monthly) {
        if (mission.completed && !seen.contains(mission.id)) {
          showAppNotice(
            context,
            content.format(
              'missions.completedNotice',
              {'mission': missionTitle(mission, content)},
            ),
            tone: AppNoticeTone.success,
          );
          return;
        }
      }
    } on FormatException {
      await storage.delete(key: key);
    }
  }

  /// Celebrates passport stamps earned during this session; the first check
  /// after opening the app only records what is already there.
  Future<void> _checkStamps(List<PassportStamp> stamps, String userId) async {
    if (!mounted) return;
    if (_checkingAchievements || _checkingStamps) {
      _pendingStamps = (stamps: stamps, userId: userId);
      return;
    }
    _checkingStamps = true;
    try {
      final storage = ref.read(secureStorageProvider);
      final key = 'wanderlust_seen_stamps_$userId';
      final stored = await storage.read(key: key);
      final keys = stamps.map((stamp) => stamp.key).toSet();
      final seen = stored == null
          ? null
          : (jsonDecode(stored) as List<dynamic>).cast<String>().toSet();
      await storage.write(
        key: key,
        value: jsonEncode({...?seen, ...keys}.toList()),
      );
      if (seen == null || !_stampsReady) {
        _stampsReady = true;
        return;
      }
      final fresh = stamps
          .where((stamp) => !seen.contains(stamp.key))
          .toList(growable: false);
      // A big catch-up (e.g. after a long time offline) shows the latest few.
      for (final (index, stamp) in fresh.take(3).indexed) {
        if (!mounted) return;
        await showStampCelebration(
          context,
          stamp: stamp,
          stampNumber: keys.length - fresh.length + index + 1,
          content: ref.read(appContentProvider).valueOrFallback,
        );
      }
    } on FormatException {
      await ref
          .read(secureStorageProvider)
          .delete(key: 'wanderlust_seen_stamps_$userId');
    } finally {
      _checkingStamps = false;
    }
  }
}
