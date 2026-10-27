import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart' as google;
import 'package:wanderlust_mobile/app/theme/app_theme.dart';
import 'package:wanderlust_mobile/app/widgets/app_notice.dart';
import 'package:wanderlust_mobile/app/widgets/app_widgets.dart';
import 'package:wanderlust_mobile/core/network/network_providers.dart';
import 'package:wanderlust_mobile/features/auth/presentation/auth_controller.dart';
import 'package:wanderlust_mobile/features/content/domain/app_content.dart';
import 'package:wanderlust_mobile/features/content/presentation/content_controller.dart';
import 'package:wanderlust_mobile/features/map/application/place_clusters.dart';
import 'package:wanderlust_mobile/features/map/presentation/marker_icon_factory.dart';
import 'package:wanderlust_mobile/features/map/presentation/native_apple_map.dart';
import 'package:wanderlust_mobile/features/places/application/place_recommendations.dart';
import 'package:wanderlust_mobile/features/places/domain/place.dart';
import 'package:wanderlust_mobile/features/places/presentation/nearby_places_sheet.dart';
import 'package:wanderlust_mobile/features/places/presentation/place_category_ui.dart';
import 'package:wanderlust_mobile/features/places/presentation/place_details_sheet.dart';
import 'package:wanderlust_mobile/features/places/presentation/place_rating_badge.dart';
import 'package:wanderlust_mobile/features/places/presentation/place_search_screen.dart';
import 'package:wanderlust_mobile/features/places/presentation/places_controller.dart';
import 'package:wanderlust_mobile/features/places/presentation/recommendations_sheet.dart';

class MapScreen extends ConsumerStatefulWidget {
  const MapScreen({this.onOpenProfile, super.key});

  final VoidCallback? onOpenProfile;

