import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:hydrated_bloc/hydrated_bloc.dart';
import 'package:latlong2/latlong.dart';

import '../data/location_source.dart';
import '../domain/geo.dart';
import '../domain/models.dart';

part 'tracking_event.dart';
part 'tracking_state.dart';

/// Live tracking, geofence monitoring and the activity log.
///
/// Persisted: zone, settings, playback speed, events and past sessions.
/// Not persisted: the live run (fix, trail, alert); a reload starts idle.
class TrackingBloc extends HydratedBloc<TrackingEvent, TrackingState> {
  TrackingBloc({required LocationSource source})
    : _source = source,
      super(TrackingState.initial(source.home)) {
    on<TrackingStarted>(_onStarted);
    on<TrackingStopped>(_onStopped);
    on<_FixReceived>(_onFix);
    on<GeofenceUpdated>(_onGeofenceUpdated);
    on<GeofenceCenteredOnPet>(_onCenteredOnPet);
    on<TrackingSettingsChanged>(_onSettingsChanged);
    on<PlaybackChanged>(_onPlaybackChanged);
    on<EscapeSimulated>(_onEscape);
    on<AlertDismissed>((_, emit) => emit(state.copyWith(alertActive: false)));
    on<ActivityCleared>(
      (_, emit) => emit(state.copyWith(events: const [], sessions: const [])),
    );
  }

  static const int maxEvents = 60;
  static const int maxSessions = 20;

  final LocationSource _source;
  StreamSubscription<GpsFix>? _sub;
  int _seq = 0;

  void _listen() {
    _sub?.cancel();
    _sub = _source
        .watch(interval: state.settings.interval, playback: state.playback)
        .listen((fix) => add(_FixReceived(fix)));
  }

  ActivityEvent _event(ActivityType type, DateTime time, {double? distanceM}) =>
      ActivityEvent(
        id: '${time.microsecondsSinceEpoch}-${_seq++}',
        type: type,
        time: time,
        petName: state.petName,
        distanceM: distanceM,
      );

  List<ActivityEvent> _log(ActivityEvent e, [List<ActivityEvent>? base]) =>
      [e, ...(base ?? state.events)].take(maxEvents).toList();

  void _onStarted(TrackingStarted event, Emitter<TrackingState> emit) {
    if (state.isTracking) return;
    emit(
      state.copyWith(
        status: TrackingStatus.tracking,
        petName: event.petName,
        trail: const [],
        zone: ZoneStatus.unknown,
        alertActive: false,
        sessionStart: () => null,
        sessionDistanceM: 0,
        sessionMaxFromCenterM: 0,
        sessionExits: 0,
        sessionPoints: 0,
      ),
    );
    _listen();
  }

  void _onStopped(TrackingStopped event, Emitter<TrackingState> emit) {
    if (!state.isTracking) return;
    _finish(emit, ActivityType.stopped);
  }

  void _finish(Emitter<TrackingState> emit, ActivityType reason) {
    _sub?.cancel();
    _sub = null;
    final end = state.fix?.timestamp ?? DateTime.now();
    final start = state.sessionStart ?? end;
    final session = TrackingSession(
      petName: state.petName,
      startedAt: start,
      endedAt: end,
      distanceM: state.sessionDistanceM,
      maxFromCenterM: state.sessionMaxFromCenterM,
      points: state.sessionPoints,
      exits: state.sessionExits,
    );
    emit(
      state.copyWith(
        status: TrackingStatus.idle,
        alertActive: false,
        events: _log(_event(reason, end)),
        sessions: [session, ...state.sessions].take(maxSessions).toList(),
        sessionStart: () => null,
      ),
    );
  }

