/// SI definitions and 2022 CODATA recommended values (physics.nist.gov/constants).
const _electronVolt = 1.602176634e-19;
const _atomicMass = 1.66053906892e-27;
const _lightSpeed = 299792458.0;

enum UnitDimension {
  energy,
  mass,
  activity,
  absorbedDose,
  equivalentDose,
  inverseLength,
}

/// Factors convert to SI. Absorbed and equivalent doses are not interchangeable.
enum PhysicsUnit {
  electronVolt('eV', UnitDimension.energy, _electronVolt),
  kiloelectronVolt('keV', UnitDimension.energy, 1e3 * _electronVolt),
  megaelectronVolt('MeV', UnitDimension.energy, 1e6 * _electronVolt),
  gigaelectronVolt('GeV', UnitDimension.energy, 1e9 * _electronVolt),
  joule('J', UnitDimension.energy, 1),
  atomicMassUnit('u', UnitDimension.mass, _atomicMass),
  kilogram('kg', UnitDimension.mass, 1),
  mevPerC2(
    'MeV/c²',
    UnitDimension.mass,
    1e6 * _electronVolt / (_lightSpeed * _lightSpeed),
  ),
  becquerel('Bq', UnitDimension.activity, 1),
  curie('Ci', UnitDimension.activity, 3.7e10),
  gray('Gy', UnitDimension.absorbedDose, 1),
  rad('rad', UnitDimension.absorbedDose, .01),
  sievert('Sv', UnitDimension.equivalentDose, 1),
  rem('rem', UnitDimension.equivalentDose, .01),
  inverseCentimeter('cm⁻¹', UnitDimension.inverseLength, 100),
  inverseMeter('m⁻¹', UnitDimension.inverseLength, 1);

  const PhysicsUnit(this.symbol, this.dimension, this._factor);
  final String symbol;
  final UnitDimension dimension;
  final double _factor;

  double convertTo(double value, PhysicsUnit target) {
    if (dimension != target.dimension) {
      throw ArgumentError('Incompatible units');
    }
    return value * (_factor / target._factor);
  }
}

typedef PhysicalConstant = ({
  String name,
  String symbol,
  double value,
  String unit,
  double sigma,
});

const codataConstants = <PhysicalConstant>[
  (
    name: 'Speed of light in vacuum',
    symbol: 'c',
    value: _lightSpeed,
    unit: 'm/s',
    sigma: 0,
  ),
  (
    name: 'Planck constant',
    symbol: 'h',
    value: 6.62607015e-34,
    unit: 'J·s',
    sigma: 0,
  ),
  (
    name: 'Elementary charge',
    symbol: 'e',
    value: _electronVolt,
    unit: 'C',
    sigma: 0,
  ),
  (
    name: 'Boltzmann constant',
    symbol: 'k',
    value: 1.380649e-23,
    unit: 'J/K',
    sigma: 0,
  ),
  (
    name: 'Avogadro constant',
    symbol: 'N_A',
    value: 6.02214076e23,
    unit: 'mol⁻¹',
    sigma: 0,
  ),
  (
    name: 'Fine-structure constant',
    symbol: 'α',
    value: 7.2973525643e-3,
    unit: '1',
    sigma: 1.1e-12,
  ),
  (
    name: 'Atomic mass constant',
    symbol: 'm_u',
    value: _atomicMass,
    unit: 'kg',
    sigma: 5.2e-37,
  ),
  (
    name: 'Electron mass',
    symbol: 'm_e',
    value: 9.1093837139e-31,
    unit: 'kg',
    sigma: 2.8e-40,
  ),
  (
    name: 'Proton mass',
    symbol: 'm_p',
    value: 1.67262192595e-27,
    unit: 'kg',
    sigma: 5.2e-37,
  ),
  (
    name: 'Neutron mass',
    symbol: 'm_n',
    value: 1.67492750056e-27,
    unit: 'kg',
    sigma: 8.5e-37,
  ),
];

List<PhysicalConstant> searchCodata(String query) {
  final tokens = query.trim().toLowerCase().split(RegExp(r'\s+'));
  return [
    for (final c in codataConstants)
      if (tokens.every(
        '${c.name} ${c.symbol} ${c.unit}'.toLowerCase().contains,
      ))
        c,
  ];
}
