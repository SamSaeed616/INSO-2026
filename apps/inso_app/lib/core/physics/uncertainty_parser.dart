import 'dart:math' as math;

typedef Measurement = ({double value, double sigma});
typedef PropagatedUncertainty = ({
  double value,
  double sigma,
  Map<String, double> derivatives,
  Map<String, double> contributionsPercent,
});

final _number = RegExp(r'(?:\d+(?:\.\d*)?|\.\d+)(?:[eE][+-]?\d+)?');
final _name = RegExp(r'[A-Za-z_][A-Za-z_0-9]*');
final _space = RegExp(r'\s*');
final _functions = <String, double Function(double)>{
  'sqrt': math.sqrt,
  'ln': math.log,
  'log': (x) => math.log(x) / math.ln10,
  'exp': math.exp,
  'sin': math.sin,
  'cos': math.cos,
  'tan': math.tan,
  'abs': (x) => x.abs(),
};

sealed class _Node {
  double evaluate(Map<String, double> values);
}

class _Constant extends _Node {
  _Constant(this.value);
  final double value;
  @override
  double evaluate(Map<String, double> values) => value;
}

class _Variable extends _Node {
  _Variable(this.name);
  final String name;
  @override
  double evaluate(Map<String, double> values) =>
      values[name] ?? (throw ArgumentError('Missing variable: $name'));
}

class _Unary extends _Node {
  _Unary(this.function, this.child);
  final double Function(double) function;
  final _Node child;
  @override
  double evaluate(Map<String, double> values) =>
      function(child.evaluate(values));
}

class _Binary extends _Node {
  _Binary(this.op, this.left, this.right);
  final String op;
  final _Node left, right;
  @override
  double evaluate(Map<String, double> values) {
    final a = left.evaluate(values), b = right.evaluate(values);
    return switch (op) {
      '+' => a + b,
      '-' => a - b,
      '*' => a * b,
      '/' => a / b,
      _ => math.pow(a, b).toDouble(),
    };
  }
}

class _Parser {
  _Parser(this.source);
  final String source;
  var index = 0;
  final variables = <String>{};

  Never fail() =>
      throw FormatException('Invalid uncertainty expression', source, index);

  String? take(RegExp pattern) {
    index = _space.matchAsPrefix(source, index)!.end;
    final match = pattern.matchAsPrefix(source, index);
    if (match == null) return null;
    index = match.end;
    return match.group(0);
  }

  bool consume(String s) {
    index = _space.matchAsPrefix(source, index)!.end;
    if (!source.startsWith(s, index)) return false;
    index += s.length;
    return true;
  }

  _Node parse() {
    final node = expression(0, 0);
    if (_space.matchAsPrefix(source, index)!.end != source.length) fail();
    return node;
  }

  _Node expression(int minBinding, int depth) {
    if (depth > 64) fail();
    _Node left;
    if (consume('-')) {
      left = _Unary((x) => -x, expression(3, depth + 1));
    } else if (consume('+')) {
      left = expression(3, depth + 1);
    } else if (consume('(')) {
      left = expression(0, depth + 1);
      if (!consume(')')) fail();
    } else if (take(_number) case final String token) {
      left = _Constant(double.parse(token));
    } else if (take(_name) case final String token) {
      if (consume('(')) {
        final fn = _functions[token];
        if (fn == null) fail();
        left = _Unary(fn, expression(0, depth + 1));
        if (!consume(')')) fail();
      } else {
        variables.add(token);
        left = _Variable(token);
      }
    } else {
      fail();
    }

    while (true) {
      index = _space.matchAsPrefix(source, index)!.end;
      if (index == source.length) break;
      final op = source[index];
      final binding = switch (op) {
        '+' || '-' => 1,
        '*' || '/' => 2,
        '^' => 3,
        _ => 0,
      };
      if (binding == 0 || binding < minBinding) break;
      index++;
      left = _Binary(
        op,
        left,
        expression(binding + (op == '^' ? 0 : 1), depth + 1),
      );
    }
    return left;
  }
}

