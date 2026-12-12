import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mluvici_kalkulacka/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Widgetové testy pro etapu 1 elektroteckého režimu: stejnosměrný výkon (PWR_P).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final List<String> ttsLog = [];

  Future<dynamic> pumpAppInTest(
    WidgetTester tester, {
    Locale locale = const Locale('cs'),
  }) async {
    tester.view.physicalSize = const Size(412, 860);
    tester.view.devicePixelRatio = 1.0;
    tester.platformDispatcher.localeTestValue = locale;
    tester.platformDispatcher.textScaleFactorTestValue = 1.0;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await tester.pumpWidget(ScientificCalculatorApp(locale: locale));
    await tester.pumpAndSettle();
    return tester.state(find.byType(CalculatorScreen)) as dynamic;
  }

  Future<void> tapButton(WidgetTester tester, String label) async {
    final button = find.text(label);
    expect(button, findsOneWidget, reason: 'Tlačítko $label chybí');
    await tester.tap(button.first);
    await tester.pumpAndSettle();
  }

  Future<void> calculate(WidgetTester tester, dynamic state, String expr) async {
    state.setDisplayForTest(expr, expr.length);
    await tester.pumpAndSettle();
    ttsLog.clear();
    state.calculateForTest();
    await tester.pumpAndSettle();
  }

  bool speechContains(String fragment) => ttsLog.any((t) => t.contains(fragment));

  setUp(() {
    ttsLog.clear();
    SharedPreferences.setMockInitialValues(<String, Object>{
      'modeQuestionAsked': true,
    });
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(const MethodChannel('flutter_tts'), (
      MethodCall call,
    ) async {
      if (call.method == 'speak') {
        ttsLog.add(call.arguments as String? ?? '');
      }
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

  group('Elektrotecký režim – stejnosměrný výkon (PWR_P)', () {
    testWidgets('Tlačítko PWR_P je v elektrickém režimu přítomné a má přístupný název', (
      tester,
    ) async {
      final state = await pumpAppInTest(tester);
      state.switchModeForTest(CalculatorMode.electrician);
      await tester.pumpAndSettle();

      expect(find.text('PWR_P'), findsOneWidget);
      expect(find.bySemanticsLabel('Výkon'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Po výběru výkonu se oznámí „Výpočet výkonu.“ a otevře se dialog s radiovými tlačítky', (
      tester,
    ) async {
      final state = await pumpAppInTest(tester);
      state.switchModeForTest(CalculatorMode.electrician);
      await tester.pumpAndSettle();
      ttsLog.clear();

      await tapButton(tester, 'PWR_P');

      expect(
        speechContains('Výpočet výkonu.'),
        isTrue,
        reason: 'Oznámení výběru výkonu chybí: $ttsLog',
      );
      expect(find.text('Napětí a proud (U × I)'), findsOneWidget);
      expect(find.text('Proud a odpor (I² × R)'), findsOneWidget);
      expect(find.text('Napětí a odpor (U² / R)'), findsOneWidget);
      expect(find.text('P = U × I'), findsOneWidget);
      expect(find.text('P = I² × R'), findsOneWidget);
      expect(find.text('P = U² / R'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Dialog má přístupný název „Výpočet výkonu“, nadpis je hlavička a neopakuje se', (
      tester,
    ) async {
      final state = await pumpAppInTest(tester);
      state.switchModeForTest(CalculatorMode.electrician);
      await tester.pumpAndSettle();

      await tapButton(tester, 'PWR_P');

      final dialog = tester.widget<AlertDialog>(find.byType(AlertDialog));
      expect(
        dialog.semanticLabel,
        'Výpočet výkonu',
        reason: 'AlertDialog musí nést vlastní přístupný název',
      );

      // Název se nesmí v dialogu objevit dvakrát (title + obsah).
      expect(find.text('Výpočet výkonu'), findsOneWidget);

      // Nadpis musí být sémantická hlavička pro navigaci podle nadpisů.
      expect(
        find.ancestor(
          of: find.text('Výpočet výkonu'),
          matching: find.byWidgetPredicate(
            (w) => w is Semantics && w.properties.header == true,
          ),
        ),
        findsWidgets,
        reason: 'název dialogu musí být header pro odečítač',
      );

      // Žádný sémantický uzel trasy nesmí nést výchozí roli „Upozornění“.
      expect(
        find.byWidgetPredicate(
          (w) =>
              w is Semantics &&
              w.properties.namesRoute == true &&
              w.properties.label == 'Upozornění',
        ),
        findsNothing,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('Výběr kombinace se oznámí, dialog se zavře a vrátí se fokus', (
      tester,
    ) async {
      final state = await pumpAppInTest(tester);
      state.switchModeForTest(CalculatorMode.electrician);
      await tester.pumpAndSettle();
      ttsLog.clear();

      await tapButton(tester, 'PWR_P');
      ttsLog.clear();

      await tapButton(tester, 'Proud a odpor (I² × R)');

      expect(
        speechContains(
          'Proud a odpor. Zadejte proud v ampérech a odpor v ohmech oddělené středníkem.',
        ),
        isTrue,
        reason: 'Oznámení kombinace chybí: $ttsLog',
      );
      expect(find.text('Proud a odpor (I² × R)'), findsNothing);
      expect(state.mainFocusNodeForTest.hasFocus, isTrue);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Změna kombinace vymaže rozpracované zadání', (tester) async {
      final state = await pumpAppInTest(tester);
      state.switchModeForTest(CalculatorMode.electrician);
      await tester.pumpAndSettle();

      await tapButton(tester, 'PWR_P');
      await tapButton(tester, 'Napětí a proud (U × I)');
      await tester.pumpAndSettle();

      state.setDisplayForTest('12;4', 4);
      await tester.pumpAndSettle();
      expect(state.displayForTest, '12;4');

      // Znovu otevřít dialog a přepnout na jinou kombinaci.
      await tapButton(tester, 'PWR_P');
      await tapButton(tester, 'Proud a odpor (I² × R)');
      await tester.pumpAndSettle();

      expect(
        state.displayForTest,
        '',
        reason: 'Zadání má být vymazáno při změně kombinace',
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('P = U × I: 12;4 → 48 W, ANS a historie', (tester) async {
      final state = await pumpAppInTest(tester);
      state.switchModeForTest(CalculatorMode.electrician);
      await tester.pumpAndSettle();

      await tapButton(tester, 'PWR_P');
      await tapButton(tester, 'Napětí a proud (U × I)');
      await tester.pumpAndSettle();
      ttsLog.clear();

      await calculate(tester, state, '12;4');

      expect(state.lastResultForTest, '48 W');
      expect(state.lastNumericForTest, 48.0);
      final history = state.historyForTest;
      expect(history.isNotEmpty, isTrue);
      expect(history.last.expression, 'PWR_P(12;4)');
      expect(history.last.numericResult, '48 W');
      expect(
        speechContains('výkon je 48 wattů'),
        isTrue,
        reason: 'Výsledková řeč chybí: $ttsLog',
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('P = I² × R: 4;3 → 48 W', (tester) async {
      final state = await pumpAppInTest(tester);
      state.switchModeForTest(CalculatorMode.electrician);
      await tester.pumpAndSettle();

      await tapButton(tester, 'PWR_P');
      await tapButton(tester, 'Proud a odpor (I² × R)');
      await tester.pumpAndSettle();
      ttsLog.clear();

      await calculate(tester, state, '4;3');

      expect(state.lastResultForTest, '48 W');
      expect(state.lastNumericForTest, 48.0);
      expect(speechContains('48 wattů'), isTrue, reason: ttsLog.toString());
      expect(tester.takeException(), isNull);
    });

    testWidgets('P = U² / R: 12;3 → 48 W', (tester) async {
      final state = await pumpAppInTest(tester);
      state.switchModeForTest(CalculatorMode.electrician);
      await tester.pumpAndSettle();

      await tapButton(tester, 'PWR_P');
      await tapButton(tester, 'Napětí a odpor (U² / R)');
      await tester.pumpAndSettle();
      ttsLog.clear();

      await calculate(tester, state, '12;3');

      expect(state.lastResultForTest, '48 W');
      expect(state.lastNumericForTest, 48.0);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Odpor nula u P = U² / R vyhodí chybu', (tester) async {
      final state = await pumpAppInTest(tester);
      state.switchModeForTest(CalculatorMode.electrician);
      await tester.pumpAndSettle();

      await tapButton(tester, 'PWR_P');
      await tapButton(tester, 'Napětí a odpor (U² / R)');
      await tester.pumpAndSettle();
      ttsLog.clear();

      await calculate(tester, state, '12;0');

      expect(state.lastResultForTest, 'Error');
      expect(
        speechContains('Odpor nesmí být nula při výpočtu výkonu z napětí a odporu.'),
        isTrue,
        reason: ttsLog.toString(),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('Původní výpočty OHM_V, OHM_I, OHM_R stále fungují', (
      tester,
    ) async {
      final state = await pumpAppInTest(tester);
      state.switchModeForTest(CalculatorMode.electrician);
      await tester.pumpAndSettle();

      await tapButton(tester, 'OHM_V');
      await tester.pumpAndSettle();
      ttsLog.clear();
      await calculate(tester, state, '12;4');
      expect(state.lastResultForTest, '48 V');
      expect(state.lastNumericForTest, 48.0);

      await tapButton(tester, 'OHM_I');
      await tester.pumpAndSettle();
      ttsLog.clear();
      await calculate(tester, state, '12;4');
      expect(state.lastResultForTest, '3 A');
      expect(state.lastNumericForTest, 3.0);

      await tapButton(tester, 'OHM_R');
      await tapButton(tester, 'Odpor z napětí a proudu (R = U/I)');
      await tester.pumpAndSettle();
      ttsLog.clear();
      await calculate(tester, state, '12;4');
      expect(state.lastResultForTest, '3 Ω');
      expect(state.lastNumericForTest, 3.0);
      expect(tester.takeException(), isNull);
    });
  });

  group('Elektrotecký režim – výkon (angličtina)', () {
    testWidgets('Oznámení v angličtině: výběr výkonu, kombinace a výsledek', (
      tester,
    ) async {
      final state = await pumpAppInTest(tester, locale: const Locale('en'));
      state.switchModeForTest(CalculatorMode.electrician);
      await tester.pumpAndSettle();
      ttsLog.clear();

      await tapButton(tester, 'PWR_P');
      expect(
        speechContains('Power calculation.'),
        isTrue,
        reason: 'EN oznámení výkonu chybí: $ttsLog',
      );

      final dialog = tester.widget<AlertDialog>(find.byType(AlertDialog));
      expect(dialog.semanticLabel, 'Select power calculation');
      expect(find.text('Select power calculation'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tapButton(tester, 'Voltage and current (U × I)');
      expect(
        speechContains(
          'Voltage and current. Enter voltage in volts and current in amperes separated by semicolons.',
        ),
        isTrue,
        reason: 'EN oznámení kombinace chybí: $ttsLog',
      );
      await calculate(tester, state, '12;4');
      expect(state.lastResultForTest, '48 W');
      expect(state.lastNumericForTest, 48.0);
      expect(
        speechContains('power is 48 watts'),
        isTrue,
        reason: 'EN výsledek chybí: $ttsLog',
      );
      expect(tester.takeException(), isNull);
    });
  });
}
