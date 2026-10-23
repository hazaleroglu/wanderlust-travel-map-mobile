import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:wanderlust_mobile/app/theme/app_theme.dart';
import 'package:wanderlust_mobile/app/widgets/app_widgets.dart';
import 'package:wanderlust_mobile/core/network/api_error_localizer.dart';
import 'package:wanderlust_mobile/core/platform/apple_maps_support.dart';
import 'package:wanderlust_mobile/core/search/turkish_search.dart';
import 'package:wanderlust_mobile/features/content/domain/app_content.dart';
import 'package:wanderlust_mobile/features/content/presentation/content_controller.dart';
import 'package:wanderlust_mobile/features/packing/presentation/packing_controller.dart';
import 'package:wanderlust_mobile/features/packing/presentation/packing_screen.dart';
import 'package:wanderlust_mobile/features/places/domain/place.dart';
import 'package:wanderlust_mobile/features/places/presentation/place_category_ui.dart';
import 'package:wanderlust_mobile/features/places/presentation/place_details_sheet.dart';
import 'package:wanderlust_mobile/features/places/presentation/places_controller.dart';
import 'package:wanderlust_mobile/features/routes/application/day_navigation_uri.dart';
import 'package:wanderlust_mobile/features/routes/domain/smart_route.dart';
import 'package:wanderlust_mobile/features/routes/presentation/day_route_preview_screen.dart';
import 'package:wanderlust_mobile/features/routes/presentation/road_route_provider.dart';
import 'package:wanderlust_mobile/features/routes/presentation/route_start_map_picker.dart';
import 'package:wanderlust_mobile/features/routes/presentation/routes_controller.dart';
import 'package:wanderlust_mobile/features/routes/presentation/trip_plan_controller.dart';

class RoutesScreen extends ConsumerStatefulWidget {
  const RoutesScreen({super.key});

  @override
  ConsumerState<RoutesScreen> createState() => _RoutesScreenState();
}

class _RoutesScreenState extends ConsumerState<RoutesScreen> {
  @override
  void initState() {
    super.initState();
    Future<void>.microtask(_useGrantedCurrentLocation);
  }

