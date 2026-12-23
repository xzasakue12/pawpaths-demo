import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/motion/motion.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/ui.dart';
import '../../pets/bloc/pets_cubit.dart';
import '../bloc/tracking_bloc.dart';
import '../domain/geo.dart';
import '../domain/models.dart';
import 'widgets/pet_map.dart';
import 'widgets/safe_zone_sheet.dart';
import 'widgets/tracking_settings_sheet.dart';
import 'zone_style.dart';

class TrackingPage extends StatefulWidget {
  const TrackingPage({super.key});

  @override
  State<TrackingPage> createState() => _TrackingPageState();
}

class _TrackingPageState extends State<TrackingPage> {
  final _map = MapController();
  bool _follow = false;
  bool _mapReady = false;

  @override
  void dispose() {
    _map.dispose();
    super.dispose();
  }

  MapCamera? get _camera => _mapReady ? _map.camera : null;

  void _fitZone(Geofence g) {
    if (_camera == null) return;
    _map.fitCamera(
      CameraFit.coordinates(
        coordinates: zoneBounds(g),
        padding: const EdgeInsets.fromLTRB(24, 110, 24, 24),
      ),
    );
  }

  /// Keeps the pet on screen: follows it in follow mode, otherwise only pans
  /// when it would leave the visible map.
  void _onFix(GpsFix fix) {
    final camera = _camera;
    if (camera == null) return;
    if (_follow || !_inComfortArea(camera, fix.position)) {
      _map.move(fix.position, camera.zoom);
    }
  }

  /// True while the pet is clear of the map edges and of the top bar /
  /// alert banner, so the camera only recentres when the pet nears them.
  static bool _inComfortArea(MapCamera camera, LatLng p) {
    final o = camera.latLngToScreenOffset(p);
    final s = camera.size;
    return o.dx > 48 &&
        o.dx < s.width - 84 &&
        o.dy > 150 &&
        o.dy < s.height - 48;
  }

  void _toggleFollow() {
    final fix = context.read<TrackingBloc>().state.fix;
    setState(() => _follow = !_follow);
    if (_follow && fix != null && _camera != null) {
      _map.move(fix.position, _map.camera.zoom < 16 ? 17 : _map.camera.zoom);
    }
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocListener(
      listeners: [
        BlocListener<TrackingBloc, TrackingState>(
          listenWhen: (a, b) => a.fix != b.fix && b.fix != null,
          listener: (_, s) => _onFix(s.fix!),
        ),
        BlocListener<TrackingBloc, TrackingState>(
          listenWhen: (a, b) => a.geofence.center != b.geofence.center,
          listener: (_, s) => _fitZone(s.geofence),
        ),
        BlocListener<TrackingBloc, TrackingState>(
          listenWhen: (a, b) =>
              b.events.isNotEmpty &&
              a.events.firstOrNull?.id != b.events.first.id,
          listener: (context, s) {
            final e = s.events.first;
            final text = switch (e.type) {
              ActivityType.returned => '${e.petName} is back inside the zone',
              ActivityType.autoStopped =>
                'Tracking stopped: ${s.settings.maxDurationMin} min limit reached',
              _ => null,
            };
            if (text == null) return;
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(SnackBar(content: Text(text)));
          },
        ),
      ],
      child: Scaffold(
        body: Column(
          children: [
            Expanded(
              child: Stack(
                children: [
                  Positioned.fill(
                    child: PetMap(
                      controller: _map,
                      onReady: () => _mapReady = true,
                      onUserGesture: () {
                        if (_follow) setState(() => _follow = false);
                      },
                    ),
                  ),
                  // Fade the map under the status bar and top controls.
                  const Positioned(
                    left: 0,
                    right: 0,
                    top: 0,
                    height: 130,
                    child: IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Color(0xE6080B0F), Color(0x00080B0F)],
                          ),
                        ),
                      ),
                    ),
                  ),
                  const Positioned(
                    left: 12,
                    right: 12,
                    top: 0,
                    child: SafeArea(bottom: false, child: _TopBar()),
                  ),
                  Positioned(
                    right: 12,
                    bottom: 30,
                    child: _MapButtons(
                      follow: _follow,
                      onFollow: _toggleFollow,
                      onFitZone: () {
                        setState(() => _follow = false);
                        _fitZone(context.read<TrackingBloc>().state.geofence);
                      },
                    ),
                  ),
                  const Positioned(left: 10, bottom: 28, child: _TelemetryHud()),
                  const Positioned(left: 8, bottom: 6, child: _Attribution()),
                ],
              ),
            ),
            const _ControlPanel(),
          ],
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar();

  @override
  Widget build(BuildContext context) {
    final state = context.watch<TrackingBloc>().state;
    final activePet = context.select((PetsCubit c) => c.state.activePet);
    final name = state.isTracking ? state.petName : activePet?.name ?? 'No pet';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 6),
        Row(
          children: [
            Material(
              color: AppTheme.surface.withValues(alpha: 0.92),
              shape: const StadiumBorder(
                side: BorderSide(color: AppTheme.border),
              ),
              child: InkWell(
                customBorder: const StadiumBorder(),
                onTap: () => context.go('/pets'),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(6, 6, 14, 6),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const CircleAvatar(
                        radius: 14,
                        backgroundColor: Color(0x33F5B83D),
                        child: Icon(
                          Icons.pets_rounded,
                          size: 15,
                          color: AppTheme.amber,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        name,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const Spacer(),
            StatusPill(
              label: zoneLabelOf(state),
              color: zonePillColorOf(state),
            ),
          ],
        ),
        const SizedBox(height: 10),
        AnimatedSwitcher(
          duration: Motion.of(context, const Duration(milliseconds: 280)),
          transitionBuilder: (child, a) => SizeTransition(
            sizeFactor: a,
            axisAlignment: -1,
            child: FadeTransition(opacity: a, child: child),
          ),
          child: state.alertActive
              ? _AlertBanner(key: const ValueKey('alert'), state: state)
              : const SizedBox(width: double.infinity),
        ),
      ],
    );
  }
}

