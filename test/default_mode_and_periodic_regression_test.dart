import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mluvici_kalkulacka/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  void mockChannels() {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

    messenger.setMockMethodCallHandler(
      const MethodChannel('flutter_tts'),
      (MethodCall call) async => null,
    );

    messenger.setMockMethodCallHandler(
      const MethodChannel('com.example.mluvici_kalkulacka/accessibility'),
      (MethodCall call) async {
        if (call.method == 'isTalkBackEnabled' ||
            call.method == 'isScreenReaderEnabled') {
          return false;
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
  }

  Future<dynamic> pumpApp(WidgetTester tester) async {
    tester.platformDispatcher.clearAllTestValues();
    tester.view.physicalSize = const Size(800, 1280);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);

    await tester.pumpWidget(const ScientificCalculatorApp());
    await tester.pumpAndSettle();
    return tester.state(find.byType(CalculatorScreen)) as dynamic;
  }

  group('Default mode in Settings', () {
    testWidgets(
      'Changing default mode in Settings saves to prefs without switching current mode and restores on restart',
      (tester) async {
        SharedPreferences.setMockInitialValues(<String, Object>{
          'modeQuestionAsked': true,
        });
        mockChannels();
        final state = await pumpApp(tester);

        expect(state.currentModeForTest, CalculatorMode.scientific);

        state.showAccessibilityDialogForTest();
        await tester.pumpAndSettle();

        // Rozbalíme sekci obecných nastavení, pokud je sbalená.
        await tester.tap(find.byIcon(Icons.expand_more).first);
        await tester.pumpAndSettle();

        final dropdown = find.byType(DropdownButtonFormField<CalculatorMode>);
        expect(dropdown, findsOneWidget);

        await tester.tap(dropdown);
        await tester.pumpAndSettle();

        await tester.tap(find.text('Basic').last);
        await tester.pumpAndSettle();

        // Aktuální režim se nesmí přepnout okamžitě.
        expect(state.currentModeForTest, CalculatorMode.scientific);

        final prefs = await SharedPreferences.getInstance();
        expect(prefs.getInt('defaultMode'), CalculatorMode.basic.index);

        // Simulace restartu aplikace.
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
        final restartedState = await pumpApp(tester);
        expect(restartedState.currentModeForTest, CalculatorMode.basic);

        await tester.pump(const Duration(seconds: 3));
      },
    );
  });

  group('Periodic notation', () {
    testWidgets(
      'Disabling usePeriodicNotation updates display and speech immediately',
      (tester) async {
        SharedPreferences.setMockInitialValues(<String, Object>{
          'modeQuestionAsked': true,
        });
        mockChannels();
        final state = await pumpApp(tester);

        // Nastavíme výpočet 1/3 při zapnutém periodickém zápisu.
        await tester.tap(find.text('1').first);
        await tester.tap(find.text('/').first);
        await tester.tap(find.text('3').first);
        await tester.tap(find.text('=').first);
        await tester.pumpAndSettle();

        expect(state.currentResultSpeechForTest(), contains('repeating'));
        expect(state.numberToSpeechForTest('0.(3)'), contains('repeating'));

        // Okamžité vypnutí periodického zápisu v editoru aktivního profilu.
        state.startEditingForTest('standard');
        state.updateEditingForTest(
          (AccessibilitySettings s) => s.copyWith(usePeriodicNotation: false),
        );
        await tester.pumpAndSettle();

        expect(
          state.currentResultSpeechForTest(),
          isNot(contains('repeating')),
        );
        expect(
          state.numberToSpeechForTest('0.(3)'),
          isNot(contains('repeating')),
        );

        // Zrušení úprav v editoru vrátí původní periodický zápis i řeč.
        state.discardEditingForTest();
        await tester.pumpAndSettle();

        expect(state.currentResultSpeechForTest(), contains('repeating'));

        await tester.pump(const Duration(seconds: 3));
      },
    );
  });
}
