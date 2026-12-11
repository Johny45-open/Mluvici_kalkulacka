import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mluvici_kalkulacka/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Regrese jednotného pojmenování dialogů.
///
/// Každý dialog má dva sémantické uzly se jménem trasy: vnější
/// (`showAppDialog` podle `dialogLabel`) a vnitřní
/// (`AlertDialog.semanticLabel` / `SimpleDialog.semanticLabel`).
/// Oba musí nést tutéž hodnotu a žádný z nich nesmí nést frameworkové
/// výchozí „Upozornění“ / „Alert“ / „Dialog“.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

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

  Finder routeNodeWithLabel(String label) {
    return find.byWidgetPredicate(
      (w) =>
          w is Semantics &&
          w.properties.scopesRoute == true &&
          w.properties.namesRoute == true &&
          w.properties.label == label,
    );
  }

  Finder anyDefaultRouteLabel() {
    return find.byWidgetPredicate(
      (w) =>
          w is Semantics &&
          w.properties.namesRoute == true &&
          (w.properties.label == 'Upozornění' ||
              w.properties.label == 'Alert' ||
              w.properties.label == 'Dialog'),
    );
  }

  /// Vnitřní uzel vzniklý přímo v AlertDialog/SimpleDialog.
  Finder innerRouteNode(Widget dialog) {
    return find.descendant(
      of: find.byWidgetPredicate((w) => identical(w, dialog)),
      matching: find.byWidgetPredicate(
        (w) => w is Semantics && w.properties.namesRoute == true,
      ),
    );
  }

  group('Jednotný přístupný název dialogů', () {
    testWidgets('Statistická paměť: název souhlasí s nadpisem, ne s „Info o čísle“', (
      tester,
    ) async {
      final state = await pumpApp(tester);
      var chip = find.widgetWithText(ChoiceChip, 'Statistika');
      if (chip.evaluate().isEmpty) {
        chip = find.widgetWithText(ChoiceChip, 'Statistics');
      }
      await tester.ensureVisible(chip);
      await tester.pumpAndSettle();
      await tester.tap(chip, warnIfMissed: false);
      await tester.pumpAndSettle();

      state.addStatsSetForTest(
        StatisticsSet(
          name: 'Test',
          fieldNames: const ['Hodnota'],
          records: [StatisticsRecord(values: [1.0])],
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('MR'), warnIfMissed: false);
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsOneWidget);
      final dialog = tester.widget<AlertDialog>(find.byType(AlertDialog));
      expect(
        dialog.semanticLabel,
        'Statistická paměť',
        reason:
            'semanticLabel musí odpovídat nadpisu a názvu trasy '
            '(dříve sem byl omylem zkopírován popisek „Info o čísle“)',
      );
      expect(innerRouteNode(dialog), findsOneWidget);
      expect(routeNodeWithLabel('Statistická paměť'), findsWidgets);
      expect(routeNodeWithLabel('Info o čísle'), findsNothing);
      expect(anyDefaultRouteLabel(), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Rychlé nastavení v angličtině: název trasy je lokalizovaný', (
      tester,
    ) async {
      final state = await pumpApp(tester, locale: const Locale('en'));
      // Metoda čeká na zavření dialogu – ve testu se jen spustí.
      state.showQuickSetupDialogForTest();
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsOneWidget);
      final dialog = tester.widget<AlertDialog>(find.byType(AlertDialog));
      expect(dialog.semanticLabel, 'Quick calculator setup');
      expect(find.text('Quick calculator setup'), findsOneWidget);
      expect(routeNodeWithLabel('Quick calculator setup'), findsWidgets);
      // Název trasy nesmí zůstat česky, když je aplikace v angličtině.
      expect(routeNodeWithLabel('Rychlé nastavení'), findsNothing);
      expect(anyDefaultRouteLabel(), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('SimpleDialog „Vytvořit sadu“ má vlastní přístupný název', (
      tester,
    ) async {
      final state = await pumpApp(tester);
      await state.showStatsSetsDialogForTest();
      await tester.pumpAndSettle();

      await tester.tap(find.text('Více'), warnIfMissed: false);
      await tester.pumpAndSettle();

      expect(find.byType(SimpleDialog), findsOneWidget);
      final dialog = tester.widget<SimpleDialog>(find.byType(SimpleDialog));
      expect(dialog.semanticLabel, 'Vytvořit sadu');
      expect(innerRouteNode(dialog), findsOneWidget);
      expect(routeNodeWithLabel('Vytvořit sadu'), findsWidgets);
      // Frameworkové výchozí jméno SimpleDialogu nesmí přetékat do čtečky.
      expect(routeNodeWithLabel('Dialog'), findsNothing);
      expect(anyDefaultRouteLabel(), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Dialog „Výpočet výkonu“ nemá žádný uzel s výchozí rolí', (
      tester,
    ) async {
      final state = await pumpApp(tester);
      state.switchModeForTest(CalculatorMode.electrician);
      await tester.pumpAndSettle();
      await tester.tap(find.text('PWR_P').first);
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsOneWidget);
      final dialog = tester.widget<AlertDialog>(find.byType(AlertDialog));
      expect(dialog.semanticLabel, 'Výpočet výkonu');
      expect(innerRouteNode(dialog), findsOneWidget);
      expect(routeNodeWithLabel('Výpočet výkonu'), findsWidgets);
      expect(anyDefaultRouteLabel(), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });
}