class _AlertBanner extends StatelessWidget {
  const _AlertBanner({required this.state, super.key});

  final TrackingState state;

  @override
  Widget build(BuildContext context) {
    final d = state.distanceFromCenterM ?? 0;
    final exit = state.events.where((e) => e.type == ActivityType.exited);
    final since = exit.isEmpty ? null : exit.first.time;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
      decoration: BoxDecoration(
        color: const Color(0xFF3A1518),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.danger.withValues(alpha: 0.6)),
        boxShadow: [
          BoxShadow(
            color: AppTheme.danger.withValues(alpha: 0.25),
            blurRadius: 18,
          ),
        ],
      ),
      child: Row(
        children: [
          const Icon(Icons.warning_amber_rounded, color: AppTheme.danger),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${state.petName} left the safe zone',
                  style: const TextStyle(
                    color: AppTheme.textPrimary,
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                  ),
                ),
                Text(
                  '${formatDistance(d)} from home'
                  '${since == null ? '' : ' · since ${formatClock(since)}'}',
                  style: const TextStyle(
                    color: Color(0xFFFCA5A5),
                    fontSize: 12,
                    fontFeatures: AppTheme.tabularFigures,
                  ),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: () =>
                context.read<TrackingBloc>().add(const AlertDismissed()),
            style: TextButton.styleFrom(foregroundColor: AppTheme.textPrimary),
            child: const Text('Dismiss'),
          ),
        ],
      ),
    );
  }
}

class _MapButtons extends StatelessWidget {
  const _MapButtons({
    required this.follow,
    required this.onFollow,
    required this.onFitZone,
  });

  final bool follow;
  final VoidCallback onFollow;
  final VoidCallback onFitZone;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _RoundButton(
          tooltip: 'Show whole zone',
          icon: Icons.crop_free_rounded,
          onPressed: onFitZone,
        ),
        const SizedBox(height: 10),
        _RoundButton(
          tooltip: follow ? 'Stop following' : 'Follow pet',
          icon: follow ? Icons.my_location_rounded : Icons.location_searching,
          active: follow,
          onPressed: onFollow,
        ),
      ],
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
    this.active = false,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: active
            ? AppTheme.amber
            : AppTheme.surface.withValues(alpha: 0.94),
        shape: const CircleBorder(side: BorderSide(color: AppTheme.border)),
        elevation: 4,
        shadowColor: Colors.black54,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: SizedBox(
            width: 44,
            height: 44,
            child: Icon(
              icon,
              size: 20,
              color: active ? AppTheme.canvas : AppTheme.textPrimary,
            ),
          ),
        ),
      ),
    );
  }
}

class _TelemetryHud extends StatelessWidget {
  const _TelemetryHud();

  @override
  Widget build(BuildContext context) {
    final fix = context.select((TrackingBloc b) => b.state.fix);
    final tracking = context.select((TrackingBloc b) => b.state.isTracking);
    if (fix == null || !tracking) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4.5),
      decoration: BoxDecoration(
        color: AppTheme.surface.withValues(alpha: 0.88),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppTheme.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: const BoxDecoration(
              color: AppTheme.info,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            'GPS ±${fix.accuracyM.toStringAsFixed(1)} m · Hysteresis active',
            style: const TextStyle(
              color: AppTheme.textSecondary,
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              fontFeatures: AppTheme.tabularFigures,
            ),
          ),
        ],
      ),
    );
  }
}

class _Attribution extends StatelessWidget {
  const _Attribution();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: AppTheme.canvas.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(6),
      ),
      child: const Text(
        '© OpenStreetMap contributors',
        style: TextStyle(color: AppTheme.textMuted, fontSize: 10),
      ),
    );
  }
}

