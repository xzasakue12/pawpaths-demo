import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pawpaths/features/tracking/bloc/tracking_bloc.dart';
import 'package:pawpaths/features/tracking/data/simulated_location_source.dart';
import 'package:pawpaths/features/tracking/domain/geo.dart';
import 'package:pawpaths/features/tracking/domain/models.dart';

import '../../helpers.dart';

void main() {
  late FakeLocationSource source;
  late TrackingBloc bloc;

  setUp(() {
    mockHydratedStorage();
    source = FakeLocationSource();
    bloc = TrackingBloc(source: source);
  });

  tearDown(() => bloc.close());

  Future<void> start() async {
    bloc.add(const TrackingStarted('Mochi'));
    await flush();
  }

  Future<void> feed(List<GpsFix> fixes) async {
    for (final f in fixes) {
      source.emit(f);
      await flush();
    }
  }

  List<ActivityType> eventTypes() =>
      bloc.state.events.reversed.map((e) => e.type).toList();

  test('starts idle with the default 200 m zone at home', () {
    expect(bloc.state.status, TrackingStatus.idle);
    expect(bloc.state.geofence.center, demoHome);
    expect(bloc.state.geofence.radiusM, 200);
    expect(bloc.state.playback, 4);
  });

  test('start listens with the configured interval and playback', () async {
    await start();
    expect(bloc.state.isTracking, isTrue);
    expect(bloc.state.petName, 'Mochi');
    expect(source.lastInterval, const Duration(seconds: 2));
    expect(source.lastPlayback, 4);
  });

  test('first fix logs "started" and marks the pet inside', () async {
    await start();
    await feed([fixAt(40, 0)]);
    expect(eventTypes(), [ActivityType.started]);
    expect(bloc.state.zone, ZoneStatus.inside);
    expect(bloc.state.distanceFromCenterM, closeTo(40, 0.1));
  });

  test('one real exit = one alert, despite jitter at the edge', () async {
    await start();
    await feed([
      fixAt(150, 0),
      fixAt(230, 2), // out
      fixAt(195, 4), // jitter back inside the edge
      fixAt(212, 6), // out again
      fixAt(190, 8),
    ]);
    expect(bloc.state.zone, ZoneStatus.outside);
    expect(bloc.state.alertActive, isTrue);
    expect(bloc.state.sessionExits, 1);
    expect(eventTypes(), [ActivityType.started, ActivityType.exited]);
    expect(bloc.state.events.first.distanceM, closeTo(230, 0.1));
  });

  test('coming clearly back logs "returned" and clears the alert', () async {
    await start();
    await feed([fixAt(100, 0), fixAt(260, 2), fixAt(120, 4)]);
    expect(bloc.state.zone, ZoneStatus.inside);
    expect(bloc.state.alertActive, isFalse);
    expect(eventTypes(), [
      ActivityType.started,
      ActivityType.exited,
      ActivityType.returned,
    ]);
  });

  test('dismissing the alert keeps the pet marked outside', () async {
    await start();
    await feed([fixAt(100, 0), fixAt(260, 2)]);
    bloc.add(const AlertDismissed());
    await flush();
    expect(bloc.state.alertActive, isFalse);
    expect(bloc.state.zone, ZoneStatus.outside);
  });

  test('a disabled zone never alerts', () async {
    bloc.add(const GeofenceUpdated(enabled: false));
    await start();
    await feed([fixAt(100, 0), fixAt(900, 2)]);
    expect(bloc.state.zone, ZoneStatus.unknown);
    expect(bloc.state.alertActive, isFalse);
    expect(eventTypes(), [ActivityType.started]);
  });

  test('trail is a sliding window of maxPoints', () async {
    bloc.add(
      TrackingSettingsChanged(const TrackingSettings().copyWith(maxPoints: 50)),
    );
    await start();
    await feed([for (var i = 0; i < 60; i++) fixAt(i.toDouble(), i * 2.0)]);
    expect(bloc.state.trail.length, 50);
    expect(bloc.state.trail.last, fixAt(59, 0).position);
    expect(bloc.state.sessionPoints, 60);
  });

  test('distance comes from speed × time, not GPS jumps', () async {
    await start();
    // Noisy fixes jumping ±20 m while the reported speed is 1 m/s.
    await feed([fixAt(0, 0), fixAt(20, 10), fixAt(-20, 20), fixAt(10, 30)]);
    expect(bloc.state.sessionDistanceM, closeTo(30, 0.01));
  });

  test('auto-stops at the max duration and saves the session', () async {
    bloc.add(
      TrackingSettingsChanged(
        const TrackingSettings().copyWith(maxDurationMin: 5),
      ),
    );
    await start();
    await feed([fixAt(10, 0), fixAt(260, 120), fixAt(20, 300)]);
    expect(bloc.state.status, TrackingStatus.idle);
    expect(eventTypes().last, ActivityType.autoStopped);
    final s = bloc.state.sessions.single;
    expect(s.duration, const Duration(minutes: 5));
    expect(s.exits, 1);
    expect(s.points, 3);
    expect(s.maxFromCenterM, closeTo(260, 0.1));
  });

  test('stop ends the run and ignores later fixes', () async {
    await start();
    await feed([fixAt(10, 0), fixAt(20, 2)]);
    bloc.add(const TrackingStopped());
    await flush();
    await feed([fixAt(500, 4)]);
    expect(bloc.state.status, TrackingStatus.idle);
    expect(bloc.state.sessions, hasLength(1));
    expect(bloc.state.fix, fixAt(20, 2));
    expect(eventTypes().last, ActivityType.stopped);
  });

  test('escape asks the source to run past radius × 1.25 + 30 m', () async {
    bloc.add(const GeofenceUpdated(radiusM: 300));
    await start();
    bloc.add(const EscapeSimulated());
    await flush();
    expect(source.escape?.center, demoHome);
    expect(source.escape?.beyondM, 405);
  });

  test('escape does nothing while idle', () async {
    bloc.add(const EscapeSimulated());
    await flush();
    expect(source.escape, isNull);
  });

  test('changing the interval while tracking re-subscribes', () async {
    await start();
    bloc.add(
      TrackingSettingsChanged(
        const TrackingSettings().copyWith(intervalSec: 5),
      ),
    );
    await flush();
    expect(source.watchCalls, 2);
    expect(source.lastInterval, const Duration(seconds: 5));
  });

  test('changing playback while tracking re-subscribes', () async {
    await start();
    bloc.add(const PlaybackChanged(10));
    await flush();
    expect(source.watchCalls, 2);
    expect(source.lastPlayback, 10);
  });

  test('radius is clamped to 50–1000 m', () async {
    bloc.add(const GeofenceUpdated(radiusM: 5));
    await flush();
    expect(bloc.state.geofence.radiusM, 50);
    bloc.add(const GeofenceUpdated(radiusM: 5000));
    await flush();
    expect(bloc.state.geofence.radiusM, 1000);
  });

  test('"use current location" moves the zone to the last fix', () async {
    await start();
    await feed([fixAt(100, 0), fixAt(260, 2)]);
    bloc.add(const GeofenceCenteredOnPet());
    await flush();
    expect(bloc.state.geofence.center, fixAt(260, 2).position);
    expect(bloc.state.alertActive, isFalse);
    expect(bloc.state.zone, ZoneStatus.unknown);
  });

  test('persists settings and history but not the live run', () async {
    bloc.add(const GeofenceUpdated(radiusM: 350));
    await start();
    await feed([fixAt(10, 0), fixAt(400, 2)]);
    bloc.add(const TrackingStopped());
    await flush();

    final json = bloc.toJson(bloc.state)!;
    final restored = bloc.fromJson(json)!;
    expect(restored.status, TrackingStatus.idle);
    expect(restored.fix, isNull);
    expect(restored.trail, isEmpty);
    expect(restored.geofence.radiusM, 350);
    expect(restored.events, bloc.state.events);
    expect(restored.sessions, bloc.state.sessions);
  });

  test('corrupt saved data falls back to defaults', () {
    expect(bloc.fromJson({'geofence': 'nope'}), isNull);
  });

  blocTest<TrackingBloc, TrackingState>(
    'clearing activity empties events and sessions',
    build: () => TrackingBloc(source: FakeLocationSource()),
    seed: () => TrackingState(
      geofence: const Geofence(center: demoHome),
      events: [
        ActivityEvent(
          id: '1',
          type: ActivityType.started,
          time: t0,
          petName: 'Mochi',
        ),
      ],
    ),
    act: (b) => b.add(const ActivityCleared()),
    expect: () => [
      isA<TrackingState>()
          .having((s) => s.events, 'events', isEmpty)
          .having((s) => s.sessions, 'sessions', isEmpty),
    ],
  );

  test('distance helper sanity for fixtures', () {
    expect(
      distanceMeters(demoHome, fixAt(123, 0).position),
      closeTo(123, 0.01),
    );
  });
}
