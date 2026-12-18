import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../features/tracking/bloc/tracking_bloc.dart';
import '../../features/tracking/domain/geo.dart';
import '../../features/tracking/domain/models.dart';
import '../motion/motion.dart';
import '../theme/app_theme.dart';
import '../widgets/ui.dart';

/// Full-screen app on phones. On desktop web the app sits in a device frame
/// between a research summary and a live geofence monitor.
///
/// * < 760 px: app only (real phone / narrow window)
/// * 760-1020: framed phone
/// * 1020-1280: framed phone + one side column
/// * >= 1280: research | framed phone | monitor
class ShowcaseShell extends StatelessWidget {
  const ShowcaseShell({required this.child, super.key});

  final Widget child;

  static Color accentFor(TrackingState s) {
    if (!s.isTracking) return AppTheme.amber;
    if (s.alertActive || s.zone == ZoneStatus.outside) return AppTheme.danger;
    return AppTheme.safe;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        if (width < 760) return child;

        final threeColumns = width >= 1280;
        final oneSideColumn = !threeColumns && width >= 1020;
        final accent = context.select((TrackingBloc b) => accentFor(b.state));
        final phoneHeight = (constraints.maxHeight - 48)
            .clamp(680.0, 860.0)
            .toDouble();

        final phone = _DeviceFrame(height: phoneHeight, child: child);

        final Widget content;
        if (threeColumns) {
          content = Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(width: 340, child: _ResearchPanel()),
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
                    const _ResearchPanel(compact: true),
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

        return AnimatedContainer(
          duration: Motion.of(context, const Duration(milliseconds: 700)),
          curve: Curves.easeOutCubic,
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: const Alignment(0, -0.25),
              radius: 1.05,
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
              const Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(painter: _DotGridPainter()),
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
      },
    );
  }
}

// ---------------------------------------------------------------------------
// Research panel (left)
// ---------------------------------------------------------------------------

