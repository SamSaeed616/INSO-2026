import 'arabic_normalizer.dart';

final _numeric = RegExp(r'^[+-]?(?:\d+(?:\.\d*)?|\.\d+)(?:[eE][+-]?\d+)?$');
String _normalizeNumber(String input) => normalizeArabicDigits(
  input.trim(),
).replaceAll('٫', '.').replaceAll('−', '-');

/// Integer trailing zeros are ambiguous unless a decimal or exponent is given.
int countSignificantFigures(String input) {
  final raw = _normalizeNumber(input).toLowerCase();
  if (!_numeric.hasMatch(raw)) return 0;
  final split = raw.split('e');
  final mantissa = split.first.replaceFirst(RegExp(r'^[+-]'), '');
  var digits = mantissa.replaceAll('.', '').replaceFirst(RegExp(r'^0+'), '');
  if (!mantissa.contains('.') && split.length == 1) {
    digits = digits.replaceFirst(RegExp(r'0+$'), '');
  }
  return digits.length;
}

String normalizeAnswerUnit(String input) => input
    .trim()
    .replaceAll(RegExp(r'[μµ]'), 'u')
    .replaceAllMapped(RegExp(r'[⁻⁰¹²³⁴⁵⁶⁷⁸⁹]+'), (m) {
      const superscripts = '⁻⁰¹²³⁴⁵⁶⁷⁸⁹';
      return '^${m[0]!.split('').map((c) => '-0123456789'[superscripts.indexOf(c)]).join()}';
    })
    .replaceAll(RegExp(r'[\s^]+'), '');

typedef AnswerGrade = ({
  bool numericMatch,
  bool unitWarning,
  bool sigFigWarning,
});

/// A zero key uses tolerancePercent / 100 as an absolute tolerance, like the API.
AnswerGrade gradeNumericAnswer({
  required String answer,
  required double expected,
  required double tolerancePercent,
  String unit = '',
  String expectedUnit = '',
  int? significantFigures,
}) {
  if (!expected.isFinite ||
      !tolerancePercent.isFinite ||
      tolerancePercent < 0 ||
      (significantFigures != null && significantFigures < 1)) {
    throw ArgumentError('Invalid answer key.');
  }
  final normalized = _normalizeNumber(answer);
  final value = _numeric.hasMatch(normalized)
      ? double.tryParse(normalized)
      : null;
  final valid = value != null && value.isFinite;
  final figures = valid ? countSignificantFigures(answer) : 0;
  return (
    numericMatch:
        valid &&
        (expected == 0
            ? value.abs() <= tolerancePercent / 100
            : ((value - expected) / expected).abs() * 100 <=
                  tolerancePercent + 1e-9),
    unitWarning:
        expectedUnit.isNotEmpty &&
        normalizeAnswerUnit(unit) != normalizeAnswerUnit(expectedUnit),
    sigFigWarning:
        figures > 0 &&
        significantFigures != null &&
        significantFigures != figures,
  );
}
