final _marks = RegExp(r'[\u064B-\u065F\u0670]');
final _digits = RegExp(r'[٠-٩۰-۹]');

String normalizeArabicDigits(String input) =>
    input.replaceAllMapped(_digits, (m) {
      final code = m[0]!.codeUnitAt(0);
      return (code - (code >= 0x06f0 ? 0x06f0 : 0x0660)).toString();
    });

/// Matches the API search index normalization.
String normalizeArabicSearch(String input) => normalizeArabicDigits(input)
    .replaceAll(_marks, '')
    .replaceAll(RegExp('[أإآ]'), 'ا')
    .replaceAll('ة', 'ه')
    .replaceAll('ى', 'ي')
    .toLowerCase()
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();
