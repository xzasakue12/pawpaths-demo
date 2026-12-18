import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/motion/motion.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/ui.dart';
import '../../tracking/bloc/tracking_bloc.dart';
import '../../tracking/domain/geo.dart';
import '../../tracking/domain/models.dart';

class ActivityPage extends StatelessWidget {
  const ActivityPage({super.key});

  Future<void> _confirmClear(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.surface,
        title: const Text('Clear activity?'),
        content: const Text(
          'Removes all sessions and zone alerts saved on this device.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppTheme.danger),
            child: const Text('Clear'),
          ),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      context.read<TrackingBloc>().add(const ActivityCleared());
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<TrackingBloc>().state;
    final empty = state.events.isEmpty && state.sessions.isEmpty;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            PageTitle(
              title: 'Activity',
              subtitle: 'Walks and zone alerts, saved on this device.',
              trailing: empty
                  ? null
                  : IconButton(
                      tooltip: 'Clear activity',
                      onPressed: () => _confirmClear(context),
                      icon: const Icon(
                        Icons.delete_sweep_outlined,
                        color: AppTheme.textMuted,
                      ),
                    ),
            ),
            const SizedBox(height: 16),
            if (empty)
              const _EmptyState()
            else ...[
              FadeSlideIn(child: _Summary(sessions: state.sessions)),
              if (state.sessions.length >= 2) ...[
                const SectionLabel('Distance per walk'),
                FadeSlideIn(
                  index: 1,
                  child: _DistanceBars(sessions: state.sessions),
                ),
              ],
              if (state.events.isNotEmpty) ...[
                SectionLabel('Timeline (${state.events.length})'),
                Panel(
                  padding: const EdgeInsets.fromLTRB(14, 6, 14, 6),
                  child: Column(
                    children: [
                      for (
                        var i = 0;
                        i < math.min(state.events.length, 20);
                        i++
                      )
                        _EventRow(
                          key: ValueKey(state.events[i].id),
                          event: state.events[i],
                          last: i == math.min(state.events.length, 20) - 1,
                        ),
                    ],
                  ),
                ),
              ],
              if (state.sessions.isNotEmpty) ...[
                SectionLabel('Walks (${state.sessions.length})'),
                for (final s in state.sessions)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _SessionCard(session: s),
                  ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Panel(
      padding: const EdgeInsets.fromLTRB(20, 28, 20, 20),
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: AppTheme.amber.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.route_rounded,
              color: AppTheme.amber,
              size: 30,
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'No activity yet',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          const Text(
            'Start tracking on the map, then try Simulate escape to see a '
            'zone alert land here.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppTheme.textMuted,
              fontSize: 13,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: () => context.go('/track'),
            icon: const Icon(Icons.map_rounded, size: 18),
            label: const Text('Go to map'),
          ),
        ],
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.sessions});

  final List<TrackingSession> sessions;

  @override
  Widget build(BuildContext context) {
    final distance = sessions.fold<double>(0, (a, s) => a + s.distanceM);
    final exits = sessions.fold<int>(0, (a, s) => a + s.exits);
    final time = sessions.fold<Duration>(
      Duration.zero,
      (a, s) => a + s.duration,
    );
    final farthest = sessions.fold<double>(
      0,
      (a, s) => math.max(a, s.maxFromCenterM),
    );

    Widget tile(IconData icon, Color color, String label, String value) =>
        Expanded(
          child: Panel(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Icon(icon, color: color, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Metric(label: label, value: value),
                ),
              ],
            ),
          ),
        );

