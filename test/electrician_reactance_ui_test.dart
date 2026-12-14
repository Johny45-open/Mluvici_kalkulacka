import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mluvici_kalkulacka/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Widgetové testy pro etapu 2 elektrotechnického režimu: reaktance (REACT_XC, REACT_XL).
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

  group('Elektrotechnický režim – kapacitní reaktance (REACT_XC)', () {
    testWidgets('Tlačítko REACT_XC je v elektrickém režimu přítomné a má přístupný název', (
      tester,
    ) async {
      final state = await pumpAppInTest(tester);
      state.switchModeForTest(CalculatorMode.electrician);
      await tester.pumpAndSettle();

      expect(find.text('REACT_XC'), findsOneWidget);
      expect(find.bySemanticsLabel('Kapacitní reaktance'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Po výběru kapacitní reaktance se oznámí úvodní hláška a instrukce', (
      tester,
    ) async {
      final state = await pumpAppInTest(tester);
      state.switchModeForTest(CalculatorMode.electrician);
      await tester.pumpAndSettle();
      ttsLog.clear();

      await tapButton(tester, 'REACT_XC');

      expect(
        speechContains('kapacitní reaktance'),
        isTrue,
        reason: 'Oznámení výběru reaktance chybí: $ttsLog',
      );
      expect(
        speechContains('frekvenci v hertzech a kapacitu v mikrofaradech'),
        isTrue,
        reason: 'Instrukce pro zadání chybí: $ttsLog',
      );
      expect(state.mainFocusNodeForTest.hasFocus, isTrue);
      expect(tester.takeException(), isNull);
    });

    testWidgets('REACT_XC: 50;100 (Hz;µF) → přibližně 31,83 Ω', (tester) async {
      final state = await pumpAppInTest(tester);
      state.switchModeForTest(CalculatorMode.electrician);
      await tester.pumpAndSettle();

      await tapButton(tester, 'REACT_XC');
      await tester.pumpAndSettle();
      ttsLog.clear();

      await calculate(tester, state, '50;100');

      expect(state.lastResultForTest, contains('Ω'));
      expect(state.lastNumericForTest, closeTo(31.83, 0.1));
      final history = state.historyForTest;
      expect(history.isNotEmpty, isTrue);
      expect(history.last.expression, 'REACT_XC(50;100)');
      expect(history.last.numericResult, contains('Ω'));
      expect(
        speechContains('31'),
        isTrue,
        reason: 'Výsledková řeč chybí: $ttsLog',
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('REACT_XC: SI předpony (mili/kilo/mega)', (tester) async {
      final state = await pumpAppInTest(tester);
      state.switchModeForTest(CalculatorMode.electrician);
      await tester.pumpAndSettle();

      await tapButton(tester, 'REACT_XC');
      await tester.pumpAndSettle();
      ttsLog.clear();

      // Malá kapacita -> velká reaktance (kilo/mega ohm)
      // 0.001 µF = 1 nF při 50 Hz -> ~3.18 MΩ
      await calculate(tester, state, '50;0.001');
      expect(state.lastResultForTest, contains('Ω'));
      expect(state.lastNumericForTest, closeTo(3183099, 10000));
      expect(tester.takeException(), isNull);
    });

    testWidgets('REACT_XC: historie a ANS', (tester) async {
      final state = await pumpAppInTest(tester);
      state.switchModeForTest(CalculatorMode.electrician);
      await tester.pumpAndSettle();

      await tapButton(tester, 'REACT_XC');
      await tester.pumpAndSettle();
      ttsLog.clear();

      await calculate(tester, state, '50;100');
      final ansValue = state.lastNumericForTest;
      expect(ansValue, closeTo(31.83, 0.1));

      // Zkusit použít ANS v novém výpočtu (pokud je podporováno)
      // Zde jen ověříme, že historie obsahuje záznam
      final history = state.historyForTest;
      expect(history.last.expression, 'REACT_XC(50;100)');
      expect(tester.takeException(), isNull);
    });

    testWidgets('REACT_XC: hlasové oznámení výsledku', (tester) async {
      final state = await pumpAppInTest(tester);
      state.switchModeForTest(CalculatorMode.electrician);
      await tester.pumpAndSettle();

      await tapButton(tester, 'REACT_XC');
      await tester.pumpAndSettle();
      ttsLog.clear();

      await calculate(tester, state, '50;100');

      expect(
        speechContains('reaktance') || speechContains('ohm') || speechContains('Ω'),
        isTrue,
        reason: 'Hlasové oznámení výsledku chybí: $ttsLog',
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('REACT_XC: česká lokalizace', (tester) async {
      final state = await pumpAppInTest(tester, locale: const Locale('cs'));
      state.switchModeForTest(CalculatorMode.electrician);
      await tester.pumpAndSettle();
      ttsLog.clear();

      await tapButton(tester, 'REACT_XC');
      await tester.pumpAndSettle();

      expect(
        speechContains('kapacitní reaktance') ||
            speechContains('hertzech') ||
            speechContains('mikrofaradech'),
        isTrue,
        reason: 'Česká lokalizace chybí: $ttsLog',
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('REACT_XC: anglická lokalizace', (tester) async {
      final state = await pumpAppInTest(tester, locale: const Locale('en'));
      state.switchModeForTest(CalculatorMode.electrician);
      await tester.pumpAndSettle();
      ttsLog.clear();

      await tapButton(tester, 'REACT_XC');
      await tester.pumpAndSettle();

      expect(
        speechContains('capacitive reactance') ||
            speechContains('hertz') ||
            speechContains('microfarads'),
        isTrue,
        reason: 'Anglická lokalizace chybí: $ttsLog',
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('REACT_XC: přístupnost ovládacích prvků', (tester) async {
      final state = await pumpAppInTest(tester);
      state.switchModeForTest(CalculatorMode.electrician);
      await tester.pumpAndSettle();

      // Ověřit, že tlačítko má semantics label
      expect(find.bySemanticsLabel('Kapacitní reaktance'), findsOneWidget);

      // Ověřit, že po výběru operace se fokus vrátí na displej
      await tapButton(tester, 'REACT_XC');
      await tester.pumpAndSettle();
      expect(state.mainFocusNodeForTest.hasFocus, isTrue);
      expect(tester.takeException(), isNull);
    });

    testWidgets('REACT_XC: nulové, záporné a neplatné vstupy', (tester) async {
      final state = await pumpAppInTest(tester);
      state.switchModeForTest(CalculatorMode.electrician);
      await tester.pumpAndSettle();

      await tapButton(tester, 'REACT_XC');
      await tester.pumpAndSettle();

      // Nulová frekvence
      ttsLog.clear();
      await calculate(tester, state, '0;100');
      expect(state.lastResultForTest, 'Error');
      expect(
        speechContains('frekvence') || speechContains('kladné') || speechContains('positive'),
        isTrue,
        reason: 'Chybová hláška pro nulovou frekvenci chybí: $ttsLog',
      );

      // Nulová kapacita
      ttsLog.clear();
      await calculate(tester, state, '50;0');
      expect(state.lastResultForTest, 'Error');
      expect(
        speechContains('kapacita') || speechContains('kladné') || speechContains('positive'),
        isTrue,
        reason: 'Chybová hláška pro nulovou kapacitu chybí: $ttsLog',
      );

      // Záporná frekvence
      ttsLog.clear();
      await calculate(tester, state, '-50;100');
      expect(state.lastResultForTest, 'Error');

      // Záporná kapacita
      ttsLog.clear();
      await calculate(tester, state, '50;-100');
      expect(state.lastResultForTest, 'Error');

      // Neplatný formát
      ttsLog.clear();
      await calculate(tester, state, 'abc;100');
      expect(state.lastResultForTest, 'Error');

      // Jedna hodnota
      ttsLog.clear();
      await calculate(tester, state, '50');
      expect(state.lastResultForTest, 'Error');

      expect(tester.takeException(), isNull);
    });
  });

  group('Elektrotechnický režim – induktivní reaktance (REACT_XL)', () {
    testWidgets('Tlačítko REACT_XL je v elektrickém režimu přítomné a má přístupný název', (
      tester,
    ) async {
      final state = await pumpAppInTest(tester);
      state.switchModeForTest(CalculatorMode.electrician);
      await tester.pumpAndSettle();

      expect(find.text('REACT_XL'), findsOneWidget);
      expect(find.bySemanticsLabel('Induktivní reaktance'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Po výběru induktivní reaktance se oznámí úvodní hláška a instrukce', (
      tester,
    ) async {
      final state = await pumpAppInTest(tester);
      state.switchModeForTest(CalculatorMode.electrician);
      await tester.pumpAndSettle();
      ttsLog.clear();

      await tapButton(tester, 'REACT_XL');

      expect(
        speechContains('induktivní reaktance'),
        isTrue,
        reason: 'Oznámení výběru reaktance chybí: $ttsLog',
      );
      expect(
        speechContains('frekvenci v hertzech a indukčnost v milihenry'),
        isTrue,
        reason: 'Instrukce pro zadání chybí: $ttsLog',
      );
      expect(state.mainFocusNodeForTest.hasFocus, isTrue);
      expect(tester.takeException(), isNull);
    });

    testWidgets('REACT_XL: 50;100 (Hz;mH) → přibližně 31,42 Ω', (tester) async {
      final state = await pumpAppInTest(tester);
      state.switchModeForTest(CalculatorMode.electrician);
      await tester.pumpAndSettle();

      await tapButton(tester, 'REACT_XL');
      await tester.pumpAndSettle();
      ttsLog.clear();

      await calculate(tester, state, '50;100');

      expect(state.lastResultForTest, contains('Ω'));
      expect(state.lastNumericForTest, closeTo(31.42, 0.1));
      final history = state.historyForTest;
      expect(history.isNotEmpty, isTrue);
      expect(history.last.expression, 'REACT_XL(50;100)');
      expect(history.last.numericResult, contains('Ω'));
      expect(
        speechContains('31'),
        isTrue,
        reason: 'Výsledková řeč chybí: $ttsLog',
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('REACT_XL: SI předpony (mili/kilo/mega)', (tester) async {
      final state = await pumpAppInTest(tester);
      state.switchModeForTest(CalculatorMode.electrician);
      await tester.pumpAndSettle();

      await tapButton(tester, 'REACT_XL');
      await tester.pumpAndSettle();
      ttsLog.clear();

      // Malá reaktance
      await calculate(tester, state, '50;0.1'); // 0.1 mH
      expect(state.lastResultForTest, contains('Ω'));
      expect(state.lastNumericForTest, closeTo(0.0314, 0.001));
      expect(tester.takeException(), isNull);
    });

    testWidgets('REACT_XL: historie a ANS', (tester) async {
      final state = await pumpAppInTest(tester);
      state.switchModeForTest(CalculatorMode.electrician);
      await tester.pumpAndSettle();

      await tapButton(tester, 'REACT_XL');
      await tester.pumpAndSettle();
      ttsLog.clear();

      await calculate(tester, state, '50;100');
      final ansValue = state.lastNumericForTest;
      expect(ansValue, closeTo(31.42, 0.1));

      final history = state.historyForTest;
      expect(history.last.expression, 'REACT_XL(50;100)');
      expect(tester.takeException(), isNull);
    });

    testWidgets('REACT_XL: hlasové oznámení výsledku', (tester) async {
      final state = await pumpAppInTest(tester);
      state.switchModeForTest(CalculatorMode.electrician);
      await tester.pumpAndSettle();

      await tapButton(tester, 'REACT_XL');
      await tester.pumpAndSettle();
      ttsLog.clear();

      await calculate(tester, state, '50;100');

      expect(
        speechContains('reaktance') || speechContains('ohm') || speechContains('Ω'),
        isTrue,
        reason: 'Hlasové oznámení výsledku chybí: $ttsLog',
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('REACT_XL: česká lokalizace', (tester) async {
      final state = await pumpAppInTest(tester, locale: const Locale('cs'));
      state.switchModeForTest(CalculatorMode.electrician);
      await tester.pumpAndSettle();
      ttsLog.clear();

      await tapButton(tester, 'REACT_XL');
      await tester.pumpAndSettle();

      expect(
        speechContains('induktivní reaktance') ||
            speechContains('hertzech') ||
            speechContains('milihenry'),
        isTrue,
        reason: 'Česká lokalizace chybí: $ttsLog',
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('REACT_XL: anglická lokalizace', (tester) async {
      final state = await pumpAppInTest(tester, locale: const Locale('en'));
      state.switchModeForTest(CalculatorMode.electrician);
      await tester.pumpAndSettle();
      ttsLog.clear();

      await tapButton(tester, 'REACT_XL');
      await tester.pumpAndSettle();

      expect(
        speechContains('inductive reactance') ||
            speechContains('hertz') ||
            speechContains('millihenries'),
        isTrue,
        reason: 'Anglická lokalizace chybí: $ttsLog',
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('REACT_XL: přístupnost ovládacích prvků', (tester) async {
      final state = await pumpAppInTest(tester);
      state.switchModeForTest(CalculatorMode.electrician);
      await tester.pumpAndSettle();

      expect(find.bySemanticsLabel('Induktivní reaktance'), findsOneWidget);

      await tapButton(tester, 'REACT_XL');
      await tester.pumpAndSettle();
      expect(state.mainFocusNodeForTest.hasFocus, isTrue);
      expect(tester.takeException(), isNull);
    });

    testWidgets('REACT_XL: nulové, záporné a neplatné vstupy', (tester) async {
      final state = await pumpAppInTest(tester);
      state.switchModeForTest(CalculatorMode.electrician);
      await tester.pumpAndSettle();

      await tapButton(tester, 'REACT_XL');
      await tester.pumpAndSettle();

      // Nulová frekvence
      ttsLog.clear();
      await calculate(tester, state, '0;100');
      expect(state.lastResultForTest, 'Error');
      expect(
        speechContains('frekvence') || speechContains('kladné') || speechContains('positive'),
        isTrue,
        reason: 'Chybová hláška pro nulovou frekvenci chybí: $ttsLog',
      );

      // Nulová indukčnost
      ttsLog.clear();
      await calculate(tester, state, '50;0');
      expect(state.lastResultForTest, 'Error');
      expect(
        speechContains('indukčnost') || speechContains('kladné') || speechContains('positive'),
        isTrue,
        reason: 'Chybová hláška pro nulovou indukčnost chybí: $ttsLog',
      );

      // Záporná frekvence
      ttsLog.clear();
      await calculate(tester, state, '-50;100');
      expect(state.lastResultForTest, 'Error');

      // Záporná indukčnost
      ttsLog.clear();
      await calculate(tester, state, '50;-100');
      expect(state.lastResultForTest, 'Error');

      // Neplatný formát
      ttsLog.clear();
      await calculate(tester, state, 'abc;100');
      expect(state.lastResultForTest, 'Error');

      // Jedna hodnota
      ttsLog.clear();
      await calculate(tester, state, '50');
      expect(state.lastResultForTest, 'Error');

      expect(tester.takeException(), isNull);
    });
  });

  group('Elektrotechnický režim – reaktance (angličtina)', () {
    testWidgets('Oznámení v angličtině: výběr kapacitní reaktance, výsledek', (
      tester,
    ) async {
      final state = await pumpAppInTest(tester, locale: const Locale('en'));
      state.switchModeForTest(CalculatorMode.electrician);
      await tester.pumpAndSettle();
      ttsLog.clear();

      await tapButton(tester, 'REACT_XC');
      expect(
        speechContains('capacitive reactance'),
        isTrue,
        reason: 'EN oznámení kapacitní reaktance chybí: $ttsLog',
      );
      expect(
        speechContains('hertz') && speechContains('microfarads'),
        isTrue,
        reason: 'EN instrukce chybí: $ttsLog',
      );

      await calculate(tester, state, '50;100');
      expect(state.lastResultForTest, contains('Ω'));
      expect(state.lastNumericForTest, closeTo(31.83, 0.1));
      expect(
        speechContains('31') || speechContains('ohm'),
        isTrue,
        reason: 'EN výsledek chybí: $ttsLog',
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('Oznámení v angličtině: výběr induktivní reaktance, výsledek', (
      tester,
    ) async {
      final state = await pumpAppInTest(tester, locale: const Locale('en'));
      state.switchModeForTest(CalculatorMode.electrician);
      await tester.pumpAndSettle();
      ttsLog.clear();

      await tapButton(tester, 'REACT_XL');
      expect(
        speechContains('inductive reactance'),
        isTrue,
        reason: 'EN oznámení induktivní reaktance chybí: $ttsLog',
      );
      expect(
        speechContains('hertz') && speechContains('millihenries'),
        isTrue,
        reason: 'EN instrukce chybí: $ttsLog',
      );

      await calculate(tester, state, '50;100');
      expect(state.lastResultForTest, contains('Ω'));
      expect(state.lastNumericForTest, closeTo(31.42, 0.1));
      expect(
        speechContains('31') || speechContains('ohm'),
        isTrue,
        reason: 'EN výsledek chybí: $ttsLog',
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('Elektrotechnický režim – původní výpočty stále fungují', () {
    testWidgets('OHM_V, OHM_I, OHM_R, PWR_P stále fungují po přidání reaktancí', (
      tester,
    ) async {
      final state = await pumpAppInTest(tester);
      state.switchModeForTest(CalculatorMode.electrician);
      await tester.pumpAndSettle();

      // OHM_V
      await tapButton(tester, 'OHM_V');
      await tester.pumpAndSettle();
      ttsLog.clear();
      await calculate(tester, state, '12;4');
      expect(state.lastResultForTest, '48 V');
      expect(state.lastNumericForTest, 48.0);

      // OHM_I
      await tapButton(tester, 'OHM_I');
      await tester.pumpAndSettle();
      ttsLog.clear();
      await calculate(tester, state, '12;4');
      expect(state.lastResultForTest, '3 A');
      expect(state.lastNumericForTest, 3.0);

      // OHM_R (po stisku se zvolí způsob výpočtu odporu)
      await tapButton(tester, 'OHM_R');
      await tapButton(tester, 'Odpor z napětí a proudu (R = U/I)');
      await tapButton(tester, 'Použít vybraný výpočet');
      await tester.pumpAndSettle();
      ttsLog.clear();
      await calculate(tester, state, '12;4');
      expect(state.lastResultForTest, '3 Ω');
      expect(state.lastNumericForTest, 3.0);

      // PWR_P
      await tapButton(tester, 'PWR_P');
      await tapButton(tester, 'Napětí a proud (U × I)');
      await tester.pumpAndSettle();
      ttsLog.clear();
      await calculate(tester, state, '12;4');
      expect(state.lastResultForTest, '48 W');
      expect(state.lastNumericForTest, 48.0);

      expect(tester.takeException(), isNull);
    });
  });
}