  Future<void> _useGrantedCurrentLocation() async {
    if (!await Geolocator.isLocationServiceEnabled()) return;
    final permission = await Geolocator.checkPermission();
    if (permission != LocationPermission.always &&
        permission != LocationPermission.whileInUse) {
      return;
    }
    if (!mounted) return;
    final content = ref.read(appContentProvider).valueOrFallback;
    try {
      final cached = await Geolocator.getLastKnownPosition();
      if (cached != null && mounted) {
        _selectCurrentPosition(cached, content);
      }
      final current = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 12),
        ),
      );
      if (mounted) _selectCurrentPosition(current, content);
    } catch (_) {
      // İzinli cihazlarda geçici GPS hatası mevcut seçimi bozmamalı.
    }
  }

  void _selectCurrentPosition(Position position, AppContent content) {
    // A GPS fix that arrives late must not replace a start the user picked.
    final current = ref.read(routeStartProvider);
    if (current != null && !current.isCurrentLocation) return;
    ref.read(routeStartProvider.notifier).select(
          RouteStart(
            name: content.text('routes.currentLocationName'),
            latitude: position.latitude,
            longitude: position.longitude,
            isCurrentLocation: true,
          ),
        );
  }

  @override
  Widget build(BuildContext context) {
    final start = ref.watch(routeStartProvider);
    final routes = ref.watch(smartRoutesProvider);
    final tripPlan = ref.watch(tripPlanProvider);
    final allPlaces = ref.watch(allPlacesProvider).value ?? const <Place>[];
    final content = ref.watch(appContentProvider).valueOrFallback;
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 14, 18, 10),
                child: AppPageHeader(
                  title: content.text('routes.title'),
                  subtitle: content.text('routes.subtitle'),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color:
                        Theme.of(context).colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: TabBar(
                    dividerColor: Colors.transparent,
                    indicatorSize: TabBarIndicatorSize.tab,
                    indicator: BoxDecoration(
                      color: AppColors.cyan,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    labelColor: const Color(0xFF061525),
                    unselectedLabelColor:
                        Theme.of(context).colorScheme.onSurfaceVariant,
                    tabs: [
                      Tab(text: content.text('routes.tab.routes')),
                      Tab(text: content.text('routes.tab.plan')),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: TabBarView(
                  children: [
                    RefreshIndicator(
                      onRefresh: () async => ref.invalidate(allPlacesProvider),
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(18, 10, 18, 110),
                        children: [
                          _StartLocationCard(
                            start: start,
                            onCurrentLocation: () =>
                                _useCurrentLocation(context, ref),
                            onChoosePlace: () => _choosePlace(context, ref),
                            onChooseMap: () => _chooseFromMap(context, ref),
                            label: content.text('routes.start.label'),
                            currentLocationName:
                                content.text('routes.currentLocationName'),
                            currentLocationLabel:
                                content.text('routes.currentLocation'),
                            choosePlaceLabel:
                                content.text('routes.choosePlace'),
                            chooseMapLabel: content.text('routes.chooseMap'),
                            noLocationTitle:
                                content.text('routes.noStartTitle'),
                            noLocationMessage:
                                content.text('routes.noStartMessage'),
                          ),
                          const SizedBox(height: 16),
                          _SmartInfoBanner(
                            message: content.text('routes.smartInfo'),
                          ),
                          const SizedBox(height: 24),
                          Text(
                            content.text('routes.recommendations.title'),
                            style: AppTypography.sectionTitle,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            content.text('routes.recommendations.subtitle'),
                            style: AppTypography.body.copyWith(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 14),
                          routes.when(
                            loading: () => const Padding(
                              padding: EdgeInsets.all(40),
                              child: Center(child: CircularProgressIndicator()),
                            ),
                            error: (error, _) => EmptyState(
                              icon: Icons.route_outlined,
                              title: content.text('routes.loadError'),
                              message: localizedError(error, content),
                            ),
                            data: (items) => items.isEmpty
                                ? EmptyState(
                                    icon: Icons.route_outlined,
                                    title: content.text(
                                      start == null
                                          ? 'routes.noStartTitle'
                                          : 'routes.emptyTitle',
                                    ),
                                    message: content.text(
                                      start == null
                                          ? 'routes.noStartMessage'
                                          : 'routes.emptyMessage',
                                    ),
                                  )
                                : Column(
                                    children: items
                                        .map(
                                          (route) => Padding(
                                            padding: const EdgeInsets.only(
                                              bottom: 12,
                                            ),
                                            child: _SmartRouteCard(
                                              route: route,
                                              content: content,
                                              onTap: () =>
                                                  Navigator.of(context).push(
                                                MaterialPageRoute(
                                                  builder: (_) =>
                                                      SmartRouteDetailScreen(
                                                    route: route,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                        )
                                        .toList(growable: false),
                                  ),
                          ),
                        ],
                      ),
                    ),
                    _TripPlanTab(
                      plan: tripPlan,
                      places: allPlaces,
                      start: start,
                      content: content,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _useCurrentLocation(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final content = ref.read(appContentProvider).valueOrFallback;
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        throw Exception(content.text('routes.locationServicesDisabled'));
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        throw Exception(content.text('routes.permissionDenied'));
      }
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 12),
        ),
      );
      _selectCurrentPosition(position, content);
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
        ),
      );
    }
  }

  Future<void> _choosePlace(BuildContext context, WidgetRef ref) async {
    final places = ref.read(allPlacesProvider).value ?? const <Place>[];
    final selected = await showModalBottomSheet<Place>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      clipBehavior: Clip.antiAlias,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => _PlacePickerSheet(places: places),
    );
    if (selected == null) return;
    ref.read(routeStartProvider.notifier).select(
          RouteStart(
            name: selected.name,
            latitude: selected.latitude,
            longitude: selected.longitude,
          ),
        );
  }

  Future<void> _chooseFromMap(BuildContext context, WidgetRef ref) async {
    final selected = await Navigator.of(context).push<RouteStart>(
      MaterialPageRoute(
        builder: (_) => RouteStartMapPicker(
          initialStart: ref.read(routeStartProvider),
        ),
      ),
    );
    if (selected != null) {
      ref.read(routeStartProvider.notifier).select(selected);
    }
  }
}

class _TripPlanTab extends ConsumerWidget {
  const _TripPlanTab({
    required this.plan,
    required this.places,
    required this.start,
    required this.content,
  });

  final AsyncValue<List<TripPlanDay>> plan;
  final List<Place> places;
  final RouteStart? start;
  final AppContent content;

  @override
  Widget build(BuildContext context, WidgetRef ref) => plan.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => ListView(
          padding: const EdgeInsets.fromLTRB(18, 20, 18, 110),
          children: [
            EmptyState(
              icon: Icons.error_outline_rounded,
              title: content.text('routes.loadError'),
              message: localizedError(error, content),
            ),
          ],
        ),
        data: (days) {
          if (days.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }
          final requestedId = ref.watch(selectedTripDayProvider);
          final matches = days.where((item) => item.id == requestedId);
          final day = matches.isEmpty ? days.first : matches.first;
          final byId = {for (final place in places) place.id: place};
          final planned =
              day.placeIds.map((id) => byId[id]).whereType<Place>().toList();
          return ListView(
            padding: const EdgeInsets.fromLTRB(18, 10, 18, 110),
            children: [
              _PackingEntryCard(content: content),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          content.text('routes.myPlan.title'),
                          style: AppTypography.screenTitle,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          content.text('routes.myPlan.subtitle'),
                          style: AppTypography.body.copyWith(
                            color:
                                Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton.filled(
                    tooltip: content.text('routes.myPlan.addDay'),
                    onPressed: () => _addDay(context, ref, days),
                    icon: const Icon(Icons.add_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              SizedBox(
                height: 44,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: days.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final item = days[index];
                    final selected = item.id == day.id;
                    return ChoiceChip(
                      selected: selected,
                      onSelected: (_) => ref
                          .read(selectedTripDayProvider.notifier)
                          .select(item.id),
                      avatar: Icon(
                        Icons.calendar_today_rounded,
                        size: 15,
                        color: selected ? AppColors.background : AppColors.cyan,
                      ),
                      label: Text(
                        '${_dayLabel(context, item)} · ${item.placeIds.length}',
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () => _changeDate(context, ref, days, day),
                icon: const Icon(Icons.edit_calendar_rounded),
                label: Text(
                  day.plannedDate == null
                      ? content.text('routes.myPlan.selectDate')
                      : content.format(
                          'routes.myPlan.plannedFor',
                          {'date': _formatDate(context, day.plannedDate!)},
                        ),
                ),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () => _addPlace(context, ref, day),
                icon: const Icon(Icons.add_location_alt_outlined),
                label: Text(content.text('routes.myPlan.addPlace')),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: planned.isEmpty
                          ? null
                          : () => _openDayRoutePreview(context, day, planned),
                      icon: const Icon(Icons.navigation_rounded),
                      label: Text(content.text('routes.myPlan.navigateDay')),
                    ),
                  ),
                  if (days.length > 1) ...[
                    const SizedBox(width: 10),
                    IconButton.outlined(
                      tooltip: content.text('routes.myPlan.deleteDay'),
                      onPressed: () =>
                          ref.read(tripPlanProvider.notifier).removeDay(day.id),
                      icon: const Icon(Icons.delete_outline_rounded),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 18),
              if (planned.isEmpty)
                AppCard(
                  child: Text(
                    content.text('routes.myPlan.emptyDay'),
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                )
              else
                ReorderableListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  buildDefaultDragHandles: false,
                  itemCount: planned.length,
                  onReorderItem: (oldIndex, newIndex) => ref
                      .read(tripPlanProvider.notifier)
                      .reorder(day.id, oldIndex, newIndex),
                  itemBuilder: (context, index) {
                    final place = planned[index];
                    return _TripPlanTile(
                      key: ValueKey(place.id),
                      index: index,
                      place: place,
                      removeLabel: content.text('routes.myPlan.remove'),
                      moveLabel: content.text('routes.myPlan.moveToDay'),
                      content: content,
                      otherDays: days
                          .where((item) => item.id != day.id)
                          .toList(growable: false),
                      onTap: () => showPlaceDetailsSheet(context, place),
                      onRemove: () => ref
                          .read(tripPlanProvider.notifier)
                          .remove(day.id, place.id),
                      onMove: (targetId) => ref
                          .read(tripPlanProvider.notifier)
                          .add(place.id, dayId: targetId),
                    );
                  },
                ),
            ],
          );
        },
      );

  String _dayLabel(BuildContext context, TripPlanDay day) =>
      day.plannedDate == null
          ? content.text('routes.myPlan.dateNotSet')
          : _formatDate(context, day.plannedDate!);

  String _formatDate(BuildContext context, DateTime date) =>
      MaterialLocalizations.of(context).formatMediumDate(date);

  Future<void> _addDay(
    BuildContext context,
    WidgetRef ref,
    List<TripPlanDay> days,
  ) async {
    final latestDate = days
        .map((day) => day.plannedDate)
        .whereType<DateTime>()
        .fold<DateTime?>(
          null,
          (latest, date) =>
              latest == null || date.isAfter(latest) ? date : latest,
        );
    final initialDate =
        latestDate?.add(const Duration(days: 1)) ?? DateTime.now();
    final selected = await _pickAvailableDate(
      context,
      days: days,
      initialDate: initialDate,
    );
    if (selected == null || !context.mounted) return;
    try {
      await ref.read(tripPlanProvider.notifier).addDay(selected);
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(localizedError(error, content))),
      );
    }
  }

  Future<void> _changeDate(
    BuildContext context,
    WidgetRef ref,
    List<TripPlanDay> days,
    TripPlanDay day,
  ) async {
    final selected = await _pickAvailableDate(
      context,
      days: days,
      initialDate: day.plannedDate ?? DateTime.now(),
      excludedDayId: day.id,
    );
    if (selected == null || !context.mounted) return;
    try {
      await ref.read(tripPlanProvider.notifier).updateDate(day.id, selected);
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(localizedError(error, content))),
      );
    }
  }

  Future<DateTime?> _pickAvailableDate(
    BuildContext context, {
    required List<TripPlanDay> days,
    required DateTime initialDate,
    String? excludedDayId,
  }) async {
    final now = DateTime.now();
    final firstDate = DateTime(now.year - 10);
    final lastDate = DateTime(now.year + 20, 12, 31);
    final safeInitialDate = initialDate.isBefore(firstDate)
        ? firstDate
        : initialDate.isAfter(lastDate)
            ? lastDate
            : initialDate;
    final selected = await showDatePicker(
      context: context,
      initialDate: safeInitialDate,
      firstDate: firstDate,
      lastDate: lastDate,
      helpText: content.text('routes.myPlan.selectDate'),
    );
    if (selected == null || !context.mounted) return null;
    final isUsed = days.any(
      (day) =>
          day.id != excludedDayId &&
          day.plannedDate != null &&
          DateUtils.isSameDay(day.plannedDate, selected),
    );
    if (!isUsed) return selected;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(content.text('routes.myPlan.dateAlreadyUsed'))),
    );
    return null;
  }

  Future<void> _addPlace(
    BuildContext context,
    WidgetRef ref,
    TripPlanDay day,
  ) async {
    final available = places
        .where((place) => !day.placeIds.contains(place.id))
        .toList(growable: false);
    final selected = await showModalBottomSheet<Place>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      clipBehavior: Clip.antiAlias,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => _PlacePickerSheet(places: available),
    );
    if (selected != null) {
      await ref.read(tripPlanProvider.notifier).add(selected.id, dayId: day.id);
    }
  }

  Future<void> _openDayRoutePreview(
    BuildContext context,
    TripPlanDay day,
    List<Place> stops,
  ) =>
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => DayRoutePreviewScreen(
            title: _dayLabel(context, day),
            start: start,
            stops: stops,
          ),
        ),
      );
}

