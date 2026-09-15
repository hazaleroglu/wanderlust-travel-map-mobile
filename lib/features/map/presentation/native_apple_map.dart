import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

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

  Future<Offset> getScreenCoordinate(double latitude, double longitude) async {
    final value = await _channel.invokeMapMethod<String, dynamic>(
      'getScreenCoordinate',
      {'latitude': latitude, 'longitude': longitude},
    );
    return Offset(
      (value?['x'] as num?)?.toDouble() ?? 0,
      (value?['y'] as num?)?.toDouble() ?? 0,
    );
  }
}

class NativeAppleMap extends StatefulWidget {
  const NativeAppleMap({
    required this.markers,
    required this.onMapCreated,
    required this.onMarkerTap,
    super.key,
  });

  final List<NativeAppleMapMarker> markers;
  final ValueChanged<NativeAppleMapController> onMapCreated;
  final ValueChanged<String> onMarkerTap;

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
  }

  List<Map<String, Object>> get _serializedMarkers =>
      widget.markers.map((marker) => marker.toJson()).toList(growable: false);

  @override
  Widget build(BuildContext context) => UiKitView(
        viewType: 'wanderlust/native_apple_map',
        creationParamsCodec: const StandardMessageCodec(),
        creationParams: {
          'latitude': 36.6217,
          'longitude': 29.1164,
          'zoom': 5.0,
          'markers': _serializedMarkers,
        },
        onPlatformViewCreated: (id) {
          final channel = MethodChannel('wanderlust/native_apple_map_$id');
          _channel = channel;
          channel.setMethodCallHandler((call) async {
            if (call.method == 'markerTapped') {
              widget.onMarkerTap(call.arguments as String);
            }
          });
          widget.onMapCreated(NativeAppleMapController(channel));
        },
      );
}
