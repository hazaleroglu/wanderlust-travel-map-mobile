import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart' as google;
import 'package:url_launcher/url_launcher.dart';
import 'package:wanderlust_mobile/app/theme/app_theme.dart';
import 'package:wanderlust_mobile/app/widgets/app_notice.dart';
import 'package:wanderlust_mobile/app/widgets/app_widgets.dart';
import 'package:wanderlust_mobile/core/platform/apple_maps_support.dart';
import 'package:wanderlust_mobile/features/content/domain/app_content.dart';
import 'package:wanderlust_mobile/features/content/presentation/content_controller.dart';
import 'package:wanderlust_mobile/features/map/presentation/native_apple_map.dart';
import 'package:wanderlust_mobile/features/places/domain/place.dart';
import 'package:wanderlust_mobile/features/places/presentation/place_cover_image.dart';
import 'package:wanderlust_mobile/features/places/presentation/place_details_sheet.dart';
import 'package:wanderlust_mobile/features/places/presentation/place_rating_badge.dart';
import 'package:wanderlust_mobile/features/routes/application/day_navigation_uri.dart';
import 'package:wanderlust_mobile/features/routes/domain/road_route.dart';
import 'package:wanderlust_mobile/features/routes/domain/smart_route.dart';
import 'package:wanderlust_mobile/features/routes/presentation/road_route_provider.dart';

const _routeColors = <Color>[
  AppColors.cyan,
  AppColors.green,
  AppColors.violet,
  AppColors.coral,
  AppColors.gold,
];

class DayRoutePreviewScreen extends ConsumerStatefulWidget {
  const DayRoutePreviewScreen({
    required this.title,
    required this.start,
    required this.stops,
    this.showStartOnMap = false,
    this.headerTitle,
    super.key,
  });

  final String title;
  final RouteStart? start;
  final List<Place> stops;
  final bool showStartOnMap;
  final String? headerTitle;

  @override
  ConsumerState<DayRoutePreviewScreen> createState() =>
      _DayRoutePreviewScreenState();
}

class _DayRoutePreviewScreenState extends ConsumerState<DayRoutePreviewScreen> {
  final _routePanelKey = GlobalKey();
  double _routePanelHeight = 240;

