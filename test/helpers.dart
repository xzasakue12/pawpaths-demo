import 'dart:async';

import 'package:hydrated_bloc/hydrated_bloc.dart';
import 'package:latlong2/latlong.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pawpaths/features/tracking/data/location_source.dart';
import 'package:pawpaths/features/tracking/data/simulated_location_source.dart';
import 'package:pawpaths/features/tracking/domain/geo.dart';
import 'package:pawpaths/features/tracking/domain/models.dart';

class MockStorage extends Mock implements Storage {}

/// In-memory HydratedBloc storage that starts empty.
MockStorage mockHydratedStorage() {
  final storage = MockStorage();
  when(() => storage.read(any())).thenReturn(null);
  when(() => storage.write(any(), any<dynamic>())).thenAnswer((_) async {});
  when(() => storage.delete(any())).thenAnswer((_) async {});
  when(() => storage.clear()).thenAnswer((_) async {});
  HydratedBloc.storage = storage;
  return storage;
}

/// Location source driven by hand from the test.
class FakeLocationSource implements LocationSource {
  final controller = StreamController<GpsFix>.broadcast();
  int watchCalls = 0;
  Duration? lastInterval;
  double? lastPlayback;
  ({LatLng center, double beyondM})? escape;

  @override
  LatLng get home => demoHome;

  @override
  Stream<GpsFix> watch({required Duration interval, double playback = 1}) {
    watchCalls++;
    lastInterval = interval;
    lastPlayback = playback;
    return controller.stream;
  }

  @override
  void simulateEscape({required LatLng center, required double beyondM}) {
    escape = (center: center, beyondM: beyondM);
  }

  void emit(GpsFix fix) => controller.add(fix);
}

final DateTime t0 = DateTime.utc(2026, 1, 10, 8);

/// A fix [northM] metres north of the demo home, [seconds] after [t0],
/// moving at 1 m/s.
GpsFix fixAt(double northM, double seconds, {double accuracyM = 15}) => GpsFix(
  position: offsetMeters(demoHome, northM, 0),
  accuracyM: accuracyM,
  speedKmh: 3.6,
  timestamp: t0.add(Duration(milliseconds: (seconds * 1000).round())),
);

Future<void> flush() async {
  for (var i = 0; i < 5; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}
