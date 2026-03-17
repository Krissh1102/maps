import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import '../models/route_model.dart';

class RoutingService {
  // OSRM - free, open-source routing engine, no API key required
  static const String _osrmBase = 'https://router.project-osrm.org/route/v1/driving';
  // Nominatim - free geocoding from OpenStreetMap, no API key required
  static const String _nominatimBase = 'https://nominatim.openstreetmap.org';

  /// Geocode a place name to coordinates
  static Future<LocationPoint?> geocodeAddress(String address) async {
    final uri = Uri.parse(
      '$_nominatimBase/search?q=${Uri.encodeComponent(address)}&format=json&limit=1',
    );

    try {
      final response = await http.get(uri, headers: {
        'User-Agent': 'FlutterRouteFinderApp/1.0',
        'Accept-Language': 'en',
      });

      if (response.statusCode == 200) {
        final List data = jsonDecode(response.body);
        if (data.isNotEmpty) {
          final place = data[0];
          return LocationPoint(
            name: place['display_name'] ?? address,
            coordinates: LatLng(
              double.parse(place['lat']),
              double.parse(place['lon']),
            ),
          );
        }
      }
    } catch (e) {
      // ignore – handled by caller
    }
    return null;
  }

  /// Fetch the optimal driving route between two coordinates using OSRM
  static Future<RouteInfo?> getOptimalRoute(
    LatLng start,
    LatLng end,
  ) async {
    final url =
        '$_osrmBase/${start.longitude},${start.latitude};${end.longitude},${end.latitude}'
        '?overview=full&geometries=geojson&steps=true';

    try {
      final response = await http.get(Uri.parse(url));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        if (data['code'] == 'Ok' && data['routes'].isNotEmpty) {
          final route = data['routes'][0];
          final geometry = route['geometry'];
          final coords = geometry['coordinates'] as List;

          final points = coords
              .map((c) => LatLng(c[1].toDouble(), c[0].toDouble()))
              .toList();

          final distanceM = (route['distance'] as num).toDouble();
          final durationS = (route['duration'] as num).toDouble();

          // Extract route summary from legs
          final legs = route['legs'] as List;
          String summary = 'Optimal route';
          if (legs.isNotEmpty) {
            final steps = legs[0]['steps'] as List;
            if (steps.isNotEmpty) {
              final firstStep = steps[0];
              summary = firstStep['maneuver']?['type'] ?? 'Optimal route';
            }
          }

          return RouteInfo(
            points: points,
            distanceKm: distanceM / 1000,
            durationMinutes: (durationS / 60).ceil(),
            summary: summary,
          );
        }
      }
    } catch (e) {
      // ignore – handled by caller
    }
    return null;
  }

  /// Reverse geocode coordinates to an address string
  static Future<String> reverseGeocode(LatLng point) async {
    final uri = Uri.parse(
      '$_nominatimBase/reverse?lat=${point.latitude}&lon=${point.longitude}&format=json',
    );

    try {
      final response = await http.get(uri, headers: {
        'User-Agent': 'FlutterRouteFinderApp/1.0',
      });

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['display_name'] ?? 'Unknown location';
      }
    } catch (_) {}
    return '${point.latitude.toStringAsFixed(4)}, ${point.longitude.toStringAsFixed(4)}';
  }
}