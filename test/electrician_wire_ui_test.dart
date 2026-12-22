import 'dart:ui' show CheckedState;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mluvici_kalkulacka/l10n/app_localizations.dart';
import 'package:mluvici_kalkulacka/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Widgetové testy pro etapu 4 elektrotechnického režimu: odpor vodiče
/// (OHM_R -> „Odpor vodiče", R = ρ·l/S, zadáno ρ;l;S).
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

  Future<void> selectWire(WidgetTester tester) async {
    await tapButton(tester, 'OHM_R');
    await tapButton(tester, 'Odpor vodiče (R = ρ·l/S)');
    // Klepnutí na už vybranou volbu dialog nezavře (standardní chování
    // RadioListTile) – potvrdíme ji tlačítkem „Použít vybraný výpočet“.
    if (find.byType(AlertDialog).evaluate().isNotEmpty) {
      await tapButton(tester, 'Použít vybraný výpočet');
    }
  }

  Future<void> selectOhmLaw(WidgetTester tester) async {
    await tapButton(tester, 'OHM_R');
    await tapButton(tester, 'Odpor z napětí a proudu (R = U/I)');
    if (find.byType(AlertDialog).evaluate().isNotEmpty) {
      await tapButton(tester, 'Použít vybraný výpočet');
    }
  }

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

  group('Elektrotechnický režim – odpor vodiče (OHM_R)', () {
    testWidgets('starší OHM_R bez varianty zůstane nevybraný', (
      tester,
    ) async {
      final state = await pumpAppInTest(tester, locale: const Locale('cs'));
      state.addHistoryEntryForTest(
        CalculationHistoryEntry.fromSurd(
          'OHM_R(12;4)',
          '3',
          numericValue: 3,
          originalInput: '12;4',
        ),
      );
      state.showHistoryDialogForTest();
      await tester.pumpAndSettle();
      ttsLog.clear();
      await tester.tap(find.text('Obnovit výpočet').first);
      await tester.pumpAndSettle();
      expect(state.electricianResistanceVariantForTest, isNull);
      expect(find.text('Zatím není vybrán žádný způsob výpočtu.'), findsOneWidget);
      expect(ttsLog, isEmpty);
      final useSelected = tester.widget<TextButton>(
        find.widgetWithText(TextButton, 'Použít vybraný výpočet'),
      );
      expect(useSelected.onPressed, isNull);
      expect(tester.takeException(), isNull);
    });

    testWidgets('historie rozlišuje Ohmův zákon a odpor vodiče', (
      tester,
    ) async {
      final state = await pumpAppInTest(tester, locale: const Locale('cs'));
      final cases = <(String, String, String)>[
        ('ohmLaw', '12;4', '3'),
        ('wire', '0.0175;100;2.5', '0.7'),
      ];
      for (final (variant, input, resultFragment) in cases) {
        state.addHistoryEntryForTest(
          CalculationHistoryEntry.fromSurd(
            'OHM_R($input)',
            resultFragment,
            numericValue: 3,
            electricianOperation: 'OHM_R',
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
        expect(
          ttsLog.single,
          contains(
            variant == 'wire'
                ? 'Výpočet byl obnoven: odpor vodiče.'
                : 'Výpočet byl obnoven: Odpor z napětí a proudu (R = U/I).',
          ),
        );
        state.calculateForTest();
        await tester.pumpAndSettle();
        if (variant == 'wire') {
          expect(state.lastNumericForTest, closeTo(0.7, 1e-9));
          expect(state.lastResultForTest, '700 miliΩ');
        } else {
          expect(state.lastResultForTest, contains(resultFragment));
        }
      }
      expect(tester.takeException(), isNull);
    });
    testWidgets(
      'OHM_R otevře dialog s oběma způsoby výpočtu odporu a přístupným názvem',
      (tester) async {
        final state = await pumpAppInTest(tester);
        state.switchModeForTest(CalculatorMode.electrician);
        await tester.pumpAndSettle();

        await tapButton(tester, 'OHM_R');

        final dialog = tester.widget<AlertDialog>(find.byType(AlertDialog));
        expect(dialog.semanticLabel, 'Výpočet odporu');
        expect(find.text('Výpočet odporu'), findsOneWidget);
        expect(find.text('Odpor z napětí a proudu (R = U/I)'), findsOneWidget);
        expect(find.text('R = U / I [Ω]'), findsOneWidget);
        expect(find.text('Odpor vodiče (R = ρ·l/S)'), findsOneWidget);
        expect(find.text('R = ρ × l / S [Ω]'), findsOneWidget);
        expect(
          find.text('Aktuálně vybráno: Odpor z napětí a proudu (R = U/I)'),
          findsOneWidget,
          reason: 'Počáteční stav musí být popsán jako výchozí Ohmův zákon',
        );
        expect(find.text('Použít vybraný výpočet'), findsOneWidget);
        expect(find.text('Zavřít'), findsOneWidget);
        final useSelected = tester.widget<TextButton>(
          find.widgetWithText(TextButton, 'Použít vybraný výpočet'),
        );
        expect(
          useSelected.onPressed,
          isNotNull,
          reason: 'Výchozí Ohmův zákon lze použít i bez předchozí volby',
        );
        expect(
          find.ancestor(
            of: find.text('Výpočet odporu'),
            matching: find.byWidgetPredicate(
              (w) => w is Semantics && w.properties.header == true,
            ),
          ),
          findsWidgets,
        );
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
      },
    );

    testWidgets('Volba vodiče oznámí instrukci, zavře dialog a vrátí fokus', (
      tester,
    ) async {
      final state = await pumpAppInTest(tester);
      state.switchModeForTest(CalculatorMode.electrician);
      await tester.pumpAndSettle();

      await tapButton(tester, 'OHM_R');
      ttsLog.clear();
      await tapButton(tester, 'Odpor vodiče (R = ρ·l/S)');

      expect(
        speechContains(
          'Odpor vodiče. Zadejte měrný elektrický odpor ró v jednotce ohm krát milimetr čtvereční na metr, délka vodiče el v metrech a průřez vodiče es v milimetrech čtverečních. Jednotlivé hodnoty oddělujte středníkem v pořadí měrný odpor, délka a průřez.',
        ),
        isTrue,
        reason: 'Instrukce pro odpor vodiče chybí: $ttsLog',
      );
      expect(find.text('Odpor vodiče (R = ρ·l/S)'), findsNothing);
      expect(state.mainFocusNodeForTest.hasFocus, isTrue);
      expect(tester.takeException(), isNull);
    });

    testWidgets('0.0175;100;2.5 → 0,7 Ω včetně historie a řeči', (
      tester,
    ) async {
      final state = await pumpAppInTest(tester);
      state.switchModeForTest(CalculatorMode.electrician);
      await tester.pumpAndSettle();

      await selectWire(tester);
      ttsLog.clear();
      await calculate(tester, state, '0.0175;100;2.5');

      expect(state.lastResultForTest, contains('Ω'));
      expect(state.lastNumericForTest, closeTo(0.7, 1e-9));
      final history = state.historyForTest;
      expect(history.isNotEmpty, isTrue);
      expect(history.last.expression, 'WIRE_R(0.0175;100;2.5)');
      expect(history.last.numericResult, contains('Ω'));
      expect(
        speechContains('odpor vodiče je'),
        isTrue,
        reason: 'Výsledková řeč odporu vodiče chybí: $ttsLog',
      );
      expect(
        speechContains('ohm'),
        isTrue,
        reason: 'Jednotka ohm ve výsledku chybí: $ttsLog',
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('Ohmův zákon přes dialog stále funguje (12;4 → 3 Ω)', (
      tester,
    ) async {
      final state = await pumpAppInTest(tester);
      state.switchModeForTest(CalculatorMode.electrician);
      await tester.pumpAndSettle();

      await tapButton(tester, 'OHM_R');
      ttsLog.clear();
      await tapButton(tester, 'Odpor z napětí a proudu (R = U/I)');
      // Počáteční efektivní volbou je Ohmův zákon, takže klepnutí na tutéž
      // volbu dialog nezavře – potvrdí se novým tlačítkem.
      await tapButton(tester, 'Použít vybraný výpočet');
      expect(
        speechContains('Odpor z Ohmova zákona.'),
        isTrue,
        reason: 'Instrukce Ohmova zákona chybí: $ttsLog',
      );

      await calculate(tester, state, '12;4');
      expect(state.lastResultForTest, '3 Ω');
      expect(state.lastNumericForTest, 3.0);
      expect(state.historyForTest.last.expression, 'OHM_R(12;4)');
      expect(tester.takeException(), isNull);
    });

    testWidgets('Špatný počet hodnot → chyba tří hodnot', (tester) async {
      final state = await pumpAppInTest(tester);
      state.switchModeForTest(CalculatorMode.electrician);
      await tester.pumpAndSettle();

      await selectWire(tester);

      for (final expr in ['0.0175;100', '0.0175;100;2.5;9', '0.0175;;2.5']) {
        ttsLog.clear();
        await calculate(tester, state, expr);
        expect(state.lastResultForTest, 'Error', reason: expr);
        expect(
          speechContains('přesně tři hodnoty'),
          isTrue,
          reason: 'Hláška tří hodnot pro $expr chybí: $ttsLog',
        );
      }
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'Nulový průřez, záporné a neplatné vstupy → lokalizovaná chyba',
      (tester) async {
        final state = await pumpAppInTest(tester);
        state.switchModeForTest(CalculatorMode.electrician);
        await tester.pumpAndSettle();

        await selectWire(tester);

        ttsLog.clear();
        await calculate(tester, state, '0.0175;100;0');
        expect(state.lastResultForTest, 'Error');
        expect(
          speechContains('Průřez S nesmí být nula.'),
          isTrue,
          reason: 'Hláška nulového průřezu chybí: $ttsLog',
        );

        for (final expr in [
          '-0.0175;100;2.5',
          '0.0175;-100;2.5',
          '0.0175;100;-2.5',
        ]) {
          ttsLog.clear();
          await calculate(tester, state, expr);
          expect(state.lastResultForTest, 'Error', reason: expr);
          expect(
            speechContains('nesmějí být záporné'),
            isTrue,
            reason: 'Hláška záporných hodnot pro $expr chybí: $ttsLog',
          );
        }

        ttsLog.clear();
        await calculate(tester, state, 'abc;100;2.5');
        expect(state.lastResultForTest, 'Error');
        expect(
          speechContains('nemají platný číselný formát'),
          isTrue,
          reason: 'Hláška formátu chybí: $ttsLog',
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('Nulové ρ nebo l dávají 0 Ω', (tester) async {
      final state = await pumpAppInTest(tester);
      state.switchModeForTest(CalculatorMode.electrician);
      await tester.pumpAndSettle();

      await selectWire(tester);

      await calculate(tester, state, '0;100;2.5');
      expect(state.lastResultForTest, '0 Ω');
      expect(state.lastNumericForTest, 0.0);

      await calculate(tester, state, '0.0175;0;2.5');
      expect(state.lastResultForTest, '0 Ω');
      expect(state.lastNumericForTest, 0.0);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Přetečení výsledku → lokalizovaná chyba', (tester) async {
      final state = await pumpAppInTest(tester);
      state.switchModeForTest(CalculatorMode.electrician);
      await tester.pumpAndSettle();

      await selectWire(tester);
      ttsLog.clear();
      await calculate(tester, state, '1E308;100;0.001');

      expect(state.lastResultForTest, 'Error');
      expect(
        speechContains('platné číslo'),
        isTrue,
        reason: 'Hláška neplatného výsledku chybí: $ttsLog',
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('SI prefixy: kilo, mikro a přesná jednička', (tester) async {
      final state = await pumpAppInTest(tester);
      state.switchModeForTest(CalculatorMode.electrician);
      await tester.pumpAndSettle();

      await selectWire(tester);

      await calculate(tester, state, '0.028;10000;0.05');
      expect(state.lastNumericForTest, closeTo(5600, 1e-9));
      expect(state.lastResultForTest, contains('kiloΩ'));

      await calculate(tester, state, '0.0175;1;1000');
      expect(state.lastNumericForTest, closeTo(1.75e-5, 1e-12));
      expect(state.lastResultForTest, contains('Ω'));

      ttsLog.clear();
      await calculate(tester, state, '0.0175;100;1.75');
      expect(state.lastResultForTest, '1 Ω');
      expect(
        speechContains('je 1 ohm'),
        isTrue,
        reason: 'Jednotkový tvar pro 1 Ω chybí: $ttsLog',
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('ANS lze použít jako průřez a historie se zapíše', (
      tester,
    ) async {
      final state = await pumpAppInTest(tester);
      state.switchModeForTest(CalculatorMode.electrician);
      await tester.pumpAndSettle();

      await selectWire(tester);
      await calculate(tester, state, '0.0175;100;2.5');
      expect(state.lastNumericForTest, closeTo(0.7, 1e-9));

      await selectWire(tester);
      await calculate(tester, state, '0.0175;100;ANS');
      expect(state.lastNumericForTest, closeTo(2.5, 1e-9));
      // Historie se vkládá na začátek seznamu – nejnovější záznam je první.
      expect(state.historyForTest.first.expression, 'WIRE_R(0.0175;100;ANS)');
      expect(tester.takeException(), isNull);
    });

    testWidgets('Změna způsobu maže zadání, stejná volba ho ponechá', (
      tester,
    ) async {
      final state = await pumpAppInTest(tester);
      state.switchModeForTest(CalculatorMode.electrician);
      await tester.pumpAndSettle();

      await selectOhmLaw(tester);
      state.setDisplayForTest('12;4', 4);
      await tester.pumpAndSettle();
      expect(state.displayForTest, '12;4');

      await selectWire(tester);
      expect(state.displayForTest, '');

      state.setDisplayForTest('0.0175;100;2.5', 13);
      await tester.pumpAndSettle();
      await selectWire(tester);
      expect(state.displayForTest, '0.0175;100;2.5');
      expect(tester.takeException(), isNull);
    });

    testWidgets('Zrušení dialogu zachová předchozí způsob výpočtu', (
      tester,
    ) async {
      final state = await pumpAppInTest(tester);
      state.switchModeForTest(CalculatorMode.electrician);
      await tester.pumpAndSettle();

      // Výchozí stav (Ohmův zákon) po zrušení.
      await tapButton(tester, 'OHM_R');
      await tapButton(tester, 'Zavřít');
      await calculate(tester, state, '12;4');
      expect(state.lastResultForTest, '3 Ω');
      expect(state.historyForTest.last.expression, 'OHM_R(12;4)');

      // Vybraný vodič po zrušení.
      await selectWire(tester);
      await tapButton(tester, 'OHM_R');
      await tapButton(tester, 'Zavřít');
      await calculate(tester, state, '0.0175;100;2.5');
      expect(state.lastNumericForTest, closeTo(0.7, 1e-9));
      expect(state.historyForTest.first.expression, 'WIRE_R(0.0175;100;2.5)');
      expect(tester.takeException(), isNull);
    });

    testWidgets('Přístupný název OHM_R a jeho pozice v klávesnici', (
      tester,
    ) async {
      final state = await pumpAppInTest(tester);
      state.switchModeForTest(CalculatorMode.electrician);
      await tester.pumpAndSettle();

      expect(find.text('OHM_R'), findsOneWidget);
      expect(find.bySemanticsLabel('Odpor, vybráno'), findsOneWidget);

      final row = tester.getRect(find.byKey(const ValueKey('keypad_row_0')));
      final center = tester.getCenter(
        find.descendant(
          of: find.byKey(const ValueKey('keypad_grid')),
          matching: find.text('OHM_R'),
        ),
      );
      const gap = 2.0;
      final cellWidth = (row.width - 3 * gap) / 4;
      expect(
        center.dx,
        closeTo(row.left + 2 * (cellWidth + gap) + cellWidth / 2, 1.0),
        reason: 'OHM_R musí zůstat v řádku 0, sloupci 2',
      );
      expect(center.dy, closeTo(row.center.dy, 1.0));
      expect(tester.takeException(), isNull);
    });

    testWidgets('Ostatní elektro výpočty stále fungují', (tester) async {
      final state = await pumpAppInTest(tester);
      state.switchModeForTest(CalculatorMode.electrician);
      await tester.pumpAndSettle();

      await tapButton(tester, 'OHM_V');
      await calculate(tester, state, '12;4');
      expect(state.lastResultForTest, '48 V');

      await tapButton(tester, 'REACT_XC');
      await calculate(tester, state, '50;100');
      expect(state.lastNumericForTest, closeTo(31.83, 0.1));

      await tapButton(tester, 'AC_PWR');
      await tapButton(tester, 'Zdánlivý výkon S');
      await calculate(tester, state, '230;2');
      expect(state.lastResultForTest, '460 VA');
      expect(tester.takeException(), isNull);
    });

    testWidgets('Instrukce napětí a proudu obsahují jednotky (CS)', (
      tester,
    ) async {
      final state = await pumpAppInTest(tester);
      state.switchModeForTest(CalculatorMode.electrician);
      await tester.pumpAndSettle();

      ttsLog.clear();
      await tapButton(tester, 'OHM_V');
      expect(
        speechContains(
          'Výpočet napětí. Zadejte proud v ampérech a odpor v ohmech oddělené středníkem.',
        ),
        isTrue,
        reason: 'Instrukce napětí s jednotkami chybí: $ttsLog',
      );

      ttsLog.clear();
      await tapButton(tester, 'OHM_I');
      expect(
        speechContains(
          'Výpočet proud. Zadejte napětí ve voltech a odpor v ohmech oddělené středníkem.',
        ),
        isTrue,
        reason: 'Instrukce proudu s jednotkami chybí: $ttsLog',
      );

      final l10n = AppLocalizations.of(
        tester.element(find.byType(CalculatorScreen)),
      )!;
      expect(
        l10n.calcIntro(l10n.calcNameResistance, l10n.calcInputResistance),
        'Výpočet odpor. Zadejte napětí ve voltech a proud v ampérech oddělené středníkem.',
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('První potvrzení výchozího Ohmova zákona zachová zadání', (
      tester,
    ) async {
      final state = await pumpAppInTest(tester);
      state.switchModeForTest(CalculatorMode.electrician);
      await tester.pumpAndSettle();

      state.setDisplayForTest('12;4', 4);
      await tester.pumpAndSettle();

      await tapButton(tester, 'OHM_R');
      expect(
        find.text('Aktuálně vybráno: Odpor z napětí a proudu (R = U/I)'),
        findsOneWidget,
      );
      ttsLog.clear();
      await tapButton(tester, 'Použít vybraný výpočet');

      expect(find.byType(AlertDialog), findsNothing);
      expect(state.displayForTest, '12;4');
      expect(
        speechContains(
          'Odpor z Ohmova zákona. Zadejte napětí ve voltech a proud v ampérech oddělené středníkem.',
        ),
        isTrue,
        reason: 'Instrukce Ohmova zákona po potvrzení chybí: $ttsLog',
      );
      expect(state.mainFocusNodeForTest.hasFocus, isTrue);

      await calculate(tester, state, '12;4');
      expect(state.lastResultForTest, '3 Ω');
      expect(state.historyForTest.last.expression, 'OHM_R(12;4)');
      expect(tester.takeException(), isNull);
    });

    testWidgets('První volba vodiče z výchozího stavu maže zadání', (
      tester,
    ) async {
      final state = await pumpAppInTest(tester);
      state.switchModeForTest(CalculatorMode.electrician);
      await tester.pumpAndSettle();

      state.setDisplayForTest('12;4', 4);
      await tester.pumpAndSettle();

      await tapButton(tester, 'OHM_R');
      ttsLog.clear();
      await tapButton(tester, 'Odpor vodiče (R = ρ·l/S)');

      expect(find.byType(AlertDialog), findsNothing);
      expect(
        state.displayForTest,
        '',
        reason: 'Přechod z výchozího Ohmova zákona na vodič musí mazat',
      );
      expect(
        speechContains('Odpor vodiče.'),
        isTrue,
        reason: 'Instrukce vodiče chybí: $ttsLog',
      );
      expect(state.mainFocusNodeForTest.hasFocus, isTrue);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'Znovuotevření po výběru vodiče: stejné rádio + Použít zachová zadání',
      (tester) async {
        final state = await pumpAppInTest(tester);
        state.switchModeForTest(CalculatorMode.electrician);
        await tester.pumpAndSettle();

        await selectWire(tester);
        state.setDisplayForTest('0.0175;100;2.5', 13);
        await tester.pumpAndSettle();

        await tapButton(tester, 'OHM_R');
        expect(
          find.text('Aktuálně vybráno: Odpor vodiče (R = ρ·l/S)'),
          findsOneWidget,
        );
        CheckedState? checkedStateFor(String label) {
          CheckedState? result;
          void visit(SemanticsNode node) {
            if (result == null && node.label.contains(label)) {
              node.visitChildren((child) {
                if (result == null &&
                    child.flagsCollection.isChecked != CheckedState.none) {
                  result = child.flagsCollection.isChecked;
                }
                return true;
              });
            }
            if (result == null) {
              node.visitChildren((child) {
                visit(child);
                return true;
              });
            }
          }

          visit(tester.getSemantics(find.byType(AlertDialog)));
          return result;
        }

        expect(
          checkedStateFor('Odpor vodiče (R = ρ·l/S)'),
          CheckedState.isTrue,
          reason: 'Rádio vodiče musí být sémanticky zaškrtnuté',
        );
        expect(
          checkedStateFor('Odpor z napětí a proudu (R = U/I)'),
          CheckedState.isFalse,
          reason: 'Rádio Ohmova zákona nesmí být zaškrtnuté',
        );

        // Původní problém: klepnutí na už vybranou volbu dialog nezavře.
        await tapButton(tester, 'Odpor vodiče (R = ρ·l/S)');
        expect(
          find.byType(AlertDialog),
          findsOneWidget,
          reason: 'Stejná volba sama dialog nezavírá',
        );

        ttsLog.clear();
        await tapButton(tester, 'Použít vybraný výpočet');
        expect(find.byType(AlertDialog), findsNothing);
        expect(state.displayForTest, '0.0175;100;2.5');
        expect(
          speechContains('Odpor vodiče.'),
          isTrue,
          reason: 'Opakovaná instrukce vodiče chybí: $ttsLog',
        );
        expect(state.mainFocusNodeForTest.hasFocus, isTrue);

        await calculate(tester, state, '0.0175;100;2.5');
        expect(state.lastNumericForTest, closeTo(0.7, 1e-9));
        expect(state.historyForTest.first.expression, 'WIRE_R(0.0175;100;2.5)');
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('Zrušení dialogu odporu neoznámí instrukci a zachová zadání', (
      tester,
    ) async {
      final state = await pumpAppInTest(tester);
      state.switchModeForTest(CalculatorMode.electrician);
      await tester.pumpAndSettle();

      await selectWire(tester);
      state.setDisplayForTest('0.0175;100;2.5', 13);
      await tester.pumpAndSettle();

      await tapButton(tester, 'OHM_R');
      ttsLog.clear();
      await tapButton(tester, 'Zavřít');
      expect(find.byType(AlertDialog), findsNothing);
      expect(state.displayForTest, '0.0175;100;2.5');
      expect(
        speechContains('Odpor vodiče.'),
        isFalse,
        reason: 'Zavřít nesmí oznamovat instrukci: $ttsLog',
      );

      await calculate(tester, state, '0.0175;100;2.5');
      expect(state.lastNumericForTest, closeTo(0.7, 1e-9));
      expect(tester.takeException(), isNull);
    });

    testWidgets('Anglické instrukce napětí a proudu obsahují jednotky', (
      tester,
    ) async {
      final state = await pumpAppInTest(tester, locale: const Locale('en'));
      state.switchModeForTest(CalculatorMode.electrician);
      await tester.pumpAndSettle();

      ttsLog.clear();
      await tapButton(tester, 'OHM_V');
      expect(
        speechContains(
          'Calculate voltage. Enter current in amperes and resistance in ohms separated by semicolons.',
        ),
        isTrue,
        reason: 'EN instrukce napětí chybí: $ttsLog',
      );

      ttsLog.clear();
      await tapButton(tester, 'OHM_I');
      expect(
        speechContains(
          'Calculate current. Enter voltage in volts and resistance in ohms separated by semicolons.',
        ),
        isTrue,
        reason: 'EN instrukce proudu chybí: $ttsLog',
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('Anglická lokalizace vodiče', (tester) async {
      final state = await pumpAppInTest(tester, locale: const Locale('en'));
      state.switchModeForTest(CalculatorMode.electrician);
      await tester.pumpAndSettle();

      await tapButton(tester, 'OHM_R');
      expect(find.text('Resistance calculation'), findsOneWidget);
      ttsLog.clear();
      await tapButton(tester, 'Wire resistance (R = ρ·l/S)');
      expect(
        speechContains('Wire resistance. Enter resistivity'),
        isTrue,
        reason: 'Anglická instrukce vodiče chybí: $ttsLog',
      );

      await calculate(tester, state, '0.0175;100;2.5');
      expect(state.lastNumericForTest, closeTo(0.7, 1e-9));
      expect(state.lastResultForTest, contains('Ω'));
      expect(
        speechContains('wire resistance is'),
        isTrue,
        reason: 'Anglický výsledek vodiče chybí: $ttsLog',
      );
      expect(tester.takeException(), isNull);
    });
  });
}
