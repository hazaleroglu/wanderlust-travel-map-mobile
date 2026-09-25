import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart' as google;
import 'package:wanderlust_mobile/app/theme/app_theme.dart';
import 'package:wanderlust_mobile/features/content/presentation/content_controller.dart';
import 'package:wanderlust_mobile/features/map/presentation/native_apple_map.dart';
import 'package:wanderlust_mobile/features/routes/domain/smart_route.dart';

class RouteStartMapPicker extends ConsumerStatefulWidget {
  const RouteStartMapPicker({required this.initialStart, super.key});

  final RouteStart? initialStart;

  @override
  ConsumerState<RouteStartMapPicker> createState() =>
      _RouteStartMapPickerState();
}

class _RouteStartMapPickerState extends ConsumerState<RouteStartMapPicker> {
  late double? _latitude = widget.initialStart?.latitude;
  late double? _longitude = widget.initialStart?.longitude;
  @override
  Widget build(BuildContext context) {
    final content = ref.watch(appContentProvider).valueOrFallback;
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Text(content.text('routes.mapPicker.title')),
        backgroundColor: AppColors.background.withValues(alpha: .88),
      ),
      body: Stack(
        children: [
          Positioned.fill(child: _buildMap()),
          Positioned(
            left: 18,
            right: 18,
            bottom: MediaQuery.viewPaddingOf(context).bottom + 22,
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.touch_app_rounded,
                        color: AppColors.cyan,
                      ),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Text(
                          content.text('routes.mapPicker.instruction'),
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      _latitude == null
                          ? content.text('routes.mapPicker.noSelection')
                          : '${_latitude!.toStringAsFixed(5)}, ${_longitude!.toStringAsFixed(5)}',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  const SizedBox(height: 13),
                  FilledButton.icon(
                    onPressed: _latitude == null
                        ? null
                        : () => Navigator.pop(
                              context,
                              RouteStart(
                                name: content.text(
                                  'routes.mapPicker.selectedName',
                                ),
                                latitude: _latitude!,
                                longitude: _longitude!,
                              ),
                            ),
                    icon: const Icon(Icons.check_rounded),
                    label: Text(content.text('routes.mapPicker.usePoint')),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMap() {
    if (defaultTargetPlatform == TargetPlatform.android) {
      return google.GoogleMap(
        initialCameraPosition: google.CameraPosition(
          target: google.LatLng(
            _latitude ?? 39.0,
            _longitude ?? 35.0,
          ),
          zoom: _latitude == null ? 5 : 13,
        ),
        myLocationEnabled: true,
        myLocationButtonEnabled: false,
        zoomControlsEnabled: false,
        onTap: (coordinate) => _select(
          coordinate.latitude,
          coordinate.longitude,
        ),
        markers: _latitude == null
            ? const {}
            : {
                google.Marker(
                  markerId: const google.MarkerId('route-start'),
                  position: google.LatLng(_latitude!, _longitude!),
                ),
              },
      );
    }
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      return NativeAppleMap(
        onMapCreated: (controller) {
          controller.moveCamera(
            _latitude ?? 39.0,
            _longitude ?? 35.0,
            _latitude == null ? 5 : 13,
          );
        },
        onMapTap: () {},
        onCoordinateTap: _select,
        onMarkerTap: (_) {},
        markers: _latitude == null
            ? const []
            : [
                NativeAppleMapMarker(
                  id: 'route-start',
                  latitude: _latitude!,
                  longitude: _longitude!,
                  title: ref
                      .read(appContentProvider)
                      .valueOrFallback
                      .text('routes.mapPicker.markerTitle'),
                  subtitle: ref
                      .read(appContentProvider)
                      .valueOrFallback
                      .text('routes.mapPicker.markerSubtitle'),
                  hue: 168,
                  iconName: 'location.fill',
                  favorite: false,
                  visited: false,
                ),
              ],
      );
    }
    return ColoredBox(
      color: AppColors.background,
      child: Center(
        child: Text(
          ref
              .read(appContentProvider)
              .valueOrFallback
              .text('routes.mapPicker.unsupported'),
        ),
      ),
    );
  }

  void _select(double latitude, double longitude) {
    setState(() {
      _latitude = latitude;
      _longitude = longitude;
    });
  }
}
