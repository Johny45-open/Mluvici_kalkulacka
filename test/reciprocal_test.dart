import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mluvici_kalkulacka/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final List<String> spokenMessages = [];

  void mockChannels() {
    spokenMessages.clear();
    final m = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    m.setMockMethodCallHandler(
      const MethodChannel('flutter_tts'),
      (c) async {
        if (c.method == 'speak' && c.arguments is String) {
          spokenMessages.add(c.arguments as String);
        }
        return 1;
      },
    );
    m.setMockMethodCallHandler(
      const MethodChannel('com.example.mluvici_kalkulacka/accessibility'),
      (c) async => false,
    );
    m.setMockMethodCallHandler(
      const MethodChannel('dev.fluttercommunity.plus/package_info'),
      (c) async => <String, Object>{
        'appName': 'mluvici_kalkulacka',
        'packageName': 'com.example.mluvici_kalkulacka',
        'version': '6.2.0',
        'buildNumber': '1',
      },
    );
  }

  Future<dynamic> pumpApp(WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    mockChannels();
    tester.view.physicalSize = const Size(412, 860);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const ScientificCalculatorApp());
    await tester.pumpAndSettle();
    final state = tester.state(find.byType(CalculatorScreen)) as dynamic;
    state.switchModeForTest(CalculatorMode.scientific);
    await tester.pumpAndSettle();
    return state;
  }

  Future<void> press(WidgetTester tester, dynamic state, String label) async {
    await state.handleButtonPressedForTest(label);
    await tester.pumpAndSettle();
  }

  group('Funkce prevracena hodnota (1/x)', () {
    testWidgets('1. Opakovane prevraceni 5 -> 0,2 -> 5 -> 0,2', (tester) async {
      final state = await pumpApp(tester);
      await press(tester, state, '5');
      await press(tester, state, '1/x');
      expect(state.lastResultForTest, '0.2');

      await press(tester, state, '1/x');
      expect(state.lastResultForTest, '5');

      await press(tester, state, '1/x');
      expect(state.lastResultForTest, '0.2');
    });

    testWidgets('2. Opakovane prevraceni zlomku 2/3 -> 3/2 -> 2/3', (tester) async {
      final state = await pumpApp(tester);
      await press(tester, state, '2');
      await press(tester, state, '/');
      await press(tester, state, '3');
      await press(tester, state, '1/x');
      expect(state.fractionStringForTest, '3/2');

      await press(tester, state, '1/x');
      expect(state.fractionStringForTest, '2/3');
    });

    testWidgets('3. Prevraceni vyrazu 2+3 bez rovnase -> 0,2', (tester) async {
      final state = await pumpApp(tester);
      await press(tester, state, '2');
      await press(tester, state, '+');
      await press(tester, state, '3');
      await press(tester, state, '1/x');
      expect(state.lastResultForTest, '0.2');
    });

    testWidgets('4. Prevraceni jiz potvrdeneho vysledku', (tester) async {
      final state = await pumpApp(tester);
      await press(tester, state, '4');
      await press(tester, state, '=');
      expect(state.lastResultForTest, '4');

      await press(tester, state, '1/x');
      expect(state.lastResultForTest, '0.25');
    });

    testWidgets('5. Prevraceni nuly vyvola chybu deleni nulou', (tester) async {
      final state = await pumpApp(tester);
      await press(tester, state, '0');
      await press(tester, state, '1/x');
      expect(state.lastResultForTest, 'Error');
    });

    testWidgets('6. Prazdny displej bez predchoziho vysledku neznamená nulu', (tester) async {
      final state = await pumpApp(tester);
      spokenMessages.clear();
      await press(tester, state, '1/x');
      expect(state.display, isEmpty);
      expect(spokenMessages, isNotEmpty);
    });

    testWidgets('7. Neuplny vyraz (napr. 2+) nepouzije zastaraly prubezny vysledek', (tester) async {
      final state = await pumpApp(tester);
      await press(tester, state, '2');
      await press(tester, state, '+');
      await press(tester, state, '1/x');
      expect(state.lastResultForTest, 'Error');
    });

    testWidgets('8. Zachovani presnych racionalnich metadat', (tester) async {
      final state = await pumpApp(tester);
      await press(tester, state, '3');
      await press(tester, state, '1/x');
      expect(state.fractionStringForTest, '1/3');
      expect(state.fractionEligibleForTest, isTrue);
    });

    testWidgets('9. Invalidace zastaralych metadat u iracionalniho vysledku', (tester) async {
      final state = await pumpApp(tester);
      await press(tester, state, '2');
      await press(tester, state, '1/x');
      expect(state.fractionStringForTest, '1/2');

      await press(tester, state, '√');
      await press(tester, state, '2');
      await press(tester, state, '=');
      await press(tester, state, '1/x');
      expect(state.lastExactForTest, isNull);
    });

    testWidgets('10. Spravna historie a ANS', (tester) async {
      final state = await pumpApp(tester);
      await press(tester, state, '5');
      await press(tester, state, '1/x');
      expect(state.lastResultForTest, '0.2');

      // Overeni ANS: ANS * 5 = 1
      await press(tester, state, 'ANS');
      await press(tester, state, '*');
      await press(tester, state, '5');
      await press(tester, state, '=');
      expect(state.lastResultForTest, '1');
    });

    testWidgets('11. Spravna oznameni vysledku', (tester) async {
      final state = await pumpApp(tester);
      await press(tester, state, '5');
      spokenMessages.clear();
      await press(tester, state, '1/x');
      expect(spokenMessages, isNotEmpty);
    });
  });
}
