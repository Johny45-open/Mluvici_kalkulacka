import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mluvici_kalkulacka/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Regresní testy pro hlasovou interpretaci jednotek v Historii výpočtů
/// (elektrotechnický režim).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<dynamic> pumpAppInTest(
    WidgetTester tester, {
    Locale locale = const Locale('cs'),
  }) async {
    tester.view.physicalSize = const Size(600, 3000);
    tester.view.devicePixelRatio = 1.0;
    tester.platformDispatcher.localeTestValue = locale;
    tester.platformDispatcher.textScaleFactorTestValue = 1.0;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await tester.pumpWidget(ScientificCalculatorApp(locale: locale));
    await tester.pumpAndSettle();
    return tester.state(find.byType(CalculatorScreen)) as dynamic;
  }

  List<String> collectHistoryItemLabels(WidgetTester tester) {
    final labels = <String>[];
    for (final widget in tester.widgetList<Semantics>(find.byType(Semantics))) {
      final label = widget.properties.label;
      if (label != null &&
          (label.startsWith('Výpočet:') ||
              label.startsWith('Calculation:') ||
              label.startsWith('Neúspěšný pokus:') ||
              label.startsWith('Failed attempt:'))) {
        labels.add(label);
      }
    }
    return labels;
  }

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'modeQuestionAsked': true,
    });
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      const MethodChannel('flutter_tts'),
      (MethodCall call) async => 1,
    );
    messenger.setMockMethodCallHandler(
      const MethodChannel('com.example.mluvici_kalkulacka/accessibility'),
      (MethodCall call) async => false,
    );
    messenger.setMockMethodCallHandler(
      const MethodChannel('dev.fluttercommunity.plus/android_intent'),
      (MethodCall call) async => null,
    );
  });

  testWidgets('CS: všechny elektrotechnické jednotky a zachovaný vizuál', (
    tester,
  ) async {
    final state = await pumpAppInTest(tester, locale: const Locale('cs'));
    final entries = <CalculationHistoryEntry>[
      CalculationHistoryEntry.fromSurd(
        'OHM_V(12;2)',
        '24 V',
        numericValue: 24,
        mode: 'electrician',
        electricianOperation: 'OHM_V',
      ),
      CalculationHistoryEntry.fromSurd(
        'OHM_I(10;5)',
        '2 A',
        numericValue: 2,
        mode: 'electrician',
        electricianOperation: 'OHM_I',
      ),
      CalculationHistoryEntry.fromSurd(
        'OHM_R(12;12)',
        '1 \u03A9',
        numericValue: 1,
        mode: 'electrician',
        electricianOperation: 'OHM_R',
      ),
      CalculationHistoryEntry.fromSurd(
        'WIRE_R(0.0175;100;0.35)',
        '5 \u03A9',
        numericValue: 5,
        mode: 'electrician',
        electricianOperation: 'WIRE_R',
      ),
      CalculationHistoryEntry.fromSurd(
        'PWR_P(12;4)',
        '48 W',
        numericValue: 48,
        mode: 'electrician',
        electricianOperation: 'PWR_P',
      ),
      CalculationHistoryEntry.fromSurd(
        'AC_P(230;2;0)',
        '460 W',
        numericValue: 460,
        mode: 'electrician',
        electricianOperation: 'AC_P',
        electricianVariant: 'active',
      ),
      CalculationHistoryEntry.fromSurd(
        'AC_S(230;2)',
        '460 VA',
        numericValue: 460,
        mode: 'electrician',
        electricianOperation: 'AC_S',
        electricianVariant: 'apparent',
      ),
      CalculationHistoryEntry.fromSurd(
        'AC_Q(230;2;30)',
        '230 var',
        numericValue: 230,
        mode: 'electrician',
        electricianOperation: 'AC_Q',
        electricianVariant: 'reactive',
      ),
      CalculationHistoryEntry.fromSurd(
        'REACT_XC(50;0.001)',
        '3.18 \u03A9',
        numericValue: 3.18,
        mode: 'electrician',
        electricianOperation: 'REACT_XC',
      ),
      CalculationHistoryEntry.fromSurd(
        'REACT_XL(50;0.01)',
        '3.14 \u03A9',
        numericValue: 3.14,
        mode: 'electrician',
        electricianOperation: 'REACT_XL',
      ),
    ];

    for (final e in entries.reversed) {
      state.addHistoryEntryForTest(e);
    }

    state.showHistoryDialogForTest();
    await tester.pumpAndSettle();

    // Vizuální zobrazení zůstává nezměněno.
    expect(find.text('24 V'), findsOneWidget);
    expect(find.text('2 A'), findsOneWidget);
    expect(find.text('1 \u03A9'), findsOneWidget);
    expect(find.text('5 \u03A9'), findsOneWidget);
    expect(find.text('48 W'), findsOneWidget);
    expect(find.text('460 W'), findsOneWidget);
    expect(find.text('460 VA'), findsOneWidget);
    expect(find.text('230 var'), findsOneWidget);

    final labels = collectHistoryItemLabels(tester);
    expect(labels, hasLength(entries.length));
    expect(labels[0], contains('výsledek: 24 voltů.'));
    expect(labels[1], contains('výsledek: 2 ampéry.'));
    expect(labels[2], contains('výsledek: 1 ohm.'));
    expect(labels[3], contains('výsledek: 5 ohmů.'));
    expect(labels[4], contains('výsledek: 48 wattů.'));
    expect(labels[5], contains('výsledek: 460 wattů.'));
    expect(labels[6], contains('výsledek: 460 voltampérů.'));
    expect(labels[7], contains('výsledek: 230 varů.'));
    expect(labels[8], contains('výsledek: 3,18 ohmů.'));
    expect(labels[9], contains('výsledek: 3,14 ohmů.'));
    expect(tester.takeException(), isNull);
  });

  testWidgets('CS: všechny podporované násobkové předpony', (tester) async {
    final state = await pumpAppInTest(tester, locale: const Locale('cs'));
    final prefixCases = <(double, String, String, String)>[
      (2e-3, '2 miliA', 'OHM_I', '2 miliampéry'),
      (4e-6, '4 mikroA', 'OHM_I', '4 mikroampéry'),
      (5e-9, '5 nanoA', 'OHM_I', '5 nanoampérů'),
      (1e-12, '1 pikoA', 'OHM_I', '1 pikoampér'),
      (1.5e3, '1.5 kiloW', 'PWR_P', '1,5 kilowattů'),
      (2e6, '2 mega\u03A9', 'OHM_R', '2 megaohmy'),
      (3e9, '3 giga\u03A9', 'REACT_XL', '3 gigaohmy'),
    ];

    for (final (numVal, display, op, _) in prefixCases.reversed) {
      state.addHistoryEntryForTest(
        CalculationHistoryEntry.fromSurd(
          '$op(1;1)',
          display,
          numericValue: numVal,
          mode: 'electrician',
          electricianOperation: op,
        ),
      );
    }

    state.showHistoryDialogForTest();
    await tester.pumpAndSettle();

    final labels = collectHistoryItemLabels(tester);
    expect(labels, hasLength(prefixCases.length));
    for (var i = 0; i < prefixCases.length; i++) {
      expect(labels[i], contains('výsledek: ${prefixCases[i].$4}.'));
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'CS: historie AC výkonů je nezávislá na aktuálně vybrané variantě v UI',
    (tester) async {
      final state = await pumpAppInTest(tester, locale: const Locale('cs'));
      state.switchModeForTest(CalculatorMode.electrician);
      await tester.pumpAndSettle();

      // V UI vybereme jalový výkon (var), aby byl globální stav nastaven na reactive.
      await tester.tap(find.text('AC_PWR'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Jalový výkon Q'));
      await tester.pumpAndSettle();
      expect(state.electricianAcPowerVariantForTest, 'reactive');

      // Do historie vložíme všechny tři varianty AC výkonu.
      state.addHistoryEntryForTest(
        CalculationHistoryEntry.fromSurd(
          'AC_S(230;2)',
          '460 VA',
          numericValue: 460,
          mode: 'electrician',
          electricianOperation: 'AC_S',
          electricianVariant: 'apparent',
        ),
      );
      state.addHistoryEntryForTest(
        CalculationHistoryEntry.fromSurd(
          'AC_P(230;2;0)',
          '460 W',
          numericValue: 460,
          mode: 'electrician',
          electricianOperation: 'AC_P',
          electricianVariant: 'active',
        ),
      );
      state.addHistoryEntryForTest(
        CalculationHistoryEntry.fromSurd(
          'AC_Q(230;2;30)',
          '230 var',
          numericValue: 230,
          mode: 'electrician',
          electricianOperation: 'AC_Q',
          electricianVariant: 'reactive',
        ),
      );

      state.showHistoryDialogForTest();
      await tester.pumpAndSettle();

      final labels = collectHistoryItemLabels(tester);
      expect(labels, hasLength(3));
      expect(labels[0], contains('výsledek: 230 varů.'));
      expect(labels[1], contains('výsledek: 460 wattů.'));
      expect(labels[2], contains('výsledek: 460 voltampérů.'));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('EN: lokalizace jednotek a předpon v historii', (tester) async {
    final state = await pumpAppInTest(tester, locale: const Locale('en'));
    final enCases = <(String, String, double, String, String?, String)>[
      ('OHM_V(1;1)', '1 V', 1, 'OHM_V', null, '1 volt'),
      ('OHM_I(10;5)', '2 A', 2, 'OHM_I', null, '2 amperes'),
      ('OHM_R(1500;1)', '1.5 kilo\u03A9', 1500, 'OHM_R', null, '1.5 kiloohms'),
      ('PWR_P(1;0.002)', '2 miliW', 0.002, 'PWR_P', null, '2 milliwatts'),
      ('AC_S(230;2)', '460 VA', 460, 'AC_S', 'apparent', '460 volt-amperes'),
      ('AC_Q(230;2;30)', '230 var', 230, 'AC_Q', 'reactive', '230 vars'),
    ];

    for (final (exp, res, val, op, variant, _) in enCases.reversed) {
      state.addHistoryEntryForTest(
        CalculationHistoryEntry.fromSurd(
          exp,
          res,
          numericValue: val,
          mode: 'electrician',
          electricianOperation: op,
          electricianVariant: variant,
        ),
      );
    }

    state.showHistoryDialogForTest();
    await tester.pumpAndSettle();

    final labels = collectHistoryItemLabels(tester);
    expect(labels, hasLength(enCases.length));
    for (var i = 0; i < enCases.length; i++) {
      expect(labels[i], contains('result: ${enCases[i].$6}.'));
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'CS: zpětná kompatibilita starších záznamů, neúspěšné pokusy a běžná matematika',
    (tester) async {
      final state = await pumpAppInTest(tester, locale: const Locale('cs'));

      // Starší legacy záznamy bez resultDouble, electricianOperation a electricianVariant.
      final legacyVoltage = CalculationHistoryEntry.fromStorageString(
        'OHM_V(12;2)|24 V',
      );
      final legacyWire = CalculationHistoryEntry.fromStorageString(
        'WIRE_R(0.0175;100;2.5)|700 mili\u03A9',
      );
      final legacyAcApparent = CalculationHistoryEntry.fromStorageString(
        'AC_PWR(230;2)|460 VA',
      );
      final legacyAcReactive = CalculationHistoryEntry.fromStorageString(
        'AC_PWR(230;2;30)|230 var',
      );
      final failedEntry = CalculationHistoryEntry.fromSurd(
        'OHM_R(12;0)',
        '',
        mode: 'electrician',
        electricianOperation: 'OHM_R',
        success: false,
        errorMessage: 'Nelze dělit nulou',
      );
      final mathEntry = CalculationHistoryEntry(
        expression: '2+3',
        numericResult: '5',
      );
      final rationalEntry = CalculationHistoryEntry(
        expression: '1/2',
        numericResult: '0.5',
        rationalNum: '1',
        rationalDen: '2',
        resultDouble: 0.5,
      );

      for (final e in [
        legacyVoltage,
        legacyWire,
        legacyAcApparent,
        legacyAcReactive,
        failedEntry,
        mathEntry,
        rationalEntry,
      ].reversed) {
        state.addHistoryEntryForTest(e);
      }

      state.showHistoryDialogForTest();
      await tester.pumpAndSettle();

      expect(find.text('24 V'), findsOneWidget);
      expect(find.text('700 mili\u03A9'), findsOneWidget);
      expect(find.text('460 VA'), findsOneWidget);
      expect(find.text('230 var'), findsOneWidget);

      final labels = collectHistoryItemLabels(tester);
      expect(labels, hasLength(7));
      expect(labels[0], contains('výsledek: 24 voltů.'));
      expect(labels[1], contains('výsledek: 700 miliohmů.'));
      expect(labels[2], contains('výsledek: 460 voltampérů.'));
      expect(labels[3], contains('výsledek: 230 varů.'));
      expect(labels[4], 'Neúspěšný pokus: Nelze dělit nulou');
      expect(labels[5], contains('výsledek: 5.'));
      expect(labels[6], contains('výsledek: 1 lomeno 2.'));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'CS: SemanticsNode strom neobsahuje interní identifikátory a tlačítka zůstávají přístupná',
    (tester) async {
      final state = await pumpAppInTest(tester, locale: const Locale('cs'));
      final entries = <CalculationHistoryEntry>[
        CalculationHistoryEntry.fromSurd(
          'OHM_V(12;2)',
          '24 V',
          numericValue: 24,
          mode: 'electrician',
          electricianOperation: 'OHM_V',
        ),
        CalculationHistoryEntry.fromSurd(
          'OHM_I(10;5)',
          '2 A',
          numericValue: 2,
          mode: 'electrician',
          electricianOperation: 'OHM_I',
        ),
        CalculationHistoryEntry.fromSurd(
          'OHM_R(12;12)',
          '1 \u03A9',
          numericValue: 1,
          mode: 'electrician',
          electricianOperation: 'OHM_R',
        ),
        CalculationHistoryEntry.fromSurd(
          'WIRE_R(0.0175;100;0.35)',
          '5 \u03A9',
          numericValue: 5,
          mode: 'electrician',
          electricianOperation: 'WIRE_R',
        ),
        CalculationHistoryEntry.fromSurd(
          'AC_P(230;2;0)',
          '460 W',
          numericValue: 460,
          mode: 'electrician',
          electricianOperation: 'AC_P',
          electricianVariant: 'active',
        ),
        CalculationHistoryEntry.fromSurd(
          'AC_S(230;2)',
          '460 VA',
          numericValue: 460,
          mode: 'electrician',
          electricianOperation: 'AC_S',
          electricianVariant: 'apparent',
        ),
        CalculationHistoryEntry.fromSurd(
          'AC_Q(230;2;30)',
          '230 var',
          numericValue: 230,
          mode: 'electrician',
          electricianOperation: 'AC_Q',
          electricianVariant: 'reactive',
        ),
        CalculationHistoryEntry.fromSurd(
          'REACT_XC(50;0.001)',
          '3.18 \u03A9',
          numericValue: 3.18,
          mode: 'electrician',
          electricianOperation: 'REACT_XC',
        ),
        CalculationHistoryEntry.fromSurd(
          'REACT_XL(50;0.01)',
          '3.14 \u03A9',
          numericValue: 3.14,
          mode: 'electrician',
          electricianOperation: 'REACT_XL',
        ),
        CalculationHistoryEntry.fromSurd(
          'OHM_R(12;0)',
          '',
          mode: 'electrician',
          electricianOperation: 'OHM_R',
          success: false,
          errorMessage: 'Nelze dělit nulou',
        ),
      ];

      for (final e in entries.reversed) {
        state.addHistoryEntryForTest(e);
      }

      final semantics = tester.ensureSemantics();
      state.showHistoryDialogForTest();
      await tester.pumpAndSettle();

      // Vizuální text zůstává zachovaný.
      expect(find.text('OHM_V(12;2)'), findsOneWidget);
      expect(find.text('24 V'), findsOneWidget);
      expect(find.text('2 A'), findsOneWidget);

      final nodeTexts = <String>[];
      var foundFocusableTappableExample = false;
      final root =
          tester.binding.pipelineOwner.semanticsOwner?.rootSemanticsNode;
      void visit(dynamic node) {
        final data = node.getSemanticsData();
        final label = data.label as String;
        final tooltip = data.tooltip as String;
        if (label.isNotEmpty) nodeTexts.add(label);
        if (tooltip.isNotEmpty) nodeTexts.add(tooltip);
        if (label.startsWith('Výpočet: napětí,') &&
            data.hasFlag(SemanticsFlag.isFocusable) &&
            data.hasAction(SemanticsAction.tap)) {
          foundFocusableTappableExample = true;
        }
        node.visitChildren((dynamic child) {
          visit(child);
          return true;
        });
      }

      if (root != null) visit(root);
      expect(foundFocusableTappableExample, isTrue);

      const forbiddenTokens = <String>[
        'OHM_V',
        'OHM_I',
        'OHM_R',
        'WIRE_R',
        'AC_P',
        'AC_S',
        'AC_Q',
        'REACT_XC',
        'REACT_XL',
      ];
      for (final text in nodeTexts) {
        for (final token in forbiddenTokens) {
          expect(
            text.contains(token),
            isFalse,
            reason: 'Interní identifikátor "$token" unikl do SemanticsNode: $text',
          );
        }
      }
      expect(nodeTexts.any((t) => t == '24 V' || t == '2 A'), isFalse);

      // Ovládací tlačítka jsou samostatně přístupná v SemanticsNode stromu.
      expect(nodeTexts.any((t) => t == 'Obnovit výpočet'), isTrue);
      expect(nodeTexts.any((t) => t == 'Vložit výsledek'), isTrue);
      expect(nodeTexts.any((t) => t == 'Opravit zadání'), isTrue);
      expect(
        nodeTexts.any((t) => t == 'Smazat záznam napětí'),
        isTrue,
        reason: 'Node texts: $nodeTexts',
      );
      expect(
        nodeTexts.any((t) => t == 'Smazat záznam odpor vodiče'),
        isTrue,
        reason: 'Node texts: $nodeTexts',
      );
      semantics.dispose();
    },
  );
}