    return Column(
      children: [
        Row(
          children: [
            tile(
              Icons.route_rounded,
              AppTheme.amber,
              'Walks',
              '${sessions.length}',
            ),
            const SizedBox(width: 10),
            tile(
              Icons.straighten_rounded,
              AppTheme.info,
              'Distance',
              formatDistance(distance),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            tile(
              Icons.warning_amber_rounded,
              AppTheme.danger,
              'Zone exits',
              '$exits',
            ),
            const SizedBox(width: 10),
            tile(
              Icons.timer_outlined,
              AppTheme.safe,
              'Time tracked',
              formatDuration(time),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Panel(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              const Icon(
                Icons.explore_outlined,
                color: AppTheme.textMuted,
                size: 18,
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Farthest from home',
                  style: TextStyle(color: AppTheme.textSecondary, fontSize: 13),
                ),
              ),
              Text(
                formatDistance(farthest),
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontFeatures: AppTheme.tabularFigures,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Last 7 walks, oldest on the left. Bars with an exit are drawn red.
class _DistanceBars extends StatelessWidget {
  const _DistanceBars({required this.sessions});

  final List<TrackingSession> sessions;

  @override
  Widget build(BuildContext context) {
    final recent = sessions.take(7).toList().reversed.toList();
    final maxD = recent.fold<double>(1, (a, s) => math.max(a, s.distanceM));
    final reduced = Motion.reduced(context);

    return Panel(
      padding: const EdgeInsets.fromLTRB(14, 16, 14, 12),
      child: SizedBox(
        height: 150,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (final s in recent)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 5),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Text(
                        formatDistance(s.distanceM),
                        maxLines: 1,
                        style: const TextStyle(
                          color: AppTheme.textMuted,
                          fontSize: 9.5,
                          fontFeatures: AppTheme.tabularFigures,
                        ),
                      ),
                      const SizedBox(height: 4),
                      TweenAnimationBuilder<double>(
                        tween: Tween(begin: reduced ? 1 : 0, end: 1),
                        duration: const Duration(milliseconds: 600),
                        curve: Curves.easeOutCubic,
                        builder: (context, t, _) => Container(
                          height: math.max(4, 96 * s.distanceM / maxD * t),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(6),
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: s.exits > 0
                                  ? [AppTheme.danger, const Color(0x55F87171)]
                                  : [AppTheme.amber, const Color(0x55F5B83D)],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        formatClock(s.startedAt),
                        style: const TextStyle(
                          color: AppTheme.textMuted,
                          fontSize: 10,
                          fontFeatures: AppTheme.tabularFigures,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _EventRow extends StatelessWidget {
  const _EventRow({required this.event, required this.last, super.key});

  final ActivityEvent event;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final (icon, color, title) = switch (event.type) {
      ActivityType.exited => (
        Icons.warning_amber_rounded,
        AppTheme.danger,
        '${event.petName} left the zone',
      ),
      ActivityType.returned => (
        Icons.home_rounded,
        AppTheme.safe,
        '${event.petName} came back',
      ),
      ActivityType.started => (
        Icons.play_arrow_rounded,
        AppTheme.amber,
        'Started tracking ${event.petName}',
      ),
      ActivityType.stopped => (
        Icons.stop_rounded,
        AppTheme.textMuted,
        'Stopped tracking',
      ),
      ActivityType.autoStopped => (
        Icons.timer_off_outlined,
        AppTheme.info,
        'Auto-stopped at time limit',
      ),
    };

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 32,
            child: Column(
              children: [
                const SizedBox(height: 10),
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, size: 15, color: color),
                ),
                if (!last)
                  Expanded(child: Container(width: 2, color: AppTheme.border)),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (event.distanceM != null)
                    Text(
                      '${formatDistance(event.distanceM!)} from home',
                      style: const TextStyle(
                        color: AppTheme.textMuted,
                        fontSize: 12,
                        fontFeatures: AppTheme.tabularFigures,
                      ),
                    ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 13),
            child: Text(
              formatClock(event.time, seconds: true),
              style: const TextStyle(
                color: AppTheme.textMuted,
                fontSize: 11.5,
                fontFeatures: AppTheme.tabularFigures,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SessionCard extends StatelessWidget {
  const _SessionCard({required this.session});

  final TrackingSession session;

  @override
  Widget build(BuildContext context) {
    final s = session;
    return Panel(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(
                s.petName,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${formatDay(s.startedAt)}, ${formatClock(s.startedAt)}',
                style: const TextStyle(
                  color: AppTheme.textMuted,
                  fontSize: 12,
                  fontFeatures: AppTheme.tabularFigures,
                ),
              ),
              const Spacer(),
              if (s.exits > 0)
                StatusPill(
                  label: s.exits == 1 ? '1 exit' : '${s.exits} exits',
                  color: AppTheme.danger,
                )
              else
                const StatusPill(label: 'Stayed in', color: AppTheme.safe),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Metric(
                  label: 'Duration',
                  value: formatDuration(s.duration),
                  compact: true,
                ),
              ),
              Expanded(
                child: Metric(
                  label: 'Distance',
                  value: formatDistance(s.distanceM),
                  compact: true,
                ),
              ),
              Expanded(
                child: Metric(
                  label: 'Farthest',
                  value: formatDistance(s.maxFromCenterM),
                  compact: true,
                ),
              ),
              Expanded(
                child: Metric(
                  label: 'Fixes',
                  value: '${s.points}',
                  compact: true,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
