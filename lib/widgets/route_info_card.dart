import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/route_model.dart';

class RouteInfoCard extends StatelessWidget {
  final RouteInfo route;
  final VoidCallback onClear;

  const RouteInfoCard({super.key, required this.route, required this.onClear});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF111827),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF1F2937)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.5),
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                width: 4,
                height: 40,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xFF3B82F6), Color(0xFF10B981)],
                  ),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'OPTIMAL ROUTE FOUND',
                      style: GoogleFonts.spaceGrotesk(
                        color: const Color(0xFF3B82F6),
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.5,
                      ),
                    ),
                    Text(
                      'Fastest driving path',
                      style: GoogleFonts.spaceGrotesk(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: onClear,
                icon: const Icon(Icons.close, color: Color(0xFF6B7280)),
                style: IconButton.styleFrom(
                  backgroundColor: const Color(0xFF1F2937),
                  fixedSize: const Size(36, 36),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _StatBox(
                icon: Icons.route,
                value: route.distanceKm >= 1
                    ? '${route.distanceKm.toStringAsFixed(1)} km'
                    : '${(route.distanceKm * 1000).toStringAsFixed(0)} m',
                label: 'Distance',
                color: const Color(0xFF3B82F6),
              ),
              const SizedBox(width: 12),
              _StatBox(
                icon: Icons.schedule,
                value: route.durationMinutes >= 60
                    ? '${(route.durationMinutes / 60).floor()}h ${route.durationMinutes % 60}m'
                    : '${route.durationMinutes} min',
                label: 'Est. Time',
                color: const Color(0xFF10B981),
              ),
              const SizedBox(width: 12),
              _StatBox(
                icon: Icons.speed,
                value: route.durationMinutes > 0
                    ? '${(route.distanceKm / (route.durationMinutes / 60)).toStringAsFixed(0)} km/h'
                    : '--',
                label: 'Avg Speed',
                color: const Color(0xFFF59E0B),
              ),
            ],
          ),
        ],
      ),
    ).animate().slideY(begin: 1, end: 0, duration: 400.ms, curve: Curves.easeOut).fadeIn();
  }
}

class _StatBox extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  final Color color;

  const _StatBox({
    required this.icon,
    required this.value,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.2)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 18),
            const SizedBox(height: 6),
            Text(
              value,
              style: GoogleFonts.spaceGrotesk(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
              textAlign: TextAlign.center,
            ),
            Text(
              label,
              style: GoogleFonts.spaceGrotesk(
                color: const Color(0xFF6B7280),
                fontSize: 10,
              ),
            ),
          ],
        ),
      ),
    );
  }
}