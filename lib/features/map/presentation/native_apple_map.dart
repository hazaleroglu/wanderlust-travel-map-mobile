import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

typedef NativeMapCoordinateTap = void Function(
  double latitude,
  double longitude,
);

class NativeMapCoordinate {
  const NativeMapCoordinate(this.latitude, this.longitude);

  final double latitude;
  final double longitude;

  Map<String, double> toJson() => {
        'latitude': latitude,
        'longitude': longitude,
      };
}

class NativeMapRouteSegment {
  const NativeMapRouteSegment({required this.coordinates, required this.argb});

  final List<NativeMapCoordinate> coordinates;
  final int argb;

  Map<String, Object> toJson() => {
        'coordinates': coordinates
            .map((coordinate) => coordinate.toJson())
            .toList(growable: false),
        'argb': argb,
      };
}

class NativeAppleMapMarker {
  const NativeAppleMapMarker({
    required this.id,
    required this.latitude,
    required this.longitude,
    required this.title,
    required this.subtitle,
    required this.hue,
    required this.iconName,
    required this.favorite,
    required this.visited,
    this.clusterable = true,
  });

  final String id;
  final double latitude;
  final double longitude;
  final String title;
  final String subtitle;
  final double hue;
  final String iconName;
  final bool favorite;
  final bool visited;
  final bool clusterable;

  Map<String, Object> toJson() => {
        'id': id,
        'latitude': latitude,
        'longitude': longitude,
        'title': title,
        'subtitle': subtitle,
        'hue': hue,
        'iconName': iconName,
        'favorite': favorite,
        'visited': visited,
        'clusterable': clusterable,
      };
}

class NativeAppleMapController {
  const NativeAppleMapController(this._channel);

  final MethodChannel _channel;

  Future<void> moveCamera(double latitude, double longitude, double zoom) =>
      _channel.invokeMethod<void>('moveCamera', {
        'latitude': latitude,
        'longitude': longitude,
        'zoom': zoom,
      });
}

class NativeAppleMap extends StatefulWidget {
  const NativeAppleMap({
    required this.markers,
    required this.onMapCreated,
    required this.onMarkerTap,
    required this.onMapTap,
    this.onCoordinateTap,
    this.routeSegments = const [],
    this.fitRoute = false,
    this.routePadding = const EdgeInsets.fromLTRB(44, 90, 44, 230),
    super.key,
  });

  final List<NativeAppleMapMarker> markers;
  final ValueChanged<NativeAppleMapController> onMapCreated;
  final ValueChanged<String> onMarkerTap;
  final VoidCallback onMapTap;
  final NativeMapCoordinateTap? onCoordinateTap;
  final List<NativeMapRouteSegment> routeSegments;
  final bool fitRoute;
  final EdgeInsets routePadding;

  @override
  State<NativeAppleMap> createState() => _NativeAppleMapState();
}

class _NativeAppleMapState extends State<NativeAppleMap> {
  MethodChannel? _channel;

  @override
  void didUpdateWidget(covariant NativeAppleMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.markers != widget.markers) {
      _channel?.invokeMethod<void>('setMarkers', _serializedMarkers);
    }
    if (oldWidget.routeSegments != widget.routeSegments ||
        oldWidget.fitRoute != widget.fitRoute ||
        oldWidget.routePadding != widget.routePadding) {
      _channel?.invokeMethod<void>('setRoute', _serializedRoute);
    }
  }

  List<Map<String, Object>> get _serializedMarkers =>
      widget.markers.map((marker) => marker.toJson()).toList(growable: false);

  Map<String, Object> get _serializedRoute => {
        'segments': widget.routeSegments
            .map((segment) => segment.toJson())
            .toList(growable: false),
        'fit': widget.fitRoute,
        'padding': {
          'top': widget.routePadding.top,
          'left': widget.routePadding.left,
          'bottom': widget.routePadding.bottom,
          'right': widget.routePadding.right,
        },
      };

  @override
  Widget build(BuildContext context) => UiKitView(
        viewType: 'wanderlust/native_apple_map',
        creationParamsCodec: const StandardMessageCodec(),
        creationParams: {
          'latitude': 36.6217,
          'longitude': 29.1164,
          'zoom': 5.0,
          'markers': _serializedMarkers,
          'route': _serializedRoute,
        },
        onPlatformViewCreated: (id) {
          final channel = MethodChannel('wanderlust/native_apple_map_$id');
          _channel = channel;
          channel.setMethodCallHandler((call) async {
            if (call.method == 'markerTapped') {
              widget.onMarkerTap(call.arguments as String);
            } else if (call.method == 'mapTapped') {
              widget.onMapTap();
              final value = Map<dynamic, dynamic>.from(call.arguments as Map);
              widget.onCoordinateTap?.call(
                (value['latitude'] as num).toDouble(),
                (value['longitude'] as num).toDouble(),
              );
            }
          });
          widget.onMapCreated(NativeAppleMapController(channel));
        },
      );
}
