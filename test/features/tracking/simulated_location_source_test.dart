import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:pawpaths/features/tracking/data/simulated_location_source.dart';
import 'package:pawpaths/features/tracking/domain/geo.dart';
import 'package:pawpaths/features/tracking/domain/models.dart';

void main() {
  final start = DateTime.utc(2026, 1, 10, 8);
  SimulatedLocationSource make(int seed) =>
      SimulatedLocationSource(random: math.Random(seed), clock: () => start);

  List<GpsFix> run(SimulatedLocationSource s, int n) => [
    for (var i = 0; i < n; i++) s.nextFix(const Duration(seconds: 2)),
  ];

  test('is deterministic for a given seed', () {
    expect(run(make(7), 50), run(make(7), 50));
  });

  test('advances simulated time by the interval', () {
    final fixes = run(make(1), 3);
    expect(fixes.map((f) => f.timestamp.difference(start).inSeconds), [
      2,
      4,
      6,
    ]);
  });

  test('accuracy stays inside the measured 14.5–21.6 m range', () {
    final fixes = run(make(3), 500);
    for (final f in fixes) {
      expect(f.accuracyM, inInclusiveRange(14.5, 21.6));
    }
  });

  test('wandering stays near home over 30 simulated minutes', () {
    final s = make(11);
    var maxD = 0.0;
    for (var i = 0; i < 900; i++) {
      s.nextFix(const Duration(seconds: 2));
      maxD = math.max(maxD, distanceMeters(demoHome, s.truePosition));
    }
    expect(maxD, lessThan(200));
  });

  test('reported fixes scatter around the true point like real GPS', () {
    final s = make(5);
    final errors = <double>[];
    for (var i = 0; i < 2000; i++) {
      final f = s.nextFix(const Duration(seconds: 2));
      errors.add(distanceMeters(f.position, s.truePosition));
    }
    final within30 = errors.where((e) => e <= 30).length / errors.length;
    expect(within30, greaterThan(0.8));
  });

  test('escape runs past the target distance, then heads back', () {
    final s = make(9);
    s.simulateEscape(center: demoHome, beyondM: 280);
    expect(s.isEscaping, isTrue);

    var peak = 0.0;
    var steps = 0;
    while (s.isEscaping && steps < 200) {
      s.nextFix(const Duration(seconds: 2));
      peak = math.max(peak, distanceMeters(demoHome, s.truePosition));
      steps++;
    }
    expect(s.isEscaping, isFalse);
    expect(peak, greaterThanOrEqualTo(280));

    for (var i = 0; i < 300; i++) {
      s.nextFix(const Duration(seconds: 2));
    }
    expect(distanceMeters(demoHome, s.truePosition), lessThan(peak));
  });

  test('speed is reported from the true step', () {
    final s = make(2);
    s.simulateEscape(center: demoHome, beyondM: 500);
    final f = s.nextFix(const Duration(seconds: 2));
    // Sprint is 5–7 m/s = 18–25.2 km/h.
    expect(f.speedKmh, inInclusiveRange(18, 25.3));
  });
}
