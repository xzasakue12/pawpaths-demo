part of 'tracking_bloc.dart';

sealed class TrackingEvent extends Equatable {
  const TrackingEvent();

  @override
  List<Object?> get props => [];
}

final class TrackingStarted extends TrackingEvent {
  const TrackingStarted(this.petName);
  final String petName;

  @override
  List<Object?> get props => [petName];
}

final class TrackingStopped extends TrackingEvent {
  const TrackingStopped();
}

final class _FixReceived extends TrackingEvent {
  const _FixReceived(this.fix);
  final GpsFix fix;

  @override
  List<Object?> get props => [fix];
}

/// Edits the safe zone. Any null field keeps its current value.
final class GeofenceUpdated extends TrackingEvent {
  const GeofenceUpdated({this.enabled, this.radiusM, this.center});
  final bool? enabled;
  final double? radiusM;
  final LatLng? center;

  @override
  List<Object?> get props => [enabled, radiusM, center];
}

/// "Use current location": moves the zone centre to the pet's last fix.
final class GeofenceCenteredOnPet extends TrackingEvent {
  const GeofenceCenteredOnPet();
}

final class TrackingSettingsChanged extends TrackingEvent {
  const TrackingSettingsChanged(this.settings);
  final TrackingSettings settings;

  @override
  List<Object?> get props => [settings];
}

final class PlaybackChanged extends TrackingEvent {
  const PlaybackChanged(this.speed);
  final double speed;

  @override
  List<Object?> get props => [speed];
}

final class EscapeSimulated extends TrackingEvent {
  const EscapeSimulated();
}

final class AlertDismissed extends TrackingEvent {
  const AlertDismissed();
}

final class ActivityCleared extends TrackingEvent {
  const ActivityCleared();
}
