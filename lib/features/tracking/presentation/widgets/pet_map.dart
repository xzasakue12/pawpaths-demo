import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/motion/motion.dart';
import '../../../../core/theme/app_theme.dart';
import '../../bloc/tracking_bloc.dart';
import '../../domain/geo.dart';
import '../../domain/models.dart';
import '../zone_style.dart';

/// Corners of a box around a circle, for fitting the camera to a zone.
List<LatLng> zoneBounds(Geofence g, {double scale = 1.15}) => [
  for (final b in const [0.0, 90.0, 180.0, 270.0])
    offsetMeters(g.center, g.radiusM * scale, b),
];

/// OpenStreetMap tiles (dark-filtered) with the safe zone, GPS accuracy
/// circle, trail and markers on top.
class PetMap extends StatelessWidget {
  const PetMap({
    required this.controller,
    required this.onUserGesture,
    required this.onReady,
    super.key,
  });

  final MapController controller;
  final VoidCallback onUserGesture;
  final VoidCallback onReady;

  @override
  Widget build(BuildContext context) {
    final showTiles = getIt<AppConfig>().showMapTiles;
    final initial = context.read<TrackingBloc>().state.geofence;

    return FlutterMap(
      mapController: controller,
      options: MapOptions(
        initialCenter: initial.center,
        initialZoom: 16,
        initialCameraFit: CameraFit.coordinates(
          coordinates: zoneBounds(initial),
          padding: const EdgeInsets.fromLTRB(24, 110, 24, 24),
        ),
        minZoom: 12,
        maxZoom: 19,
        backgroundColor: const Color(0xFF141922),
        interactionOptions: const InteractionOptions(
          flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
        ),
        onMapReady: onReady,
        onPositionChanged: (camera, hasGesture) {
          if (hasGesture) onUserGesture();
        },
      ),
      children: [
        if (showTiles)
          _darkTiles(
            context,
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'dev.xzasakue12.pawpaths',
              maxNativeZoom: 19,
              panBuffer: 0,
            ),
          ),
        BlocBuilder<TrackingBloc, TrackingState>(
          buildWhen: (a, b) =>
              a.geofence != b.geofence || a.zone != b.zone || a.fix != b.fix,
          builder: (context, state) {
            final g = state.geofence;
            final zoneColor = zoneColorOf(state);
            final margin = state.fix == null
                ? 0.0
                : math.min(state.fix!.accuracyM, g.radiusM * 0.1);
            final innerRadius = math.max(10.0, g.radiusM - margin);
            return CircleLayer(
              circles: [
                if (g.enabled)
                  CircleMarker(
                    point: g.center,
                    radius: g.radiusM,
                    useRadiusInMeter: true,
                    color: zoneColor.withValues(alpha: 0.10),
                    borderColor: zoneColor.withValues(alpha: 0.85),
                    borderStrokeWidth: 2,
                  ),
                if (g.enabled && state.isTracking && margin > 1)
                  CircleMarker(
                    point: g.center,
                    radius: innerRadius,
                    useRadiusInMeter: true,
                    color: Colors.transparent,
                    borderColor: AppTheme.amber.withValues(alpha: 0.42),
                    borderStrokeWidth: 1.2,
                  ),
                if (state.fix != null)
                  CircleMarker(
                    point: state.fix!.position,
                    radius: state.fix!.accuracyM,
                    useRadiusInMeter: true,
                    color: AppTheme.info.withValues(alpha: 0.14),
                    borderColor: AppTheme.info.withValues(alpha: 0.45),
                    borderStrokeWidth: 1,
                  ),
              ],
            );
          },
        ),
        BlocBuilder<TrackingBloc, TrackingState>(
          buildWhen: (a, b) => a.trail != b.trail,
          builder: (context, state) {
            if (state.trail.length < 2) return const SizedBox.shrink();
            return PolylineLayer(
              polylines: [
                Polyline(
                  points: state.trail,
                  strokeWidth: 4,
                  gradientColors: [
                    AppTheme.amber.withValues(alpha: 0.05),
                    AppTheme.amber.withValues(alpha: 0.9),
                  ],
                ),
              ],
            );
          },
        ),
        BlocBuilder<TrackingBloc, TrackingState>(
          buildWhen: (a, b) =>
              a.geofence.center != b.geofence.center ||
              a.fix?.position != b.fix?.position ||
              a.zone != b.zone ||
              a.status != b.status,
          builder: (context, state) => MarkerLayer(
            markers: [
              Marker(
                point: state.geofence.center,
                width: 30,
                height: 30,
                child: const _HomeMarker(),
              ),
              if (state.fix != null)
                Marker(
                  point: state.fix!.position,
                  width: 64,
                  height: 64,
                  child: _PetMarker(
                    color: zoneColorOf(state),
                    live: state.isTracking,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Inverts the light OSM style into a dark map, then dims it slightly so the
/// amber and teal overlays stand out.
Widget _darkTiles(BuildContext context, Widget tiles) {
  return ColorFiltered(
    colorFilter: const ColorFilter.matrix(<double>[
      0.78, 0, 0, 0, 0, //
      0, 0.80, 0, 0, 0,
      0, 0, 0.86, 0, 0,
      0, 0, 0, 1, 0,
    ]),
    child: darkModeTilesContainerBuilder(context, tiles),
  );
}

class _HomeMarker extends StatelessWidget {
  const _HomeMarker();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.canvas,
        shape: BoxShape.circle,
        border: Border.all(color: AppTheme.amber, width: 2),
        boxShadow: const [BoxShadow(color: Colors.black54, blurRadius: 8)],
      ),
      child: const Icon(Icons.home_rounded, size: 16, color: AppTheme.amber),
    );
  }
}

/// Pet dot with a soft radar pulse while tracking.
class _PetMarker extends StatefulWidget {
  const _PetMarker({required this.color, required this.live});

  final Color color;
  final bool live;

  @override
  State<_PetMarker> createState() => _PetMarkerState();
}

class _PetMarkerState extends State<_PetMarker>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(covariant _PetMarker oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  void _sync() {
    final animate = widget.live && !Motion.reduced(context);
    if (animate && !_pulse.isAnimating) {
      _pulse.repeat();
    } else if (!animate && _pulse.isAnimating) {
      _pulse
        ..stop()
        ..value = 0;
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.color;
    return AnimatedBuilder(
      animation: _pulse,
      builder: (context, child) {
        final t = _pulse.value;
        return Stack(
          alignment: Alignment.center,
          children: [
            if (_pulse.isAnimating)
              Container(
                width: 26 + 38 * t,
                height: 26 + 38 * t,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: color.withValues(alpha: 0.35 * (1 - t)),
                ),
              ),
            child!,
          ],
        );
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 2.5),
          boxShadow: [
            BoxShadow(color: color.withValues(alpha: 0.6), blurRadius: 12),
          ],
        ),
        child: const Icon(Icons.pets_rounded, size: 14, color: AppTheme.canvas),
      ),
    );
  }
}