class _PackingEntryCard extends ConsumerWidget {
  const _PackingEntryCard({required this.content});
  final AppContent content;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items =
        ref.watch(packingChecklistProvider).value ?? const <PackingItem>[];
    final completed = items.where((item) => item.completed).length;
    return AppCard(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const PackingChecklistScreen()),
      ),
      color: AppColors.cyan.withValues(alpha: .09),
      child: Row(
        children: [
          const CircleAvatar(
            radius: 25,
            backgroundColor: AppColors.cyan,
            child: Icon(Icons.luggage_rounded, color: AppColors.background),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  content.text('packing.title'),
                  style: AppTypography.cardTitle,
                ),
                const SizedBox(height: 4),
                Text(
                  items.isEmpty
                      ? content.text('packing.cardSubtitle')
                      : content.format(
                          'packing.cardProgress',
                          {'done': completed, 'total': items.length},
                        ),
                  style: AppTypography.supporting.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded),
        ],
      ),
    );
  }
}

class _StartLocationCard extends StatelessWidget {
  const _StartLocationCard({
    required this.start,
    required this.onCurrentLocation,
    required this.onChoosePlace,
    required this.onChooseMap,
    required this.label,
    required this.currentLocationName,
    required this.currentLocationLabel,
    required this.choosePlaceLabel,
    required this.chooseMapLabel,
    required this.noLocationTitle,
    required this.noLocationMessage,
  });

