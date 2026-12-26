import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mluvici_kalkulacka/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final List<String> ttsLog = [];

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
    final state = tester.state(find.byType(CalculatorScreen)) as dynamic;
    (state.mainFocusNodeForTest as FocusNode).requestFocus();
    await tester.pumpAndSettle();
    return state;
  }

  Future<void> ctrlShiftF(WidgetTester tester) async {
    await tester.sendKeyDownEvent(LogicalKeyboardKey.control);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyF);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.control);
    await tester.pump();
  }

  Future<void> ctrlSemicolon(WidgetTester tester) async {
    await tester.sendKeyDownEvent(LogicalKeyboardKey.control);
    await tester.sendKeyEvent(LogicalKeyboardKey.semicolon);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.control);
    await tester.pump();
  }

  Future<void> ctrlDigit(WidgetTester tester, LogicalKeyboardKey key) async {
    await tester.sendKeyDownEvent(LogicalKeyboardKey.control);
    await tester.sendKeyEvent(key);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.control);
    await tester.pump();
  }

  group('Ctrl+Shift+F prepinani fokusu', () {
    testWidgets('jiny prvek -> Displej -> Výsledek -> Displej', (
      tester,
    ) async {
      final state = await pumpApp(tester);
      final displayNode = state.a11yProxyFocusNodeForTest as FocusNode;
      final resultNode = state.resultFocusNodeForTest as FocusNode;
      final mainNode = state.mainFocusNodeForTest as FocusNode;

      expect(FocusManager.instance.primaryFocus, mainNode);
      expect(displayNode.hasPrimaryFocus, isFalse);
      expect(resultNode.hasPrimaryFocus, isFalse);

      await ctrlShiftF(tester);
      expect(displayNode.hasPrimaryFocus, isTrue);
      expect(resultNode.hasPrimaryFocus, isFalse);

      await ctrlShiftF(tester);
      expect(resultNode.hasPrimaryFocus, isTrue);
      expect(displayNode.hasPrimaryFocus, isFalse);

      await ctrlShiftF(tester);
      expect(displayNode.hasPrimaryFocus, isTrue);
      expect(resultNode.hasPrimaryFocus, isFalse);
    });

    testWidgets('opakované prepinani zachovava obsah a kurzor', (
      tester,
    ) async {
      final state = await pumpApp(tester);
      final displayNode = state.a11yProxyFocusNodeForTest as FocusNode;
      final resultNode = state.resultFocusNodeForTest as FocusNode;

      state.setDisplayForTest('12+3', 2);
      await tester.pump();
      final beforeDisplay = state.displayForTest as String;
      final beforeCursor = state.cursorForTest as int;
      final beforeResult = state.lastResultForTest as String;

      await ctrlShiftF(tester);
      await ctrlShiftF(tester);
      await ctrlShiftF(tester);

      expect(state.displayForTest as String, beforeDisplay);
      expect(state.cursorForTest as int, beforeCursor);
      expect(state.lastResultForTest as String, beforeResult);
      expect(displayNode.hasPrimaryFocus, isTrue);
      expect(resultNode.hasPrimaryFocus, isFalse);
    });
  });

  group('Ctrl+; vlozeni stredniku', () {
    testWidgets('vedecky režim vloží stredník na pozici kurzoru', (
      tester,
    ) async {
      final state = await pumpApp(tester);
      state.setDisplayForTest('12+3', 2);
      await tester.pump();

      await ctrlSemicolon(tester);

      expect(state.displayForTest as String, '12;+3');
      expect(state.cursorForTest as int, 3);
    });

    testWidgets('statisticky režim vloží stredník', (tester) async {
      final state = await pumpApp(tester);
      await ctrlDigit(tester, LogicalKeyboardKey.digit3);
      await tester.pump();
      state.setDisplayForTest('5;10', 1);
      await tester.pump();

      await ctrlSemicolon(tester);

      expect(state.displayForTest as String, '5;;10');
      expect(state.cursorForTest as int, 2);
    });

    testWidgets('elektrotechnicky režim vloží stredník', (tester) async {
      final state = await pumpApp(tester);
      await ctrlDigit(tester, LogicalKeyboardKey.digit4);
      await tester.pump();
      state.setDisplayForTest('230;2', 3);
      await tester.pump();

      await ctrlSemicolon(tester);

      expect(state.displayForTest as String, '230;;2');
      expect(state.cursorForTest as int, 4);
    });

    testWidgets('stredník na začátku, prostředku a konci výrazu', (
      tester,
    ) async {
      final state = await pumpApp(tester);

      state.setDisplayForTest('', 0);
      await tester.pump();
      await ctrlSemicolon(tester);
      expect(state.displayForTest as String, ';');
      expect(state.cursorForTest as int, 1);

      state.setDisplayForTest('12', 1);
      await tester.pump();
      await ctrlSemicolon(tester);
      expect(state.displayForTest as String, '1;2');
      expect(state.cursorForTest as int, 2);

      state.setDisplayForTest('12', 2);
      await tester.pump();
      await ctrlSemicolon(tester);
      expect(state.displayForTest as String, '12;');
      expect(state.cursorForTest as int, 3);
    });

    testWidgets('neprovede akci v basic režimu', (tester) async {
      final state = await pumpApp(tester);
      await ctrlDigit(tester, LogicalKeyboardKey.digit1);
      await tester.pump();
      state.setDisplayForTest('12', 2);
      await tester.pump();

      await ctrlSemicolon(tester);

      expect(state.displayForTest as String, '12');
    });

    testWidgets('jeden stisk vloží jen jeden stredník', (tester) async {
      final state = await pumpApp(tester);
      state.setDisplayForTest('', 0);
      await tester.pump();

      await ctrlSemicolon(tester);
      await ctrlSemicolon(tester);

      expect(state.displayForTest as String, ';;');
      expect(state.cursorForTest as int, 2);
    });

    testWidgets('Ctrl+8 přepne do finančního režimu a Ctrl+; vloží středník', (
      tester,
    ) async {
      final state = await pumpApp(tester);
      await ctrlDigit(tester, LogicalKeyboardKey.digit8);
      await tester.pump();
      expect(state.currentModeForTest, CalculatorMode.financial);

      state.setDisplayForTest('10000', 5);
      await tester.pump();
      await ctrlSemicolon(tester);

      expect(state.displayForTest as String, '10000;');
      expect(state.cursorForTest as int, 6);
    });
  });
}
