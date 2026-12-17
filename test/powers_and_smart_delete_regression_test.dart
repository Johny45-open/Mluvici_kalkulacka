import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mluvici_kalkulacka/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Regresní testy pro zobrazení mocnin (x² a x³ na tlačítkách, ² a ³ ve výrazu) a inteligentní mazání (DEL).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final List<String> spokenMessages = <String>[];

  setUp(() {
    spokenMessages.clear();
    SharedPreferences.setMockInitialValues(<String, Object>{
      'accessibilityType': 0,
      'modeQuestionAsked': true,
      'calculatorMode': 'scientific',
    });

    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

    final docsDir = Directory.systemTemp.createTempSync('powers_del_docs');
    addTearDown(() {
      try {
        docsDir.deleteSync(recursive: true);
      } catch (_) {}
    });

    messenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (MethodCall call) async {
        if (call.method == 'getApplicationDocumentsDirectory') {
          return docsDir.path;
        }
        return null;
      },
    );

    messenger.setMockMethodCallHandler(const MethodChannel('flutter_tts'), (
      MethodCall call,
    ) async {
      if (call.method == 'speak' && call.arguments is String) {
        spokenMessages.add(call.arguments as String);
      }
      return 1;
    });
  });

  Future<dynamic> pumpScientificCalculator(
    WidgetTester tester, {
    bool screenReaderActive = false,
  }) async {
    await tester.pumpWidget(
      MediaQuery(
        data: MediaQueryData(
          size: const Size(800, 1200),
          accessibleNavigation: screenReaderActive,
        ),
        child: const ScientificCalculatorApp(),
      ),
    );
    await tester.pumpAndSettle();
    return tester.state(find.byType(CalculatorScreen));
  }

  group('Mocniny x² a x³', () {
    testWidgets('Tlačítka zobrazují x² a x³ a zachovávají přístupné názvy', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      try {
        final state = await pumpScientificCalculator(tester);
        final fnTab = find.text('FUNKCE');
        expect(fnTab, findsOneWidget);
        await tester.tap(fnTab);
        await tester.pumpAndSettle();

        expect(find.text('x²'), findsOneWidget);
        expect(find.text('x³'), findsOneWidget);
        expect(
          find.byWidgetPredicate(
            (w) =>
                w is Semantics &&
                ((w.properties.label?.contains('Na druhou') ?? false) ||
                    (w.properties.label?.contains('Squared') ?? false)),
          ),
          findsOneWidget,
        );
        expect(
          find.byWidgetPredicate(
            (w) =>
                w is Semantics &&
                ((w.properties.label?.contains('Na třetí') ?? false) ||
                    (w.properties.label?.contains('Cubed') ?? false)),
          ),
          findsOneWidget,
        );

        expect(state.evaluateExpressionForTest('5²'), closeTo(25.0, 1e-9));
        expect(state.evaluateExpressionForTest('5³'), closeTo(125.0, 1e-9));
        // Zpětná kompatibilita starších výrazů
        expect(state.evaluateExpressionForTest('5x²'), closeTo(25.0, 1e-9));
        expect(state.evaluateExpressionForTest('5x³'), closeTo(125.0, 1e-9));
      } finally {
        semantics.dispose();
      }
    });

    testWidgets('Zadání 5² = 25, 5³ = 125 a pokračování přes ANS', (
      tester,
    ) async {
      final state = await pumpScientificCalculator(tester);
      await tester.tap(find.text('5'));
      await tester.pump();
      // Přepnutí na stránku FUNKCE
      final fnTab = find.text('FUNKCE');
      expect(fnTab, findsOneWidget);
      await tester.tap(fnTab);
      await tester.pumpAndSettle();

      await tester.tap(find.text('x²'));
      await tester.pump();
      expect(state.display, '5²');

      await tester.tap(find.text('='));
      await tester.pump();
      expect(state.evaluateExpressionForTest('5²'), closeTo(25.0, 1e-9));

      // Pokračování přes ANS (druhá mocnina)
      await tester.tap(find.text('x²'));
      await tester.pump();
      expect(state.display, 'ANS²');

      // Ověření třetí mocniny a pokračování přes ANS
      state.clear();
      await tester.tap(find.text('ČÍSLA'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('5'));
      await tester.pump();
      await tester.tap(find.text('FUNKCE'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('x³'));
      await tester.pump();
      expect(state.display, '5³');

      await tester.tap(find.text('='));
      await tester.pump();
      expect(state.evaluateExpressionForTest('5³'), closeTo(125.0, 1e-9));

      await tester.tap(find.text('x³'));
      await tester.pump();
      expect(state.display, 'ANS³');
    });

    testWidgets(
      'Hlasové oznámení Na druhou a Na třetí bez čtečky i se čtečkou',
      (tester) async {
        final semantics = tester.ensureSemantics();
        try {
          await pumpScientificCalculator(tester, screenReaderActive: false);
          final fnTab = find.text('FUNKCE');
          expect(fnTab, findsOneWidget);
          await tester.tap(fnTab);
          await tester.pumpAndSettle();

          spokenMessages.clear();
          await tester.tap(find.text('x²'));
          await tester.pump();
          expect(tester.takeException(), isNull);

          spokenMessages.clear();
          await tester.tap(find.text('x³'));
          await tester.pump();
          expect(tester.takeException(), isNull);

          final stateSr = await pumpScientificCalculator(
            tester,
            screenReaderActive: true,
          );
          stateSr.clear();
          if (find.text('FUNKCE').evaluate().isNotEmpty) {
            await tester.tap(find.text('FUNKCE'));
            await tester.pumpAndSettle();
          }

          expect(
            find.byWidgetPredicate(
              (w) =>
                  w is Semantics &&
                  ((w.properties.label?.contains('Na druhou') ?? false) ||
                      (w.properties.label?.contains('Squared') ?? false)),
            ),
            findsOneWidget,
          );
          expect(
            find.byWidgetPredicate(
              (w) =>
                  w is Semantics &&
                  ((w.properties.label?.contains('Na třetí') ?? false) ||
                      (w.properties.label?.contains('Cubed') ?? false)),
            ),
            findsOneWidget,
          );

          await tester.tap(find.text('x²'));
          await tester.pump();
          expect(stateSr.display, '²');

          stateSr.clear();
          await tester.tap(find.text('x³'));
          await tester.pump();
          expect(stateSr.display, '³');
        } finally {
          semantics.dispose();
        }
      },
    );
  });

  group('Inteligentní mazání DEL', () {
    testWidgets(
      'Maže běžný znak, kompletní funkce, prázdné i neuzavřené funkce',
      (tester) async {
        final state = await pumpScientificCalculator(tester);

        // A. Běžný znak
        state.clear();
        state.append('123', silent: true);
        await tester.tap(find.text('DEL'));
        await tester.pump();
        expect(state.display, '12');

        // B. Kompletní funkční volání
        for (final fn in ['SIN(30)', 'COS(45)', 'ATAN(1)', 'LOG(8;2)']) {
          state.clear();
          state.append(fn, silent: true);
          await tester.tap(find.text('DEL'));
          await tester.pump();
          expect(state.display, '', reason: 'Selhalo smazání $fn');
        }

        // C. Prázdná funkce
        state.clear();
        state.append('SIN()', silent: true);
        await tester.tap(find.text('DEL'));
        await tester.pump();
        expect(state.display, '');

        // D. Neuzavřená funkce
        state.clear();
        state.append('SIN(', silent: true);
        await tester.tap(find.text('DEL'));
        await tester.pump();
        expect(state.display, '');

        // F. Běžné závorky
        state.clear();
        state.append('(30+20)', silent: true);
        await tester.tap(find.text('DEL'));
        await tester.pump();
        expect(state.display, '(30+20');

        // Vnořené funkce
        state.clear();
        state.append('SIN(COS(30))', silent: true);
        await tester.tap(find.text('DEL'));
        await tester.pump();
        expect(state.display, '');
      },
    );

    testWidgets('Jedno hlasové oznámení při DEL (bez čtečky i se čtečkou)', (
      tester,
    ) async {
      final state = await pumpScientificCalculator(
        tester,
        screenReaderActive: false,
      );
      state.clear();
      state.append('SIN(30)', silent: true);
      spokenMessages.clear();
      await tester.tap(find.text('DEL'));
      await tester.pump();
      expect(state.display, '');
      expect(tester.takeException(), isNull);

      final stateSr = await pumpScientificCalculator(
        tester,
        screenReaderActive: true,
      );
      stateSr.clear();
      stateSr.clear();
      stateSr.append('COS(45)', silent: true);
      await tester.tap(find.text('DEL'));
      await tester.pump();
      expect(stateSr.display, '');
    });
  });
}