  final RouteStart? start;
  final VoidCallback onCurrentLocation;
  final VoidCallback onChoosePlace;
  final VoidCallback onChooseMap;
  final String label;
  final String currentLocationName;
  final String currentLocationLabel;
  final String choosePlaceLabel;
  final String chooseMapLabel;
  final String noLocationTitle;
  final String noLocationMessage;

  @override
  Widget build(BuildContext context) => AppCard(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: AppTypography.label.copyWith(
                color: AppColors.green,
                letterSpacing: 1.1,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.green.withValues(alpha: .16),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    start == null
                        ? Icons.location_off_outlined
                        : start!.isCurrentLocation
                            ? Icons.my_location_rounded
                            : Icons.trip_origin_rounded,
                    color: AppColors.green,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        start == null
                            ? noLocationTitle
                            : start!.isCurrentLocation
                                ? currentLocationName
                                : start!.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.cardTitle,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        start == null
                            ? noLocationMessage
                            : '${start!.latitude.toStringAsFixed(4)}, ${start!.longitude.toStringAsFixed(4)}',
                        style: AppTypography.supporting.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 15),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: onCurrentLocation,
                    icon: const Icon(Icons.my_location_rounded, size: 18),
                    label: Text(currentLocationLabel),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onChoosePlace,
                    icon: const Icon(Icons.place_outlined, size: 18),
                    label: Text(choosePlaceLabel),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(52),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: onChooseMap,
              icon: const Icon(Icons.map_outlined, size: 18),
              label: Text(chooseMapLabel),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
                foregroundColor: AppColors.cyan,
              ),
            ),
          ],
        ),
      );
}