class _ResearchPanel extends StatelessWidget {
  const _ResearchPanel({this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    return FadeSlideIn(
      offset: const Offset(-16, 0),
      child: _PanelCard(
        padding: compact ? 20 : 26,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Row(
              children: [
                Icon(Icons.pets_rounded, color: AppTheme.amber, size: 18),
                SizedBox(width: 10),
                Flexible(
                  child: Text(
                    'B.SC. RESEARCH · REBUILT IN FLUTTER',
                    style: TextStyle(
                      color: AppTheme.amber,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.1,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: compact ? 10 : 14),
            ShaderMask(
              shaderCallback: (rect) => const LinearGradient(
                colors: [AppTheme.textPrimary, Color(0xFFFCD34D)],
              ).createShader(rect),
              child: Text(
                'PawPaths',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: compact ? 26 : 32,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.8,
                  height: 1.1,
                ),
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'GPS pet tracking with geofence alerts. The original research '
              'app ran on Android with Google Maps and Firebase and was '
              'tested with 5 cat owners. This demo rebuilds its core in '
              'Flutter, with simulated GPS so it runs in any browser.',
              style: TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 13.5,
                height: 1.55,
              ),
            ),
            const SizedBox(height: 16),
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
                  child: _Fact(value: '5', label: 'cat owners\nin the study'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Wrap(
              spacing: 8,
              runSpacing: 8,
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
              const SizedBox(height: 20),
              const Divider(color: AppTheme.border),
              const SizedBox(height: 14),
              const Text(
                'Try this:',
                style: TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              const _TipRow(
                'Press Start, then Simulate escape: one exit alert fires, even with GPS jitter at the edge',
              ),
              const _TipRow(
                'Open Zone and drag the radius: the circle resizes live',
              ),
              const _TipRow('Settings: switch playback ×1 / ×4 / ×10'),
              const _TipRow(
                'Refresh the page: zone, pets and history come back',
              ),
            ],
          ],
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
      padding: const EdgeInsets.fromLTRB(10, 10, 8, 10),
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

  @override
  Widget build(BuildContext context) {
    return FadeSlideIn(
      index: 2,
      offset: const Offset(16, 0),
      child: _PanelCard(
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
                    Text(
                      '×${s.playback.round()} playback',
                      style: const TextStyle(
                        color: AppTheme.textMuted,
                        fontSize: 11,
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
                  height: 70,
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
                // Fixed height for 4 rows so the panel does not jump as
                // events arrive.
                SizedBox(
                  height: 4 * 39,
                  child: s.events.isEmpty
                      ? const Padding(
                          padding: EdgeInsets.symmetric(vertical: 10),
                          child: Text(
                            'Press Start in the phone to stream fixes here.',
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
                child: const ColoredBox(color: Color(0x66F5B83D)),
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
    final maxV = math.max(radius * 1.3, values.fold<double>(0, math.max));
    double y(double v) => size.height - (v / maxV) * size.height;

    final bg = Paint()..color = AppTheme.surfaceElevated.withValues(alpha: 0.6);
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(10)),
      bg,
    );

    // Zone edge, dashed.
    final edge = Paint()
      ..color = AppTheme.textSecondary.withValues(alpha: 0.6)
      ..strokeWidth = 1;
    final ey = y(radius);
    for (var x = 0.0; x < size.width; x += 8) {
      canvas.drawLine(
        Offset(x, ey),
        Offset(math.min(x + 4, size.width), ey),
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
    canvas.drawPath(
      fill,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [color.withValues(alpha: 0.3), color.withValues(alpha: 0)],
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
// Device frame and small pieces (shared with the PayFlow demo)
// ---------------------------------------------------------------------------

/// Device mock-up: bezel, side buttons, status bar, camera pill and a soft
/// glass glare. The app sees a 390 px wide screen with a top inset.
class _DeviceFrame extends StatelessWidget {
  const _DeviceFrame({required this.height, required this.child});

  final double height;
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
          // Side buttons (drawn behind the body so they peek out).
          const Positioned(left: 1, top: 150, child: _SideButton(height: 34)),
          const Positioned(left: 1, top: 200, child: _SideButton(height: 58)),
          const Positioned(left: 1, top: 270, child: _SideButton(height: 58)),
          const Positioned(right: 1, top: 210, child: _SideButton(height: 88)),
          Positioned(
            left: 4,
            top: 0,
            child: Container(
              width: _width,
              height: height,
              padding: const EdgeInsets.all(_bezel),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(52),
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFF3A404C),
                    Color(0xFF1B1F26),
                    Color(0xFF2B303A),
                  ],
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.6),
                    blurRadius: 60,
                    offset: const Offset(0, 28),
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
        color: const Color(0xFF2B303A),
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
          // Camera "island".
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
            Colors.white.withValues(alpha: 0.045),
            Colors.white.withValues(alpha: 0.0),
          ],
        ),
      ),
    );
  }
}

class _DotGridPainter extends CustomPainter {
  const _DotGridPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.white.withValues(alpha: 0.035);
    const gap = 28.0;
    for (var y = gap / 2; y < size.height; y += gap) {
      for (var x = gap / 2; x < size.width; x += gap) {
        canvas.drawCircle(Offset(x, y), 1, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DotGridPainter oldDelegate) => false;
}

class _PanelCard extends StatelessWidget {
  const _PanelCard({required this.child, this.padding = 24});

  final Widget child;
  final double padding;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Container(
        padding: EdgeInsets.all(padding),
        decoration: BoxDecoration(
          color: AppTheme.surface.withValues(alpha: 0.88),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: AppTheme.border),
        ),
        child: child,
      ),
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
          BoxShadow(color: color.withValues(alpha: 0.7), blurRadius: 8),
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
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppTheme.surfaceElevated,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.border),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: AppTheme.textPrimary,
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _TipRow extends StatelessWidget {
  const _TipRow(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 5),
            child: Icon(Icons.circle, size: 7, color: AppTheme.amber),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                color: AppTheme.textMuted,
                fontSize: 13,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