  void _onFix(_FixReceived event, Emitter<TrackingState> emit) {
    if (!state.isTracking) return;
    final fix = event.fix;
    final first = state.sessionStart == null;
    final start = state.sessionStart ?? fix.timestamp;

    var events = state.events;
    if (first) {
      events = _log(_event(ActivityType.started, fix.timestamp), events);
    }

    // Distance from Doppler speed × time, not from fix-to-fix jumps: summing
    // noisy fixes would add metres of fake walking even when the pet sleeps.
    var travelled = state.sessionDistanceM;
    final last = state.fix;
    if (!first && last != null) {
      final dt = fix.timestamp.difference(last.timestamp).inMilliseconds / 1000;
      if (dt > 0) travelled += fix.speedKmh / 3.6 * dt;
    }

    final fromCenter = distanceMeters(state.geofence.center, fix.position);
    var zone = ZoneStatus.unknown;
    var alert = state.alertActive;
    var exits = state.sessionExits;
    if (state.geofence.enabled) {
      zone = evaluateZone(
        previous: state.zone,
        distanceM: fromCenter,
        radiusM: state.geofence.radiusM,
        accuracyM: fix.accuracyM,
      );
      if (zone == ZoneStatus.outside && state.zone != ZoneStatus.outside) {
        alert = true;
        exits++;
        events = _log(
          _event(ActivityType.exited, fix.timestamp, distanceM: fromCenter),
          events,
        );
      } else if (zone == ZoneStatus.inside &&
          state.zone == ZoneStatus.outside) {
        alert = false;
        events = _log(
          _event(ActivityType.returned, fix.timestamp, distanceM: fromCenter),
          events,
        );
      }
    }

    final trail = [...state.trail, fix.position];
    final overflow = trail.length - state.settings.maxPoints;

    emit(
      state.copyWith(
        fix: fix,
        trail: overflow > 0 ? trail.sublist(overflow) : trail,
        zone: zone,
        alertActive: alert,
        sessionStart: () => start,
        sessionDistanceM: travelled,
        sessionMaxFromCenterM: fromCenter > state.sessionMaxFromCenterM
            ? fromCenter
            : state.sessionMaxFromCenterM,
        sessionExits: exits,
        sessionPoints: state.sessionPoints + 1,
        events: events,
      ),
    );

    if (fix.timestamp.difference(start) >= state.settings.maxDuration) {
      _finish(emit, ActivityType.autoStopped);
    }
  }

  void _onGeofenceUpdated(GeofenceUpdated event, Emitter<TrackingState> emit) {
    final moved = event.center != null && event.center != state.geofence.center;
    final disabled = event.enabled == false;
    emit(
      state.copyWith(
        geofence: state.geofence.copyWith(
          enabled: event.enabled,
          radiusM: event.radiusM,
          center: event.center,
        ),
        // A new centre or a disabled zone makes the old verdict meaningless.
        zone: moved || disabled ? ZoneStatus.unknown : null,
        alertActive: moved || disabled ? false : null,
      ),
    );
  }

  void _onCenteredOnPet(
    GeofenceCenteredOnPet event,
    Emitter<TrackingState> emit,
  ) {
    final center = state.fix?.position ?? _source.home;
    add(GeofenceUpdated(center: center));
  }

  void _onSettingsChanged(
    TrackingSettingsChanged event,
    Emitter<TrackingState> emit,
  ) {
    final intervalChanged =
        event.settings.intervalSec != state.settings.intervalSec;
    final trail = state.trail;
    final overflow = trail.length - event.settings.maxPoints;
    emit(
      state.copyWith(
        settings: event.settings,
        trail: overflow > 0 ? trail.sublist(overflow) : null,
      ),
    );
    if (state.isTracking && intervalChanged) _listen();
  }

  void _onPlaybackChanged(PlaybackChanged event, Emitter<TrackingState> emit) {
    if (event.speed == state.playback) return;
    emit(state.copyWith(playback: event.speed));
    if (state.isTracking) _listen();
  }

  void _onEscape(EscapeSimulated event, Emitter<TrackingState> emit) {
    if (!state.isTracking || !state.geofence.enabled) return;
    _source.simulateEscape(
      center: state.geofence.center,
      beyondM: state.geofence.radiusM * 1.25 + 30,
    );
  }

  @override
  Future<void> close() {
    _sub?.cancel();
    return super.close();
  }

  @override
  TrackingState? fromJson(Map<String, dynamic> json) {
    try {
      return TrackingState(
        geofence: Geofence.fromJson(
          Map<String, dynamic>.from(json['geofence'] as Map),
        ),
        settings: TrackingSettings.fromJson(
          Map<String, dynamic>.from(json['settings'] as Map),
        ),
        playback: (json['playback'] as num?)?.toDouble() ?? 4,
        events: (json['events'] as List? ?? const [])
            .map((e) => ActivityEvent.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
        sessions: (json['sessions'] as List? ?? const [])
            .map((e) => TrackingSession.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
      );
    } catch (_) {
      return null;
    }
  }

  @override
  Map<String, dynamic>? toJson(TrackingState state) => {
    'geofence': state.geofence.toJson(),
    'settings': state.settings.toJson(),
    'playback': state.playback,
    'events': state.events.map((e) => e.toJson()).toList(),
    'sessions': state.sessions.map((s) => s.toJson()).toList(),
  };
}