class _TripPlanTile extends StatelessWidget {
  const _TripPlanTile({
    required this.index,
    required this.place,
    required this.removeLabel,
    required this.moveLabel,
    required this.content,
    required this.otherDays,
    required this.onTap,
    required this.onRemove,
    required this.onMove,
    super.key,
  });

  final int index;
  final Place place;
  final String removeLabel;
  final String moveLabel;
  final AppContent content;
  final List<TripPlanDay> otherDays;
  final VoidCallback onTap;
  final Future<void> Function() onRemove;
  final Future<void> Function(String dayId) onMove;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: AppCard(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          onTap: onTap,
          child: Row(
            children: [
              ReorderableDragStartListener(
                index: index,
                child: const Padding(
                  padding: EdgeInsets.all(8),
                  child: Icon(
                    Icons.drag_handle_rounded,
                    color: AppColors.textMuted,
                  ),
                ),
              ),
              CircleAvatar(
                backgroundColor:
                    Color(place.category.colorValue).withValues(alpha: .2),
                child: Text(place.category.emoji),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      place.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.cardTitle,
                    ),
                    Text(
                      place.city,
                      style: AppTypography.supporting.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                tooltip: moveLabel,
                onSelected: (value) {
                  if (value == '__remove') {
                    onRemove();
                  } else {
                    onMove(value);
                  }
                },
                itemBuilder: (_) => [
                  for (final day in otherDays)
                    PopupMenuItem(
                      value: day.id,
                      child: Text(
                        '$moveLabel: ${day.plannedDate == null ? day.displayName(content) : MaterialLocalizations.of(context).formatMediumDate(day.plannedDate!)}',
                      ),
                    ),
                  PopupMenuItem(
                    value: '__remove',
                    child: Text(
                      removeLabel,
                      style: const TextStyle(color: Colors.redAccent),
                    ),
                  ),
                ],
                icon: const Icon(Icons.more_vert_rounded),
              ),
            ],
          ),
        ),
      );
}

class _SmartInfoBanner extends StatelessWidget {
  const _SmartInfoBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: AppColors.cyan.withValues(alpha: .09),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.cyan.withValues(alpha: .25)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(
              Icons.auto_awesome_rounded,
              color: AppColors.cyan,
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: AppTypography.supporting.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      );
}

class _SmartRouteCard extends StatelessWidget {
  const _SmartRouteCard({
    required this.route,
    required this.onTap,
    required this.content,
  });

