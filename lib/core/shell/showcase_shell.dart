import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../features/pets/bloc/pets_cubit.dart';
import '../../features/tracking/bloc/tracking_bloc.dart';
import '../../features/tracking/domain/geo.dart';
import '../../features/tracking/domain/models.dart';
import '../motion/motion.dart';
import '../theme/app_theme.dart';
import '../widgets/ui.dart';

/// Full-screen app on phones. On desktop web the app sits in a machined device
/// frame on a telemetry radar studio stage between an interactive research
/// field-lab panel and a live geofence monitor.
///
/// * < 760 px: app only (real phone / narrow window)
/// * 760-1020: framed phone
/// * 1020-1280: framed phone + one side column
/// * >= 1280: research | framed phone | monitor
class ShowcaseShell extends StatefulWidget {
  const ShowcaseShell({required this.child, super.key});

  final Widget child;

  static Color accentFor(TrackingState s) {
    if (!s.isTracking) return AppTheme.amber;
    if (s.alertActive || s.zone == ZoneStatus.outside) return AppTheme.danger;
    return AppTheme.safe;
  }

  @override
  State<ShowcaseShell> createState() => _ShowcaseShellState();
}

class _ShowcaseShellState extends State<ShowcaseShell> {
  Alignment _spot = const Alignment(0, -0.25);

  void _onHover(PointerHoverEvent event, BoxConstraints constraints) {
    if (constraints.maxWidth <= 0 || constraints.maxHeight <= 0) return;
    final x = ((event.localPosition.dx / constraints.maxWidth) * 2 - 1)
        .clamp(-1.0, 1.0)
        .toDouble();
    final y = ((event.localPosition.dy / constraints.maxHeight) * 2 - 1)
        .clamp(-1.0, 1.0)
        .toDouble();
    setState(() => _spot = Alignment(x * 0.65, y * 0.65));
  }

