import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';

import '../domain/geo.dart';
import '../domain/models.dart';
import 'location_source.dart';

/// Benjakitti Forest Park, Bangkok: a public park used as the demo home.
const LatLng demoHome = LatLng(13.7290, 100.5560);

/// A believable cat walk with believable GPS error.
///
/// * Movement: random walk with rests, heading jitter and a soft pull back
///   home once the pet strays more than [leashM] metres.
/// * Error: the reported point is the true point plus AR(1)-correlated noise
///   per axis (consecutive fixes drift together, like real receivers), sized
///   so the 68 % radius matches the reported accuracy. Accuracy itself
///   drifts inside the 14.5–21.6 m range measured in the original research.
class SimulatedLocationSource implements LocationSource {
  SimulatedLocationSource({
    LatLng home = demoHome,
    math.Random? random,
    DateTime Function()? clock,
    this.leashM = 70,
  }) : _home = home,
       _attractor = home,
       _truePos = home,
       _random = random ?? math.Random(),
       _clock = clock ?? DateTime.now {
    _heading = _random.nextDouble() * 360;
  }

  static const double minAccuracy = 14.5;
  static const double maxAccuracy = 21.6;

  final LatLng _home;
  final math.Random _random;
  final DateTime Function() _clock;
  final double leashM;

  LatLng _truePos;
  LatLng _attractor;
  late double _heading;
  double _speed = 1.2; // m/s
  int _restSteps = 0;
  double _accuracy = 17;
  double _noiseE = 0, _noiseN = 0; // metres
  DateTime? _simNow;

  bool _escaping = false;
  double _escapeUntilM = 0;

  @override
  LatLng get home => _home;

  @visibleForTesting
  LatLng get truePosition => _truePos;

  bool get isEscaping => _escaping;

  @override
  Stream<GpsFix> watch({required Duration interval, double playback = 1}) {
    final realMs = (interval.inMilliseconds / playback).round().clamp(
      100,
      60000,
    );
    late StreamController<GpsFix> controller;
    Timer? timer;
    controller = StreamController<GpsFix>(
      onListen: () {
        final now = _clock();
        if (_simNow == null || _simNow!.isBefore(now)) _simNow = now;
        controller.add(nextFix(Duration.zero));
        timer = Timer.periodic(Duration(milliseconds: realMs), (_) {
          controller.add(nextFix(interval));
        });
      },
      onCancel: () => timer?.cancel(),
    );
    return controller.stream;
  }

  @override
  void simulateEscape({required LatLng center, required double beyondM}) {
    _attractor = center;
    _escaping = true;
    _escapeUntilM = beyondM;
    _restSteps = 0;
    final d = distanceMeters(center, _truePos);
    _heading = d < 1
        ? _random.nextDouble() * 360
        : bearingDegrees(center, _truePos);
  }

  /// Advances the simulation by [dt] and returns the reported fix.
  @visibleForTesting
  GpsFix nextFix(Duration dt) {
    final seconds = dt.inMilliseconds / 1000;
    _simNow = (_simNow ?? _clock()).add(dt);

    final before = _truePos;
    if (seconds > 0) _move(seconds);
    final stepM = distanceMeters(before, _truePos);

    _accuracy = (_accuracy + _gauss() * 0.6).clamp(minAccuracy, maxAccuracy);
    final sigma = _accuracy / 1.51; // 68 % radius of a 2D Gaussian
    final rho = 0.85;
    final k = math.sqrt(1 - rho * rho) * sigma;
    _noiseE = rho * _noiseE + k * _gauss();
    _noiseN = rho * _noiseN + k * _gauss();

    final noiseM = math.sqrt(_noiseE * _noiseE + _noiseN * _noiseN);
    final noiseBearing =
        (math.atan2(_noiseE, _noiseN) * 180 / math.pi + 360) % 360;
    final reported = offsetMeters(_truePos, noiseM, noiseBearing);

    return GpsFix(
      position: reported,
      accuracyM: double.parse(_accuracy.toStringAsFixed(1)),
      speedKmh: seconds > 0 ? stepM / seconds * 3.6 : 0,
      timestamp: _simNow!,
    );
  }

  void _move(double seconds) {
    final fromAttractor = distanceMeters(_attractor, _truePos);

    if (_escaping) {
      if (fromAttractor >= _escapeUntilM) {
        _escaping = false;
        _restSteps = 2 + _random.nextInt(3); // catch breath, then roam home
      } else {
        _heading = bearingDegrees(_attractor, _truePos) + _gauss() * 8;
        _speed = 5 + _random.nextDouble() * 2;
        _truePos = offsetMeters(_truePos, _speed * seconds, _heading);
        return;
      }
    }

    if (_restSteps > 0) {
      _restSteps--;
      _speed = 0;
      return;
    }
    if (_random.nextDouble() < 0.15) {
      _restSteps = 1 + _random.nextInt(4);
      _speed = 0;
      return;
    }

    _heading += (_random.nextDouble() * 2 - 1) * 40;
    if (fromAttractor > leashM) {
      final homeward = bearingDegrees(_truePos, _attractor);
      final pull = math.min(1.0, (fromAttractor - leashM) / 100);
      _heading = _blendBearing(_heading, homeward, pull);
    }
    final target = 0.6 + _random.nextDouble() * 2.2;
    _speed = _speed * 0.5 + target * 0.5;
    _truePos = offsetMeters(_truePos, _speed * seconds, _heading);
  }

  double _blendBearing(double a, double b, double t) {
    final diff = ((b - a + 540) % 360) - 180;
    return (a + diff * t + 360) % 360;
  }

  double _gauss() {
    final u1 = 1 - _random.nextDouble();
    final u2 = _random.nextDouble();
    return math.sqrt(-2 * math.log(u1)) * math.cos(2 * math.pi * u2);
  }
}
