import 'dart:math' as math;

import 'attenuation_engine.dart' show PoissonSampler;
import 'regression_engine.dart';

/// Approximate half-lives in seconds (year = 365.25 days).
enum HalfLifePreset {
  fluorine18(109.77 * 60),
  iodine131(8.02 * 86400),
  cobalt60(5.271 * 365.25 * 86400),
  carbon14(5730 * 365.25 * 86400);

  const HalfLifePreset(this.seconds);
  final double seconds;
}

class HalfLifeEngine {
  HalfLifeEngine({
    required this.n0,
    required this.halfLife,
    this.backgroundRate = 0,
  }) {
    if (!n0.isFinite ||
        n0 < 0 ||
        !halfLife.isFinite ||
        halfLife <= 0 ||
        !backgroundRate.isFinite ||
        backgroundRate < 0) {
      throw ArgumentError('Invalid population, half-life or background rate.');
    }
  }

  HalfLifeEngine.preset({
    required double n0,
    required HalfLifePreset preset,
    double backgroundRate = 0,
  }) : this(n0: n0, halfLife: preset.seconds, backgroundRate: backgroundRate);

  final double n0;
  final double halfLife;
  final double backgroundRate;
  double get decayConstant => math.ln2 / halfLife;

  double remaining(double time) {
    if (!time.isFinite || time < 0) throw ArgumentError.value(time, 'time');
    return n0 * math.exp(-math.ln2 * (time / halfLife));
  }

  /// Independent Poisson counting approximation, with known background rate.
  DecayBin sampleBin(double start, double duration, PoissonSampler sampler) {
    _checkDuration(duration);
    final k = math.ln2 * (duration / halfLife);
    final fraction = k < 1e-5 ? k * (1 - k / 2) : 1 - math.exp(-k);
    final mean = remaining(start) * fraction + backgroundRate * duration;
    return (start: start, duration: duration, counts: sampler.sample(mean));
  }
}

typedef DecayBin = ({double start, double duration, int counts});
typedef HalfLifeFit = ({
  double halfLife,
  double sigmaHalfLife,
  LinearFit logFit,
});

void _checkDuration(double duration) {
  if (!duration.isFinite || duration <= 0) {
    throw ArgumentError.value(duration, 'duration');
  }
}

/// Fits log of background-subtracted count rate for equal-width bins. The
/// finite bin width affects only the intercept; nonpositive rates are omitted.
HalfLifeFit? fitHalfLife(List<DecayBin> bins, {double backgroundRate = 0}) {
  if (!backgroundRate.isFinite || backgroundRate < 0) {
    throw ArgumentError.value(backgroundRate, 'backgroundRate');
  }
  final points = <WeightedPoint>[];
  for (final bin in bins) {
    _checkDuration(bin.duration);
    if (!bin.start.isFinite ||
        bin.start < 0 ||
        bin.counts < 0 ||
        (bin.duration - bins.first.duration).abs() >
            bins.first.duration * 1e-9) {
      throw ArgumentError(
        'Decay bins require nonnegative data and equal durations.',
      );
    }
    final net = bin.counts - backgroundRate * bin.duration;
    if (net > 0) {
      points.add((
        x: bin.start,
        y: math.log(net / bin.duration),
        sigma: math.sqrt(bin.counts) / net,
      ));
    }
  }
  final fit = weightedRegression(points);
  if (fit == null || fit.slope >= 0) return null;
  final halfLife = -math.ln2 / fit.slope;
  return (
    halfLife: halfLife,
    sigmaHalfLife: halfLife * (fit.sigmaSlope / -fit.slope),
    logFit: fit,
  );
}
