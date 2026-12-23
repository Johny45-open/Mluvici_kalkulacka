import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mluvici_kalkulacka/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final List<String> ttsLog = [];
  bool mockScreenReaderActive = false;

  setUp(() {
    ttsLog.clear();
    mockScreenReaderActive = false;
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
      (MethodCall call) async {
        if (call.method == 'isTalkBackEnabled' ||
            call.method == 'isScreenReaderEnabled') {
          return mockScreenReaderActive;
        }
        return false;
      },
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
    Map<String, Object>? prefs,
  }) async {
    if (prefs != null) {
      SharedPreferences.setMockInitialValues({
        'modeQuestionAsked': true,
        ...prefs,
      });
    }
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

  Future<void> selectDropdownValue(
    WidgetTester tester,
    Key dropdownKey,
    String itemText,
  ) async {
    await tester.tap(find.byKey(dropdownKey));
    await tester.pumpAndSettle();
    await tester.tap(find.text(itemText).last);
    await tester.pumpAndSettle();
  }

  List<String> collectSemanticsLabels(WidgetTester tester) {
    final labels = <String>[];
    final root = tester.binding.pipelineOwner.semanticsOwner?.rootSemanticsNode;
    if (root == null) return labels;
    void visit(dynamic node) {
      final label = node.label as String?;
      if (label != null && label.isNotEmpty) {
        labels.add(label);
      }
      node.visitChildren((dynamic child) {
        visit(child);
        return true;
      });
    }

    visit(root);
    return labels;
  }

  group('A) Měnový režim – převody, historie a přístupnost', () {
    testWidgets('CZK -> EUR, EUR -> CZK, USD -> EUR a sémantika historie v CZ', (
      tester,
    ) async {
      final state = await pumpApp(tester);
      state.switchModeForTest(CalculatorMode.currency);
      await tester.pumpAndSettle();

      // 100 CZK -> EUR
      state.setDisplayForTest('100', 3);
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('currency_convert_button')));
      await tester.pumpAndSettle();
      final czkToEur = double.parse(
        (state.lastResultForTest as String).replaceAll(',', '.'),
      );
      expect(czkToEur, greaterThan(0));

      // EUR -> CZK
      await selectDropdownValue(
        tester,
        const ValueKey('currency_from_dropdown'),
        'EUR — euro',
      );
      await selectDropdownValue(
        tester,
        const ValueKey('currency_to_dropdown'),
        'CZK — česká koruna',
      );
      state.setDisplayForTest('2', 1);
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('currency_convert_button')));
      await tester.pumpAndSettle();

      // USD -> EUR
      await selectDropdownValue(
        tester,
        const ValueKey('currency_from_dropdown'),
        'USD — americký dolar',
      );
      await selectDropdownValue(
        tester,
        const ValueKey('currency_to_dropdown'),
        'EUR — euro',
      );
      state.setDisplayForTest('10', 2);
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('currency_convert_button')));
      await tester.pumpAndSettle();

      final semantics = tester.ensureSemantics();
      state.showHistoryDialogForTest();
      await tester.pumpAndSettle();

      // Vizuální podoba položky historie zůstává zachována
      expect(find.text('100,0 CZK → EUR'), findsOneWidget);
      expect(find.text('2,0 EUR → CZK'), findsOneWidget);
      expect(find.text('10,0 USD → EUR'), findsOneWidget);

      final labels = collectSemanticsLabels(tester);
      expect(
        labels.any(
          (l) => l.contains('Převod měny: 100 korun na') && l.contains('eura'),
        ),
        isTrue,
        reason: 'Labels: $labels',
      );
      expect(
        labels.any(
          (l) => l.contains('Převod měny: 2 eura na') && l.contains('korun'),
        ),
        isTrue,
        reason: 'Labels: $labels',
      );
      expect(
        labels.any(
          (l) =>
              l.contains('Převod měny: 10 dolarů na') && l.contains('eura'),
        ),
        isTrue,
        reason: 'Labels: $labels',
      );

      // Mazání položky historie oznámí stejný formát přes TTS
      ttsLog.clear();
      await tester.tap(find.byIcon(Icons.delete_outline).first);
      await tester.pumpAndSettle();
      expect(
        ttsLog.any(
          (t) =>
              t.contains('Převod měny: 10 dolarů na') &&
              t.contains('byl smazán'),
        ),
        isTrue,
        reason: 'TTS log: $ttsLog',
      );
      semantics.dispose();
      await tester.pump(const Duration(seconds: 1));
    });

    testWidgets('anglická hlasová podoba historie měn', (tester) async {
      final state = await pumpApp(tester, locale: const Locale('en'));
      state.switchModeForTest(CalculatorMode.currency);
      await tester.pumpAndSettle();

      state.setDisplayForTest('100', 3);
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('currency_convert_button')));
      await tester.pumpAndSettle();

      final semantics = tester.ensureSemantics();
      state.showHistoryDialogForTest();
      await tester.pumpAndSettle();

      final labels = collectSemanticsLabels(tester);
      expect(
        labels.any(
          (l) =>
              l.contains('Currency conversion: 100 korunas to') &&
              l.contains('euros'),
        ),
        isTrue,
        reason: 'Labels: $labels',
      );
      semantics.dispose();
      await tester.pump(const Duration(seconds: 1));
    });

    testWidgets('změna měny hlásí přes jediný kanál announceEvent bez duplicity', (
      tester,
    ) async {
      // 1. Vlastní TTS (čtečka neaktivní): jedno oznámení přes TTS
      final state = await pumpApp(tester);
      state.switchModeForTest(CalculatorMode.currency);
      await tester.pumpAndSettle();
      ttsLog.clear();

      await selectDropdownValue(
        tester,
        const ValueKey('currency_to_dropdown'),
        'USD — americký dolar',
      );
      expect(
        ttsLog.where((t) => t.contains('USD — americký dolar')).length,
        1,
        reason: 'TTS log: $ttsLog',
      );

      // 2. Aktivní čtečka obrazovky: TTS musí mlčet (žádná duplicita)
      mockScreenReaderActive = true;
      await state.refreshAccessibilityStateForTest();
      ttsLog.clear();
      await selectDropdownValue(
        tester,
        const ValueKey('currency_from_dropdown'),
        'EUR — euro',
      );
      expect(ttsLog, isEmpty);
      await tester.pump(const Duration(seconds: 1));
    });
  });

  group('B) Jednotky – W -> kW, m -> km a historie', () {
    testWidgets('W -> kW a m -> km v historii s českým skloňováním i mazáním', (
      tester,
    ) async {
      final state = await pumpApp(tester);
      state.switchModeForTest(CalculatorMode.unitConversion);
      await tester.pumpAndSettle();

      // m -> km (výchozí)
      state.setDisplayForTest('5', 1);
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('unit_convert_button')));
      await tester.pumpAndSettle();

      // W -> kW
      await selectDropdownValue(
        tester,
        const ValueKey('unit_category_dropdown'),
        'Výkon',
      );
      await selectDropdownValue(
        tester,
        const ValueKey('unit_to_dropdown'),
        'kilowatt',
      );
      state.setDisplayForTest('2', 1);
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('unit_convert_button')));
      await tester.pumpAndSettle();
      expect(state.lastResultForTest, '0.002');

      final semantics = tester.ensureSemantics();
      state.showHistoryDialogForTest();
      await tester.pumpAndSettle();

      expect(find.text('2,0 W → kW'), findsOneWidget);
      expect(find.text('5,0 m → km'), findsOneWidget);

      final labels = collectSemanticsLabels(tester);
      expect(
        labels.any(
          (l) => l.contains('Převod jednotek: 2 watty na 0,002 kilowattu.'),
        ),
        isTrue,
        reason: 'Labels: $labels',
      );
      expect(
        labels.any(
          (l) => l.contains('Převod jednotek: 5 metrů na 0,005 kilometru.'),
        ),
        isTrue,
        reason: 'Labels: $labels',
      );

      ttsLog.clear();
      await tester.tap(find.byIcon(Icons.delete_outline).first);
      await tester.pumpAndSettle();
      expect(
        ttsLog.any(
          (t) => t.contains(
            'Záznam Převod jednotek: 2 watty na 0,002 kilowattu byl smazán.',
          ),
        ),
        isTrue,
        reason: 'TTS log: $ttsLog',
      );
      semantics.dispose();
      await tester.pump(const Duration(seconds: 1));
    });

    testWidgets('anglické hlasové názvy jednotek v historii', (tester) async {
      final state = await pumpApp(tester, locale: const Locale('en'));
      state.switchModeForTest(CalculatorMode.unitConversion);
      await tester.pumpAndSettle();

      await selectDropdownValue(
        tester,
        const ValueKey('unit_category_dropdown'),
        'Power',
      );
      await selectDropdownValue(
        tester,
        const ValueKey('unit_to_dropdown'),
        'kilowatt',
      );
      state.setDisplayForTest('2', 1);
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('unit_convert_button')));
      await tester.pumpAndSettle();

      final semantics = tester.ensureSemantics();
      state.showHistoryDialogForTest();
      await tester.pumpAndSettle();

      final labels = collectSemanticsLabels(tester);
      expect(
        labels.any(
          (l) => l.contains('Unit conversion: 2 watts to 0.002 kilowatts.'),
        ),
        isTrue,
        reason: 'Labels: $labels',
      );
      semantics.dispose();
      await tester.pump(const Duration(seconds: 1));
    });
  });

  group('C) Teplota', () {
    testWidgets('0 °C -> 32 °F, -40 °C -> -40 °F, Kelvin a chyba pod 0 K', (
      tester,
    ) async {
      final state = await pumpApp(tester);
      state.switchModeForTest(CalculatorMode.unitConversion);
      await tester.pumpAndSettle();

      await selectDropdownValue(
        tester,
        const ValueKey('unit_category_dropdown'),
        'Teplota',
      );

      // 0 °C -> 32 °F
      state.setDisplayForTest('0', 1);
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('unit_convert_button')));
      await tester.pumpAndSettle();
      expect(state.lastResultForTest, '32');

      // -40 °C -> -40 °F
      state.setDisplayForTest('-40', 3);
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('unit_convert_button')));
      await tester.pumpAndSettle();
      expect(state.lastResultForTest, '-40');

      // 0 °C -> 273.15 K
      await selectDropdownValue(
        tester,
        const ValueKey('unit_to_dropdown'),
        'kelvin',
      );
      state.setDisplayForTest('0', 1);
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('unit_convert_button')));
      await tester.pumpAndSettle();
      expect(state.lastResultForTest, '273.15');

      // Zpětný převod 273.15 K -> 0 °C
      await selectDropdownValue(
        tester,
        const ValueKey('unit_from_dropdown'),
        'kelvin',
      );
      await selectDropdownValue(
        tester,
        const ValueKey('unit_to_dropdown'),
        'stupeň Celsia',
      );
      state.setDisplayForTest('273.15', 6);
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('unit_convert_button')));
      await tester.pumpAndSettle();
      expect(state.lastResultForTest, '0');

      // Pod absolutní nulou (-1 K) -> Chyba převodu
      state.setDisplayForTest('-1', 2);
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('unit_convert_button')));
      await tester.pumpAndSettle();
      expect(find.text('Chyba převodu'), findsOneWidget);

      // Pod absolutní nulou (-274 °C) -> Chyba převodu
      await selectDropdownValue(
        tester,
        const ValueKey('unit_from_dropdown'),
        'stupeň Celsia',
      );
      await selectDropdownValue(
        tester,
        const ValueKey('unit_to_dropdown'),
        'kelvin',
      );
      state.setDisplayForTest('-274', 4);
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('unit_convert_button')));
      await tester.pumpAndSettle();
      expect(find.text('Chyba převodu'), findsWidgets);

      // Ověření historie pro 0 °C -> 32 °F
      final semantics = tester.ensureSemantics();
      state.showHistoryDialogForTest();
      await tester.pumpAndSettle();
      final labels = collectSemanticsLabels(tester);
      expect(
        labels.any(
          (l) => l.contains(
            'Převod jednotek: 0 stupňů Celsia na 32 stupňů Fahrenheita.',
          ),
        ),
        isTrue,
        reason: 'Labels: $labels',
      );
      semantics.dispose();
      await tester.pump(const Duration(seconds: 1));
    });
  });

  group('D) Rychlost', () {
    testWidgets('36 km/h -> 10 m/s, 10 m/s -> 36 km/h, mph a kn', (
      tester,
    ) async {
      final state = await pumpApp(tester);
      state.switchModeForTest(CalculatorMode.unitConversion);
      await tester.pumpAndSettle();

      await selectDropdownValue(
        tester,
        const ValueKey('unit_category_dropdown'),
        'Rychlost',
      );

      // 10 m/s -> 36 km/h (výchozí Z=m/s, Na=km/h)
      state.setDisplayForTest('10', 2);
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('unit_convert_button')));
      await tester.pumpAndSettle();
      expect(state.lastResultForTest, '36');

      // 36 km/h -> 10 m/s
      await selectDropdownValue(
        tester,
        const ValueKey('unit_from_dropdown'),
        'kilometr za hodinu',
      );
      await selectDropdownValue(
        tester,
        const ValueKey('unit_to_dropdown'),
        'metr za sekundu',
      );
      state.setDisplayForTest('36', 2);
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('unit_convert_button')));
      await tester.pumpAndSettle();
      expect(state.lastResultForTest, '10');

      // 1 mph -> m/s (0.44704)
      await selectDropdownValue(
        tester,
        const ValueKey('unit_from_dropdown'),
        'míle za hodinu',
      );
      state.setDisplayForTest('1', 1);
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('unit_convert_button')));
      await tester.pumpAndSettle();
      expect(state.lastResultForTest, '0.44704');

      // 1 kn -> m/s (~0.5144444444)
      await selectDropdownValue(
        tester,
        const ValueKey('unit_from_dropdown'),
        'uzel',
      );
      state.setDisplayForTest('1', 1);
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('unit_convert_button')));
      await tester.pumpAndSettle();
      final knVal = double.parse(
        (state.lastResultForTest as String).replaceAll(',', '.'),
      );
      expect(knVal, closeTo(0.5144444444, 1e-8));

      final semantics = tester.ensureSemantics();
      state.showHistoryDialogForTest();
      await tester.pumpAndSettle();
      final labels = collectSemanticsLabels(tester);
      expect(
        labels.any(
          (l) => l.contains(
            'Převod jednotek: 36 kilometrů za hodinu na 10 metrů za sekundu.',
          ),
        ),
        isTrue,
        reason: 'Labels: $labels',
      );
      semantics.dispose();
      await tester.pump(const Duration(seconds: 1));
    });
  });

  group('E) Staré záznamy historie bez metadat (fallback)', () {
    testWidgets('legacy 100.0 CZK → EUR a 2.0 W → kW mají přirozený hlasový popis', (
      tester,
    ) async {
      final state = await pumpApp(
        tester,
        prefs: {
          'history': <String>[
            '100.0 CZK → EUR|4.073',
            '2.0 W → kW|0.002',
            '10.0 XXX → YYY|5',
          ],
        },
      );

      final semantics = tester.ensureSemantics();
      state.showHistoryDialogForTest();
      await tester.pumpAndSettle();

      // Vizuální podoba beze změny
      expect(find.text('100,0 CZK → EUR'), findsOneWidget);
      expect(find.text('2,0 W → kW'), findsOneWidget);
      expect(find.text('10,0 XXX → YYY'), findsOneWidget);

      final labels = collectSemanticsLabels(tester);
      expect(
        labels.any(
          (l) => l.contains('Převod měny: 100 korun na 4,073 eura.'),
        ),
        isTrue,
        reason: 'Labels: $labels',
      );
      expect(
        labels.any(
          (l) => l.contains('Převod jednotek: 2 watty na 0,002 kilowattu.'),
        ),
        isTrue,
        reason: 'Labels: $labels',
      );
      // Nerozpoznaný záznam zůstává v bezpečném standardním čtení
      expect(
        labels.any((l) => l.contains('Výpočet:') && l.contains('výsledek: 5')),
        isTrue,
        reason: 'Labels: $labels',
      );

      // Mazání legacy záznamu používá stejný formátovač
      ttsLog.clear();
      await tester.tap(find.byIcon(Icons.delete_outline).first);
      await tester.pumpAndSettle();
      expect(
        ttsLog.any(
          (t) => t.contains(
            'Záznam Převod měny: 100 korun na 4,073 eura byl smazán.',
          ),
        ),
        isTrue,
        reason: 'TTS log: $ttsLog',
      );
      semantics.dispose();
      await tester.pump(const Duration(seconds: 1));
    });
  });

  group('F) SemanticsNode strom a obnova konverzí z historie', () {
    testWidgets(
      'CS: SemanticsNode strom neobsahuje kódy měn ani symboly jednotek a tlačítka fungují',
      (tester) async {
        final state = await pumpApp(tester);
        state.addHistoryEntryForTest(
          CalculationHistoryEntry.fromSurd(
            '100.0 CZK → EUR',
            '4.073',
            numericValue: 4.073,
            mode: 'currency',
            conversionFrom: 'CZK',
            conversionTo: 'EUR',
            conversionInputValue: 100.0,
          ),
        );
        state.addHistoryEntryForTest(
          CalculationHistoryEntry.fromSurd(
            '5.0 m → km',
            '0.005',
            numericValue: 0.005,
            mode: 'unitConversion',
            conversionCategory: 'Délka',
            conversionFrom: 'm',
            conversionTo: 'km',
            conversionInputValue: 5.0,
          ),
        );

        final semantics = tester.ensureSemantics();
        state.showHistoryDialogForTest();
        await tester.pumpAndSettle();

        // Vizuální text zůstává zachovaný.
        expect(find.text('100,0 CZK → EUR'), findsOneWidget);
        expect(find.text('5,0 m → km'), findsOneWidget);

        final nodeTexts = <String>[];
        var foundFocusableTappableConversion = false;
        final root =
            tester.binding.pipelineOwner.semanticsOwner?.rootSemanticsNode;
        void visit(dynamic node) {
          final data = node.getSemanticsData();
          final label = data.label as String;
          final tooltip = data.tooltip as String;
          if (label.isNotEmpty) nodeTexts.add(label);
          if (tooltip.isNotEmpty) nodeTexts.add(tooltip);
          if (label.startsWith('Převod měny:') &&
              data.hasFlag(SemanticsFlag.isFocusable) &&
              data.hasAction(SemanticsAction.tap)) {
            foundFocusableTappableConversion = true;
          }
          node.visitChildren((dynamic child) {
            visit(child);
            return true;
          });
        }

        if (root != null) visit(root);
        expect(foundFocusableTappableConversion, isTrue);

        for (final text in nodeTexts) {
          expect(
            text.contains('CZK') ||
                text.contains('EUR') ||
                text.contains('→'),
            isFalse,
            reason: 'Surový konverzní zápis unikl do SemanticsNode: $text',
          );
        }

        expect(
          nodeTexts.any((t) => t == 'Obnovit výpočet'),
          isTrue,
          reason: 'Node texts: $nodeTexts',
        );
        expect(
          nodeTexts.any((t) => t == 'Vložit výsledek'),
          isTrue,
          reason: 'Node texts: $nodeTexts',
        );
        expect(
          nodeTexts.any(
            (t) => t.startsWith('Smazat záznam Převod jednotek:'),
          ),
          isTrue,
          reason: 'Node texts: $nodeTexts',
        );
        expect(
          nodeTexts.any(
            (t) => t.startsWith('Smazat záznam Převod měny:'),
          ),
          isTrue,
          reason: 'Node texts: $nodeTexts',
        );

        // Obnovení jednotkového převodu z historie vloží čisté číslo na displej.
        await tester.tap(find.text('Obnovit výpočet').first);
        await tester.pumpAndSettle();
        expect(state.displayForTest, '5');

        semantics.dispose();
        await tester.pump(const Duration(seconds: 1));
      },
    );

    testWidgets(
      'EN: SemanticsNode strom neobsahuje kódy měn ani symboly jednotek',
      (tester) async {
        final state = await pumpApp(tester, locale: const Locale('en'));
        state.addHistoryEntryForTest(
          CalculationHistoryEntry.fromSurd(
            '100.0 CZK → EUR',
            '4.073',
            numericValue: 4.073,
            mode: 'currency',
            conversionFrom: 'CZK',
            conversionTo: 'EUR',
            conversionInputValue: 100.0,
          ),
        );
        state.addHistoryEntryForTest(
          CalculationHistoryEntry.fromSurd(
            '2.0 W → kW',
            '0.002',
            numericValue: 0.002,
            mode: 'unitConversion',
            conversionCategory: 'Výkon',
            conversionFrom: 'W',
            conversionTo: 'kW',
            conversionInputValue: 2.0,
          ),
        );

        final semantics = tester.ensureSemantics();
        state.showHistoryDialogForTest();
        await tester.pumpAndSettle();

        final nodeTexts = <String>[];
        var foundFocusableTappableConversion = false;
        final root =
            tester.binding.pipelineOwner.semanticsOwner?.rootSemanticsNode;
        void visit(dynamic node) {
          final data = node.getSemanticsData();
          final label = data.label as String;
          final tooltip = data.tooltip as String;
          if (label.isNotEmpty) nodeTexts.add(label);
          if (tooltip.isNotEmpty) nodeTexts.add(tooltip);
          if (label.startsWith('Currency conversion:') &&
              data.hasFlag(SemanticsFlag.isFocusable) &&
              data.hasAction(SemanticsAction.tap)) {
            foundFocusableTappableConversion = true;
          }
          node.visitChildren((dynamic child) {
            visit(child);
            return true;
          });
        }

        if (root != null) visit(root);
        expect(foundFocusableTappableConversion, isTrue);

        for (final text in nodeTexts) {
          expect(
            text.contains('CZK') ||
                text.contains('EUR') ||
                text.contains('→'),
            isFalse,
            reason: 'Raw conversion text leaked to SemanticsNode: $text',
          );
        }
        expect(
          nodeTexts.any(
            (t) => t.contains('Currency conversion: 100 korunas to 4.073 euros.'),
          ),
          isTrue,
        );
        expect(
          nodeTexts.any(
            (t) => t.contains('Unit conversion: 2 watts to 0.002 kilowatts.'),
          ),
          isTrue,
        );
        expect(
          nodeTexts.any((t) => t == 'Restore calculation'),
          isTrue,
        );
        expect(
          nodeTexts.any((t) => t == 'Insert result'),
          isTrue,
        );

        // Obnovení měnového převodu z historie vloží čisté číslo na displej.
        await tester.tap(find.text('Restore calculation').last);
        await tester.pumpAndSettle();
        expect(state.displayForTest, '100');

        semantics.dispose();
        await tester.pump(const Duration(seconds: 1));
      },
    );
  });
}
