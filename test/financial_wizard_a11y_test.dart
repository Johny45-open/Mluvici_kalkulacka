import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mluvici_kalkulacka/financial_calculations.dart';
import 'package:mluvici_kalkulacka/financial_wizard_dialog.dart';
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

  Future<dynamic> pumpApp(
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

  Future<void> openWizard(WidgetTester tester) async {
    await tester.tap(find.byKey(const ValueKey('financial_wizard_button')));
    await tester.pumpAndSettle();
  }

  TextField field(WidgetTester tester, String key) =>
      tester.widget<TextField>(find.byKey(ValueKey(key)));

  testWidgets('průvodce nabídne kroky, oznamuje krok a přesune fokus', (
    tester,
  ) async {
    final state = await pumpApp(tester);
    state.switchModeForTest(CalculatorMode.financial);
    await tester.pumpAndSettle();
    ttsLog.clear();

    await openWizard(tester);
    expect(find.byType(FinancialWizardDialog), findsOneWidget);
    expect(find.text('Krok 1 z 5'), findsOneWidget);
    expect(find.text('Metoda úročení'), findsOneWidget);
    expect(
      ttsLog.any(
        (m) =>
            m.contains('Krok 1 z 5') && m.contains('Metoda úročení'),
      ),
      isTrue,
    );

    await tester.tap(find.byKey(const ValueKey('financial_wizard_next')));
    await tester.pumpAndSettle();
    expect(find.text('Krok 2 z 5'), findsOneWidget);
    expect(find.text('Počáteční vklad'), findsOneWidget);
    expect(
      FocusManager.instance.primaryFocus,
      same(field(tester, 'financial_k0_field').focusNode),
    );
    expect(
      ttsLog.any(
        (m) =>
            m.contains('Krok 2 z 5') && m.contains('Počáteční vklad'),
      ),
      isTrue,
    );
  });

  testWidgets('krok 1 začíná fokusem na prvním segmentu, ne na skupině', (
    tester,
  ) async {
    final state = await pumpApp(tester);
    state.switchModeForTest(CalculatorMode.financial);
    await tester.pumpAndSettle();

    await openWizard(tester);
    final primary = FocusManager.instance.primaryFocus;
    expect(primary, isNotNull);
    expect(primary!.hasFocus, isTrue);
    expect(primary.descendants, isEmpty);

    final segmentContext = tester.element(
      find.descendant(
        of: find.byType(FinancialWizardDialog),
        matching: find.byType(SegmentedButton<FinancialMethod>),
      ).first,
    );
    final policy = FocusTraversalGroup.of(segmentContext);
    final scope = FocusScope.of(segmentContext);
    expect(
      primary,
      same(policy.findFirstFocus(scope, ignoreCurrentFocus: true)),
    );
  });

  testWidgets('návrat na první krok obnoví fokus na prvním segmentu', (
    tester,
  ) async {
    final state = await pumpApp(tester);
    state.switchModeForTest(CalculatorMode.financial);
    await tester.pumpAndSettle();

    await openWizard(tester);
    await tester.tap(find.byKey(const ValueKey('financial_wizard_next')));
    await tester.pumpAndSettle();
    expect(find.text('Krok 2 z 5'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('financial_wizard_back')));
    await tester.pumpAndSettle();
    expect(find.text('Krok 1 z 5'), findsOneWidget);

    final primary = FocusManager.instance.primaryFocus;
    expect(primary, isNotNull);
    expect(primary!.hasFocus, isTrue);
    expect(primary.descendants, isEmpty);

    final segmentContext = tester.element(
      find.descendant(
        of: find.byType(FinancialWizardDialog),
        matching: find.byType(SegmentedButton<FinancialMethod>),
      ).first,
    );
    final policy = FocusTraversalGroup.of(segmentContext);
    final scope = FocusScope.of(segmentContext);
    expect(
      primary,
      same(policy.findFirstFocus(scope, ignoreCurrentFocus: true)),
    );
  });

  testWidgets('validace K0 zůstane v dialogu a přesune fokus', (tester) async {
    final state = await pumpApp(tester);
    state.switchModeForTest(CalculatorMode.financial);
    await tester.pumpAndSettle();
    final beforeDisplay = state.displayForTest;

    await openWizard(tester);
    await tester.tap(find.byKey(const ValueKey('financial_wizard_next')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('financial_k0_field')), '-5');
    await tester.tap(find.byKey(const ValueKey('financial_wizard_next')));
    await tester.pumpAndSettle();

    expect(find.byType(FinancialWizardDialog), findsOneWidget);
    expect(find.text('Počáteční vklad nesmí být záporný.'), findsOneWidget);
    expect(
      FocusManager.instance.primaryFocus,
      same(field(tester, 'financial_k0_field').focusNode),
    );
    expect(state.displayForTest, beforeDisplay);
    expect(state.historyForTest, isEmpty);
  });

  testWidgets('přečíslovaný výsledek zůstane v dialogu', (tester) async {
    final state = await pumpApp(tester);
    state.switchModeForTest(CalculatorMode.financial);
    state.setDisplayForTest('1e308;0;100;100', 12);
    await tester.pump();
    ttsLog.clear();

    await openWizard(tester);
    await tester.tap(find.byKey(const ValueKey('financial_wizard_next')));
    await tester.pumpAndSettle();
    for (var i = 0; i < 3; i++) {
      await tester.tap(find.byKey(const ValueKey('financial_wizard_next')));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.byKey(const ValueKey('financial_wizard_calculate')));
    await tester.pumpAndSettle();

    expect(find.byType(FinancialWizardDialog), findsOneWidget);
    expect(
      find.text('Výsledek přesahuje povolený číselný rozsah.'),
      findsOneWidget,
    );
    expect(state.historyForTest, isEmpty);
  });

  testWidgets('úspěšné odeslání použije metodu a spočítá', (tester) async {
    final state = await pumpApp(tester);
    state.switchModeForTest(CalculatorMode.financial);
    await tester.pumpAndSettle();
    await openWizard(tester);

    await tester.tap(
      find.descendant(
        of: find.byType(FinancialWizardDialog),
        matching: find.text('Jednoduché úročení'),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('financial_wizard_next')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('financial_k0_field')),
      '10000',
    );
    await tester.tap(find.byKey(const ValueKey('financial_wizard_next')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('financial_d_field')),
      '15',
    );
    await tester.tap(find.byKey(const ValueKey('financial_wizard_next')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('financial_u_field')),
      '5',
    );
    await tester.tap(find.byKey(const ValueKey('financial_wizard_next')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('financial_n_field')),
      '3',
    );
    await tester.tap(find.byKey(const ValueKey('financial_wizard_calculate')));
    await tester.pumpAndSettle();

    expect(find.byType(FinancialWizardDialog), findsNothing);
    expect(state.selectedFinancialMethodForTest, FinancialMethod.simple);
    expect(state.lastNumericForTest, closeTo(11275, 1e-9));
    final entry = state.historyForTest.first as CalculationHistoryEntry;
    expect(entry.financialMethod, 'simple');
    expect(entry.originalInput, '10000;15;5;3');
  });

  testWidgets('předvyplnění z aktuálního vstupu', (tester) async {
    final state = await pumpApp(tester);
    state.switchModeForTest(CalculatorMode.financial);
    state.setDisplayForTest('10000;15;5;3', 12);
    await tester.pump();

    await openWizard(tester);
    await tester.tap(find.byKey(const ValueKey('financial_wizard_next')));
    await tester.pumpAndSettle();
    expect(field(tester, 'financial_k0_field').controller!.text, '10000');
    await tester.tap(find.byKey(const ValueKey('financial_wizard_next')));
    await tester.pumpAndSettle();
    expect(field(tester, 'financial_d_field').controller!.text, '15');
    await tester.tap(find.byKey(const ValueKey('financial_wizard_next')));
    await tester.pumpAndSettle();
    expect(field(tester, 'financial_u_field').controller!.text, '5');
    await tester.tap(find.byKey(const ValueKey('financial_wizard_next')));
    await tester.pumpAndSettle();
    expect(field(tester, 'financial_n_field').controller!.text, '3');
  });

  testWidgets('neplatný aktuální vstup není předvyplněn', (tester) async {
    final state = await pumpApp(tester);
    state.switchModeForTest(CalculatorMode.financial);
    state.setDisplayForTest('abc;15;5;3', 0);
    await tester.pump();
    ttsLog.clear();

    await openWizard(tester);
    expect(
      ttsLog.any((m) => m.contains('Nejsou k dispozici žádné předvyplněné hodnoty')),
      isTrue,
    );
    await tester.tap(find.byKey(const ValueKey('financial_wizard_next')));
    await tester.pumpAndSettle();
    expect(field(tester, 'financial_k0_field').controller!.text, isEmpty);
  });

  testWidgets('zrušení nezmění výpočet ani historii', (tester) async {
    final state = await pumpApp(tester);
    state.switchModeForTest(CalculatorMode.financial);
    await tester.pumpAndSettle();
    final beforeDisplay = state.displayForTest;
    final beforeHistory = state.historyForTest.length;
    ttsLog.clear();

    await openWizard(tester);
    await tester.tap(find.byKey(const ValueKey('financial_wizard_cancel')));
    await tester.pumpAndSettle();

    expect(find.byType(FinancialWizardDialog), findsNothing);
    expect(state.displayForTest, beforeDisplay);
    expect(state.historyForTest.length, beforeHistory);
    expect(
      ttsLog.any((m) => m.contains('Průvodce zrušen')),
      isTrue,
    );
  });

  testWidgets('velký text otevře průvodce bez ztráty pole', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2.0;
    final state = await pumpApp(tester);
    state.switchModeForTest(CalculatorMode.financial);
    await tester.pumpAndSettle();

    await openWizard(tester);
    expect(find.byType(FinancialWizardDialog), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('financial_wizard_next')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('financial_k0_field')), findsOneWidget);
  });

  testWidgets('předvyplnění z historie při neplatném aktuálním vstupu', (
    tester,
  ) async {
    final state = await pumpApp(tester);
    state.switchModeForTest(CalculatorMode.financial);
    state.setDisplayForTest('abc', 0);
    await tester.pump();
    state.addHistoryEntryForTest(
      CalculationHistoryEntry(
        expression: '20000;10;3;4',
        numericResult: '22000',
        mode: 'financial',
        financialMethod: 'simple',
        originalInput: '20000;10;3;4',
      ),
    );
    await tester.pump();
    ttsLog.clear();

    await openWizard(tester);
    expect(find.byType(FinancialWizardDialog), findsOneWidget);
    expect(find.text('Krok 1 z 5'), findsOneWidget);
    final segmented = tester.widget<SegmentedButton<FinancialMethod>>(
      find.descendant(
        of: find.byType(FinancialWizardDialog),
        matching: find.byType(SegmentedButton<FinancialMethod>),
      ),
    );
    expect(segmented.selected, contains(FinancialMethod.simple));
    expect(
      ttsLog.any((m) => m.contains('Používám hodnoty z posledního úspěšného finančního výpočtu v historii')),
      isTrue,
    );
    await tester.tap(find.byKey(const ValueKey('financial_wizard_next')));
    await tester.pumpAndSettle();
    expect(field(tester, 'financial_k0_field').controller!.text, '20000');
    await tester.tap(find.byKey(const ValueKey('financial_wizard_next')));
    await tester.pumpAndSettle();
    expect(field(tester, 'financial_d_field').controller!.text, '10');
    await tester.tap(find.byKey(const ValueKey('financial_wizard_next')));
    await tester.pumpAndSettle();
    expect(field(tester, 'financial_u_field').controller!.text, '3');
    await tester.tap(find.byKey(const ValueKey('financial_wizard_next')));
    await tester.pumpAndSettle();
    expect(field(tester, 'financial_n_field').controller!.text, '4');
  });

  testWidgets('system zpět zruší průvodce bez změny', (tester) async {
    final state = await pumpApp(tester);
    state.switchModeForTest(CalculatorMode.financial);
    await tester.pumpAndSettle();
    final beforeDisplay = state.displayForTest;
    final beforeHistory = state.historyForTest.length;
    ttsLog.clear();

    await openWizard(tester);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.byType(FinancialWizardDialog), findsNothing);
    expect(state.displayForTest, beforeDisplay);
    expect(state.historyForTest.length, beforeHistory);
    expect(ttsLog.any((m) => m.contains('Průvodce zrušen')), isTrue);
  });

  testWidgets('angličtina zobrazí anglické texty průvodce', (tester) async {
    final state = await pumpApp(tester, locale: const Locale('en'));
    state.switchModeForTest(CalculatorMode.financial);
    await tester.pumpAndSettle();
    ttsLog.clear();

    await openWizard(tester);
    expect(find.text('Step 1 of 5'), findsOneWidget);
    expect(find.text('Interest method'), findsOneWidget);
    expect(find.text('Next'), findsOneWidget);
    expect(
      ttsLog.any(
        (m) => m.contains('Step 1 of 5') && m.contains('Interest method'),
      ),
      isTrue,
    );
  });

  testWidgets('první krok oznamuje i nápovědu', (tester) async {
    final state = await pumpApp(tester);
    state.switchModeForTest(CalculatorMode.financial);
    await tester.pumpAndSettle();
    state.clearForTest();
    await tester.pumpAndSettle();
    ttsLog.clear();

    await openWizard(tester);
    expect(find.text('Krok 1 z 5'), findsOneWidget);
    expect(find.text('Metoda úročení'), findsOneWidget);
    expect(find.text('Vyberte, zda počítat jednoduché nebo složené úročení.'), findsOneWidget);
    expect(
      ttsLog.any(
        (m) =>
            m.contains('Krok 1 z 5') &&
            m.contains('Metoda úročení') &&
            m.contains('Vyberte, zda počítat jednoduché nebo složené úročení.'),
      ),
      isTrue,
    );
  });

  testWidgets('neplatný aktuální vstup a prázdná historie oznamí prázdné vstupy', (
    tester,
  ) async {
    final state = await pumpApp(tester);
    state.switchModeForTest(CalculatorMode.financial);
    state.setDisplayForTest('abc;15;5;3', 0);
    await tester.pump();
    state.clearForTest();
    await tester.pumpAndSettle();
    ttsLog.clear();

    await openWizard(tester);
    expect(find.byType(FinancialWizardDialog), findsOneWidget);
    expect(find.text('Krok 1 z 5'), findsOneWidget);
    expect(
      ttsLog.any((m) => m.contains('Nejsou k dispozici žádné předvyplněné hodnoty')),
      isTrue,
    );
    expect(
      ttsLog.any((m) => m.contains('Předvyplněno z historie')),
      isFalse,
    );
  });

  testWidgets('platný aktuální vstup má přednost před historií', (tester) async {
    final state = await pumpApp(tester);
    state.switchModeForTest(CalculatorMode.financial);
    state.setDisplayForTest('10000;15;5;3', 12);
    await tester.pump();
    state.addHistoryEntryForTest(
      CalculationHistoryEntry(
        expression: '20000;10;3;4',
        numericResult: '22000',
        mode: 'financial',
        financialMethod: 'simple',
        originalInput: '20000;10;3;4',
      ),
    );
    await tester.pumpAndSettle();
    ttsLog.clear();

    await openWizard(tester);
    expect(find.byType(FinancialWizardDialog), findsOneWidget);
    expect(
      ttsLog.any((m) => m.contains('Předvyplněno z aktuálního výpočtu')),
      isTrue,
    );
    expect(
      ttsLog.any((m) => m.contains('Předvyplněno z historie')),
      isFalse,
    );
  });

  testWidgets('prázdné vstupy a historie se při jednom otevření neoznámí současně', (
    tester,
  ) async {
    final state = await pumpApp(tester);
    state.switchModeForTest(CalculatorMode.financial);
    state.setDisplayForTest('abc', 0);
    await tester.pump();
    state.clearForTest();
    await tester.pumpAndSettle();
    ttsLog.clear();

    await openWizard(tester);
    final announcements = <String>[];
    for (final m in ttsLog) {
      if (m.contains('Předvyplněno z historie') ||
          m.contains('Nejsou k dispozici žádné předvyplněné hodnoty')) {
        announcements.add(m);
      }
    }
    expect(announcements.length, 1);
  });
}