  @override
  ConsumerState<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends ConsumerState<MapScreen> {
  static const _initialZoom = 5.0;
  google.GoogleMapController? _googleMapController;
  NativeAppleMapController? _appleMapController;
  final Map<String, google.BitmapDescriptor> _markerIcons = {};
  final Set<String> _loadingMarkerIcons = {};
  final _searchController = TextEditingController();
  // Android draws its own clusters (Google's renderer can't be styled):
  // recomputed for the places and zoom whenever the camera settles.
  final Map<String, ({google.BitmapDescriptor icon, Offset anchor})>
      _clusterIcons = {};
  List<Place> _googlePlaces = const [];
  AppContent _googleContent = AppContent.fallback;
  var _googleZoom = _initialZoom;
  List<PlaceCluster> _clusters = const [];
  List<Place>? _clusteredPlaces;
  double? _clusteredZoom;
  AppContent? _clusteredContent;
  var _clusterGeneration = 0;
  List<PlaceCluster>? _cachedGoogleClusters;
  Set<google.Marker> _cachedGoogleMarkers = const {};
  List<Place>? _cachedApplePlaces;
  AppContent? _cachedAppleContent;
  List<NativeAppleMapMarker> _cachedAppleMarkers = const [];
  Map<String, Place> _cachedApplePlacesById = const {};
  var _markerRevision = 0;
  var _cachedGoogleMarkerRevision = -1;
  var _locating = false;
  var _locatingNearby = false;
  Place? _selectedPlace;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final places = ref.watch(filteredPlacesProvider);
    final filters = ref.watch(placeFiltersProvider);
    final content = ref.watch(appContentProvider).valueOrFallback;
    final bottomSafeArea = MediaQuery.viewPaddingOf(context).bottom;
    final mapBottomOffset =
        (defaultTargetPlatform == TargetPlatform.iOS ? 128.0 : 112.0) +
            bottomSafeArea;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      extendBody: true,
      body: Stack(
        children: [
          Positioned.fill(child: _buildMap(places, content)),
          const Positioned.fill(child: _MapShade()),
          SafeArea(
            bottom: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 6, 14, 0),
                  child: Row(
                    children: [
                      Expanded(
                        child: _GlassPanel(
                          borderRadius: 24,
                          padding: const EdgeInsets.all(4),
                          child: TextField(
                            controller: _searchController,
                            readOnly: true,
                            onTap: _openSearch,
                            style: AppTypography.body.copyWith(
                              color: Theme.of(context).colorScheme.onSurface,
                            ),
                            decoration: InputDecoration(
                              hintText: content.text('map.searchHint'),
                              prefixIcon: const Icon(Icons.search_rounded),
                              suffixIcon: _searchController.text.isEmpty
                                  ? null
                                  : IconButton(
                                      tooltip: content.text('map.clearSearch'),
                                      onPressed: () {
                                        _searchController.clear();
                                        ref
                                            .read(placeFiltersProvider.notifier)
                                            .clear();
                                        setState(() => _selectedPlace = null);
                                      },
                                      icon: const Icon(Icons.close_rounded),
                                    ),
                              isDense: true,
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              filled: false,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 12,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      _ProfileButton(onTap: widget.onOpenProfile),
                    ],
                  ),
                ),
                // Quick filters and categories share one scrolling row so the
                // map keeps most of the screen.
                SizedBox(
                  height: 52,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
                    scrollDirection: Axis.horizontal,
                    children: [
                      _QuickChip(
                        icon: Icons.tune_rounded,
                        tooltip: content.text('map.filters'),
                        selected: filters.categories.isNotEmpty ||
                            filters.favoritesOnly ||
                            filters.visitedOnly,
                        onTap: _showFilters,
                      ),
                      _QuickChip(
                        label: content.text('map.all'),
                        selected:
                            !filters.favoritesOnly && !filters.visitedOnly,
                        onTap: () => _showAll(filters),
                      ),
                      _QuickChip(
                        label: '📍 ${content.text('map.nearby')}',
                        selected: _locatingNearby,
                        onTap: _locatingNearby ? null : _showNearby,
                      ),
                      _QuickChip(
                        label: '✨ ${content.text('recommend.chip')}',
                        selected: false,
                        onTap: _showRecommendations,
                      ),
                      _QuickChip(
                        label: '❤️ ${content.text('map.favorites')}',
                        selected: filters.favoritesOnly,
                        onTap: () => ref
                            .read(placeFiltersProvider.notifier)
                            .toggleFavorites(),
                      ),
                      _QuickChip(
                        label: '✅ ${content.text('map.visited')}',
                        selected: filters.visitedOnly,
                        onTap: () => ref
                            .read(placeFiltersProvider.notifier)
                            .toggleVisited(),
                      ),
                      const _ChipDivider(),
                      for (final category in PlaceCategory.values)
                        _CategoryChip(
                          category: category,
                          label: category.label(content),
                          selected: filters.categories.contains(category),
                          onTap: () => ref
                              .read(placeFiltersProvider.notifier)
                              .toggleCategory(category),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (_selectedPlace case final place?)
            Positioned(
              left: 22,
              right: 22,
              bottom: mapBottomOffset,
              child: _PlacePreviewCard(
                key: ValueKey(place.id),
                place: place,
                onTap: () => showPlaceDetailsSheet(context, place),
              ),
            ),
          Positioned(
            right: 14,
            bottom: mapBottomOffset + (_selectedPlace == null ? 0 : 104),
            child: Column(
              children: [
                _MapButton(
                  tooltip: content.text('map.findLocation'),
                  onTap: _locating ? null : _findMe,
                  child: _locating
                      ? const SizedBox.square(
                          dimension: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.my_location_rounded),
                ),
                const SizedBox(height: 10),
                _MapButton(
                  tooltip: content.text('map.reset'),
                  onTap: _resetMap,
                  child: const Icon(Icons.public_rounded),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMap(AsyncValue<List<Place>> places, AppContent content) {
    return places.when(
      loading: () => ColoredBox(
        color: Theme.of(context).scaffoldBackgroundColor,
        child: const Center(child: CircularProgressIndicator()),
      ),
      error: (error, stack) => ColoredBox(
        color: Theme.of(context).scaffoldBackgroundColor,
        child: Center(
          child: FilledButton.icon(
            onPressed: () => ref.invalidate(allPlacesProvider),
            icon: const Icon(Icons.refresh_rounded),
            label: Text(content.text('map.reload')),
          ),
        ),
      ),
      data: (items) {
        if (defaultTargetPlatform == TargetPlatform.android) {
          // Bitmap markers are only used by Google Maps; iOS draws natively.
          _prepareMarkerIcons(items);
          _googlePlaces = items;
          _googleContent = content;
          _scheduleClusters();
          return _buildGoogleMap();
        }
        if (defaultTargetPlatform == TargetPlatform.iOS) {
          return _buildAppleMap(items, content);
        }
        return ColoredBox(
          color: Theme.of(context).scaffoldBackgroundColor,
          child: Center(
            child: Text(
              content.text('map.unsupported'),
              style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
            ),
          ),
        );
      },
    );
  }

  Widget _buildGoogleMap() => google.GoogleMap(
        initialCameraPosition: const google.CameraPosition(
          target: google.LatLng(36.6217, 29.1164),
          zoom: _initialZoom,
        ),
        minMaxZoomPreference: const google.MinMaxZoomPreference(2, 20),
        compassEnabled: true,
        mapToolbarEnabled: false,
        myLocationButtonEnabled: false,
        myLocationEnabled: true,
        zoomControlsEnabled: false,
        onTap: (_) => _clearSelection(),
        onMapCreated: (controller) => _googleMapController = controller,
        onCameraMove: (position) => _googleZoom = position.zoom,
        onCameraIdle: _scheduleClusters,
        markers: _googleMarkers(),
      );

  /// Re-clusters when the places, the language or the zoom (to a quarter
  /// step) changed. The new markers replace the old ones only once all their
  /// images are drawn, so the map never flashes empty or default pins.
  void _scheduleClusters() {
    final zoom = (_googleZoom * 4).round() / 4;
    if (identical(_clusteredPlaces, _googlePlaces) &&
        identical(_clusteredContent, _googleContent) &&
        _clusteredZoom == zoom) {
      return;
    }
    _clusteredPlaces = _googlePlaces;
    _clusteredContent = _googleContent;
    _clusteredZoom = zoom;
    final generation = ++_clusterGeneration;
    final places = _googlePlaces;
    final content = _googleContent;
    final clusters = clusterPlaces(places, zoom: zoom);
    final needed = {
      for (final cluster in clusters)
        if (!cluster.isSingle) _clusterIconKey(cluster, content): cluster,
    };
    if (_clusterIcons.length > 400) {
      _clusterIcons.removeWhere((key, _) => !needed.containsKey(key));
    }
    final missing = needed.entries
        .where((entry) => !_clusterIcons.containsKey(entry.key))
        .toList(growable: false);

    Future.wait(
      missing.map((entry) async {
        final cluster = entry.value;
        final image = await createClusterMarker(
          count: cluster.places.length,
          ring: _clusterRing(cluster.dominantCategory),
          title: cluster.representative.name,
          subtitle: _clusterSubtitle(cluster, content),
        );
        return (
          key: entry.key,
          icon: google.BitmapDescriptor.bytes(
            image.bytes,
            width: image.width,
            height: image.height,
          ),
          anchor: image.anchor,
        );
      }),
    ).then((results) {
      if (!mounted || generation != _clusterGeneration) return;
      setState(() {
        for (final result in results) {
          _clusterIcons[result.key] =
              (icon: result.icon, anchor: result.anchor);
        }
        _clusters = clusters;
      });
    }).catchError((Object _) {
      // Drawing failed: try again on the next camera stop.
      if (generation == _clusterGeneration) _clusteredZoom = null;
    });
  }

  String _clusterSubtitle(PlaceCluster cluster, AppContent content) =>
      content.format('map.clusterMore', {'count': cluster.places.length - 1});

  String _clusterIconKey(PlaceCluster cluster, AppContent content) =>
      '${cluster.places.length}|${cluster.dominantCategory.name}|'
      '${cluster.representative.name}|${_clusterSubtitle(cluster, content)}';

  /// The category colour softened into an accent ring, as on iOS.
  Color _clusterRing(PlaceCategory category) =>
      HSVColor.fromColor(Color(category.colorValue))
          .withSaturation(.6)
          .withValue(.97)
          .toColor();

  Set<google.Marker> _googleMarkers() {
    if (identical(_cachedGoogleClusters, _clusters) &&
        _cachedGoogleMarkerRevision == _markerRevision) {
      return _cachedGoogleMarkers;
    }
    _cachedGoogleClusters = _clusters;
    _cachedGoogleMarkerRevision = _markerRevision;
    final content = _clusteredContent ?? _googleContent;
    return _cachedGoogleMarkers = {
      for (final cluster in _clusters)
        if (cluster.isSingle)
          google.Marker(
            markerId: google.MarkerId(cluster.representative.id),
            position: google.LatLng(
              cluster.representative.latitude,
              cluster.representative.longitude,
            ),
            icon: _markerIcons[_markerKey(cluster.representative)] ??
                google.BitmapDescriptor.defaultMarkerWithHue(
                  _markerHue(cluster.representative.category.colorValue),
                ),
            infoWindow: google.InfoWindow.noText,
            onTap: () => _selectPlace(cluster.representative),
          )
        else if (_clusterIcons[_clusterIconKey(cluster, content)]
            case final image?)
          google.Marker(
            markerId: google.MarkerId(cluster.id),
            position: google.LatLng(cluster.latitude, cluster.longitude),
            icon: image.icon,
            anchor: image.anchor,
            // Bigger clusters stay on top where markers overlap.
            zIndexInt: cluster.places.length,
            infoWindow: google.InfoWindow.noText,
            onTap: () => _expandGoogleCluster(cluster),
          ),
    };
  }

  Future<void> _expandGoogleCluster(PlaceCluster cluster) async {
    final controller = _googleMapController;
    if (controller == null) return;

    final bounds = cluster.bounds;
    if ((bounds.north - bounds.south).abs() < .00001 &&
        (bounds.east - bounds.west).abs() < .00001) {
      final currentZoom = await controller.getZoomLevel();
      await controller.animateCamera(
        google.CameraUpdate.newLatLngZoom(
          google.LatLng(cluster.latitude, cluster.longitude),
          (currentZoom + 3).clamp(2, 20).toDouble(),
        ),
      );
      return;
    }

    await controller.animateCamera(
      google.CameraUpdate.newLatLngBounds(
        google.LatLngBounds(
          southwest: google.LatLng(bounds.south, bounds.west),
          northeast: google.LatLng(bounds.north, bounds.east),
        ),
        72,
      ),
    );
  }

  Widget _buildAppleMap(List<Place> places, AppContent content) =>
      NativeAppleMap(
        onMapCreated: (controller) => _appleMapController = controller,
        onMapTap: _clearSelection,
        onMarkerTap: (placeId) {
          final place = _cachedApplePlacesById[placeId];
          if (place != null) _selectPlace(place);
        },
        markers: _appleMarkersFor(places, content),
      );

  List<NativeAppleMapMarker> _appleMarkersFor(
    List<Place> places,
    AppContent content,
  ) {
    if (identical(_cachedApplePlaces, places) &&
        identical(_cachedAppleContent, content)) {
      return _cachedAppleMarkers;
    }
    _cachedApplePlaces = places;
    _cachedAppleContent = content;
    _cachedApplePlacesById = {for (final place in places) place.id: place};
    return _cachedAppleMarkers = places
        .map(
          (place) => NativeAppleMapMarker(
            id: place.id,
            latitude: place.latitude,
            longitude: place.longitude,
            title: place.name,
            subtitle: place.category.label(content),
            hue: _markerHue(place.category.colorValue),
            iconName: _appleIconName(place.category),
            favorite: place.isFavorite,
            visited: place.isVisited,
          ),
        )
        .toList(growable: false);
  }

  double _markerHue(int colorValue) =>
      HSVColor.fromColor(Color(colorValue)).hue;

  String _markerKey(Place place) =>
      '${place.category.name}-${place.isFavorite}-${place.isVisited}-${_selectedPlace?.id == place.id}';

  void _selectPlace(Place place) {
    if (_selectedPlace?.id == place.id) return;
    setState(() {
      _selectedPlace = place;
      _markerRevision++;
    });
    if (defaultTargetPlatform == TargetPlatform.android) {
      _prepareMarkerIcons([place]);
    }
  }

  void _clearSelection() {
    if (_selectedPlace == null) return;
    setState(() {
      _selectedPlace = null;
      _markerRevision++;
    });
  }

  void _prepareMarkerIcons(List<Place> places) {
    final pending = <({String key, Place place})>[];
    for (final place in places) {
      final key = _markerKey(place);
      if (_markerIcons.containsKey(key) || !_loadingMarkerIcons.add(key)) {
        continue;
      }
      pending.add((key: key, place: place));
    }
    if (pending.isEmpty) return;

    Future.wait(
      pending.map((entry) async {
        final place = entry.place;
        final bytes = await createWanderlustMarker(
          accent: Color(place.category.colorValue),
          icon: _categoryIcon(place.category),
          favorite: place.isFavorite,
          visited: place.isVisited,
          selected: _selectedPlace?.id == place.id,
        );
        return (
          key: entry.key,
          descriptor: google.BitmapDescriptor.bytes(
            bytes,
            width: 56,
            height: 64,
          ),
        );
      }),
    ).then((results) {
      if (!mounted) return;
      setState(() {
        for (final result in results) {
          _markerIcons[result.key] = result.descriptor;
          _loadingMarkerIcons.remove(result.key);
        }
        _markerRevision++;
      });
    }).catchError((Object _) {
      for (final entry in pending) {
        _loadingMarkerIcons.remove(entry.key);
      }
    });
  }

  IconData _categoryIcon(PlaceCategory category) => switch (category) {
        PlaceCategory.ancient => Icons.account_balance_rounded,
        PlaceCategory.beach => Icons.waves_rounded,
        PlaceCategory.surf => Icons.surfing_rounded,
        PlaceCategory.nature ||
        PlaceCategory.trekking =>
          Icons.landscape_rounded,
        PlaceCategory.mosque => Icons.mosque_rounded,
        PlaceCategory.castle => Icons.castle_rounded,
        PlaceCategory.waterfall ||
        PlaceCategory.rafting =>
          Icons.water_drop_rounded,
        PlaceCategory.museum => Icons.museum_rounded,
        PlaceCategory.city => Icons.location_city_rounded,
        PlaceCategory.paragliding => Icons.paragliding_rounded,
        PlaceCategory.balloon => Icons.air_rounded,
        PlaceCategory.safari => Icons.directions_car_rounded,
        PlaceCategory.diving => Icons.scuba_diving_rounded,
        PlaceCategory.boat => Icons.sailing_rounded,
        PlaceCategory.adventure => Icons.bolt_rounded,
      };

  String _appleIconName(PlaceCategory category) => switch (category) {
        PlaceCategory.ancient ||
        PlaceCategory.museum =>
          'building.columns.fill',
        PlaceCategory.beach => 'water.waves',
        PlaceCategory.surf => 'figure.surfing',
        PlaceCategory.nature || PlaceCategory.trekking => 'mountain.2.fill',
        PlaceCategory.mosque => 'moon.stars.fill',
        PlaceCategory.castle => 'building.2.fill',
        PlaceCategory.waterfall || PlaceCategory.rafting => 'drop.fill',
        PlaceCategory.city => 'building.fill',
        PlaceCategory.paragliding => 'wind',
        PlaceCategory.balloon => 'balloon.fill',
        PlaceCategory.safari => 'car.fill',
        PlaceCategory.diving => 'scuba.mask.fill',
        PlaceCategory.boat => 'sailboat.fill',
        PlaceCategory.adventure => 'bolt.fill',
      };

  Future<void> _resetMap() => _moveCamera(36.6217, 29.1164, 5);

  Future<void> _openSearch() async {
    final place = await Navigator.of(context).push<Place>(
      MaterialPageRoute(builder: (_) => const PlaceSearchScreen()),
    );
    if (!mounted || place == null) return;
    final filters = ref.read(placeFiltersProvider.notifier);
    filters.clear();
    filters.setQuery(place.name);
    _searchController.text = place.name;
    _selectPlace(place);
    await _moveCamera(place.latitude, place.longitude, 14);
  }

  Future<void> _moveCamera(double latitude, double longitude, double zoom) {
    if (defaultTargetPlatform == TargetPlatform.android) {
      return _googleMapController?.animateCamera(
            google.CameraUpdate.newLatLngZoom(
              google.LatLng(latitude, longitude),
              zoom,
            ),
          ) ??
          Future.value();
    }
    return _appleMapController?.moveCamera(latitude, longitude, zoom) ??
        Future.value();
  }

  void _showAll(PlaceFilters filters) {
    final notifier = ref.read(placeFiltersProvider.notifier);
    if (filters.favoritesOnly) notifier.toggleFavorites();
    if (filters.visitedOnly) notifier.toggleVisited();
  }

  Future<void> _showFilters() => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        barrierColor: Colors.transparent,
        backgroundColor: Theme.of(context).colorScheme.surface,
        clipBehavior: Clip.antiAlias,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        builder: (_) => Consumer(
          builder: (context, ref, __) {
            final filters = ref.watch(placeFiltersProvider);
            final notifier = ref.read(placeFiltersProvider.notifier);
            final content = ref.watch(appContentProvider).valueOrFallback;
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 42,
                        height: 4,
                        decoration: BoxDecoration(
                          color: AppColors.textMuted,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            content.text('map.filters'),
                            style: AppTypography.screenTitle,
                          ),
                        ),
                        TextButton(
                          onPressed: notifier.clear,
                          child: Text(content.text('map.clearAll')),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      content.text('map.category'),
                      style: AppTypography.cardTitle,
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: PlaceCategory.values
                          .map(
                            (category) => FilterChip(
                              selected: filters.categories.contains(category),
                              onSelected: (_) =>
                                  notifier.toggleCategory(category),
                              avatar: Text(category.emoji),
                              label: Text(category.label(content)),
                            ),
                          )
                          .toList(growable: false),
                    ),
                    const SizedBox(height: 16),
                    SwitchListTile.adaptive(
                      value: filters.favoritesOnly,
                      onChanged: (_) => notifier.toggleFavorites(),
                      title: Text(content.text('map.favoritesOnly')),
                      secondary:
                          const Icon(Icons.favorite, color: AppColors.coral),
                      contentPadding: EdgeInsets.zero,
                    ),
                    SwitchListTile.adaptive(
                      value: filters.visitedOnly,
                      onChanged: (_) => notifier.toggleVisited(),
                      title: Text(content.text('map.visitedOnly')),
                      secondary: const Icon(
                        Icons.check_circle,
                        color: AppColors.green,
                      ),
                      contentPadding: EdgeInsets.zero,
                    ),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: () => Navigator.pop(context),
                      child: Text(content.text('map.showResults')),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      );

  Future<void> _findMe() async {
    setState(() => _locating = true);
    try {
      final position = await _locateUser();
      if (position == null) return;
      await _moveCamera(position.latitude, position.longitude, 13).timeout(
        const Duration(seconds: 4),
      );
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  /// Lists the places matching the current filters, nearest first.
  Future<void> _showNearby() async {
    final content = ref.read(appContentProvider).valueOrFallback;
    setState(() => _locatingNearby = true);
    Position? position;
    try {
      position = await _locateUser();
    } finally {
      if (mounted) setState(() => _locatingNearby = false);
    }
    if (position == null || !mounted) return;
    final nearby = sortPlacesByDistance(
      ref.read(filteredPlacesProvider).value ?? const <Place>[],
      latitude: position.latitude,
      longitude: position.longitude,
    );
    unawaited(
      _moveCamera(position.latitude, position.longitude, 12)
          .timeout(const Duration(seconds: 4), onTimeout: () {}),
    );
    await showNearbyPlacesSheet(
      context,
      places: nearby,
      content: content,
      onSelect: (place) {
        setState(() => _selectedPlace = place);
        unawaited(_moveCamera(place.latitude, place.longitude, 14));
        showPlaceDetailsSheet(context, place);
      },
    );
  }

  /// Suggests places in the categories the user visits and saves most.
  Future<void> _showRecommendations() async {
    final content = ref.read(appContentProvider).valueOrFallback;
    final groups = recommendPlaces(
      ref.read(allPlacesProvider).value ?? const <Place>[],
    );
    await showRecommendationsSheet(
      context,
      groups: groups,
      content: content,
      onSelect: (place) {
        setState(() => _selectedPlace = place);
        unawaited(_moveCamera(place.latitude, place.longitude, 14));
        showPlaceDetailsSheet(context, place);
      },
    );
  }

  /// Asks for permission when needed and returns the user's position, or null
  /// after telling the user why it is unavailable.
  Future<Position?> _locateUser() async {
    final content = ref.read(appContentProvider).valueOrFallback;
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        if (mounted) {
          _showLocationAction(
            content.text('map.locationServicesDisabled'),
            label: content.text('map.openSettings'),
            action: Geolocator.openLocationSettings,
          );
        }
        return null;
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.deniedForever) {
        if (mounted) {
          _showLocationAction(
            content.text('map.permissionPermanentlyDenied'),
            label: content.text('map.openAppSettings'),
            action: Geolocator.openAppSettings,
          );
        }
        return null;
      }
      if (permission == LocationPermission.denied) {
        throw _LocationMessage(content.text('map.permissionDenied'));
      }
      final position = await _currentOrLastKnownPosition();
      if (position == null) {
        throw _LocationMessage(content.text('map.locationUnavailable'));
      }
      return position;
    } on _LocationMessage catch (error) {
      if (mounted) _showMessage(error.message);
    } catch (_) {
      if (mounted) _showMessage(content.text('map.locationUnavailable'));
    }
    return null;
  }

  Future<Position?> _currentOrLastKnownPosition() async {
    final settings = defaultTargetPlatform == TargetPlatform.iOS
        ? AppleSettings(
            accuracy: LocationAccuracy.best,
            activityType: ActivityType.other,
            pauseLocationUpdatesAutomatically: true,
            timeLimit: const Duration(seconds: 10),
          )
        : const LocationSettings(
            accuracy: LocationAccuracy.high,
            timeLimit: Duration(seconds: 10),
          );
    try {
      return await Geolocator.getCurrentPosition(
        locationSettings: settings,
      ).timeout(const Duration(seconds: 12));
    } on TimeoutException {
      return Geolocator.getLastKnownPosition().timeout(
        const Duration(seconds: 2),
        onTimeout: () => null,
      );
    }
  }

  void _showMessage(String message) {
    showAppNotice(context, message, tone: AppNoticeTone.warning);
  }

  void _showLocationAction(
    String message, {
    required String label,
    required Future<bool> Function() action,
  }) {
    showAppNotice(
      context,
      message,
      tone: AppNoticeTone.warning,
      actionLabel: label,
      onAction: action,
    );
  }
}

class _ProfileButton extends ConsumerWidget {
  const _ProfileButton({this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authControllerProvider).value;
    final avatarUrl = ref.watch(apiClientProvider).absoluteUrl(user?.avatarUrl);
    final content = ref.watch(appContentProvider).valueOrFallback;
    return Tooltip(
      message: content.text('map.myAccount'),
      child: Semantics(
        button: true,
        label: content.text('map.openProfile'),
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: _GlassPanel(
            borderRadius: 26,
            padding: const EdgeInsets.all(3),
            child: UserAvatar(
              radius: 21,
              imageUrl: avatarUrl,
              fallback: user?.avatar ?? '🧭',
            ),
          ),
        ),
      ),
    );
  }
}

class _PlacePreviewCard extends ConsumerWidget {
  const _PlacePreviewCard({
    required this.place,
    required this.onTap,
    super.key,
  });

  final Place place;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final content = ref.watch(appContentProvider).valueOrFallback;
    final accent = Color(place.category.colorValue);
    final images = ref.read(placeRepositoryProvider).getImages(place);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Ink(
          height: 88,
          padding: const EdgeInsets.all(9),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: Theme.of(context).colorScheme.outlineVariant,
            ),
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(13),
                child: SizedBox(
                  width: 70,
                  height: 70,
                  child: FutureBuilder<List<PlaceImage>>(
                    future: images,
                    builder: (context, snapshot) {
                      final gallery = snapshot.data ?? const <PlaceImage>[];
                      final url =
                          gallery.firstOrNull?.previewUrl ?? place.thumbnailUrl;
                      if (url == null) {
                        return _PreviewFallback(place: place);
                      }
                      return CachedNetworkImage(
                        imageUrl: url,
                        fit: BoxFit.cover,
                        memCacheWidth: 360,
                        maxWidthDiskCache: 480,
                        fadeInDuration: const Duration(milliseconds: 120),
                        imageBuilder: (context, provider) {
                          if (gallery.isNotEmpty) {
                            WidgetsBinding.instance.addPostFrameCallback(
                              (_) => _precacheGallery(context, gallery),
                            );
                          }
                          return Image(image: provider, fit: BoxFit.cover);
                        },
                        placeholder: (_, __) => _PreviewFallback(place: place),
                        errorWidget: (_, __, ___) =>
                            _PreviewFallback(place: place),
                      );
                    },
                  ),
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      place.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.cardTitle.copyWith(
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${place.city} · ${place.countryCode}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.supporting.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Flexible(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: accent.withValues(alpha: .18),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              '${place.category.emoji}  ${place.category.label(content)}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style:
                                  AppTypography.caption.copyWith(color: accent),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        PlaceRatingBadge(placeId: place.id, compact: true),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Icon(
                Icons.chevron_right_rounded,
                color: Theme.of(context).colorScheme.onSurface,
                size: 24,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _precacheGallery(
    BuildContext context,
    List<PlaceImage> images,
  ) async {
    for (final image in images.take(2)) {
      if (!context.mounted) return;
      await precacheImage(
        CachedNetworkImageProvider(
          image.galleryUrl,
          maxWidth: 750,
        ),
        context,
      );
    }
  }
}

class _PreviewFallback extends StatelessWidget {
  const _PreviewFallback({required this.place});

  final Place place;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(place.category.colorValue), AppColors.card],
          ),
        ),
        child: Center(
          child: Text(
            place.category.emoji,
            style: AppTypography.emojiLarge,
          ),
        ),
      );
}

class _GlassPanel extends StatelessWidget {
  const _GlassPanel({
    required this.child,
    required this.padding,
    required this.borderRadius,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: padding,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: child,
    );
  }
}

class _QuickChip extends StatelessWidget {
  const _QuickChip({
    required this.selected,
    required this.onTap,
    this.label,
    this.icon,
    this.tooltip,
  });

  final String? label;
  final IconData? icon;
  final String? tooltip;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final foreground = selected ? scheme.primary : scheme.onSurfaceVariant;
    final chip = Material(
      color: selected
          ? Color.alphaBlend(
              scheme.primary.withValues(alpha: .18),
              scheme.surfaceContainerHighest,
            )
          : scheme.surfaceContainerHighest,
      shape: StadiumBorder(
        side: BorderSide(
          color: selected ? scheme.primary : scheme.outlineVariant,
        ),
      ),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: icon == null ? 12 : 9,
            vertical: 6,
          ),
          child: icon == null
              ? Text(
                  label ?? '',
                  style: AppTypography.label.copyWith(color: foreground),
                )
              : Icon(icon, size: 18, color: foreground),
        ),
      ),
    );
    return Padding(
      padding: const EdgeInsets.only(right: 7),
      child: Center(
        child: tooltip == null ? chip : Tooltip(message: tooltip, child: chip),
      ),
    );
  }
}

/// Separates the quick filters from the category chips in the shared row.
class _ChipDivider extends StatelessWidget {
  const _ChipDivider();

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(right: 7),
        child: Center(
          child: Container(
            width: 1,
            height: 20,
            color: Theme.of(context).colorScheme.outlineVariant,
          ),
        ),
      );
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
    required this.category,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final PlaceCategory category;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = Color(category.colorValue);
    return Padding(
      padding: const EdgeInsets.only(right: 7),
      child: Center(
        child: Material(
          color: selected
              ? Color.alphaBlend(
                  color.withValues(alpha: .28),
                  scheme.surfaceContainerHighest,
                )
              : scheme.surfaceContainerHighest,
          shape: StadiumBorder(
            side: BorderSide(color: selected ? color : scheme.outlineVariant),
          ),
          child: InkWell(
            onTap: onTap,
            customBorder: const StadiumBorder(),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
              child: Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    label,
                    style: AppTypography.label.copyWith(
                      color:
                          selected ? scheme.onSurface : scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MapButton extends StatelessWidget {
  const _MapButton({
    required this.tooltip,
    required this.onTap,
    required this.child,
  });

  final String tooltip;
  final VoidCallback? onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) => _GlassPanel(
        borderRadius: 14,
        padding: EdgeInsets.zero,
        child: IconButton(
          tooltip: tooltip,
          onPressed: onTap,
          color: Theme.of(context).colorScheme.onSurface,
          icon: child,
        ),
      );
}

class _MapShade extends StatelessWidget {
  const _MapShade();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final topColor = isDark ? AppColors.background : Colors.white;
    final bottomColor = isDark ? AppColors.background : Colors.white;
    return IgnorePointer(
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              topColor.withValues(alpha: .96),
              topColor.withValues(alpha: .72),
              Colors.transparent,
              Colors.transparent,
              bottomColor.withValues(alpha: isDark ? .28 : .18),
            ],
            stops: const [0, .1, .28, .72, 1],
          ),
        ),
      ),
    );
  }
}

class _LocationMessage implements Exception {
  const _LocationMessage(this.message);
  final String message;
}
