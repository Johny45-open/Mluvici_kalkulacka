import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mluvici_kalkulacka/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Regresní test: výběrové dialogy elektro režimu (výkon, odpor, střídavý
/// výkon) musí být scrollovatelné.
///
/// AlertDialog s výchozím `scrollable: false` dá obsahu jen zbytek výšky
/// obrazovky. Bez `SingleChildScrollView` uvnitř obsahu se při velkém písma
/// (čtečka obrazovky, škála písma dialogů) spodní volby oříznou a uživatel
/// se k nim nedostane – proto obsah musí být zabalený ve scrolleru.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<dynamic> pumpApp(
    WidgetTester tester, {
    double textScale = 1.0,
  }) async {
    tester.view.physicalSize = const Size(412, 860);
    tester.view.devicePixelRatio = 1.0;
    tester.platformDispatcher.localeTestValue = const Locale('cs');
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await tester.pumpWidget(ScientificCalculatorApp(locale: const Locale('cs')));
    await tester.pumpAndSettle();
    return tester.state(find.byType(CalculatorScreen)) as dynamic;
  }

  Future<void> openElectricianDialog(
    WidgetTester tester,
    dynamic state,
    String button,
  ) async {
    state.switchModeForTest(CalculatorMode.electrician);
    await tester.pumpAndSettle();
    final finder = find.text(button);
    expect(finder, findsOneWidget, reason: 'Tlačítko $button chybí');
    await tester.tap(finder.first);
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
  }

  ScrollableState scrollableInDialog(WidgetTester tester) {
    final finder = find.descendant(
      of: find.byType(AlertDialog),
      matching: find.byType(Scrollable),
    );
    expect(
      finder,
      findsOneWidget,
      reason: 'Dialog musí obsahovat scrollovatelný prvek',
    );
    return tester.state<ScrollableState>(finder);
  }

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'modeQuestionAsked': true,
    });
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(const MethodChannel('flutter_tts'), (
      MethodCall call,
    ) async {
      return 1;
    });
    messenger.setMockMethodCallHandler(
      const MethodChannel('com.example.mluvici_kalkulacka/accessibility'),
      (MethodCall call) async => false,
    );
    messenger.setMockMethodCallHandler(
      const MethodChannel('dev.fluttercommunity.plus/package_info'),
      (MethodCall call) async => <String, Object>{
        'appName': 'mluvici_kalkulacka',
        'packageName': 'com.example.mluvici_kalkulacka',
        'version': '6.2.0',
        'buildNumber': '1',
      },
    );
  });

  group('Elektro režim – výběrové dialogy jsou scrollovatelné', () {
    for (final button in <String>['PWR_P', 'OHM_R', 'AC_PWR']) {
      testWidgets('Dialog volaný tlačítkem $button má scroller', (
        tester,
      ) async {
        final state = await pumpApp(tester);
        await openElectricianDialog(tester, state, button);

        scrollableInDialog(tester);
        expect(tester.takeException(), isNull);
      });

      testWidgets(
        'Dialog volaný tlačítkem $button nepřetéká při písmu 3,5× a jde posouvat',
        (tester) async {
          final state = await pumpApp(tester, textScale: 3.5);
          await openElectricianDialog(tester, state, button);

          // Při takhle velkém písma se obsah do výšky nevejde – musí být
          // k dispozici posun, jinak jsou spodní volby nedosažitelné.
          final position = scrollableInDialog(tester).position;
          expect(
            position.maxScrollExtent,
            greaterThan(0),
            reason: 'Obsah dialogu musí jít posunout',
          );

          await tester.drag(
            find.descendant(
              of: find.byType(AlertDialog),
              matching: find.byType(Scrollable),
            ),
            const Offset(0, -200),
          );
          await tester.pumpAndSettle();
          expect(position.pixels, greaterThan(0));
          expect(
            tester.takeException(),
            isNull,
            reason: 'Obsah nesmí přetékat – chybí scroller',
          );
        },
      );
    }
  });
}