  void _onExit(PointerExitEvent _) {
    setState(() => _spot = const Alignment(0, -0.25));
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        if (width < 760) return widget.child;

        final threeColumns = width >= 1280;
        final oneSideColumn = !threeColumns && width >= 1020;
        final accent = context.select(
          (TrackingBloc b) => ShowcaseShell.accentFor(b.state),
        );
        final reduced = Motion.reduced(context);
        final phoneHeight = (constraints.maxHeight - 48)
            .clamp(680.0, 860.0)
            .toDouble();

        final phone = _DeviceFrame(
          height: phoneHeight,
          accent: accent,
          child: widget.child,
        );

        final Widget content;
        if (threeColumns) {
          content = Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(width: 348, child: _ResearchPanel(accent: accent)),
              const SizedBox(width: 40),
              phone,
              const SizedBox(width: 40),
              SizedBox(width: 360, child: _MonitorPanel(accent: accent)),
            ],
          );
        } else if (oneSideColumn) {
          content = Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              phone,
              const SizedBox(width: 36),
              SizedBox(
                width: 360,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _ResearchPanel(compact: true, accent: accent),
                    const SizedBox(height: 16),
                    _MonitorPanel(accent: accent),
                  ],
                ),
              ),
            ],
          );
        } else {
          content = phone;
        }

        final stage = AnimatedContainer(
          duration: Motion.of(context, const Duration(milliseconds: 650)),
          curve: Curves.easeOutCubic,
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: reduced ? const Alignment(0, -0.25) : _spot,
              radius: 1.0,
              colors: [
                Color.alphaBlend(
                  accent.withValues(alpha: 0.14),
                  AppTheme.canvas,
                ),
                AppTheme.canvas,
              ],
            ),
          ),
          child: Stack(
            children: [
              Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(
                    painter: _TelemetryBackdropPainter(accent: accent),
                  ),
                ),
              ),
              Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 28,
                    vertical: 24,
                  ),
                  child: content,
                ),
              ),
            ],
          ),
        );

        if (reduced) return stage;
        return MouseRegion(
          onHover: (e) => _onHover(e, constraints),
          onExit: _onExit,
          child: stage,
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// Research field-lab panel (left)
// ---------------------------------------------------------------------------

class _ResearchPanel extends StatelessWidget {
  const _ResearchPanel({required this.accent, this.compact = false});

  final Color accent;
  final bool compact;

  static const _radiusPresets = [100.0, 200.0, 500.0];

  @override
  Widget build(BuildContext context) {
    final tracking = context.watch<TrackingBloc>().state;
    final activePet = context.select((PetsCubit c) => c.state.activePet);
    final bloc = context.read<TrackingBloc>();

    return FadeSlideIn(
      offset: const Offset(-16, 0),
      child: _PanelCard(
        accent: accent,
        padding: compact ? 20 : 24,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Row(
              children: [
                Icon(Icons.pets_rounded, color: AppTheme.amber, size: 18),
                SizedBox(width: 9),
                Flexible(
                  child: Text(
                    'B.SC. RESEARCH · REBUILT IN FLUTTER',
                    style: TextStyle(
                      color: AppTheme.amber,
                      fontSize: 10.8,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.05,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: compact ? 10 : 12),
            ShaderMask(
              shaderCallback: (rect) => const LinearGradient(
                colors: [AppTheme.textPrimary, Color(0xFFFCD34D)],
              ).createShader(rect),
              child: Text(
                'PawPaths',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: compact ? 25 : 31,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.8,
                  height: 1.1,
                ),
              ),
            ),
            const SizedBox(height: 9),
            const Text(
              'GPS pet tracking with Haversine + hysteresis geofence alerts. '
              'Field-tested on Android with 5 cat owners; rebuilt in Flutter '
              'with simulated GPS so anyone can test it live.',
              style: TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 13,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 14),
            const Row(
              children: [
                Expanded(
                  child: _Fact(
                    value: '14.5–21.6 m',
                    label: 'GPS accuracy\nin field tests',
                  ),
                ),
                SizedBox(width: 8),
                Expanded(
                  child: _Fact(value: '50–1,000 m', label: 'safe-zone\nradius'),
                ),
                SizedBox(width: 8),
                Expanded(
                  child: _Fact(value: '60', label: 'automated\nBloc tests'),
                ),
              ],
            ),
            const SizedBox(height: 14),
            const Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                _TechBadge('Flutter 3'),
                _TechBadge('flutter_map + OSM'),
                _TechBadge('HydratedBloc'),
                _TechBadge('GoRouter'),
                _TechBadge('GetIt DI'),
                _TechBadge('bloc_test'),
              ],
            ),
            if (!compact) ...[
              const SizedBox(height: 18),
              const Divider(color: AppTheme.border),
              const SizedBox(height: 12),
              const Text(
                'FIELD-TEST SCENARIOS (1-CLICK)',
                style: TextStyle(
                  color: AppTheme.textMuted,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.1,
                ),
              ),
              const SizedBox(height: 10),
              _ScenarioButton(
                key: const Key('scenario-start-walk'),
                index: '01',
                title: tracking.isTracking
                    ? 'Stop Live GPS Walk'
                    : 'Start Live GPS Walk',
                subtitle: tracking.isTracking
                    ? 'Saves walk session & logs event'
                    : 'Streams simulated fixes for ${activePet?.name ?? 'pet'}',
                color: tracking.isTracking ? AppTheme.danger : AppTheme.safe,
                active: tracking.isTracking,
                onTap: activePet == null && !tracking.isTracking
                    ? null
                    : () {
                        if (tracking.isTracking) {
                          bloc.add(const TrackingStopped());
                        } else {
                          bloc.add(TrackingStarted(activePet!.name));
                        }
                      },
              ),
              const SizedBox(height: 8),
              _ScenarioButton(
                key: const Key('scenario-escape'),
                index: '02',
                title: 'Trigger Geofence Escape',
                subtitle: 'Starts walk & breaches safe zone once',
                color: AppTheme.danger,
                active:
                    tracking.alertActive || tracking.zone == ZoneStatus.outside,
                onTap: activePet == null && !tracking.isTracking
                    ? null
                    : () {
                        if (!tracking.geofence.enabled) {
                          bloc.add(const GeofenceUpdated(enabled: true));
                        }
                        if (!tracking.isTracking) {
                          bloc.add(TrackingStarted(activePet!.name));
                        }
                        bloc.add(const EscapeSimulated());
                      },
              ),
              const SizedBox(height: 12),
              const Text(
                '03 · SAFE ZONE RADIUS',
                style: TextStyle(
                  color: AppTheme.textMuted,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.9,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  for (final r in _radiusPresets) ...[
                    Expanded(
                      child: _RadiusChip(
                        key: Key('scenario-radius-${r.round()}'),
                        label: '${r.round()} m',
                        selected:
                            tracking.geofence.radiusM.round() == r.round(),
                        onTap: () => bloc.add(
                          GeofenceUpdated(enabled: true, radiusM: r),
                        ),
                      ),
                    ),
                    if (r != _radiusPresets.last) const SizedBox(width: 8),
                  ],
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ScenarioButton extends StatefulWidget {
  const _ScenarioButton({
    required this.index,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.active,
    required this.onTap,
    super.key,
  });

  final String index;
  final String title;
  final String subtitle;
  final Color color;
  final bool active;
  final VoidCallback? onTap;

  @override
  State<_ScenarioButton> createState() => _ScenarioButtonState();
}

class _ScenarioButtonState extends State<_ScenarioButton> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    final highlighted = enabled && (widget.active || _hover);
    final duration = Motion.of(context, const Duration(milliseconds: 170));
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: InkWell(
        onTap: widget.onTap,
        borderRadius: BorderRadius.circular(13),
        child: AnimatedContainer(
          duration: duration,
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
          decoration: BoxDecoration(
            color: highlighted
                ? Color.alphaBlend(
                    widget.color.withValues(alpha: 0.11),
                    AppTheme.surfaceElevated,
                  )
                : AppTheme.surfaceElevated.withValues(alpha: 0.58),
            borderRadius: BorderRadius.circular(13),
            border: Border.all(
              color: highlighted
                  ? widget.color.withValues(alpha: 0.45)
                  : AppTheme.border,
            ),
          ),
          child: Row(
            children: [
              Text(
                widget.index,
                style: TextStyle(
                  color: widget.color,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  fontFeatures: AppTheme.tabularFigures,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppTheme.textPrimary,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      widget.subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppTheme.textMuted,
                        fontSize: 10.5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Icon(
                Icons.arrow_forward_rounded,
                size: 15,
                color: highlighted ? widget.color : AppTheme.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RadiusChip extends StatelessWidget {
  const _RadiusChip({
    required this.label,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(9),
      child: AnimatedContainer(
        duration: Motion.of(context, const Duration(milliseconds: 180)),
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        decoration: BoxDecoration(
          color: selected
              ? AppTheme.amber.withValues(alpha: 0.18)
              : AppTheme.surfaceElevated,
          borderRadius: BorderRadius.circular(9),
          border: Border.all(
            color: selected
                ? AppTheme.amber.withValues(alpha: 0.65)
                : AppTheme.border,
          ),
        ),
        child: Center(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: selected ? AppTheme.amber : AppTheme.textSecondary,
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              fontFeatures: AppTheme.tabularFigures,
            ),
          ),
        ),
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 9, 8, 9),
      decoration: BoxDecoration(
        color: AppTheme.surfaceElevated,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: const TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 14,
                fontWeight: FontWeight.w800,
                fontFeatures: AppTheme.tabularFigures,
              ),
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            style: const TextStyle(
              color: AppTheme.textMuted,
              fontSize: 10.5,
              height: 1.3,
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Live geofence monitor (right)
// ---------------------------------------------------------------------------

class _MonitorPanel extends StatelessWidget {
  const _MonitorPanel({required this.accent});

  final Color accent;

  void _cyclePlayback(BuildContext context, double current) {
    final options = TrackingState.playbackOptions;
    final idx = options.indexWhere((v) => v.round() == current.round());
    final next = options[(idx + 1) % options.length];
    context.read<TrackingBloc>().add(PlaybackChanged(next));
  }

  @override
  Widget build(BuildContext context) {
    return FadeSlideIn(
      index: 2,
      offset: const Offset(16, 0),
      child: _PanelCard(
        accent: accent,
        padding: 20,
        child: BlocBuilder<TrackingBloc, TrackingState>(
          builder: (context, s) {
            final d = s.distanceFromCenterM;
            final g = s.geofence;
            final margin = math.min(s.fix?.accuracyM ?? 0, g.radiusM * 0.1);
            final zoneText = !g.enabled
                ? 'Zone off'
                : !s.isTracking
                ? (s.fix == null ? 'Idle' : 'Stopped')
                : switch (s.zone) {
                    ZoneStatus.inside => 'Inside',
                    ZoneStatus.outside => 'Outside',
                    ZoneStatus.unknown => 'Locating',
                  };
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    _LiveDot(color: accent),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'LIVE GEOFENCE MONITOR',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: AppTheme.textPrimary,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.2,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Semantics(
                      button: true,
                      label: 'Cycle simulation speed',
                      child: InkWell(
                        key: const Key('monitor-playback-toggle'),
                        borderRadius: BorderRadius.circular(999),
                        onTap: () => _cyclePlayback(context, s.playback),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3.5,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.surfaceElevated,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: accent.withValues(alpha: 0.35),
                            ),
                          ),
                          child: Text(
                            '×${s.playback.round()} speed',
                            style: TextStyle(
                              color: accent,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              fontFeatures: AppTheme.tabularFigures,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                const Text(
                  'What TrackingBloc decides on every GPS fix.',
                  style: TextStyle(
                    color: AppTheme.textMuted,
                    fontSize: 12,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      d == null ? '--' : '${d.round()}',
                      style: TextStyle(
                        color: s.isTracking && s.zone == ZoneStatus.outside
                            ? AppTheme.danger
                            : AppTheme.textPrimary,
                        fontSize: 40,
                        fontWeight: FontWeight.w800,
                        height: 1,
                        fontFeatures: AppTheme.tabularFigures,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Text(
                          'm from home\nof ${g.radiusM.round()} m radius',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppTheme.textMuted,
                            fontSize: 11.5,
                            height: 1.3,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    StatusPill(label: zoneText, color: accent),
                  ],
                ),
                const SizedBox(height: 16),
                _ZoneGauge(
                  distance: d,
                  radius: g.radiusM,
                  reEnter: g.radiusM - margin,
                  color: accent,
                ),
                const SizedBox(height: 6),
                Text(
                  'Alert past ${g.radiusM.round()} m · counts as back below '
                  '${(g.radiusM - margin).round()} m (accuracy margin)',
                  style: const TextStyle(
                    color: AppTheme.textMuted,
                    fontSize: 11,
                    fontFeatures: AppTheme.tabularFigures,
                  ),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  height: 76,
                  width: double.infinity,
                  child: CustomPaint(
                    painter: _SparklinePainter(
                      values: [
                        for (final p
                            in s.trail.length > 90
                                ? s.trail.sublist(s.trail.length - 90)
                                : s.trail)
                          distanceMeters(g.center, p),
                      ],
                      radius: g.radiusM,
                      color: accent,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Distance from home, last 90 fixes (dashed line = edge)',
                  style: TextStyle(color: AppTheme.textMuted, fontSize: 10.5),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: Metric(
                        label: 'Accuracy',
                        value: s.fix?.accuracyM.toStringAsFixed(1) ?? '--',
                        unit: 'm',
                        compact: true,
                      ),
                    ),
                    Expanded(
                      child: Metric(
                        label: 'Speed',
                        value: s.fix?.speedKmh.toStringAsFixed(1) ?? '--',
                        unit: 'km/h',
                        compact: true,
                      ),
                    ),
                    Expanded(
                      child: Metric(
                        label: 'Fixes',
                        value: '${s.sessionPoints}',
                        compact: true,
                      ),
                    ),
                    Expanded(
                      child: Metric(
                        label: 'Exits',
                        value: '${s.sessionExits}',
                        compact: true,
                        color: s.sessionExits > 0 ? AppTheme.danger : null,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                const Divider(color: AppTheme.border, height: 1),
                const SizedBox(height: 10),
                SizedBox(
                  height: 4 * 39,
                  child: s.events.isEmpty
                      ? const Padding(
                          padding: EdgeInsets.symmetric(vertical: 10),
                          child: Text(
                            'Press Start or pick a scenario to stream GPS fixes here.',
                            style: TextStyle(
                              color: AppTheme.textMuted,
                              fontSize: 12,
                            ),
                          ),
                        )
                      : SingleChildScrollView(
                          physics: const NeverScrollableScrollPhysics(),
                          child: Column(
                            children: [
                              for (final e in s.events.take(4))
                                FadeSlideIn(
                                  key: ValueKey(e.id),
                                  offset: const Offset(0, -8),
                                  child: _MonitorEvent(event: e),
                                ),
                            ],
                          ),
                        ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Horizontal bar: home on the left, the zone edge as a tick, the pet as a
/// dot. The band just inside the edge is the hysteresis margin.
class _ZoneGauge extends StatelessWidget {
  const _ZoneGauge({
    required this.distance,
    required this.radius,
    required this.reEnter,
    required this.color,
  });

  final double? distance;
  final double radius;
  final double reEnter;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final scale = math.max(radius * 1.6, (distance ?? 0) * 1.05);
    return LayoutBuilder(
      builder: (context, c) {
        final w = c.maxWidth;
        double x(double v) => (v / scale).clamp(0.0, 1.0) * w;
        return SizedBox(
          height: 22,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                left: 0,
                right: 0,
                top: 8,
                height: 6,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppTheme.surfaceElevated,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
              Positioned(
                left: 0,
                width: x(radius),
                top: 8,
                height: 6,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppTheme.safe.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
              Positioned(
                left: x(reEnter),
                width: math.max(0, x(radius) - x(reEnter)),
                top: 8,
                height: 6,
                child: const ColoredBox(color: Color(0x70F5B83D)),
              ),
              Positioned(
                left: x(radius) - 1,
                top: 2,
                width: 2,
                height: 18,
                child: const ColoredBox(color: AppTheme.textSecondary),
              ),
              if (distance != null)
                AnimatedPositioned(
                  duration: Motion.of(
                    context,
                    const Duration(milliseconds: 300),
                  ),
                  left: x(distance!) - 7,
                  top: 4,
                  child: Container(
                    width: 14,
                    height: 14,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                      boxShadow: [
                        BoxShadow(
                          color: color.withValues(alpha: 0.55),
                          blurRadius: 8,
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _SparklinePainter extends CustomPainter {
  _SparklinePainter({
    required this.values,
    required this.radius,
    required this.color,
  });

  final List<double> values;
  final double radius;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final maxV = math.max(radius * 1.35, values.fold<double>(0, math.max));
    double y(double v) => size.height - (v / maxV) * (size.height - 6) - 3;

    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(11),
    );
    canvas.drawRRect(
      rrect,
      Paint()..color = AppTheme.surfaceElevated.withValues(alpha: 0.65),
    );
    canvas.drawRRect(
      rrect,
      Paint()
        ..color = AppTheme.border
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );

    // Subtle horizontal guide lines
    final gridPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.04)
      ..strokeWidth = 1;
    for (final frac in const [0.33, 0.66]) {
      final gy = size.height * frac;
      canvas.drawLine(Offset(0, gy), Offset(size.width, gy), gridPaint);
    }

    // Zone edge, dashed.
    final edge = Paint()
      ..color = AppTheme.textSecondary.withValues(alpha: 0.65)
      ..strokeWidth = 1;
    final ey = y(radius);
    for (var x = 4.0; x < size.width - 4; x += 8) {
      canvas.drawLine(
        Offset(x, ey),
        Offset(math.min(x + 4, size.width - 4), ey),
        edge,
      );
    }

    if (values.length < 2) return;
    final dx = size.width / (values.length - 1);
    final path = Path()..moveTo(0, y(values.first));
    for (var i = 1; i < values.length; i++) {
      path.lineTo(i * dx, y(values[i]));
    }
    final fill = Path.from(path)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    canvas.save();
    canvas.clipRRect(rrect);
    canvas.drawPath(
      fill,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [color.withValues(alpha: 0.32), color.withValues(alpha: 0)],
        ).createShader(Offset.zero & size),
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeJoin = StrokeJoin.round,
    );

    // Glowing live terminal dot on the latest fix
    final lastOffset = Offset(size.width - 4, y(values.last));
    canvas.drawCircle(
      lastOffset,
      6,
      Paint()..color = color.withValues(alpha: 0.3),
    );
    canvas.drawCircle(lastOffset, 3, Paint()..color = color);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _SparklinePainter old) =>
      old.values != values || old.radius != radius || old.color != color;
}

class _MonitorEvent extends StatelessWidget {
  const _MonitorEvent({required this.event});

  final ActivityEvent event;

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (event.type) {
      ActivityType.exited => ('GeofenceExited', AppTheme.danger),
      ActivityType.returned => ('GeofenceReturned', AppTheme.safe),
      ActivityType.started => ('TrackingStarted', AppTheme.amber),
      ActivityType.stopped => ('TrackingStopped', AppTheme.textSecondary),
      ActivityType.autoStopped => ('AutoStopped', AppTheme.info),
    };
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppTheme.surfaceElevated.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              event.distanceM == null
                  ? label
                  : '$label · ${formatDistance(event.distanceM!)}',
              style: TextStyle(
                color: color,
                fontSize: 12,
                fontWeight: FontWeight.w700,
                fontFeatures: AppTheme.tabularFigures,
              ),
            ),
          ),
          Text(
            formatClock(event.time, seconds: true),
            style: const TextStyle(
              color: AppTheme.textMuted,
              fontSize: 10.5,
              fontFeatures: AppTheme.tabularFigures,
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Device frame & tactical radar backdrop
// ---------------------------------------------------------------------------

class _DeviceFrame extends StatelessWidget {
  const _DeviceFrame({
    required this.height,
    required this.accent,
    required this.child,
  });

  final double height;
  final Color accent;
  final Widget child;

  static const double _bezel = 10;
  static const double _width = 390 + _bezel * 2;
  static const double _statusBar = 38;

  @override
  Widget build(BuildContext context) {
    final screenHeight = height - _bezel * 2;
    final media = MediaQuery.of(context);
    return SizedBox(
      width: _width + 8,
      height: height,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          const Positioned(left: 1, top: 150, child: _SideButton(height: 34)),
          const Positioned(left: 1, top: 200, child: _SideButton(height: 58)),
          const Positioned(left: 1, top: 270, child: _SideButton(height: 58)),
          const Positioned(right: 1, top: 210, child: _SideButton(height: 88)),
          Positioned(
            left: 4,
            top: 0,
            child: AnimatedContainer(
              duration: Motion.of(context, const Duration(milliseconds: 500)),
              width: _width,
              height: height,
              padding: const EdgeInsets.all(_bezel),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(52),
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFF454C59),
                    Color(0xFF1A1E26),
                    Color(0xFF2E3440),
                  ],
                ),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.14),
                  width: 0.8,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.72),
                    blurRadius: 64,
                    offset: const Offset(0, 30),
                  ),
                  BoxShadow(
                    color: accent.withValues(alpha: 0.15),
                    blurRadius: 48,
                    spreadRadius: -8,
                  ),
                ],
              ),
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.black,
                  borderRadius: BorderRadius.circular(43),
                ),
                padding: const EdgeInsets.all(2),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(41),
                  child: Stack(
                    children: [
                      MediaQuery(
                        data: media.copyWith(
                          size: Size(386, screenHeight - 4),
                          padding: const EdgeInsets.only(
                            top: _statusBar,
                            bottom: 16,
                          ),
                          viewPadding: const EdgeInsets.only(
                            top: _statusBar,
                            bottom: 16,
                          ),
                        ),
                        child: ColoredBox(color: AppTheme.canvas, child: child),
                      ),
                      const Positioned(
                        left: 0,
                        right: 0,
                        top: 0,
                        height: _statusBar,
                        child: IgnorePointer(
                          child: Material(
                            type: MaterialType.transparency,
                            child: _StatusBar(),
                          ),
                        ),
                      ),
                      const Positioned(
                        left: 0,
                        right: 0,
                        bottom: 7,
                        child: IgnorePointer(child: _HomeIndicator()),
                      ),
                      const Positioned.fill(
                        child: IgnorePointer(child: _Glare()),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SideButton extends StatelessWidget {
  const _SideButton({required this.height});

  final double height;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 5,
      height: height,
      decoration: BoxDecoration(
        color: const Color(0xFF313744),
        borderRadius: BorderRadius.circular(3),
      ),
    );
  }
}

class _StatusBar extends StatelessWidget {
  const _StatusBar();

  @override
  Widget build(BuildContext context) {
    const style = TextStyle(
      color: AppTheme.textPrimary,
      fontSize: 14,
      fontWeight: FontWeight.w700,
      fontFeatures: AppTheme.tabularFigures,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28),
      child: Row(
        children: [
          const Text('9:41', style: style),
          const Spacer(),
          Container(
            width: 104,
            height: 28,
            decoration: BoxDecoration(
              color: Colors.black,
              borderRadius: BorderRadius.circular(20),
            ),
          ),
          const Spacer(),
          const Icon(
            Icons.signal_cellular_alt_rounded,
            size: 16,
            color: AppTheme.textPrimary,
          ),
          const SizedBox(width: 4),
          const Icon(Icons.wifi_rounded, size: 16, color: AppTheme.textPrimary),
          const SizedBox(width: 5),
          const _Battery(),
        ],
      ),
    );
  }
}

class _Battery extends StatelessWidget {
  const _Battery();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 23,
          height: 12,
          padding: const EdgeInsets.all(1.6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(3.5),
            border: Border.all(
              color: AppTheme.textPrimary.withValues(alpha: 0.5),
            ),
          ),
          child: Align(
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: 0.8,
              child: Container(
                decoration: BoxDecoration(
                  color: AppTheme.textPrimary,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
          ),
        ),
        Container(
          width: 2,
          height: 4,
          margin: const EdgeInsets.only(left: 1),
          decoration: BoxDecoration(
            color: AppTheme.textPrimary.withValues(alpha: 0.5),
            borderRadius: BorderRadius.circular(1),
          ),
        ),
      ],
    );
  }
}

class _HomeIndicator extends StatelessWidget {
  const _HomeIndicator();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 128,
        height: 5,
        decoration: BoxDecoration(
          color: AppTheme.textPrimary.withValues(alpha: 0.55),
          borderRadius: BorderRadius.circular(3),
        ),
      ),
    );
  }
}

class _Glare extends StatelessWidget {
  const _Glare();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: const Alignment(0.2, 0.1),
          colors: [
            Colors.white.withValues(alpha: 0.05),
            Colors.white.withValues(alpha: 0.0),
          ],
        ),
      ),
    );
  }
}

/// Tactical coordinate grid with subtle concentric radar rings behind the device.
class _TelemetryBackdropPainter extends CustomPainter {
  const _TelemetryBackdropPainter({required this.accent});

  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final grid = Paint()
      ..color = Colors.white.withValues(alpha: 0.022)
      ..strokeWidth = 1;
    const gap = 48.0;
    for (var x = gap; x < size.width; x += gap) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), grid);
    }
    for (var y = gap; y < size.height; y += gap) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }

    final center = Offset(size.width / 2, size.height / 2);
    final ringPaint = Paint()
      ..color = accent.withValues(alpha: 0.055)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (final r in const [280.0, 420.0, 560.0]) {
      canvas.drawCircle(center, r, ringPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _TelemetryBackdropPainter oldDelegate) =>
      oldDelegate.accent != accent;
}

class _PanelCard extends StatefulWidget {
  const _PanelCard({
    required this.child,
    this.accent = AppTheme.amber,
    this.padding = 24,
  });

  final Widget child;
  final Color accent;
  final double padding;

  @override
  State<_PanelCard> createState() => _PanelCardState();
}

class _PanelCardState extends State<_PanelCard> {
  Alignment _pointer = Alignment.topLeft;
  bool _hover = false;

  void _onHover(PointerHoverEvent event) {
    final size = context.size;
    if (size == null || size.isEmpty) return;
    final dx = ((event.localPosition.dx / size.width) * 2 - 1)
        .clamp(-1.0, 1.0)
        .toDouble();
    final dy = ((event.localPosition.dy / size.height) * 2 - 1)
        .clamp(-1.0, 1.0)
        .toDouble();
    setState(() {
      _hover = true;
      _pointer = Alignment(dx, dy);
    });
  }

  @override
  Widget build(BuildContext context) {
    final reduced = Motion.reduced(context);
    final duration = Motion.of(context, const Duration(milliseconds: 220));
    final card = Material(
      color: Colors.transparent,
      child: AnimatedContainer(
        duration: duration,
        decoration: BoxDecoration(
          color: AppTheme.surface.withValues(alpha: 0.92),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: _hover
                ? widget.accent.withValues(alpha: 0.34)
                : AppTheme.border,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.44),
              blurRadius: 32,
              offset: const Offset(0, 16),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            if (!reduced)
              Positioned.fill(
                child: IgnorePointer(
                  child: AnimatedOpacity(
                    opacity: _hover ? 1 : 0,
                    duration: duration,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: RadialGradient(
                          center: _pointer,
                          radius: 0.95,
                          colors: [
                            widget.accent.withValues(alpha: 0.09),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            Padding(padding: EdgeInsets.all(widget.padding), child: widget.child),
          ],
        ),
      ),
    );
    if (reduced) return card;
    return MouseRegion(
      onHover: _onHover,
      onExit: (_) => setState(() => _hover = false),
      child: card,
    );
  }
}

class _LiveDot extends StatelessWidget {
  const _LiveDot({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: Motion.of(context, const Duration(milliseconds: 400)),
      width: 8,
      height: 8,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(color: color.withValues(alpha: 0.75), blurRadius: 8),
        ],
      ),
    );
  }
}

class _TechBadge extends StatelessWidget {
  const _TechBadge(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4.5),
      decoration: BoxDecoration(
        color: AppTheme.surfaceElevated,
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: AppTheme.border),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: AppTheme.textPrimary,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
