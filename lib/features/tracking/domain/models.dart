import 'package:equatable/equatable.dart';
import 'package:latlong2/latlong.dart';

Map<String, dynamic> latLngToJson(LatLng p) => {
  'lat': p.latitude,
  'lng': p.longitude,
};

LatLng latLngFromJson(Map<String, dynamic> json) =>
    LatLng((json['lat'] as num).toDouble(), (json['lng'] as num).toDouble());

/// One position report from the location source.
class GpsFix extends Equatable {
  const GpsFix({
    required this.position,
    required this.accuracyM,
    required this.speedKmh,
    required this.timestamp,
  });

  final LatLng position;

  /// Horizontal accuracy radius (68 % confidence), metres.
  final double accuracyM;
  final double speedKmh;
  final DateTime timestamp;

  @override
  List<Object?> get props => [position, accuracyM, speedKmh, timestamp];
}

/// Circular safe zone around a home point.
class Geofence extends Equatable {
  const Geofence({
    required this.center,
    this.enabled = true,
    this.radiusM = defaultRadius,
  });

  static const double minRadius = 50;
  static const double maxRadius = 1000;
  static const double defaultRadius = 200;

  final bool enabled;
  final LatLng center;
  final double radiusM;

  Geofence copyWith({bool? enabled, LatLng? center, double? radiusM}) =>
      Geofence(
        enabled: enabled ?? this.enabled,
        center: center ?? this.center,
        radiusM: (radiusM ?? this.radiusM).clamp(minRadius, maxRadius),
      );

  Map<String, dynamic> toJson() => {
    'enabled': enabled,
    'center': latLngToJson(center),
    'radiusM': radiusM,
  };

  factory Geofence.fromJson(Map<String, dynamic> json) => Geofence(
    enabled: json['enabled'] as bool? ?? true,
    center: latLngFromJson(Map<String, dynamic>.from(json['center'] as Map)),
    radiusM: ((json['radiusM'] as num?)?.toDouble() ?? defaultRadius).clamp(
      minRadius,
      maxRadius,
    ),
  );

  @override
  List<Object?> get props => [enabled, center, radiusM];
}

/// The three tracking limits from the research app's settings popup.
class TrackingSettings extends Equatable {
  const TrackingSettings({
    this.maxDurationMin = 30,
    this.maxPoints = 200,
    this.intervalSec = 2,
  });

  static const int durationLow = 5, durationHigh = 120;
  static const int pointsLow = 50, pointsHigh = 500;
  static const int intervalLow = 1, intervalHigh = 10;

  final int maxDurationMin;
  final int maxPoints;
  final int intervalSec;

  Duration get maxDuration => Duration(minutes: maxDurationMin);
  Duration get interval => Duration(seconds: intervalSec);

  TrackingSettings copyWith({
    int? maxDurationMin,
    int? maxPoints,
    int? intervalSec,
  }) => TrackingSettings(
    maxDurationMin: (maxDurationMin ?? this.maxDurationMin).clamp(
      durationLow,
      durationHigh,
    ),
    maxPoints: (maxPoints ?? this.maxPoints).clamp(pointsLow, pointsHigh),
    intervalSec: (intervalSec ?? this.intervalSec).clamp(
      intervalLow,
      intervalHigh,
    ),
  );

  Map<String, dynamic> toJson() => {
    'maxDurationMin': maxDurationMin,
    'maxPoints': maxPoints,
    'intervalSec': intervalSec,
  };

  factory TrackingSettings.fromJson(Map<String, dynamic> json) =>
      const TrackingSettings().copyWith(
        maxDurationMin: json['maxDurationMin'] as int?,
        maxPoints: json['maxPoints'] as int?,
        intervalSec: json['intervalSec'] as int?,
      );

  @override
  List<Object?> get props => [maxDurationMin, maxPoints, intervalSec];
}

enum ActivityType { started, stopped, autoStopped, exited, returned }

class ActivityEvent extends Equatable {
  const ActivityEvent({
    required this.id,
    required this.type,
    required this.time,
    required this.petName,
    this.distanceM,
  });

  final String id;
  final ActivityType type;
  final DateTime time;
  final String petName;

  /// Distance from the zone centre when the event happened (exit / return).
  final double? distanceM;

  Map<String, dynamic> toJson() => {
    'id': id,
    'type': type.name,
    'time': time.toIso8601String(),
    'petName': petName,
    if (distanceM != null) 'distanceM': distanceM,
  };

  factory ActivityEvent.fromJson(Map<String, dynamic> json) => ActivityEvent(
    id: json['id'] as String,
    type: ActivityType.values.byName(json['type'] as String),
    time: DateTime.parse(json['time'] as String),
    petName: json['petName'] as String,
    distanceM: (json['distanceM'] as num?)?.toDouble(),
  );

  @override
  List<Object?> get props => [id, type, time, petName, distanceM];
}

/// Summary of one finished tracking run.
class TrackingSession extends Equatable {
  const TrackingSession({
    required this.petName,
    required this.startedAt,
    required this.endedAt,
    required this.distanceM,
    required this.maxFromCenterM,
    required this.points,
    required this.exits,
  });

  final String petName;
  final DateTime startedAt;
  final DateTime endedAt;
  final double distanceM;
  final double maxFromCenterM;
  final int points;
  final int exits;

  Duration get duration => endedAt.difference(startedAt);

  Map<String, dynamic> toJson() => {
    'petName': petName,
    'startedAt': startedAt.toIso8601String(),
    'endedAt': endedAt.toIso8601String(),
    'distanceM': distanceM,
    'maxFromCenterM': maxFromCenterM,
    'points': points,
    'exits': exits,
  };

  factory TrackingSession.fromJson(Map<String, dynamic> json) =>
      TrackingSession(
        petName: json['petName'] as String,
        startedAt: DateTime.parse(json['startedAt'] as String),
        endedAt: DateTime.parse(json['endedAt'] as String),
        distanceM: (json['distanceM'] as num).toDouble(),
        maxFromCenterM: (json['maxFromCenterM'] as num).toDouble(),
        points: json['points'] as int,
        exits: json['exits'] as int,
      );

  @override
  List<Object?> get props => [
    petName,
    startedAt,
    endedAt,
    distanceM,
    maxFromCenterM,
    points,
    exits,
  ];
}
