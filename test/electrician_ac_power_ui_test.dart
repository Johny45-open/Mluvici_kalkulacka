import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mluvici_kalkulacka/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Widgetové testy pro etapu 3 elektrotechnického režimu: střídavý výkon (AC_PWR).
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

  Future<void> calculate(
    WidgetTester tester,
    dynamic state,
    String expr,
  ) async {
    state.setDisplayForTest(expr, expr.length);
    await tester.pumpAndSettle();
    ttsLog.clear();
    state.calculateForTest();
    await tester.pumpAndSettle();
  }

  bool speechContains(String fragment) =>
      ttsLog.any((t) => t.contains(fragment));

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
      const MethodChannel('dev.fluttercommunity.plus/android_intent'),
      (MethodCall call) async => null,
    );
  });

  testWidgets('AC_PWR button exists and calculates P, S, Q with units', (
    WidgetTester tester,
  ) async {
    final state = await pumpAppInTest(tester, locale: const Locale('cs'));
    state.switchModeForTest(CalculatorMode.electrician);
    await tester.pumpAndSettle();

    expect(find.text('AC_PWR'), findsOneWidget);

    // 1. Činný výkon P = 230 * 2 * cos(30°) ≈ 398,37 W
    await tapButton(tester, 'AC_PWR');
    expect(find.text('Vyberte druh střídavého výkonu'), findsOneWidget);
    await tapButton(tester, 'Činný výkon P');

    await calculate(tester, state, '230;2;30');
    expect(state.lastResultForTest, contains('398'));
    expect(state.lastResultForTest, endsWith('W'));
    expect(state.lastNumericForTest, closeTo(398.3716857, 1e-2));

    // 2. Zdánlivý výkon S = 230 * 2 = 460 VA
    await tapButton(tester, 'AC_PWR');
    await tapButton(tester, 'Zdánlivý výkon S');
    await calculate(tester, state, '230;2');
    expect(state.lastResultForTest, '460 VA');
    expect(state.lastNumericForTest, 460.0);

    // 3. Jalový výkon Q = 230 * 2 * sin(30°) = 230 var
    await tapButton(tester, 'AC_PWR');
    await tapButton(tester, 'Jalový výkon Q');
    await calculate(tester, state, '230;2;30');
    expect(state.lastResultForTest, '230 var');
    expect(state.lastNumericForTest, closeTo(230.0, 1e-9));

    // 4. Záporné φ => záporné Q (-230 var)
    await calculate(tester, state, '230;2;-30');
    expect(state.lastResultForTest, '-230 var');
    expect(state.lastNumericForTest, closeTo(-230.0, 1e-9));

    // 5. Chybějící vstup pro Q (jen 2 hodnoty místo 3)
    await calculate(tester, state, '230;2');
    expect(state.lastResultForTest, isNot('230 var'));
  });

  testWidgets('výchozí druh AC_PWR je činný výkon', (tester) async {
    final state = await pumpAppInTest(tester);
    expect(state.electricianAcPowerVariantForTest, 'active');
    state.switchModeForTest(CalculatorMode.electrician);
    await tester.pumpAndSettle();
    await tapButton(tester, 'AC_PWR');
    expect(find.text('Aktuálně vybráno: Činný výkon P'), findsOneWidget);
    final useSelected = tester.widget<TextButton>(
      find.widgetWithText(TextButton, 'Použít vybraný výpočet'),
    );
    expect(useSelected.onPressed, isNotNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('AC_PWR active power at ±90 deg returns exactly 0 W', (
    WidgetTester tester,
  ) async {
    final state = await pumpAppInTest(tester, locale: const Locale('cs'));
    state.switchModeForTest(CalculatorMode.electrician);
    await tester.pumpAndSettle();

    await tapButton(tester, 'AC_PWR');
    await tapButton(tester, 'Činný výkon P');

    // 1. φ = +90° => P = 0 W (přesně nula, žádné pikoW)
    await calculate(tester, state, '230;2;90');
    expect(state.lastResultForTest, '0 W');
    expect(state.lastNumericForTest, 0.0);
    expect(tester.takeException(), isNull);

    // 2. φ = -90° => P = 0 W (přesně nula, žádné pikoW)
    await calculate(tester, state, '230;2;-90');
    expect(state.lastResultForTest, '0 W');
    expect(state.lastNumericForTest, 0.0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('AC_PWR English localization works', (WidgetTester tester) async {
    final state = await pumpAppInTest(tester, locale: const Locale('en'));
    state.switchModeForTest(CalculatorMode.electrician);
    await tester.pumpAndSettle();

    await tapButton(tester, 'AC_PWR');
    expect(find.text('Select AC power type'), findsOneWidget);
    await tapButton(tester, 'Apparent power S');

    await calculate(tester, state, '230;2');
    expect(state.lastResultForTest, '460 VA');
    expect(state.lastNumericForTest, 460.0);
  });

  testWidgets('AC dialog: čerstvý stav nic nevybráno a Použít deaktivované', (
    WidgetTester tester,
  ) async {
    final state = await pumpAppInTest(tester, locale: const Locale('cs'));
    state.switchModeForTest(CalculatorMode.electrician);
    await tester.pumpAndSettle();

    await tapButton(tester, 'AC_PWR');

    final dialog = tester.widget<AlertDialog>(find.byType(AlertDialog));
    expect(dialog.semanticLabel, 'Vyberte druh střídavého výkonu');
    expect(find.text('Vyberte druh střídavého výkonu'), findsOneWidget);
    expect(
      find.text('Zatím není vybrán žádný způsob výpočtu.'),
      findsOneWidget,
    );
    final useSelected = tester.widget<TextButton>(
      find.widgetWithText(TextButton, 'Použít vybraný výpočet'),
    );
    expect(useSelected.onPressed, isNull);
    expect(find.text('Zavřít'), findsOneWidget);

    await tapButton(tester, 'Zavřít');
    expect(find.byType(AlertDialog), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'AC znovuotevření: stejné rádio + Použít zachová zadání a opakuje instrukci',
    (WidgetTester tester) async {
      final state = await pumpAppInTest(tester, locale: const Locale('cs'));
      state.switchModeForTest(CalculatorMode.electrician);
      await tester.pumpAndSettle();

      await tapButton(tester, 'AC_PWR');
      ttsLog.clear();
      await tapButton(tester, 'Činný výkon P');
      expect(
        speechContains(
          'Činný výkon P. Zadejte efektivní napětí ve voltech, proud v ampérech a úhel fí ve stupních, oddělené středníkem.',
        ),
        isTrue,
        reason: 'Instrukce činného výkonu chybí: $ttsLog',
      );

      state.setDisplayForTest('230;2;30', 8);
      await tester.pumpAndSettle();

      await tapButton(tester, 'AC_PWR');
      expect(find.text('Aktuálně vybráno: Činný výkon P'), findsOneWidget);
      final useSelected = tester.widget<TextButton>(
        find.widgetWithText(TextButton, 'Použít vybraný výpočet'),
      );
      expect(useSelected.onPressed, isNotNull);

      await tapButton(tester, 'Činný výkon P');
      expect(
        find.byType(AlertDialog),
        findsOneWidget,
        reason: 'Stejná volba sama dialog nezavírá',
      );

      ttsLog.clear();
      await tapButton(tester, 'Použít vybraný výpočet');
      expect(find.byType(AlertDialog), findsNothing);
      expect(state.displayForTest, '230;2;30');
      expect(
        speechContains('Činný výkon P.'),
        isTrue,
        reason: 'Opakovaná instrukce činného výkonu chybí: $ttsLog',
      );
      expect(state.mainFocusNodeForTest.hasFocus, isTrue);

      await calculate(tester, state, '230;2;30');
      expect(state.lastResultForTest, contains('398'));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('AC změna druhu maže zadání a zrušení zachovává volbu i zadání', (
    WidgetTester tester,
  ) async {
    final state = await pumpAppInTest(tester, locale: const Locale('cs'));
    state.switchModeForTest(CalculatorMode.electrician);
    await tester.pumpAndSettle();

    await tapButton(tester, 'AC_PWR');
    await tapButton(tester, 'Činný výkon P');

    state.setDisplayForTest('230;2;30', 8);
    await tester.pumpAndSettle();

    await tapButton(tester, 'AC_PWR');
    await tapButton(tester, 'Zdánlivý výkon S');
    expect(state.displayForTest, '');

    state.setDisplayForTest('230;2', 5);
    await tester.pumpAndSettle();

    await tapButton(tester, 'AC_PWR');
    expect(find.text('Aktuálně vybráno: Zdánlivý výkon S'), findsOneWidget);
    ttsLog.clear();
    await tapButton(tester, 'Zavřít');
    expect(find.byType(AlertDialog), findsNothing);
    expect(state.displayForTest, '230;2');
    expect(
      speechContains('Zdánlivý výkon S.'),
      isFalse,
      reason: 'Zavřít nesmí oznamovat instrukci: $ttsLog',
    );

    await calculate(tester, state, '230;2');
    expect(state.lastResultForTest, '460 VA');
    expect(tester.takeException(), isNull);
  });

  testWidgets('history restores each AC power type and its input count', (
    tester,
  ) async {
    final state = await pumpAppInTest(tester, locale: const Locale('cs'));
    final cases = <(String, String, String)>[
      ('active', '230;2;30', '398'),
      ('apparent', '230;2', '460'),
      ('reactive', '230;2;30', '230'),
    ];
    for (final (variant, input, resultFragment) in cases) {
      state.addHistoryEntryForTest(
        CalculationHistoryEntry.fromSurd(
          'AC_PWR($input)',
          resultFragment,
          numericValue: 230,
          electricianOperation: 'AC_PWR',
          electricianVariant: variant,
          originalInput: input,
        ),
      );
      state.showHistoryDialogForTest();
      await tester.pumpAndSettle();
      ttsLog.clear();
      await tester.tap(find.text('Obnovit výpočet').first);
      await tester.pumpAndSettle();
      expect(state.displayForTest, input);
      expect(state.cursorForTest, input.length);
      expect(state.mainFocusNodeForTest.hasFocus, isTrue);
      expect(state.mainFocusNodeForTest.hasPrimaryFocus, isTrue);
      expect(ttsLog, hasLength(1));
      final expectedName = switch (variant) {
        'active' => 'Činný výkon',
        'apparent' => 'Zdánlivý výkon',
        'reactive' => 'Jalový výkon',
        _ => fail('Unexpected AC power type $variant'),
      };
      expect(ttsLog.single, contains('Výpočet byl obnoven: $expectedName.'));
      state.calculateForTest();
      await tester.pumpAndSettle();
      expect(state.lastResultForTest, contains(resultFragment));
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('legacy AC_PWR without a variant asks the user to choose', (
    tester,
  ) async {
    final state = await pumpAppInTest(tester, locale: const Locale('cs'));
    state.addHistoryEntryForTest(
      CalculationHistoryEntry.fromSurd(
        'AC_PWR(230;2)',
        '460 VA',
        electricianOperation: 'AC_PWR',
        originalInput: '230;2',
      ),
    );
    state.showHistoryDialogForTest();
    await tester.pumpAndSettle();
    ttsLog.clear();

    await tester.tap(find.text('Obnovit výpočet').first);
    await tester.pumpAndSettle();

    expect(find.text('Vyberte druh střídavého výkonu'), findsOneWidget);
    expect(state.electricianAcPowerVariantForTest, isNull);
    expect(state.displayForTest, '230;2');
    expect(ttsLog, isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets('AC English: fresh disabled, reopen Použít repeats instruction', (
    WidgetTester tester,
  ) async {
    final state = await pumpAppInTest(tester, locale: const Locale('en'));
    state.switchModeForTest(CalculatorMode.electrician);
    await tester.pumpAndSettle();

    await tapButton(tester, 'AC_PWR');
    expect(find.text('No calculation method is selected yet.'), findsOneWidget);
    var useSelected = tester.widget<TextButton>(
      find.widgetWithText(TextButton, 'Use selected calculation'),
    );
    expect(useSelected.onPressed, isNull);
    await tapButton(tester, 'Close');

    await tapButton(tester, 'AC_PWR');
    await tapButton(tester, 'Apparent power S');

    state.setDisplayForTest('230;2', 5);
    await tester.pumpAndSettle();

    await tapButton(tester, 'AC_PWR');
    expect(find.text('Currently selected: Apparent power S'), findsOneWidget);
    useSelected = tester.widget<TextButton>(
      find.widgetWithText(TextButton, 'Use selected calculation'),
    );
    expect(useSelected.onPressed, isNotNull);

    await tapButton(tester, 'Apparent power S');
    expect(find.byType(AlertDialog), findsOneWidget);

    ttsLog.clear();
    await tapButton(tester, 'Use selected calculation');
    expect(find.byType(AlertDialog), findsNothing);
    expect(state.displayForTest, '230;2');
    expect(
      speechContains(
        'Apparent power S. Enter RMS voltage in volts and current in amperes, separated by a semicolon.',
      ),
      isTrue,
      reason: 'EN opakovaná instrukce chybí: $ttsLog',
    );
    expect(state.mainFocusNodeForTest.hasFocus, isTrue);
    expect(tester.takeException(), isNull);
  });
}
