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

  Future<void> calculate(WidgetTester tester, dynamic state, String expr) async {
    state.setDisplayForTest(expr, expr.length);
    await tester.pumpAndSettle();
    ttsLog.clear();
    state.calculateForTest();
    await tester.pumpAndSettle();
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
      const MethodChannel('dev.fluttercommunity.plus/android_intent'),
      (MethodCall call) async => null,
    );
  });

  testWidgets('AC_PWR button exists and calculates P, S, Q with units',
      (WidgetTester tester) async {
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
}
