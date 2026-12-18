part of 'tracking_bloc.dart';

enum TrackingStatus { idle, tracking }

class TrackingState extends Equatable {
  const TrackingState({
    required this.geofence,
    this.status = TrackingStatus.idle,
    this.settings = const TrackingSettings(),
    this.playback = 4,
    this.fix,
    this.trail = const [],
    this.zone = ZoneStatus.unknown,
    this.alertActive = false,
    this.petName = '',
    this.sessionStart,
    this.sessionDistanceM = 0,
    this.sessionMaxFromCenterM = 0,
    this.sessionExits = 0,
    this.sessionPoints = 0,
    this.events = const [],
    this.sessions = const [],
  });

  factory TrackingState.initial(LatLng home) =>
      TrackingState(geofence: Geofence(center: home));

  static const List<double> playbackOptions = [1, 4, 10];

  final TrackingStatus status;
  final Geofence geofence;
  final TrackingSettings settings;
  final double playback;

  final GpsFix? fix;
  final List<LatLng> trail;
  final ZoneStatus zone;
  final bool alertActive;

  final String petName;
  final DateTime? sessionStart;
  final double sessionDistanceM;
  final double sessionMaxFromCenterM;
  final int sessionExits;
  final int sessionPoints;

  /// Newest first.
  final List<ActivityEvent> events;

  /// Newest first.
  final List<TrackingSession> sessions;

  bool get isTracking => status == TrackingStatus.tracking;

  double? get distanceFromCenterM =>
      fix == null ? null : distanceMeters(geofence.center, fix!.position);

  Duration get elapsed {
    if (sessionStart == null || fix == null) return Duration.zero;
    final d = fix!.timestamp.difference(sessionStart!);
    return d.isNegative ? Duration.zero : d;
  }

  TrackingState copyWith({
    TrackingStatus? status,
    Geofence? geofence,
    TrackingSettings? settings,
    double? playback,
    GpsFix? fix,
    List<LatLng>? trail,
    ZoneStatus? zone,
    bool? alertActive,
    String? petName,
    DateTime? Function()? sessionStart,
    double? sessionDistanceM,
    double? sessionMaxFromCenterM,
    int? sessionExits,
    int? sessionPoints,
    List<ActivityEvent>? events,
    List<TrackingSession>? sessions,
  }) {
    return TrackingState(
      status: status ?? this.status,
      geofence: geofence ?? this.geofence,
      settings: settings ?? this.settings,
      playback: playback ?? this.playback,
      fix: fix ?? this.fix,
      trail: trail ?? this.trail,
      zone: zone ?? this.zone,
      alertActive: alertActive ?? this.alertActive,
      petName: petName ?? this.petName,
      sessionStart: sessionStart != null ? sessionStart() : this.sessionStart,
      sessionDistanceM: sessionDistanceM ?? this.sessionDistanceM,
      sessionMaxFromCenterM:
          sessionMaxFromCenterM ?? this.sessionMaxFromCenterM,
      sessionExits: sessionExits ?? this.sessionExits,
      sessionPoints: sessionPoints ?? this.sessionPoints,
      events: events ?? this.events,
      sessions: sessions ?? this.sessions,
    );
  }

  @override
  List<Object?> get props => [
    status,
    geofence,
    settings,
    playback,
    fix,
    trail,
    zone,
    alertActive,
    petName,
    sessionStart,
    sessionDistanceM,
    sessionMaxFromCenterM,
    sessionExits,
    sessionPoints,
    events,
    sessions,
  ];
}
