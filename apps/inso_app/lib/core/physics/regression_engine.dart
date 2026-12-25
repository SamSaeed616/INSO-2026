import 'dart:math' as math;

typedef WeightedPoint = ({double x, double y, double sigma});
typedef LinearFit = ({
  double slope,
  double intercept,
  double sigmaSlope,
  double sigmaIntercept,
  double? rSquared,
  double reducedChiSquared,
  List<double> residuals,
});

LinearFit? weightedRegression(List<WeightedPoint> points) {
  if (points.any(
    (p) => !p.x.isFinite || !p.y.isFinite || !p.sigma.isFinite || p.sigma <= 0,
  )) {
    throw ArgumentError(
      'Weights require finite coordinates and positive uncertainties.',
    );
  }
  if (points.length < 3) return null;
  final weights = points.map((p) => 1 / (p.sigma * p.sigma)).toList();
  var sum = 0.0, xMean = 0.0, yMean = 0.0;
  for (var i = 0; i < points.length; i++) {
    sum += weights[i];
    xMean += weights[i] * points[i].x;
    yMean += weights[i] * points[i].y;
  }
  xMean /= sum;
  yMean /= sum;
  var xx = 0.0, xy = 0.0, yy = 0.0;
  for (var i = 0; i < points.length; i++) {
    final x = points[i].x - xMean, y = points[i].y - yMean;
    xx += weights[i] * x * x;
    xy += weights[i] * x * y;
    yy += weights[i] * y * y;
  }
  if (xx <= 0 || !xx.isFinite || !xy.isFinite || !yy.isFinite) return null;
  final slope = xy / xx, intercept = yMean - slope * xMean;
  final residuals = [
    for (final point in points) point.y - intercept - slope * point.x,
  ];
  var chi = 0.0;
  for (var i = 0; i < points.length; i++) {
    chi += weights[i] * residuals[i] * residuals[i];
  }
  return (
    slope: slope,
    intercept: intercept,
    sigmaSlope: math.sqrt(1 / xx),
    sigmaIntercept: math.sqrt(1 / sum + xMean * xMean / xx),
    rSquared: yy > 0 ? 1 - chi / yy : null,
    reducedChiSquared: chi / (points.length - 2),
    residuals: List.unmodifiable(residuals),
  );
}
