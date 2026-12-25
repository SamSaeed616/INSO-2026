import 'dart:math' as math;

/// Approximate narrow-beam linear attenuation at 0.662 MeV, in cm⁻¹.
/// Concrete is representative ordinary concrete; actual composition varies.
enum Absorber {
  lead(1.25),
  aluminum(.202),
  concrete(.177),
  water(.086);

  const Absorber(this.mu);
  final double mu;
  double get hvl => math.ln2 / mu;
}

double attenuatedRate(
  double x, {
  required double mu,
  required double i0,
  double background = 0,
}) {
  if ([x, mu, i0, background].any((v) => !v.isFinite || v < 0)) {
    throw ArgumentError('Expected finite, nonnegative attenuation inputs.');
  }
  return i0 * math.exp(-mu * x) + background;
}

/// Seeded sampler. Uses independent Poisson increments for large means to
/// retain the discrete distribution, instead of rounding a Gaussian tail.
class PoissonSampler {
  PoissonSampler(int seed) : _random = math.Random(seed);
  final math.Random _random;
  int sample(double mean) {
    if (!mean.isFinite || mean < 0 || mean > 1000000) {
      throw RangeError.range(mean, 0, 1000000, 'mean');
    }
    var count = 0;
    while (mean > 0) {
      final increment = math.min(30.0, mean);
      final threshold = math.exp(-increment);
      var product = _random.nextDouble();
      while (product > threshold) {
        count++;
        product *= _random.nextDouble();
      }
      mean -= increment;
    }
    return count;
  }
}

typedef AttenuationReading = ({
  double thickness,
  double counts,
  double seconds,
});
typedef AttenuationFit = ({
  double slope,
  double mu,
  double sigmaMu,
  double rSquared,
  double? hvl,
});

/// Weighted fit on log(net rate), with Poisson variance on the measured
/// counts, treating the background rate as independently known exactly.
AttenuationFit? fitAttenuation(
  Iterable<AttenuationReading> readings, {
  double background = 0,
}) {
  if (!background.isFinite || background < 0) {
    throw ArgumentError.value(background);
  }
  final points = <({double x, double y, double w})>[];
  for (final r in readings) {
    if (!r.thickness.isFinite ||
        r.thickness < 0 ||
        !r.counts.isFinite ||
        r.counts <= 0 ||
        !r.seconds.isFinite ||
        r.seconds <= 0) {
      continue;
    }
    final net = r.counts - background * r.seconds;
    if (net <= 0) continue;
    final w = net * (net / r.counts);
    final y = math.log(net) - math.log(r.seconds);
    if (w.isFinite && w > 0 && y.isFinite) {
      points.add((x: r.thickness, y: y, w: w));
    }
  }
  if (points.length < 3) return null;
  final weight = points.fold(0.0, (sum, p) => sum + p.w);
  final xMean = points.fold(0.0, (sum, p) => sum + p.w * p.x) / weight;
  final yMean = points.fold(0.0, (sum, p) => sum + p.w * p.y) / weight;
  var xx = 0.0, xy = 0.0, yy = 0.0;
  for (final p in points) {
    final x = p.x - xMean, y = p.y - yMean;
    xx += p.w * x * x;
    xy += p.w * x * y;
    yy += p.w * y * y;
  }
  if (xx <= 0 || yy <= 0 || !xx.isFinite || !yy.isFinite || !xy.isFinite) {
    return null;
  }
  final slope = xy / xx, mu = -slope;
  final residual = points.fold(0.0, (sum, p) {
    final d = p.y - yMean - slope * (p.x - xMean);
    return sum + p.w * d * d;
  });
  return (
    slope: slope,
    mu: mu,
    sigmaMu: 1 / math.sqrt(xx),
    rSquared: 1 - residual / yy,
    hvl: mu > 0 ? math.ln2 / mu : null,
  );
}
