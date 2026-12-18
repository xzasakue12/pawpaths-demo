import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/ui.dart';
import '../../bloc/tracking_bloc.dart';
import '../../domain/models.dart';

Future<void> showSafeZoneSheet(BuildContext context) {
  final bloc = context.read<TrackingBloc>();
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    // Light barrier: the zone on the map stays visible while you drag.
    barrierColor: Colors.black.withValues(alpha: 0.18),
    builder: (_) =>
        BlocProvider.value(value: bloc, child: const SafeZoneSheet()),
  );
}

/// Same controls as the research app's geofence dialog (on/off, 50–1,000 m
/// radius, use current location), but changes apply live on the map.
class SafeZoneSheet extends StatelessWidget {
  const SafeZoneSheet({super.key});

  static const _presets = [100.0, 200.0, 500.0];

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<TrackingBloc, TrackingState>(
      builder: (context, state) {
        final g = state.geofence;
        final bloc = context.read<TrackingBloc>();
        return SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                const SheetHeader(
                  icon: Icons.radar_rounded,
                  title: 'Safe zone',
                  subtitle: 'Get an alert the moment your pet crosses the edge',
                  color: AppTheme.safe,
                ),
                const SizedBox(height: 14),
                Panel(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 4,
                  ),
                  color: AppTheme.surfaceElevated,
                  child: SwitchListTile(
                    key: const Key('zone-switch'),
                    contentPadding: EdgeInsets.zero,
                    title: const Text(
                      'Geofence alerts',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    value: g.enabled,
                    onChanged: (v) => bloc.add(GeofenceUpdated(enabled: v)),
                  ),
                ),
                const SizedBox(height: 18),
                AnimatedOpacity(
                  duration: const Duration(milliseconds: 200),
                  opacity: g.enabled ? 1 : 0.4,
                  child: IgnorePointer(
                    ignoring: !g.enabled,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            const Text(
                              'Radius',
                              style: TextStyle(
                                color: AppTheme.textSecondary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const Spacer(),
                            Text(
                              '${g.radiusM.round()} m',
                              key: const Key('radius-value'),
                              style: const TextStyle(
                                color: AppTheme.textPrimary,
                                fontSize: 26,
                                fontWeight: FontWeight.w800,
                                fontFeatures: AppTheme.tabularFigures,
                              ),
                            ),
                          ],
                        ),
                        Slider(
                          key: const Key('radius-slider'),
                          min: Geofence.minRadius,
                          max: Geofence.maxRadius,
                          divisions: 95,
                          value: g.radiusM,
                          label: '${g.radiusM.round()} m',
                          onChanged: (v) =>
                              bloc.add(GeofenceUpdated(radiusM: v)),
                        ),
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 6),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('50 m', style: _hint),
                              Text('1,000 m', style: _hint),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          children: [
                            for (final r in _presets)
                              ChoiceChip(
                                label: Text('${r.round()} m'),
                                selected: g.radiusM == r,
                                onSelected: (_) =>
                                    bloc.add(GeofenceUpdated(radiusM: r)),
                              ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        OutlinedButton.icon(
                          onPressed: () =>
                              bloc.add(const GeofenceCenteredOnPet()),
                          icon: const Icon(Icons.my_location_rounded, size: 18),
                          label: Text(
                            state.fix == null
                                ? 'Center on home'
                                : "Center on pet's position",
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Panel(
                  color: Color(0x1434D399),
                  borderColor: Color(0x3334D399),
                  padding: EdgeInsets.all(14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.menu_book_rounded,
                        size: 18,
                        color: AppTheme.safe,
                      ),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Why 50–1,000 m? The research cites Huang et al. '
                          '(2018): about 75% of lost cats were found within '
                          '500 m of where they went missing.',
                          style: TextStyle(
                            color: AppTheme.textSecondary,
                            fontSize: 12.5,
                            height: 1.45,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Done'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

const _hint = TextStyle(color: AppTheme.textMuted, fontSize: 11.5);
