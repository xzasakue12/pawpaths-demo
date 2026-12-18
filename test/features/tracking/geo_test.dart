import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:pawpaths/features/tracking/domain/geo.dart';

void main() {
  const home = LatLng(13.7290, 100.5560);

  group('distanceMeters', () {
    test('is zero for the same point', () {
      expect(distanceMeters(home, home), 0);
    });

    test('one degree of latitude is about 111.2 km', () {
      final d = distanceMeters(const LatLng(0, 0), const LatLng(1, 0));
      expect(d, closeTo(111195, 5));
    });

    test('Bangkok to Chiang Mai is about 584 km', () {
      final d = distanceMeters(
        const LatLng(13.7563, 100.5018),
        const LatLng(18.7883, 98.9853),
      );
      expect(d / 1000, closeTo(584, 3));
    });

    test('is symmetric', () {
      const other = LatLng(13.7350, 100.5600);
      expect(distanceMeters(home, other), distanceMeters(other, home));
    });
  });

  group('offsetMeters / bearingDegrees', () {
    for (final bearing in [0.0, 45.0, 90.0, 180.0, 270.0]) {
      test('round-trips 250 m at $bearing°', () {
        final p = offsetMeters(home, 250, bearing);
        expect(distanceMeters(home, p), closeTo(250, 0.01));
        expect(bearingDegrees(home, p), closeTo(bearing % 360, 0.01));
      });
    }

    test('north moves latitude up only', () {
      final p = offsetMeters(home, 100, 0);
      expect(p.latitude, greaterThan(home.latitude));
      expect(p.longitude, closeTo(home.longitude, 1e-9));
    });
  });

  group('evaluateZone', () {
    ZoneStatus eval(ZoneStatus prev, double d) =>
        evaluateZone(previous: prev, distanceM: d, radiusM: 200, accuracyM: 15);

    test('inside until the fix passes the edge', () {
      expect(eval(ZoneStatus.unknown, 120), ZoneStatus.inside);
      expect(eval(ZoneStatus.inside, 200), ZoneStatus.inside);
      expect(eval(ZoneStatus.inside, 200.5), ZoneStatus.outside);
    });

    test('stays outside while jittering just inside the edge', () {
      expect(eval(ZoneStatus.outside, 199), ZoneStatus.outside);
      expect(eval(ZoneStatus.outside, 186), ZoneStatus.outside);
    });

    test('returns inside once clearly back (radius - accuracy)', () {
      expect(eval(ZoneStatus.outside, 185), ZoneStatus.inside);
    });

    test('hysteresis margin is capped at 10% of the radius', () {
      final z = evaluateZone(
        previous: ZoneStatus.outside,
        distanceM: 45,
        radiusM: 50,
        accuracyM: 20,
      );
      expect(z, ZoneStatus.inside); // margin 5 m, not 20 m
    });
  });

  test('formatDistance', () {
    expect(formatDistance(86.4), '86 m');
    expect(formatDistance(1240), '1.24 km');
  });
}
