import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart' as google;
import 'package:url_launcher/url_launcher.dart';
import 'package:wanderlust_mobile/app/theme/app_theme.dart';
import 'package:wanderlust_mobile/app/widgets/app_widgets.dart';
import 'package:wanderlust_mobile/features/content/domain/app_content.dart';
import 'package:wanderlust_mobile/features/content/presentation/content_controller.dart';
import 'package:wanderlust_mobile/features/map/presentation/native_apple_map.dart';
import 'package:wanderlust_mobile/features/places/domain/place.dart';
import 'package:wanderlust_mobile/features/routes/application/day_navigation_uri.dart';
import 'package:wanderlust_mobile/features/routes/domain/smart_route.dart';

class DayRoutePreviewScreen extends ConsumerWidget {
  const DayRoutePreviewScreen({
    required this.title,
    required this.start,
    required this.stops,
    super.key,
  });

  final String title;
  final RouteStart? start;
  final List<Place> stops;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final content = ref.watch(appContentProvider).valueOrFallback;
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Text(content.text('routes.preview.title')),
        backgroundColor:
            Theme.of(context).scaffoldBackgroundColor.withValues(alpha: .90),
      ),
      body: Stack(
        children: [
          Positioned.fill(child: _RoutePreviewMap(start: start, stops: stops)),
          Positioned(
            left: 18,
            right: 18,
            bottom: MediaQuery.viewPaddingOf(context).bottom + 18,
            child: AppCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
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
                      itemCount: stops.length,
                      separatorBuilder: (_, __) => const Icon(
                        Icons.chevron_right_rounded,
                        size: 17,
                        color: AppColors.textMuted,
                      ),
                      itemBuilder: (context, index) => Chip(
                        avatar: CircleAvatar(
                          backgroundColor: AppColors.cyan,
                          child: Text(
                            '${index + 1}',
                            style: AppTypography.caption.copyWith(
                              color: AppColors.background,
                            ),
                          ),
                        ),
                        label: Text(
                          stops[index].name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        visualDensity: VisualDensity.compact,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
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
        ],
      ),
    );
  }

  Future<void> _openExternalMap(
    BuildContext context,
    AppContent content,
  ) async {
    final uri = buildDayNavigationUri(start: start, stops: stops);
    final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!opened && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(content.text('routes.mapOpenError'))),
      );
    }
  }
}

class _RoutePreviewMap extends StatelessWidget {
  const _RoutePreviewMap({required this.start, required this.stops});

  final RouteStart? start;
  final List<Place> stops;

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
        polylines: {
          google.Polyline(
            polylineId: const google.PolylineId('day-route'),
            points: [
              for (final point in _coordinates)
                google.LatLng(point.latitude, point.longitude),
            ],
            color: AppColors.cyan,
            width: 5,
          ),
        },
        onMapCreated: _fitGoogleRoute,
      );
    }
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      return NativeAppleMap(
        markers: _appleMarkers,
        routeCoordinates: _coordinates,
        fitRoute: true,
        onMapCreated: (_) {},
        onMarkerTap: (_) {},
        onMapTap: () {},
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
            icon: google.BitmapDescriptor.defaultMarkerWithHue(
              google.BitmapDescriptor.hueCyan,
            ),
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
            hue: 174,
            iconName: index == stops.length - 1
                ? 'flag.checkered'
                : 'mappin.and.ellipse',
            favorite: false,
            visited: false,
            clusterable: false,
          ),
      ];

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
        70,
      ),
    );
  }
}
