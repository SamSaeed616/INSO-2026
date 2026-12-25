import 'dart:math' as math;
import 'package:flutter_test/flutter_test.dart';
import 'package:inso_app/core/physics/attenuation_engine.dart';

void main() {
  test('Beer–Lambert decays exponentially with a constant background', () {
    expect(attenuatedRate(0, mu: .4, i0: 200, background: 8), 208);
    expect(attenuatedRate(2, mu: .4, i0: 200, background: 8), closeTo(200 * math.exp(-.8) + 8, 1e-10));
    expect(attenuatedRate(100, mu: .4, i0: 200, background: 8), closeTo(8, 1e-10));
  });
  test('each half-value layer halves the net rate', () {
    for (final preset in Absorber.values) {
      expect(attenuatedRate(preset.hvl, mu: preset.mu, i0: 140, background: 20), closeTo(90, 1e-10));
    }
  });
  test('weighted log fit recovers slope, uncertainty and HVL', () {
    const mu = .42, b = 8.0;
    final readings = List.generate(10, (i) {
      final x = i * .4, t = (i + 1) * 2.0;
      return (thickness:x, counts:attenuatedRate(x, mu:mu, i0:200, background:b)*t, seconds:t);
    });
    final fit = fitAttenuation(readings, background:b)!;
    expect(fit.slope, closeTo(-mu,1e-10));
    expect(fit.mu, closeTo(mu,1e-10));
    expect(fit.hvl, closeTo(math.ln2/mu,1e-10));
    expect(fit.rSquared, closeTo(1,1e-10));
    expect(fit.sigmaMu, greaterThan(0));
  });
  test('Poisson noise is reproducible with variance near the mean', () {
    final a = PoissonSampler(42), b = PoissonSampler(42);
    final readings = List.generate(5000, (_) => a.sample(50));
    expect(readings, List.generate(5000, (_) => b.sample(50)));
    final mean = readings.reduce((x, y) => x + y) / readings.length;
    final variance = readings.fold(0.0, (sum, x) => sum + math.pow(x - mean, 2)) / readings.length;
    expect(mean, closeTo(50, .6));
    expect(variance, closeTo(50, 4));
  });
}
