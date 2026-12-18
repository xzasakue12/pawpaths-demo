import 'dart:math' as math;

import 'package:latlong2/latlong.dart';

/// Mean Earth radius (IUGG), metres.
const double earthRadiusM = 6371008.8;

double _rad(double deg) => deg * math.pi / 180;
double _deg(double rad) => rad * 180 / math.pi;

/// Great-circle distance in metres (Haversine formula).
double distanceMeters(LatLng a, LatLng b) {
  final dLat = _rad(b.latitude - a.latitude);
  final dLng = _rad(b.longitude - a.longitude);
  final sinLat = math.sin(dLat / 2);
  final sinLng = math.sin(dLng / 2);
  final h =
      sinLat * sinLat +
      math.cos(_rad(a.latitude)) * math.cos(_rad(b.latitude)) * sinLng * sinLng;
  return 2 * earthRadiusM * math.asin(math.min(1.0, math.sqrt(h)));
}

/// Initial bearing from [from] to [to], degrees clockwise from north (0-360).
double bearingDegrees(LatLng from, LatLng to) {
  final lat1 = _rad(from.latitude);
  final lat2 = _rad(to.latitude);
  final dLng = _rad(to.longitude - from.longitude);
  final y = math.sin(dLng) * math.cos(lat2);
  final x =
      math.cos(lat1) * math.sin(lat2) -
      math.sin(lat1) * math.cos(lat2) * math.cos(dLng);
  return (_deg(math.atan2(y, x)) + 360) % 360;
}

/// Point reached by travelling [distanceM] metres from [origin] on a
/// [bearingDeg] heading.
LatLng offsetMeters(LatLng origin, double distanceM, double bearingDeg) {
  final angular = distanceM / earthRadiusM;
  final bearing = _rad(bearingDeg);
  final lat1 = _rad(origin.latitude);
  final lng1 = _rad(origin.longitude);
  final lat2 = math.asin(
    math.sin(lat1) * math.cos(angular) +
        math.cos(lat1) * math.sin(angular) * math.cos(bearing),
  );
  final lng2 =
      lng1 +
      math.atan2(
        math.sin(bearing) * math.sin(angular) * math.cos(lat1),
        math.cos(angular) - math.sin(lat1) * math.sin(lat2),
      );
  return LatLng(_deg(lat2), ((_deg(lng2) + 540) % 360) - 180);
}

enum ZoneStatus { unknown, inside, outside }

/// Circular geofence check with hysteresis.
///
/// A pet counts as "outside" as soon as the fix passes the edge, but only
/// counts as back "inside" once it is clearly inside again (by the fix
/// accuracy, capped at 10 % of the radius). Without this, GPS jitter around
/// the edge would fire a stream of exit alerts for a single real exit.
ZoneStatus evaluateZone({
  required ZoneStatus previous,
  required double distanceM,
  required double radiusM,
  double accuracyM = 0,
}) {
  if (previous == ZoneStatus.outside) {
    final margin = math.min(accuracyM, radiusM * 0.1);
    return distanceM <= radiusM - margin
        ? ZoneStatus.inside
        : ZoneStatus.outside;
  }
  return distanceM > radiusM ? ZoneStatus.outside : ZoneStatus.inside;
}

/// "86 m" / "1.24 km".
String formatDistance(double meters) {
  if (meters < 1000) return '${meters.round()} m';
  return '${(meters / 1000).toStringAsFixed(2)} km';
}
