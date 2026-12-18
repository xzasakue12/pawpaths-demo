import 'package:latlong2/latlong.dart';

import '../domain/models.dart';

/// Where position fixes come from. The research app read a real GPS collar
/// phone; this demo plugs in [SimulatedLocationSource] so it runs in any
/// browser without location permission.
abstract class LocationSource {
  /// Default home point (centre of the first safe zone).
  LatLng get home;

  /// Emits one fix every [interval] of simulated time. [playback] speeds the
  /// clock up for demos: ×4 means a fix every interval / 4 of real time.
  Stream<GpsFix> watch({required Duration interval, double playback = 1});

  /// Makes the pet run out of the zone around [center] until it is
  /// [beyondM] metres away, then wander back. No-op for real GPS.
  void simulateEscape({required LatLng center, required double beyondM});
}