  final SmartTravelRoute route;
  final VoidCallback onTap;
  final AppContent content;

  @override
  Widget build(BuildContext context) => AppCard(
        onTap: onTap,
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 46,
                  height: 46,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: Color(route.colorValue).withValues(alpha: .17),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(route.emoji, style: AppTypography.emojiMedium),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        route.title,
                        style: AppTypography.cardTitle,
                      ),
                      const SizedBox(height: 5),
                      Text(
                        route.subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.supporting.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded),
              ],
            ),
            const SizedBox(height: 15),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _MetaChip(
                  icon: Icons.place_outlined,
                  label: content.plural(
                    'routes.stopCount',
                    route.places.length + 1,
                  ),
                ),
                _MetaChip(
                  icon: Icons.schedule_rounded,
                  label: content.format('routes.hours', {
                    'hours': content.number(
                      route.metadata.totalHours,
                      decimalDigits: 1,
                    ),
                  }),
                ),
                _MetaChip(
                  icon: Icons.directions_car_outlined,
                  label: content.format(
                    'routes.approxDistanceKm',
                    {
                      'distance': content.number(route.metadata.distanceKm),
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      );
}

class _MetaChip extends StatelessWidget {
  const _MetaChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: AppColors.cyan),
            const SizedBox(width: 5),
            Text(label, style: AppTypography.label),
          ],
        ),
      );
}

class SmartRouteDetailScreen extends ConsumerWidget {
  const SmartRouteDetailScreen({required this.route, super.key});

