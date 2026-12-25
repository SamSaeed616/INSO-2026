import 'package:flutter_test/flutter_test.dart';
import 'package:inso_app/core/physics/attenuation_engine.dart'
    show PoissonSampler;
import 'package:inso_app/core/physics/half_life_engine.dart';
import 'package:inso_app/core/physics/inverse_square_engine.dart';
import 'package:inso_app/core/physics/regression_engine.dart';
import 'package:inso_app/core/physics/uncertainty_parser.dart';
import 'package:inso_app/core/physics/units_constants.dart';

void main() {
  test('weighted diagnostics use supplied measurement errors', () {
    final fit = weightedRegression([
      (x: 0, y: 1, sigma: 1),
      (x: 1, y: 3, sigma: 2),
      (x: 2, y: 5, sigma: 1),
      (x: 1, y: 5, sigma: 2),
    ])!;
    expect(fit.intercept, closeTo(1.2, 1e-12));
    expect(fit.slope, 2);
    expect(fit.sigmaSlope, closeTo(0.707107, 1e-6));
    expect(fit.sigmaIntercept, closeTo(0.948683, 1e-6));
    expect(fit.residuals.last, closeTo(1.8, 1e-12));
    expect(fit.reducedChiSquared, closeTo(0.45, 1e-12));
    expect(fit.rSquared, closeTo(1 - .9 / 8.9, 1e-12));
    expect(weightedRegression(List.filled(3, (x: 1, y: 2, sigma: 1))), isNull);
    expect(
      () => weightedRegression([(x: 1, y: 2, sigma: 0)]),
      throwsArgumentError,
    );
  });

  test('inverse square fit recovers strength and background', () {
    final collimator = Collimator(halfAngleRadians: .2, transmission: .5);
    expect(
      inverseSquareIntensity(
        distance: 2,
        strength: 40,
        background: 3,
        collimator: collimator,
        angleRadians: .5,
      ),
      3,
    );
    final fit = fitInverseSquare([
      for (final d in [1.0, 2.0, 3.0, 4.0])
        (
          distance: d,
          intensity: inverseSquareIntensity(
            distance: d,
            strength: 40,
            background: 3,
            collimator: collimator,
          ),
          sigma: 1,
          angleRadians: 0,
        ),
    ], collimator: collimator)!;
    expect(fit.slope, closeTo(40, 1e-10));
    expect(fit.intercept, closeTo(3, 1e-10));
  });

  test('background-subtracted log fit recovers half-life with uncertainty', () {
    final engine = HalfLifeEngine(n0: 1000, halfLife: 10, backgroundRate: 2);
    expect(engine.remaining(20), closeTo(250, 1e-12));
    final preset = HalfLifeEngine.preset(
      n0: 1000,
      preset: HalfLifePreset.carbon14,
    );
    expect(preset.remaining(preset.halfLife), closeTo(500, 1e-12));
    expect(
      engine.sampleBin(0, 10, PoissonSampler(17)),
      engine.sampleBin(0, 10, PoissonSampler(17)),
    );
    final fit = fitHalfLife([
      (start: 0, duration: 10, counts: 520),
      (start: 10, duration: 10, counts: 270),
      (start: 20, duration: 10, counts: 145),
      (start: 30, duration: 10, counts: 20),
    ], backgroundRate: 2)!;
    expect(fit.halfLife, closeTo(10, 1e-12));
    expect(fit.sigmaHalfLife, greaterThan(0));
  });

  test('uncertainty AST respects precedence and reports variance shares', () {
    expect(UncertaintyExpression.parse('-2^2 + 2^3^2').evaluate({}), 508);
    final parsed = UncertaintyExpression.parse('x * y + sqrt(4)');
    final result = parsed.propagate({
      'x': (value: 2, sigma: .2),
      'y': (value: 3, sigma: .4),
    });
    expect(result.value, 8);
    expect(result.sigma, closeTo(1, 1e-9));
    expect(result.contributionsPercent['x'], closeTo(36, 1e-7));
    expect(result.derivatives['y'], closeTo(2, 1e-9));
    expect(() => UncertaintyExpression.parse('x; y'), throwsFormatException);
    expect(
      () => UncertaintyExpression.parse('sqrt(-1)').evaluate({}),
      throwsFormatException,
    );
    expect(roundUncertainty((value: 12.345, sigma: .248)), (
      value: 12.35,
      sigma: .25,
    ));
    expect(
      roundUncertainty((value: 12.345, sigma: .398)).value,
      closeTo(12.3, 1e-12),
    );
  });

  test('physics conversions round-trip and constants are searchable', () {
    const pairs = [
      (PhysicsUnit.gigaelectronVolt, PhysicsUnit.joule),
      (PhysicsUnit.atomicMassUnit, PhysicsUnit.mevPerC2),
      (PhysicsUnit.curie, PhysicsUnit.becquerel),
      (PhysicsUnit.gray, PhysicsUnit.rad),
      (PhysicsUnit.sievert, PhysicsUnit.rem),
      (PhysicsUnit.inverseCentimeter, PhysicsUnit.inverseMeter),
    ];
    for (final (from, to) in pairs) {
      expect(to.convertTo(from.convertTo(2, to), from), closeTo(2, 1e-12));
    }
    expect(
      PhysicsUnit.atomicMassUnit.convertTo(1, PhysicsUnit.mevPerC2),
      closeTo(931.494, .001),
    );
    expect(
      PhysicsUnit.inverseCentimeter.convertTo(1, PhysicsUnit.inverseMeter),
      100,
    );
    expect(
      () => PhysicsUnit.gray.convertTo(1, PhysicsUnit.sievert),
      throwsArgumentError,
    );
    expect(searchCodata(' electron kg ').single.symbol, 'm_e');
  });
}
