import 'dart:math' as math;

import 'regression_engine.dart';

/// A passive collimator blocks rays outside its cone; it does not focus them.
class Collimator {
  Collimator({required this.halfAngleRadians, this.transmission = 1}) {
    if (!(halfAngleRadians > 0 && halfAngleRadians <= math.pi) ||
        !(transmission >= 0 && transmission <= 1)) {
      throw ArgumentError('Invalid collimator angle or transmission.');
    }
  }

  final double halfAngleRadians;
  final double transmission;

  double factorAt(double angleRadians) {
    if (!(angleRadians >= 0 && angleRadians <= math.pi)) {
      throw ArgumentError.value(angleRadians, 'angleRadians');
    }
    return angleRadians <= halfAngleRadians ? transmission : 0;
  }
}

double _inverseSquare(double distance) {
  if (!distance.isFinite || distance <= 0) {
    throw ArgumentError.value(distance, 'distance');
  }
  return (1 / distance) / distance;
}

/// [strength] is the uncollimated intensity at unit distance, excluding background.
double inverseSquareIntensity({
  required double distance,
  required double strength,
  double background = 0,
  Collimator? collimator,
  double angleRadians = 0,
}) {
  if (!strength.isFinite ||
      strength < 0 ||
      !background.isFinite ||
      background < 0) {
    throw ArgumentError(
      'Strength and background must be finite and nonnegative.',
    );
  }
  return background +
      strength *
          (collimator?.factorAt(angleRadians) ?? 1) *
          _inverseSquare(distance);
}

typedef InverseSquareReading = ({
  double distance,
  double intensity,
  double sigma,
  double angleRadians,
});

/// Slope estimates source strength; intercept estimates background.
LinearFit? fitInverseSquare(
  List<InverseSquareReading> readings, {
  Collimator? collimator,
}) => weightedRegression([
  for (final r in readings)
    (
      x:
          (collimator?.factorAt(r.angleRadians) ?? 1) *
          _inverseSquare(r.distance),
      y: r.intensity,
      sigma: r.sigma,
    ),
]);