/// Expressions accept ASCII variables, arithmetic, and the named math
/// functions above. Uncertainty propagation assumes independent inputs.
class UncertaintyExpression {
  UncertaintyExpression._(this._root, this.variables);
  factory UncertaintyExpression.parse(String source) {
    if (source.length > 1024) {
      throw const FormatException('Expression too long');
    }
    final parser = _Parser(source);
    final root = parser.parse();
    return UncertaintyExpression._(root, Set.unmodifiable(parser.variables));
  }
  final _Node _root;
  final Set<String> variables;

  double evaluate(Map<String, double> values) {
    if (variables.any((name) => values[name]?.isFinite != true)) {
      throw ArgumentError('Each variable requires a finite value.');
    }
    final value = _root.evaluate(values);
    if (!value.isFinite) {
      throw const FormatException('Non-finite expression result');
    }
    return value;
  }

  PropagatedUncertainty propagate(Map<String, Measurement> inputs) {
    final values = <String, double>{};
    for (final name in variables) {
      final m = inputs[name];
      if (m == null || !m.sigma.isFinite || m.sigma < 0) {
        throw ArgumentError('Missing or invalid measurement: $name');
      }
      values[name] = m.value;
    }
    final value = evaluate(values);
    final derivatives = <String, double>{};
    final components = <String, double>{};
    var scale = 0.0;
    for (final name in variables) {
      final m = inputs[name]!;
      final h =
          6e-6 * (m.value == 0 ? (m.sigma > 0 ? m.sigma : 1) : m.value.abs());
      final hi = m.value + h, lo = m.value - h;
      values[name] = hi;
      final plus = evaluate(values);
      values[name] = lo;
      final minus = evaluate(values);
      values[name] = m.value;
      final derivative = (plus - minus) / (hi - lo);
      final component = (derivative * m.sigma).abs();
      if (!derivative.isFinite || !component.isFinite) {
        throw const FormatException(
          'Non-finite partial derivative or uncertainty',
        );
      }
      derivatives[name] = derivative;
      components[name] = component;
      scale = math.max(scale, component);
    }
    double squaredFraction(double component) =>
        scale == 0 ? 0 : math.pow(component / scale, 2).toDouble();
    final total = components.values.fold(
      0.0,
      (sum, c) => sum + squaredFraction(c),
    );
    final sigma = scale * math.sqrt(total);
    if (!sigma.isFinite) {
      throw const FormatException('Non-finite combined uncertainty');
    }
    return (
      value: value,
      sigma: sigma,
      derivatives: Map.unmodifiable(derivatives),
      contributionsPercent: Map.unmodifiable(
        components.map(
          (name, c) => MapEntry(
            name,
            total == 0 ? 0.0 : 100 * squaredFraction(c) / total,
          ),
        ),
      ),
    );
  }
}

/// Default convention: two digits for a leading 1 or 2, one otherwise.
/// The value is rounded to the same decimal place as the uncertainty.
Measurement roundUncertainty(Measurement m, {int? significantFigures}) {
  if (!m.value.isFinite ||
      !m.sigma.isFinite ||
      m.sigma < 0 ||
      (significantFigures != null &&
          significantFigures != 1 &&
          significantFigures != 2)) {
    throw ArgumentError('Invalid measurement or uncertainty precision.');
  }
  if (m.sigma == 0) return m;
  final parts = m.sigma.toStringAsExponential().split('e');
  final exponent = int.parse(parts[1]);
  final mantissa = double.parse(parts[0]);
  final digits = significantFigures ?? (mantissa < 3 ? 2 : 1);
  final sigma = double.parse(m.sigma.toStringAsPrecision(digits));
  final roundedExponent = int.parse(
    sigma.toStringAsExponential().split('e')[1],
  );
  final step = math
      .pow(10.0, math.max(exponent, roundedExponent) - digits + 1)
      .toDouble();
  final scaled = m.value / step;
  final value = step > 0 && scaled.isFinite && scaled.abs() < 1e16
      ? scaled.roundToDouble() * step
      : m.value;
  return (value: value, sigma: sigma);
}