  void _measureRoutePanel() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final height = _routePanelKey.currentContext?.size?.height;
      if (height == null || (height - _routePanelHeight).abs() < 1) return;
      setState(() => _routePanelHeight = height);
    });
  }

  @override
  Widget build(BuildContext context) {
    _measureRoutePanel();
    final content = ref.watch(appContentProvider).valueOrFallback;
    final safeBottom = MediaQuery.viewPaddingOf(context).bottom;
    final panelBottom = safeBottom + 18;
    final placeCardBottom = panelBottom + _routePanelHeight + 12;
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Text(
          widget.headerTitle ?? content.text('routes.preview.title'),
        ),
        backgroundColor:
            Theme.of(context).scaffoldBackgroundColor.withValues(alpha: .90),
      ),
      body: Stack(
        children: [
          Positioned.fill(
            child: RouteMapPreview(
              start: widget.showStartOnMap ? widget.start : null,
              stops: widget.stops,
              infoBottomInset: placeCardBottom,
            ),
          ),
          Positioned(
            left: 18,
            right: 18,
            bottom: panelBottom,
            child: Container(
              key: _routePanelKey,
              child: AppCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.sectionTitle,
                    ),
                    const SizedBox(height: 5),
                    Text(
                      content.text('routes.preview.description'),
                      style: AppTypography.supporting.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 34,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: widget.stops.length,
                        separatorBuilder: (_, __) => const Icon(
                          Icons.chevron_right_rounded,
                          size: 17,
                          color: AppColors.textMuted,
                        ),
                        itemBuilder: (context, index) => Chip(
                          avatar: CircleAvatar(
                            backgroundColor:
                                _routeColors[index % _routeColors.length],
                            child: Text(
                              '${index + 1}',
                              style: AppTypography.caption.copyWith(
                                color: AppColors.background,
                              ),
                            ),
                          ),
                          label: Text(
                            widget.stops[index].name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          visualDensity: VisualDensity.compact,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    _TravelModeSelector(
                      start: widget.showStartOnMap ? widget.start : null,
                      stops: widget.stops,
                      content: content,
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: () => _openExternalMap(context, content),
                        icon: const Icon(Icons.map_rounded),
                        label: Text(content.text('routes.openMap')),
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

  Future<void> _openExternalMap(
    BuildContext context,
    AppContent content,
  ) async {
    final uri = buildDayNavigationUri(
      start: widget.start,
      stops: widget.stops,
      appleDirectionsUrl: appleMapsSupportsDirectionsUrl(),
      mode: ref.read(routeTravelModeProvider),
    );
    final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!opened && context.mounted) {
      showAppNotice(
        context,
        content.text('routes.mapOpenError'),
        tone: AppNoticeTone.error,
      );
    }
  }
}

/// Driving/walking toggle with the selected mode's road distance and time.
class _TravelModeSelector extends ConsumerWidget {
  const _TravelModeSelector({
    required this.start,
    required this.stops,
    required this.content,
  });

  final RouteStart? start;
  final List<Place> stops;
  final AppContent content;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(routeTravelModeProvider);
    final route = ref
        .watch(
          roadRouteProvider(roadRouteRequestFor(start, stops, mode)),
        )
        .value;
    final hasSummary = route != null && route.distanceMeters > 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: double.infinity,
          child: SegmentedButton<RouteTravelMode>(
            segments: [
              ButtonSegment(
                value: RouteTravelMode.driving,
                icon: const Icon(Icons.directions_car_rounded),
                label: Text(content.text('routes.mode.driving')),
              ),
              ButtonSegment(
                value: RouteTravelMode.walking,
                icon: const Icon(Icons.directions_walk_rounded),
                label: Text(content.text('routes.mode.walking')),
              ),
            ],
            selected: {mode},
            showSelectedIcon: false,
            onSelectionChanged: (selection) => ref
                .read(routeTravelModeProvider.notifier)
                .select(selection.first),
          ),
        ),
        if (hasSummary) ...[
          const SizedBox(height: 8),
          Text(
            content.format('routes.mode.summary', {
              'distance': formatRouteDistance(route.distanceMeters, content),
              'duration': formatRouteDuration(route.durationSeconds, content),
            }),
            style: AppTypography.supporting.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );
  }
}

@visibleForTesting
String formatRouteDistance(int meters, AppContent content) => meters < 1000
    ? '${content.number(meters)} m'
    : '${content.number(meters / 1000, decimalDigits: meters < 10000 ? 1 : 0)} km';

@visibleForTesting
String formatRouteDuration(int seconds, AppContent content) {
  final minutes = (seconds / 60).ceil();
  if (minutes < 60) {
    return content.format('routes.mode.minutes', {'minutes': minutes});
  }
  return content.format('routes.mode.hours', {
    'hours': minutes ~/ 60,
    'minutes': minutes % 60,
  });
}

class RouteMapPreview extends ConsumerStatefulWidget {
  const RouteMapPreview({
    required this.start,
    required this.stops,
    this.compact = false,
    this.infoBottomInset = 16,
    super.key,
  });

  final RouteStart? start;
  final List<Place> stops;
  final bool compact;
  final double infoBottomInset;

  @override
  ConsumerState<RouteMapPreview> createState() => _RouteMapPreviewState();
}

class _RouteMapPreviewState extends ConsumerState<RouteMapPreview> {
  Place? _selectedPlace;

  @override
  Widget build(BuildContext context) {
    final route = ref.watch(
      roadRouteProvider(
        roadRouteRequestFor(
          widget.start,
          widget.stops,
          ref.watch(routeTravelModeProvider),
        ),
      ),
    );
    return Stack(
      children: [
        Positioned.fill(
          child: _RoutePreviewMap(
            start: widget.start,
            stops: widget.stops,
            roadRoute: route.value,
            useFallbackLines: route.hasError,
            compact: widget.compact,
            onPlaceTap: (place) => setState(() => _selectedPlace = place),
            onMapTap: () => setState(() => _selectedPlace = null),
          ),
        ),
        if (_selectedPlace case final place?)
          Positioned(
            left: 18,
            right: 18,
            bottom: widget.infoBottomInset,
            child: _RoutePlaceCard(
              place: place,
              onTap: () => showPlaceDetailsSheet(context, place),
            ),
          ),
        if (route.isLoading)
          const Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: LinearProgressIndicator(),
          ),
      ],
    );
  }
}

/// The road route request for a start point and ordered stops.
RoadRouteRequest roadRouteRequestFor(
  RouteStart? start,
  List<Place> stops,
  RouteTravelMode mode,
) =>
    RoadRouteRequest(
      mode: mode,
      points: [
        if (start case final value?)
          RoadRoutePoint(latitude: value.latitude, longitude: value.longitude),
        for (final stop in stops)
          RoadRoutePoint(latitude: stop.latitude, longitude: stop.longitude),
      ],
    );

class _RoutePreviewMap extends StatelessWidget {
  const _RoutePreviewMap({
    required this.start,
    required this.stops,
    required this.roadRoute,
    required this.useFallbackLines,
    required this.compact,
    required this.onPlaceTap,
    required this.onMapTap,
  });

  final RouteStart? start;
  final List<Place> stops;
  final RoadRoute? roadRoute;
  final bool useFallbackLines;
  final bool compact;
  final ValueChanged<Place> onPlaceTap;
  final VoidCallback onMapTap;

  List<NativeMapCoordinate> get _coordinates => [
        if (start case final value?)
          NativeMapCoordinate(value.latitude, value.longitude),
        for (final stop in stops)
          NativeMapCoordinate(stop.latitude, stop.longitude),
      ];

  @override
  Widget build(BuildContext context) {
    if (defaultTargetPlatform == TargetPlatform.android) {
      return google.GoogleMap(
        initialCameraPosition: google.CameraPosition(
          target: google.LatLng(
            _coordinates.first.latitude,
            _coordinates.first.longitude,
          ),
          zoom: 10,
        ),
        mapToolbarEnabled: false,
        myLocationButtonEnabled: false,
        zoomControlsEnabled: false,
        markers: _googleMarkers,
        polylines: _googlePolylines,
        onMapCreated: _fitGoogleRoute,
        onTap: (_) => onMapTap(),
      );
    }
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      return NativeAppleMap(
        markers: _appleMarkers,
        routeSegments: _appleRouteSegments,
        fitRoute: true,
        routePadding: compact
            ? const EdgeInsets.all(36)
            : const EdgeInsets.fromLTRB(44, 90, 44, 230),
        onMapCreated: (_) {},
        onMarkerTap: (id) {
          final placeId = id.replaceFirst('route-stop-', '');
          for (final place in stops) {
            if (place.id == placeId) onPlaceTap(place);
          }
        },
        onMapTap: onMapTap,
      );
    }
    return const ColoredBox(
      color: AppColors.background,
      child: Center(child: Icon(Icons.map_outlined, color: AppColors.cyan)),
    );
  }

  Set<google.Marker> get _googleMarkers => {
        if (start case final value?)
          google.Marker(
            markerId: const google.MarkerId('route-start'),
            position: google.LatLng(value.latitude, value.longitude),
            infoWindow: google.InfoWindow(title: value.name),
            icon: google.BitmapDescriptor.defaultMarkerWithHue(
              google.BitmapDescriptor.hueAzure,
            ),
          ),
        for (var index = 0; index < stops.length; index++)
          google.Marker(
            markerId: google.MarkerId('route-stop-${stops[index].id}'),
            position: google.LatLng(
              stops[index].latitude,
              stops[index].longitude,
            ),
            infoWindow: google.InfoWindow(
              title: '${index + 1}. ${stops[index].name}',
              snippet: stops[index].city,
            ),
            icon: google.BitmapDescriptor.defaultMarkerWithHue(_hueFor(index)),
            onTap: () => onPlaceTap(stops[index]),
          ),
      };

  List<NativeAppleMapMarker> get _appleMarkers => [
        if (start case final value?)
          NativeAppleMapMarker(
            id: 'route-start',
            latitude: value.latitude,
            longitude: value.longitude,
            title: value.name,
            subtitle: '',
            hue: 192,
            iconName: 'location.fill',
            favorite: false,
            visited: false,
            clusterable: false,
          ),
        for (var index = 0; index < stops.length; index++)
          NativeAppleMapMarker(
            id: 'route-stop-${stops[index].id}',
            latitude: stops[index].latitude,
            longitude: stops[index].longitude,
            title: '${index + 1}. ${stops[index].name}',
            subtitle: stops[index].city,
            hue: _hueFor(index),
            iconName: index == stops.length - 1
                ? 'flag.checkered'
                : 'mappin.and.ellipse',
            favorite: false,
            visited: false,
            clusterable: false,
          ),
      ];

  List<RoadRouteSegment> get _routeSegments {
    final routed = roadRoute?.segments ?? const <RoadRouteSegment>[];
    if (routed.isNotEmpty) return routed;
    if (!useFallbackLines || _coordinates.length < 2) return const [];
    return [
      for (var index = 0; index < _coordinates.length - 1; index++)
        RoadRouteSegment([
          RoadRoutePoint(
            latitude: _coordinates[index].latitude,
            longitude: _coordinates[index].longitude,
          ),
          RoadRoutePoint(
            latitude: _coordinates[index + 1].latitude,
            longitude: _coordinates[index + 1].longitude,
          ),
        ]),
    ];
  }

  Set<google.Polyline> get _googlePolylines => {
        for (var index = 0; index < _routeSegments.length; index++)
          google.Polyline(
            polylineId: google.PolylineId('day-route-$index'),
            points: _routeSegments[index]
                .points
                .map((point) => google.LatLng(point.latitude, point.longitude))
                .toList(growable: false),
            color: _routeColors[index % _routeColors.length],
            width: 6,
            startCap: google.Cap.roundCap,
            endCap: google.Cap.roundCap,
            jointType: google.JointType.round,
          ),
      };

  List<NativeMapRouteSegment> get _appleRouteSegments => [
        for (var index = 0; index < _routeSegments.length; index++)
          NativeMapRouteSegment(
            coordinates: _routeSegments[index]
                .points
                .map(
                  (point) =>
                      NativeMapCoordinate(point.latitude, point.longitude),
                )
                .toList(growable: false),
            argb: _routeColors[index % _routeColors.length].toARGB32(),
          ),
      ];

  double _hueFor(int index) => HSVColor.fromColor(
        _routeColors[index % _routeColors.length],
      ).hue;

  Future<void> _fitGoogleRoute(google.GoogleMapController controller) async {
    if (_coordinates.length < 2) {
      await controller.animateCamera(
        google.CameraUpdate.newLatLngZoom(
          google.LatLng(
            _coordinates.first.latitude,
            _coordinates.first.longitude,
          ),
          14,
        ),
      );
      return;
    }
    var minimumLatitude = _coordinates.first.latitude;
    var maximumLatitude = _coordinates.first.latitude;
    var minimumLongitude = _coordinates.first.longitude;
    var maximumLongitude = _coordinates.first.longitude;
    for (final coordinate in _coordinates.skip(1)) {
      minimumLatitude = math.min(minimumLatitude, coordinate.latitude);
      maximumLatitude = math.max(maximumLatitude, coordinate.latitude);
      minimumLongitude = math.min(minimumLongitude, coordinate.longitude);
      maximumLongitude = math.max(maximumLongitude, coordinate.longitude);
    }
    await Future<void>.delayed(const Duration(milliseconds: 250));
    final isSinglePoint = minimumLatitude == maximumLatitude &&
        minimumLongitude == maximumLongitude;
    if (isSinglePoint) {
      await controller.animateCamera(
        google.CameraUpdate.newLatLngZoom(
          google.LatLng(minimumLatitude, minimumLongitude),
          14,
        ),
      );
      return;
    }
    await controller.animateCamera(
      google.CameraUpdate.newLatLngBounds(
        google.LatLngBounds(
          southwest: google.LatLng(minimumLatitude, minimumLongitude),
          northeast: google.LatLng(maximumLatitude, maximumLongitude),
        ),
        compact ? 42 : 70,
      ),
    );
  }
}

class _RoutePlaceCard extends StatelessWidget {
  const _RoutePlaceCard({required this.place, required this.onTap});
  final Place place;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Ink(
            height: 86,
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
                  child: SizedBox.square(
                    dimension: 68,
                    child: PlaceCoverImage(place: place),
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
                        style: AppTypography.cardTitle,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${place.city} · ${place.countryCode}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.supporting.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 4),
                      PlaceRatingBadge(placeId: place.id, compact: true),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded),
              ],
            ),
          ),
        ),
      );
}
