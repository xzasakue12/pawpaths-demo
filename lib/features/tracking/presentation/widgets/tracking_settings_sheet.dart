import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/ui.dart';
import '../../bloc/tracking_bloc.dart';
import '../../domain/models.dart';

Future<void> showTrackingSettingsSheet(BuildContext context) {
  final bloc = context.read<TrackingBloc>();
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    builder: (_) => BlocProvider.value(
      value: bloc,
      child: TrackingSettingsSheet(
        initial: bloc.state.settings,
        initialPlayback: bloc.state.playback,
      ),
    ),
  );
}

/// The research app's tracking limits (max duration, max points, update
/// interval) plus a playback speed for the simulated GPS.
class TrackingSettingsSheet extends StatefulWidget {
  const TrackingSettingsSheet({
    required this.initial,
    required this.initialPlayback,
    super.key,
  });

  final TrackingSettings initial;
  final double initialPlayback;

  @override
  State<TrackingSettingsSheet> createState() => _TrackingSettingsSheetState();
}

class _TrackingSettingsSheetState extends State<TrackingSettingsSheet> {
  late TrackingSettings _s = widget.initial;
  late double _playback = widget.initialPlayback;

  void _save() {
    context.read<TrackingBloc>()
      ..add(TrackingSettingsChanged(_s))
      ..add(PlaybackChanged(_playback));
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            const SheetHeader(
              icon: Icons.tune_rounded,
              title: 'Tracking settings',
              subtitle: 'Limits keep battery use and stored points in check',
            ),
            const SizedBox(height: 18),
            _SliderRow(
              label: 'Max duration',
              value: '${_s.maxDurationMin} min',
              min: TrackingSettings.durationLow.toDouble(),
              max: TrackingSettings.durationHigh.toDouble(),
              divisions: 23,
              current: _s.maxDurationMin.toDouble(),
              onChanged: (v) =>
                  setState(() => _s = _s.copyWith(maxDurationMin: v.round())),
            ),
            _SliderRow(
              label: 'Max trail points',
              value: '${_s.maxPoints}',
              min: TrackingSettings.pointsLow.toDouble(),
              max: TrackingSettings.pointsHigh.toDouble(),
              divisions: 45,
              current: _s.maxPoints.toDouble(),
              onChanged: (v) =>
                  setState(() => _s = _s.copyWith(maxPoints: v.round())),
            ),
            _SliderRow(
              label: 'Update every',
              value: '${_s.intervalSec} s',
              min: TrackingSettings.intervalLow.toDouble(),
              max: TrackingSettings.intervalHigh.toDouble(),
              divisions: 9,
              current: _s.intervalSec.toDouble(),
              onChanged: (v) =>
                  setState(() => _s = _s.copyWith(intervalSec: v.round())),
            ),
            const SizedBox(height: 6),
            const Text(
              'Demo playback',
              style: TextStyle(
                color: AppTheme.textSecondary,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            SegmentedButton<double>(
              showSelectedIcon: false,
              segments: [
                for (final p in TrackingState.playbackOptions)
                  ButtonSegment(value: p, label: Text('×${p.round()}')),
              ],
              selected: {_playback},
              onSelectionChanged: (s) => setState(() => _playback = s.first),
            ),
            const SizedBox(height: 8),
            const Text(
              'GPS here is simulated, so the demo needs no location '
              'permission. Playback speeds up its clock.',
              style: TextStyle(
                color: AppTheme.textMuted,
                fontSize: 12,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 18),
            FilledButton(onPressed: _save, child: const Text('Save')),
          ],
        ),
      ),
    );
  }
}

class _SliderRow extends StatelessWidget {
  const _SliderRow({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.divisions,
    required this.current,
    required this.onChanged,
  });

  final String label;
  final String value;
  final double min, max, current;
  final int divisions;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(
                label,
                style: const TextStyle(
                  color: AppTheme.textSecondary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              Text(
                value,
                style: const TextStyle(
                  color: AppTheme.textPrimary,
                  fontWeight: FontWeight.w800,
                  fontFeatures: AppTheme.tabularFigures,
                ),
              ),
            ],
          ),
          Slider(
            min: min,
            max: max,
            divisions: divisions,
            value: current.clamp(min, max),
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}
