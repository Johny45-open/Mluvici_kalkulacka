import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mluvici_kalkulacka/financial_calculations.dart';
import 'package:mluvici_kalkulacka/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final List<String> ttsLog = [];
  bool mockScreenReader = false;

  setUp(() {
    ttsLog.clear();
    mockScreenReader = false;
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
      (MethodCall call) async => mockScreenReader,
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

  Future<dynamic> pumpApp(WidgetTester tester) async {
    tester.view.physicalSize = const Size(412, 860);
    tester.view.devicePixelRatio = 1.0;
    tester.platformDispatcher.localeTestValue = const Locale('cs');
    tester.platformDispatcher.textScaleFactorTestValue = 1.0;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await tester.pumpWidget(
      const ScientificCalculatorApp(locale: Locale('cs')),
    );
    await tester.pumpAndSettle();
    return tester.state(find.byType(CalculatorScreen)) as dynamic;
  }

  testWidgets('přepnutí do finančního režimu, výchozí složené úročení a zachování vstupu', (
    tester,
  ) async {
    final state = await pumpApp(tester);
    state.switchModeForTest(CalculatorMode.financial);
    await tester.pumpAndSettle();

    expect(state.currentModeForTest, CalculatorMode.financial);
    expect(state.selectedFinancialMethodForTest, FinancialMethod.compound);
    expect(find.byKey(const ValueKey('financial_method_selector')), findsOneWidget);
    expect(find.byKey(const ValueKey('financial_input_hint')), findsOneWidget);

    state.setDisplayForTest('10000;15;5;3', 12);
    await tester.pump();

    await tester.tap(find.text('Jednoduché úročení'));
    await tester.pumpAndSettle();

    expect(state.selectedFinancialMethodForTest, FinancialMethod.simple);
    expect(state.displayForTest, '10000;15;5;3');
  });

  testWidgets('přístupnost výběru varianty úročení (focusable a selected)', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final state = await pumpApp(tester);
    state.switchModeForTest(CalculatorMode.financial);
    await tester.pumpAndSettle();

    final simpleFinder = find.text('Jednoduché úročení');
    final compoundFinder = find.text('Složené úročení');
    expect(simpleFinder, findsOneWidget);
    expect(compoundFinder, findsOneWidget);

    final compoundNode = tester.getSemantics(compoundFinder);
    expect(compoundNode.getSemanticsData().hasFlag(SemanticsFlag.isSelected), isTrue);

    handle.dispose();
  });

  testWidgets('výpočet složeného a jednoduchého úročení a hlasové oznámení', (
    tester,
  ) async {
    final state = await pumpApp(tester);
    state.switchModeForTest(CalculatorMode.financial);
    await tester.pumpAndSettle();

    state.setDisplayForTest('10000;15;5;3', 12);
    await tester.pump();
    ttsLog.clear();

    await tester.tap(find.text('='));
    await tester.pumpAndSettle();

    expect(state.lastNumericForTest, closeTo(11329.95515625, 1e-9));
    expect(
      state.currentResultSpeechForTest(),
      contains('Složené úročení. Konečná částka je 11 329,96.'),
    );
    expect(
      ttsLog.any((m) => m.contains('Složené úročení. Konečná částka je 11 329,96.')),
      isTrue,
    );

    // Přepnutí na jednoduché úročení a nový výpočet 11275
    await tester.tap(find.text('Jednoduché úročení'));
    await tester.pumpAndSettle();
    state.setDisplayForTest('10000;15;5;3', 12);
    await tester.pump();
    ttsLog.clear();

    await tester.tap(find.text('='));
    await tester.pumpAndSettle();

    expect(state.lastNumericForTest, closeTo(11275.0, 1e-9));
    expect(
      state.currentResultSpeechForTest(),
      contains('Jednoduché úročení. Konečná částka je 11 275.'),
    );
  });

  testWidgets('při aktivní čtečce obrazovky nevzniká duplicitní TTS oznámení', (
    tester,
  ) async {
    mockScreenReader = true;
    final state = await pumpApp(tester);
    state.switchModeForTest(CalculatorMode.financial);
    await tester.pumpAndSettle();

    state.setDisplayForTest('10000;15;5;3', 12);
    await tester.pump();
    ttsLog.clear();

    await tester.tap(find.text('='));
    await tester.pumpAndSettle();

    expect(ttsLog, isEmpty);
    final liveRegion = find.byKey(
      const ValueKey('global_announcement_live_region'),
    );
    expect(liveRegion, findsOneWidget);
  });

  testWidgets('obnova finančního výpočtu z historie obnoví vstup i variantu', (
    tester,
  ) async {
    final state = await pumpApp(tester);
    state.switchModeForTest(CalculatorMode.financial);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Jednoduché úročení'));
    await tester.pumpAndSettle();
    state.setDisplayForTest('10000;15;5;3', 12);
    await tester.tap(find.text('='));
    await tester.pumpAndSettle();

    expect(state.historyForTest.length, greaterThanOrEqualTo(1));
    final entry = state.historyForTest.first as CalculationHistoryEntry;
    expect(entry.mode, 'financial');
    expect(entry.financialMethod, 'simple');
    expect(entry.originalInput, '10000;15;5;3');

    // Přepneme do základního režimu a změníme metodu
    state.switchModeForTest(CalculatorMode.basic);
    state.setFinancialMethodForTest(FinancialMethod.compound);
    await tester.pumpAndSettle();

    // Otevřeme historii a klepneme na tlačítko obnovení výpočtu
    await tester.tap(find.byIcon(Icons.history));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Obnovit výpočet').first);
    await tester.pumpAndSettle();

    expect(state.currentModeForTest, CalculatorMode.financial);
    expect(state.selectedFinancialMethodForTest, FinancialMethod.simple);
    expect(state.displayForTest, '10000;15;5;3');
  });

  testWidgets('tlačítko nápovědy ve finančním režimu otevře přístupný dialog', (
    tester,
  ) async {
    final state = await pumpApp(tester);
    state.switchModeForTest(CalculatorMode.financial);
    await tester.pumpAndSettle();

    final helpButton = find.byKey(const ValueKey('financial_help_button'));
    expect(helpButton, findsOneWidget);

    await tester.tap(helpButton);
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text('Nápověda k finančnímu režimu'), findsOneWidget);
    expect(find.textContaining('K0;d;u;n'), findsOneWidget);

    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextButton),
      ).last,
    );
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
  });

  testWidgets('zadání výrazu 10000;15;5;3 přes klávesnici a výpočet finančního výsledku', (
    tester,
  ) async {
    final state = await pumpApp(tester);
    state.switchModeForTest(CalculatorMode.financial);
    await tester.pumpAndSettle();

    expect(state.currentModeForTest, CalculatorMode.financial);
    expect(state.selectedFinancialMethodForTest, FinancialMethod.compound);

    // Sémantický popisek středníku jako oddělovače hodnot
    final keypadGrid = find.byKey(const ValueKey('keypad_grid'));
    final sepFinder = find.descendant(of: keypadGrid, matching: find.text(';'));
    expect(sepFinder, findsOneWidget);
    final sem = tester.getSemantics(sepFinder);
    expect(
      sem.getSemanticsData().label,
      contains('Oddělovač hodnot'),
    );

    Future<void> tapKey(String label) async {
      final button = find.descendant(
        of: keypadGrid,
        matching: find.text(label),
      );
      expect(button, findsOneWidget, reason: '$label not on financial keypad');
      await tester.tap(button);
      await tester.pumpAndSettle();
    }

    // Zadání 10000;15;5;3 pomocí tlačítek klávesnice
    for (final label in [
      '1', '0', '0', '0', '0', ';', '1', '5', ';', '5', ';', '3',
    ]) {
      await tapKey(label);
    }
    expect(state.displayForTest, '10000;15;5;3');

    // Výpočet složeného úročení
    await tapKey('=');
    await tester.pumpAndSettle();

    expect(state.lastNumericForTest, closeTo(11329.95515625, 1e-9));
    expect(
      state.currentResultSpeechForTest(),
      contains('Složené úročení. Konečná částka je 11 329,96.'),
    );

    // Přepnutí na jednoduché úročení
    await tester.tap(find.text('Jednoduché úročení'));
    await tester.pumpAndSettle();
    expect(state.selectedFinancialMethodForTest, FinancialMethod.simple);

    // Vymazání a zadání znovu přes klávesnici
    await tapKey('C');
    await tester.pumpAndSettle();
    expect(state.displayForTest, '');

    for (final label in [
      '1', '0', '0', '0', '0', ';', '1', '5', ';', '5', ';', '3',
    ]) {
      await tapKey(label);
    }
    expect(state.displayForTest, '10000;15;5;3');

    // Výpočet jednoduchého úročení
    await tapKey('=');
    await tester.pumpAndSettle();

    expect(state.lastNumericForTest, closeTo(11275.0, 1e-9));
    expect(
      state.currentResultSpeechForTest(),
      contains('Jednoduché úročení. Konečná částka je 11 275.'),
    );
  });
}
