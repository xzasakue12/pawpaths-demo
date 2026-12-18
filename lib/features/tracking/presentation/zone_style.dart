import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../bloc/tracking_bloc.dart';
import '../domain/geo.dart';

/// Geofence circle colour. Red only while a live session is outside.
Color zoneColorOf(TrackingState s) {
  if (!s.geofence.enabled) return AppTheme.textMuted;
  if (s.isTracking && s.zone == ZoneStatus.outside) return AppTheme.danger;
  return AppTheme.safe;
}

/// Status pill colour: like [zoneColorOf], but neutral while not tracking.
Color zonePillColorOf(TrackingState s) {
  if (!s.isTracking) return AppTheme.textMuted;
  return zoneColorOf(s);
}

String zoneLabelOf(TrackingState s) {
  if (!s.geofence.enabled) return 'Zone off';
  if (!s.isTracking) return 'Not tracking';
  return switch (s.zone) {
    ZoneStatus.inside => 'Inside zone',
    ZoneStatus.outside => 'Outside zone',
    ZoneStatus.unknown => 'Locating…',
  };
}
