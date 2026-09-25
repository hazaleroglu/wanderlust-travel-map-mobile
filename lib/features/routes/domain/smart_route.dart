import 'package:wanderlust_mobile/features/places/domain/place.dart';

class RouteStart {
  const RouteStart({
    required this.name,
    required this.latitude,
    required this.longitude,
    this.isCurrentLocation = false,
  });

  final String name;
  final double latitude;
  final double longitude;
  final bool isCurrentLocation;
}

class SmartRouteMetadata {
  const SmartRouteMetadata({
    required this.distanceKm,
    required this.visitHours,
    required this.drivingHours,
  });

  final int distanceKm;
  final double visitHours;
  final double drivingHours;

  double get totalHours => visitHours + drivingHours;
}

class SmartTravelRoute {
  const SmartTravelRoute({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.emoji,
    required this.colorValue,
    required this.start,
    required this.places,
    required this.metadata,
  });

  final String id;
  final String title;
  final String subtitle;
  final String emoji;
  final int colorValue;
  final RouteStart start;
  final List<Place> places;
  final SmartRouteMetadata metadata;
}