  final SmartTravelRoute route;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final content = ref.watch(appContentProvider).valueOrFallback;
    return Scaffold(
      appBar: AppBar(
        title: Text(route.title),
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 30),
        children: [
          Semantics(
            button: true,
            label: content.text('routes.preview.openFullscreen'),
            child: GestureDetector(
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => DayRoutePreviewScreen(
                    title: route.title,
                    headerTitle: route.title,
                    start: route.start,
                    stops: route.places,
                    showStartOnMap: true,
                  ),
                ),
              ),
              child: SizedBox(
                height: 320,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(24),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      IgnorePointer(
                        child: RouteMapPreview(
                          start: route.start,
                          stops: route.places,
                          compact: true,
                        ),
                      ),
                      const IgnorePointer(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Color(0x10061525),
                                Color(0x30061525),
                                Color(0xF2061525),
                              ],
                              stops: [0, .48, 1],
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        top: 14,
                        left: 14,
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AppColors.background.withValues(alpha: .84),
                            borderRadius: BorderRadius.circular(13),
                          ),
                          child: Text(
                            route.emoji,
                            style: AppTypography.emojiMedium,
                          ),
                        ),
                      ),
                      Positioned(
                        top: 14,
                        right: 14,
                        child: Tooltip(
                          message:
                              content.text('routes.preview.openFullscreen'),
                          child: Container(
                            padding: const EdgeInsets.all(9),
                            decoration: BoxDecoration(
                              color:
                                  AppColors.background.withValues(alpha: .84),
                              borderRadius: BorderRadius.circular(13),
                            ),
                            child: const Icon(
                              Icons.open_in_full_rounded,
                              color: Colors.white,
                              size: 19,
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        left: 18,
                        right: 18,
                        bottom: 18,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              route.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.screenTitle.copyWith(
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              route.subtitle,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.body.copyWith(
                                color: Colors.white.withValues(alpha: .78),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                _MetaChip(
                                  icon: Icons.schedule_rounded,
                                  label: content.format('routes.hours', {
                                    'hours': content.number(
                                      route.metadata.totalHours,
                                      decimalDigits: 1,
                                    ),
                                  }),
                                ),
                                _MetaChip(
                                  icon: Icons.directions_car_outlined,
                                  label: content.format(
                                    'routes.distanceKm',
                                    {
                                      'distance': content.number(
                                        route.metadata.distanceKm,
                                      ),
                                    },
                                  ),
                                ),
                                _MetaChip(
                                  icon: Icons.directions_walk_rounded,
                                  label: content.format('routes.visitHours', {
                                    'hours': content.number(
                                      route.metadata.visitHours,
                                      decimalDigits: 1,
                                    ),
                                  }),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),
          Text(
            content.text('routes.flow'),
            style: AppTypography.sectionTitle,
          ),
          const SizedBox(height: 14),
          _TimelineItem(
            index: 0,
            title: route.start.name,
            subtitle: content.text('routes.startSubtitle'),
            color: AppColors.green,
            isLast: route.places.isEmpty,
          ),
          ...route.places.asMap().entries.map(
                (entry) => _TimelineItem(
                  index: entry.key + 1,
                  title: entry.value.name,
                  subtitle:
                      '${entry.value.category.emoji} ${entry.value.category.label(content)} · ${entry.value.city}',
                  color: Color(entry.value.category.colorValue),
                  isLast: entry.key == route.places.length - 1,
                  onTap: () => showPlaceDetailsSheet(context, entry.value),
                ),
              ),
          const SizedBox(height: 20),
          OutlinedButton.icon(
            onPressed: () => _addAllToPlan(context, ref, content),
            icon: const Icon(Icons.playlist_add_rounded),
            label: Text(content.text('routes.addAllToPlan')),
          ),
          const SizedBox(height: 10),
          FilledButton.icon(
            onPressed: () => _openDirections(context, ref, content),
            icon: const Icon(Icons.navigation_rounded),
            label: Text(content.text('routes.openMap')),
          ),
        ],
      ),
    );
  }

  Future<void> _addAllToPlan(
    BuildContext context,
    WidgetRef ref,
    AppContent content,
  ) async {
    if (route.places.isEmpty) return;
    final days = ref.read(tripPlanProvider).value ?? const <TripPlanDay>[];
    final selectedDay = await showModalBottomSheet<TripPlanDay>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => _PlanDayPickerSheet(days: days, content: content),
    );
    if (selectedDay == null || !context.mounted) return;

    try {
      final controller = ref.read(tripPlanProvider.notifier);
      for (final place in route.places) {
        await controller.add(place.id, dayId: selectedDay.id);
      }
      if (!context.mounted) return;
      _showPlanSuccess(
        context,
        title: content.text('routes.planAddedTitle'),
        message: content.format('routes.addedAllToDay', {
          'count': route.places.length,
          'day': selectedDay.displayName(content),
        }),
      );
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(localizedError(error, content))),
      );
    }
  }

  void _showPlanSuccess(
    BuildContext context, {
    required String title,
    required String message,
  }) {
    final messenger = ScaffoldMessenger.of(context)..hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        elevation: 0,
        backgroundColor: Colors.transparent,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 18),
        padding: EdgeInsets.zero,
        content: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppColors.cyan, AppColors.green],
            ),
            borderRadius: BorderRadius.circular(18),
            boxShadow: const [
              BoxShadow(
                color: Color(0x4008CFE8),
                blurRadius: 18,
                offset: Offset(0, 8),
              ),
            ],
          ),
          child: Row(
            children: [
              const CircleAvatar(
                backgroundColor: Colors.white,
                foregroundColor: AppColors.background,
                child: Icon(Icons.check_rounded),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppTypography.cardTitle.copyWith(
                        color: AppColors.background,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      message,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.supporting.copyWith(
                        color: AppColors.background,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openDirections(
    BuildContext context,
    WidgetRef ref,
    AppContent content,
  ) async {
    if (route.places.isEmpty) return;
    final uri = buildDayNavigationUri(
      start: route.start,
      stops: route.places,
      appleDirectionsUrl: appleMapsSupportsDirectionsUrl(),
      mode: ref.read(routeTravelModeProvider),
    );
    final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!opened && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(content.text('routes.mapOpenError'))),
      );
    }
  }
}

class _PlanDayPickerSheet extends ConsumerStatefulWidget {
  const _PlanDayPickerSheet({required this.days, required this.content});

  final List<TripPlanDay> days;
  final AppContent content;

  @override
  ConsumerState<_PlanDayPickerSheet> createState() =>
      _PlanDayPickerSheetState();
}

class _PlanDayPickerSheetState extends ConsumerState<_PlanDayPickerSheet> {
  var _creating = false;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: colors.outlineVariant,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              widget.content.text('routes.choosePlanDay'),
              style: AppTypography.sectionTitle,
            ),
            const SizedBox(height: 5),
            Text(
              widget.content.text('routes.choosePlanDaySubtitle'),
              style: AppTypography.supporting.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 18),
            ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(context).height * .48,
              ),
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: widget.days.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final day = widget.days[index];
                  final date = day.plannedDate == null
                      ? widget.content.text('routes.myPlan.dateNotSet')
                      : MaterialLocalizations.of(context)
                          .formatMediumDate(day.plannedDate!);
                  return AppCard(
                    onTap: () => Navigator.pop(context, day),
                    color: colors.surfaceContainerHighest,
                    child: Row(
                      children: [
                        CircleAvatar(
                          backgroundColor:
                              AppColors.cyan.withValues(alpha: .16),
                          foregroundColor: AppColors.cyan,
                          child: Text(
                            '${index + 1}',
                            style: AppTypography.label,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                day.displayName(widget.content),
                                style: AppTypography.cardTitle,
                              ),
                              const SizedBox(height: 3),
                              Text(
                                date,
                                style: AppTypography.supporting.copyWith(
                                  color: colors.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(Icons.chevron_right_rounded),
                      ],
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _creating ? null : _createDay,
                icon: _creating
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.add_rounded),
                label: Text(widget.content.text('routes.myPlan.addDay')),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _createDay() async {
    final latestDate = widget.days
        .map((day) => day.plannedDate)
        .whereType<DateTime>()
        .fold<DateTime?>(
          null,
          (latest, date) =>
              latest == null || date.isAfter(latest) ? date : latest,
        );
    final initialDate =
        latestDate?.add(const Duration(days: 1)) ?? DateTime.now();
    final selected = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime.now().subtract(const Duration(days: 3650)),
      lastDate: DateTime.now().add(const Duration(days: 3650)),
      helpText: widget.content.text('routes.myPlan.selectDate'),
    );
    if (selected == null || !mounted) return;

    setState(() => _creating = true);
    try {
      final day = await ref.read(tripPlanProvider.notifier).addDay(selected);
      if (mounted) Navigator.pop(context, day);
    } catch (error) {
      if (!mounted) return;
      setState(() => _creating = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(localizedError(error, widget.content)),
        ),
      );
    }
  }
}

class _TimelineItem extends StatelessWidget {
  const _TimelineItem({
    required this.index,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.isLast,
    this.onTap,
  });

  final int index;
  final String title;
  final String subtitle;
  final Color color;
  final bool isLast;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              width: 42,
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 17,
                    backgroundColor: color,
                    child: Text(
                      '${index + 1}',
                      style: AppTypography.label.copyWith(
                        color: Colors.white,
                      ),
                    ),
                  ),
                  if (!isLast)
                    Expanded(
                      child: Container(
                        width: 2,
                        color: Theme.of(context).colorScheme.outlineVariant,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 22),
                child: AppCard(
                  onTap: onTap,
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: AppTypography.cardTitle,
                      ),
                      const SizedBox(height: 5),
                      Text(
                        subtitle,
                        style: AppTypography.supporting.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      );
}

class _PlacePickerSheet extends ConsumerStatefulWidget {
  const _PlacePickerSheet({required this.places});

  final List<Place> places;

  @override
  ConsumerState<_PlacePickerSheet> createState() => _PlacePickerSheetState();
}

class _PlacePickerSheetState extends ConsumerState<_PlacePickerSheet> {
  var _query = '';

  @override
  Widget build(BuildContext context) {
    final content = ref.watch(appContentProvider).valueOrFallback;
    final normalized = normalizeForSearch(_query);
    final results = widget.places
        .where(
          (place) =>
              normalized.isEmpty || place.searchText.contains(normalized),
        )
        .take(60)
        .toList(growable: false);
    return SafeArea(
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * .76,
        child: Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 42,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.textMuted,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  content.text('routes.picker.title'),
                  style: AppTypography.screenTitle,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: TextField(
                autofocus: true,
                onChanged: (value) => setState(() => _query = value),
                decoration: InputDecoration(
                  hintText: content.text('routes.picker.searchHint'),
                  prefixIcon: const Icon(Icons.search_rounded),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(10, 4, 10, 20),
                itemCount: results.length,
                separatorBuilder: (_, __) => const Divider(height: 1),
                itemBuilder: (context, index) {
                  final place = results[index];
                  return ListTile(
                    onTap: () => Navigator.pop(context, place),
                    leading: CircleAvatar(
                      backgroundColor: Color(place.category.colorValue)
                          .withValues(alpha: .2),
                      child: Text(place.category.emoji),
                    ),
                    title: Text(place.name),
                    subtitle: Text('${place.city} · ${place.countryCode}'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
