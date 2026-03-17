import 'package:latlong2/latlong.dart';

class RouteInfo {
  final List<LatLng> points;
  final double distanceKm;
  final int durationMinutes;
  final String summary;

  RouteInfo({
    required this.points,
    required this.distanceKm,
    required this.durationMinutes,
    required this.summary,
  });
}

class LocationPoint {
  final String name;
  final LatLng coordinates;

  LocationPoint({required this.name, required this.coordinates});
}