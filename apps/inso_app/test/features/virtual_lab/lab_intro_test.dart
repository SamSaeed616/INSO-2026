import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inso_app/features/virtual_lab/lab_intro.dart';
import 'package:inso_app/features/virtual_lab/lab_tools.dart';

Widget _host(Widget child, Locale locale) => MaterialApp(
  locale: locale,
  supportedLocales: const [Locale('en'), Locale('ar')],
  localizationsDelegates: GlobalMaterialLocalizations.delegates,
  home: Scaffold(body: SingleChildScrollView(child: child)),
);

void main() {
  testWidgets('lab intro fits a narrow Arabic layout', (tester) async {
    tester.view.physicalSize = const Size(390, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_host(const LabIntro(tab: 0), const Locale('ar')));
    await tester.pump();
    expect(find.textContaining('كم مادة'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('lab number field survives slider value changes', (tester) async {
    var value = 1.0;
    await tester.pumpWidget(
      _host(
        StatefulBuilder(
          builder: (context, setState) => LabNumber(
            'Thickness',
            value,
            0,
            5,
            (next) => setState(() => value = next),
          ),
        ),
        const Locale('en'),
      ),
    );
    await tester.enterText(find.byType(TextField), '2.5');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    expect(value, 2.5);
    expect(tester.takeException(), isNull);
  });
}
