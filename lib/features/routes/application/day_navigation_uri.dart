import 'package:flutter/foundation.dart';
import 'package:wanderlust_mobile/features/places/domain/place.dart';
import 'package:wanderlust_mobile/features/routes/domain/road_route.dart';
import 'package:wanderlust_mobile/features/routes/domain/smart_route.dart';

Uri buildDayNavigationUri({
  required RouteStart? start,
  required List<Place> stops,
  TargetPlatform? platform,
  bool appleDirectionsUrl = true,
  RouteTravelMode mode = RouteTravelMode.driving,
}) {
  final walking = mode == RouteTravelMode.walking;
  if (stops.isEmpty) {
    throw ArgumentError.value(stops, 'stops', 'En az bir durak gerekli.');
  }

  final destination = stops.last;
  final waypoints = stops.take(stops.length - 1).map(_coordinate).join('|');

  final isIOS = (platform ?? defaultTargetPlatform) == TargetPlatform.iOS;
  if (isIOS && !appleDirectionsUrl) {
    // Legacy Apple Maps links have no waypoint support, so they navigate
    // straight to the day's final stop.
    return Uri.https('maps.apple.com', '/', {
      if (start != null) 'saddr': _startCoordinate(start),
      'daddr': _coordinate(destination),
      'dirflg': walking ? 'w' : 'd',
    });
  }

  if (isIOS) {
    return Uri.https('maps.apple.com', '/directions', {
      if (start != null) 'source': _startDescriptor(start),
      'destination': _placeDescriptor(destination),
      if (stops.length > 1)
        'waypoint': stops.take(stops.length - 1).map(_placeDescriptor).toList(
              growable: false,
            ),
      'mode': walking ? 'walking' : 'driving',
    });
  }

  return Uri.https('www.google.com', '/maps/dir/', {
    'api': '1',
    if (start != null) 'origin': _startCoordinate(start),
    'destination': _coordinate(destination),
    if (waypoints.isNotEmpty) 'waypoints': waypoints,
    'travelmode': walking ? 'walking' : 'driving',
  });
}

String _placeDescriptor(Place place) =>
    '${place.latitude},${place.longitude} (${place.name}, ${place.city}, ${place.countryCode})';

String _startDescriptor(RouteStart start) =>
    '${start.latitude},${start.longitude} (${start.name})';

String _coordinate(Place place) => '${place.latitude},${place.longitude}';

String _startCoordinate(RouteStart start) =>
    '${start.latitude},${start.longitude}';