class _ControlPanel extends StatelessWidget {
  const _ControlPanel();

  @override
  Widget build(BuildContext context) {
    final state = context.watch<TrackingBloc>().state;
    final bloc = context.read<TrackingBloc>();
    final fix = state.fix;
    final d = state.distanceFromCenterM;
    final outside = state.zone == ZoneStatus.outside;
    final canEscape =
        state.isTracking && state.geofence.enabled && !outside && fix != null;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      decoration: const BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(top: BorderSide(color: AppTheme.border)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Metric(
                  label: 'From home',
                  value: d == null ? '--' : d.round().toString(),
                  unit: 'm',
                  color: outside && state.isTracking ? AppTheme.danger : null,
                ),
              ),
              Expanded(
                child: Metric(
                  label: 'Accuracy',
                  value: fix == null ? '--' : fix.accuracyM.toStringAsFixed(1),
                  unit: 'm',
                ),
              ),
              Expanded(
                child: Metric(
                  label: 'Speed',
                  value: fix == null ? '--' : fix.speedKmh.toStringAsFixed(1),
                  unit: 'km/h',
                ),
              ),
              Expanded(
                child: Metric(
                  label: 'Elapsed',
                  value: state.isTracking
                      ? formatDuration(state.elapsed)
                      : '--',
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            fix == null
                ? 'Press Start to get the first GPS fix'
                : '${fix.position.latitude.toStringAsFixed(5)}, '
                      '${fix.position.longitude.toStringAsFixed(5)}  ·  '
                      'every ${state.settings.intervalSec} s  ·  '
                      '×${state.playback.round()} playback',
            style: const TextStyle(
              color: AppTheme.textMuted,
              fontSize: 11.5,
              fontFeatures: AppTheme.tabularFigures,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _ToolButton(
                  icon: Icons.radar_rounded,
                  label: state.geofence.enabled
                      ? 'Zone ${state.geofence.radiusM.round()} m'
                      : 'Zone off',
                  color: AppTheme.safe,
                  onPressed: () => showSafeZoneSheet(context),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _ToolButton(
                  icon: Icons.directions_run_rounded,
                  label: 'Simulate escape',
                  color: AppTheme.danger,
                  onPressed: canEscape
                      ? () => bloc.add(const EscapeSimulated())
                      : null,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _ToolButton(
                  icon: Icons.tune_rounded,
                  label: 'Settings',
                  color: AppTheme.info,
                  onPressed: () => showTrackingSettingsSheet(context),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _StartStopButton(state: state),
        ],
      ),
    );
  }
}

class _StartStopButton extends StatelessWidget {
  const _StartStopButton({required this.state});

  final TrackingState state;

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<TrackingBloc>();
    if (state.isTracking) {
      return FilledButton.icon(
        key: const Key('stop-tracking'),
        style: FilledButton.styleFrom(
          backgroundColor: const Color(0xFF3A1518),
          foregroundColor: AppTheme.danger,
          side: BorderSide(color: AppTheme.danger.withValues(alpha: 0.5)),
        ),
        onPressed: () => bloc.add(const TrackingStopped()),
        icon: const Icon(Icons.stop_rounded),
        label: Text('Stop tracking ${state.petName}'),
      );
    }
    final pet = context.select((PetsCubit c) => c.state.activePet);
    return FilledButton.icon(
      key: const Key('start-tracking'),
      onPressed: pet == null ? null : () => bloc.add(TrackingStarted(pet.name)),
      icon: const Icon(Icons.play_arrow_rounded),
      label: Text(
        pet == null ? 'Add a pet to start' : 'Start tracking ${pet.name}',
      ),
    );
  }
}

class _ToolButton extends StatefulWidget {
  const _ToolButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback? onPressed;

  @override
  State<_ToolButton> createState() => _ToolButtonState();
}

class _ToolButtonState extends State<_ToolButton> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    final duration = Motion.of(context, const Duration(milliseconds: 170));
    final highlighted = enabled && _hover;
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: widget.onPressed,
          child: AnimatedContainer(
            duration: duration,
            decoration: BoxDecoration(
              color: highlighted
                  ? Color.alphaBlend(
                      widget.color.withValues(alpha: 0.1),
                      AppTheme.surfaceElevated,
                    )
                  : AppTheme.surfaceElevated,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: highlighted
                    ? widget.color.withValues(alpha: 0.45)
                    : AppTheme.border,
              ),
            ),
            child: AnimatedOpacity(
              duration: duration,
              opacity: enabled ? 1 : 0.4,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: 11,
                  horizontal: 6,
                ),
                child: Column(
                  children: [
                    Icon(widget.icon, color: widget.color, size: 22),
                    const SizedBox(height: 5),
                    Text(
                      widget.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
