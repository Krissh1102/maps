import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:latlong2/latlong.dart';
import 'package:maps/services/route_service.dart';
import '../models/route_model.dart';
import '../widgets/location_search_field.dart';
import '../widgets/route_info_card.dart' hide LocationSearchField;

class RouteMapScreen extends StatefulWidget {
  const RouteMapScreen({super.key});

  @override
  State<RouteMapScreen> createState() => _RouteMapScreenState();
}

class _RouteMapScreenState extends State<RouteMapScreen>
    with TickerProviderStateMixin {
  final MapController _mapController = MapController();
  final TextEditingController _startController = TextEditingController();
  final TextEditingController _endController = TextEditingController();

  LocationPoint? _startPoint;
  LocationPoint? _endPoint;
  RouteInfo? _routeInfo;

  bool _isLoading = false;
  bool _panelExpanded = true;
  String? _errorMessage;

  // Default center: Mumbai, India (near Pune)
  LatLng _mapCenter = const LatLng(19.076, 72.877);
  double _mapZoom = 11;

  @override
  void dispose() {
    _startController.dispose();
    _endController.dispose();
    super.dispose();
  }

  Future<void> _findRoute() async {
    if (_startPoint == null || _endPoint == null) {
      setState(() => _errorMessage = 'Please select both start and end locations');
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _routeInfo = null;
    });

    try {
      final route = await RoutingService.getOptimalRoute(
        _startPoint!.coordinates,
        _endPoint!.coordinates,
      );

      if (route != null) {
        setState(() {
          _routeInfo = route;
          _isLoading = false;
          _panelExpanded = false;
        });
        _fitMapToRoute(route.points);
      } else {
        setState(() {
          _isLoading = false;
          _errorMessage = 'No route found. Try different locations.';
        });
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
        _errorMessage = 'Failed to fetch route. Check your connection.';
      });
    }
  }

  void _fitMapToRoute(List<LatLng> points) {
    if (points.isEmpty) return;

    double minLat = points.first.latitude;
    double maxLat = points.first.latitude;
    double minLng = points.first.longitude;
    double maxLng = points.first.longitude;

    for (final p in points) {
      if (p.latitude < minLat) minLat = p.latitude;
      if (p.latitude > maxLat) maxLat = p.latitude;
      if (p.longitude < minLng) minLng = p.longitude;
      if (p.longitude > maxLng) maxLng = p.longitude;
    }

    final bounds = LatLngBounds(
      LatLng(minLat, minLng),
      LatLng(maxLat, maxLng),
    );

    _mapController.fitCamera(
      CameraFit.bounds(
        bounds: bounds,
        padding: const EdgeInsets.fromLTRB(40, 160, 40, 220),
      ),
    );
  }

  void _clearRoute() {
    setState(() {
      _routeInfo = null;
      _startPoint = null;
      _endPoint = null;
      _startController.clear();
      _endController.clear();
      _panelExpanded = true;
      _errorMessage = null;
    });
  }

  void _swapLocations() {
    final tempController = _startController.text;
    final tempPoint = _startPoint;
    setState(() {
      _startController.text = _endController.text;
      _endController.text = tempController;
      _startPoint = _endPoint;
      _endPoint = tempPoint;
      _routeInfo = null;
      _errorMessage = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF080C14),
      body: Stack(
        children: [
          // ── Map ─────────────────────────────────────────────
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _mapCenter,
              initialZoom: _mapZoom,
              onTap: (_, point) => _handleMapTap(point),
            ),
            children: [
              // Dark tile layer from CartoDB
              TileLayer(
                urlTemplate:
                    'https://{s}.basemaps.cartocdn.com/dark_all/{z}/{x}/{y}{r}.png',
                subdomains: const ['a', 'b', 'c', 'd'],
                userAgentPackageName: 'com.example.flutter_route_app',
              ),

              // Route polyline
              if (_routeInfo != null) ...[
                // Glow effect (wider, semi-transparent)
                PolylineLayer(
                  polylines: [
                    Polyline(
                      points: _routeInfo!.points,
                      strokeWidth: 10,
                      color: const Color(0xFF3B82F6).withOpacity(0.25),
                      borderColor: Colors.transparent,
                      borderStrokeWidth: 0,
                    ),
                  ],
                ),
                // Main route line
                PolylineLayer(
                  polylines: [
                    Polyline(
                      points: _routeInfo!.points,
                      strokeWidth: 4,
                      color: const Color(0xFF3B82F6),
                      borderColor: const Color(0xFF1D4ED8),
                      borderStrokeWidth: 1,
                    ),
                  ],
                ),
              ],

              // Markers
              MarkerLayer(
                markers: [
                  if (_startPoint != null)
                    Marker(
                      point: _startPoint!.coordinates,
                      width: 48,
                      height: 56,
                      child: _buildMarker(
                        color: const Color(0xFF10B981),
                        icon: Icons.trip_origin,
                        label: 'A',
                      ),
                    ),
                  if (_endPoint != null)
                    Marker(
                      point: _endPoint!.coordinates,
                      width: 48,
                      height: 56,
                      child: _buildMarker(
                        color: const Color(0xFFEF4444),
                        icon: Icons.place,
                        label: 'B',
                      ),
                    ),
                ],
              ),
            ],
          ),

          // ── Top gradient overlay ─────────────────────────────
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 100,
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    const Color(0xFF080C14).withOpacity(0.8),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),

          // ── App Bar ─────────────────────────────────────────
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF111827).withOpacity(0.95),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFF1F2937)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: Color(0xFF3B82F6),
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'ROUTE FINDER',
                          style: GoogleFonts.spaceGrotesk(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ).animate().fadeIn(duration: 600.ms).slideX(begin: -0.2),
                  const Spacer(),
                  // Map style hint
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF111827).withOpacity(0.95),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFF1F2937)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.map_outlined,
                            color: Color(0xFF6B7280), size: 14),
                        const SizedBox(width: 6),
                        Text(
                          'OpenStreetMap',
                          style: GoogleFonts.spaceGrotesk(
                            color: const Color(0xFF6B7280),
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ).animate().fadeIn(duration: 600.ms).slideX(begin: 0.2),
                ],
              ),
            ),
          ),

          // ── Tap hint (when no locations set) ────────────────
          if (_startPoint == null || _endPoint == null)
            Positioned(
              bottom: 200,
              left: 0,
              right: 0,
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF111827).withOpacity(0.8),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFF1F2937)),
                  ),
                  child: Text(
                    _startPoint == null
                        ? '📍 Tap map to set start point, or search above'
                        : '📍 Tap map to set end point, or search above',
                    style: GoogleFonts.spaceGrotesk(
                      color: const Color(0xFF9CA3AF),
                      fontSize: 12,
                    ),
                  ),
                ),
              ).animate().fadeIn(delay: 1000.ms),
            ),

          // ── Bottom Panel ─────────────────────────────────────
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Route info card
                  if (_routeInfo != null)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: RouteInfoCard(
                        route: _routeInfo!,
                        onClear: _clearRoute,
                      ),
                    ),

                  const SizedBox(height: 8),

                  // Search panel
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 350),
                    curve: Curves.easeInOut,
                    margin: const EdgeInsets.symmetric(horizontal: 16),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0D1117).withOpacity(0.97),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: const Color(0xFF1F2937)),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.6),
                          blurRadius: 30,
                          offset: const Offset(0, -8),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Drag handle + toggle
                        GestureDetector(
                          onTap: () => setState(
                              () => _panelExpanded = !_panelExpanded),
                          child: Center(
                            child: Container(
                              width: 36,
                              height: 4,
                              margin: const EdgeInsets.only(bottom: 12),
                              decoration: BoxDecoration(
                                color: const Color(0xFF374151),
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                          ),
                        ),

                        if (_panelExpanded) ...[
                          // Start field
                          LocationSearchField(
                            hint: 'Start location...',
                            accentColor: const Color(0xFF10B981),
                            icon: Icons.trip_origin,
                            controller: _startController,
                            onLocationSelected: (loc) {
                              setState(() {
                                _startPoint = loc;
                                _routeInfo = null;
                                _errorMessage = null;
                              });
                              _mapController.move(loc.coordinates, 13);
                            },
                            onLocationCleared: () => setState(() {
                              _startPoint = null;
                              _routeInfo = null;
                              _errorMessage = null;
                            }),
                          ),

                          // Connector + swap button
                          Row(
                            children: [
                              const Padding(
                                padding: EdgeInsets.only(left: 22),
                                child: SizedBox(
                                  height: 20,
                                  child: VerticalDivider(
                                    color: Color(0xFF374151),
                                    width: 1,
                                    thickness: 1,
                                  ),
                                ),
                              ),
                              const Spacer(),
                              GestureDetector(
                                onTap: _swapLocations,
                                child: Container(
                                  padding: const EdgeInsets.all(6),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF1F2937),
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                        color: const Color(0xFF374151)),
                                  ),
                                  child: const Icon(
                                    Icons.swap_vert,
                                    color: Color(0xFF9CA3AF),
                                    size: 16,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 4),
                            ],
                          ),

                          // End field
                          LocationSearchField(
                            hint: 'End location...',
                            accentColor: const Color(0xFFEF4444),
                            icon: Icons.place,
                            controller: _endController,
                            onLocationSelected: (loc) {
                              setState(() {
                                _endPoint = loc;
                                _routeInfo = null;
                                _errorMessage = null;
                              });
                              _mapController.move(loc.coordinates, 13);
                            },
                            onLocationCleared: () => setState(() {
                              _endPoint = null;
                              _routeInfo = null;
                              _errorMessage = null;
                            }),
                          ),

                          const SizedBox(height: 12),

                          // Error message
                          if (_errorMessage != null)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 8),
                              margin: const EdgeInsets.only(bottom: 8),
                              decoration: BoxDecoration(
                                color:
                                    const Color(0xFFEF4444).withOpacity(0.1),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                    color: const Color(0xFFEF4444)
                                        .withOpacity(0.3)),
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.error_outline,
                                      color: Color(0xFFEF4444), size: 16),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      _errorMessage!,
                                      style: GoogleFonts.spaceGrotesk(
                                        color: const Color(0xFFFCA5A5),
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ).animate().shake(),

                          // Find Route button
                          SizedBox(
                            width: double.infinity,
                            height: 50,
                            child: ElevatedButton(
                              onPressed: _isLoading ? null : _findRoute,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF3B82F6),
                                foregroundColor: Colors.white,
                                disabledBackgroundColor:
                                    const Color(0xFF1D4ED8).withOpacity(0.5),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                elevation: 0,
                              ),
                              child: _isLoading
                                  ? Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        const SizedBox(
                                          width: 16,
                                          height: 16,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: Colors.white,
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        Text(
                                          'Finding optimal route...',
                                          style: GoogleFonts.spaceGrotesk(
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    )
                                  : Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        const Icon(Icons.alt_route, size: 18),
                                        const SizedBox(width: 8),
                                        Text(
                                          'Find Optimal Route',
                                          style: GoogleFonts.spaceGrotesk(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 15,
                                          ),
                                        ),
                                      ],
                                    ),
                            ),
                          ),
                        ] else ...[
                          // Collapsed state - show mini summary
                          Row(
                            children: [
                              _MiniLocationChip(
                                label: _startPoint != null
                                    ? _startController.text
                                    : 'Start',
                                color: const Color(0xFF10B981),
                                icon: Icons.trip_origin,
                              ),
                              Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 8),
                                child: Icon(Icons.arrow_forward,
                                    color: const Color(0xFF6B7280), size: 16),
                              ),
                              _MiniLocationChip(
                                label: _endPoint != null
                                    ? _endController.text
                                    : 'End',
                                color: const Color(0xFFEF4444),
                                icon: Icons.place,
                              ),
                              const Spacer(),
                              GestureDetector(
                                onTap: _clearRoute,
                                child: const Icon(Icons.refresh,
                                    color: Color(0xFF6B7280), size: 20),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMarker({
    required Color color,
    required IconData icon,
    required String label,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 2.5),
            boxShadow: [
              BoxShadow(
                color: color.withOpacity(0.5),
                blurRadius: 12,
                spreadRadius: 2,
              ),
            ],
          ),
          child: Center(
            child: Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w900,
                fontSize: 14,
              ),
            ),
          ),
        ),
        Container(
          width: 2,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(1),
          ),
        ),
        Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
      ],
    ).animate().scale(
          begin: const Offset(0, 0),
          end: const Offset(1, 1),
          duration: 300.ms,
          curve: Curves.elasticOut,
        );
  }

  void _handleMapTap(LatLng point) async {
    if (_startPoint == null) {
      final name = await RoutingService.reverseGeocode(point);
      final shortName = name.split(',').take(2).join(',');
      setState(() {
        _startPoint = LocationPoint(name: name, coordinates: point);
        _startController.text = shortName;
        _routeInfo = null;
        _errorMessage = null;
      });
    } else if (_endPoint == null) {
      final name = await RoutingService.reverseGeocode(point);
      final shortName = name.split(',').take(2).join(',');
      setState(() {
        _endPoint = LocationPoint(name: name, coordinates: point);
        _endController.text = shortName;
        _routeInfo = null;
        _errorMessage = null;
      });
    }
  }
}

class _MiniLocationChip extends StatelessWidget {
  final String label;
  final Color color;
  final IconData icon;

  const _MiniLocationChip({
    required this.label,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Flexible(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 12),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                style: GoogleFonts.spaceGrotesk(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
