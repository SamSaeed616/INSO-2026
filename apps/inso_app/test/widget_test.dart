import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_math_fork/flutter_math.dart';
import 'package:inso_app/core/widgets/smart_math_text.dart';

void main() {
  for (final direction in TextDirection.values) {
    testWidgets('isotope math remains LTR inside $direction prose', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Directionality(
              textDirection: direction,
              child: const SmartMathText(
                r'اليورانيوم $^{235}_{92}\text{U}$ uranium',
              ),
            ),
          ),
        ),
      );
      final formula = find.byType(Math);
      expect(formula, findsOneWidget);
      expect(Directionality.of(tester.element(formula)), TextDirection.ltr);
      expect(tester.takeException(), isNull);
    });
  }
}
