import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mluvici_kalkulacka/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Regresní testy pro mazání jedné paměťové proměnné.
///
/// Pokrývá: všechny 26 proměnných (A–Z), uloženou nulu, racionální hodnoty,
/// prázdnou paměť, restart (persistence), hlasová oznámení (cs/en).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const allVars = [
    'A', 'B', 'C', 'D', 'E', 'F', 'G', 'H', 'I', 'J', 'K', 'L', 'M',
    'N', 'O', 'P', 'Q', 'R', 'S', 'T', 'U', 'V', 'W', 'X', 'Y', 'Z',
  ];
  final List<String> ttsLog = [];

  setUp(() {
    ttsLog.clear();
    SharedPreferences.setMockInitialValues(<String, Object>{
      'accessibilityType': 0,
      'modeQuestionAsked': true,
    });

    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

    final docsDir = Directory.systemTemp.createTempSync('memdel_single_docs');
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

  Future<dynamic> pumpApp(
    WidgetTester tester, {
    Locale locale = const Locale('cs'),
  }) async {
    tester.platformDispatcher.clearAllTestValues();
    tester.view.physicalSize = const Size(412, 860);
    tester.view.devicePixelRatio = 1.0;
    tester.platformDispatcher.localeTestValue = locale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await tester.pumpWidget(ScientificCalculatorApp(locale: locale));
    await tester.pumpAndSettle();
    return tester.state(find.byType(CalculatorScreen)) as dynamic;
  }

  Future<void> setReaderMode(
    WidgetTester tester,
    dynamic state,
    ScreenReaderMode mode,
  ) async {
    await state.updateGlobalSettingsForTest(
      (GlobalSettings s) => s.copyWith(screenReaderMode: mode),
    );
    await tester.pumpAndSettle();
  }

  group('Všechny 26 proměnné (A–Z)', () {
    testWidgets('Každá proměnná lze uložit a vyvolat', (tester) async {
      final state = await pumpApp(tester);
      for (final v in allVars) {
        state.setDisplayForTest('42', 2);
        await tester.pump();
        final ok = state.storeCurrentValueToMemory(v) as bool;
        expect(ok, isTrue, reason: 'uložení do $v selhalo');
        expect(state.memoryForTest[v], 42.0, reason: 'proměnná $v');
        expect((state.occupiedMemoryForTest as Set).contains(v), isTrue,
            reason: '$v je obsazené');
      }
    });
  });

  group('Mazání jedné proměnné', () {
    testWidgets('Smazání jedné proměnné zachová ostatní', (tester) async {
      final state = await pumpApp(tester);
      state.setMemoryForTest('A', 10.0);
      state.setMemoryForTest('C', 30.0);
      state.setMemoryForTest('M', 50.0);
      state.setMemoryForTest('G', 77.0);
      state.setMemoryForTest('Z', 99.0);
      await tester.pump();

      final result = state.clearSingleMemoryVariableForTest('C') as bool;
      expect(result, isTrue);

      expect(state.memoryForTest['A'], 10.0);
      expect(state.memoryForTest['C'], 0.0);
      expect((state.occupiedMemoryForTest as Set).contains('C'), isFalse);
      expect(state.memoryForTest['M'], 50.0);
      expect(state.memoryForTest['G'], 77.0);
      expect(state.memoryForTest['Z'], 99.0);
      expect((state.occupiedMemoryForTest as Set).contains('A'), isTrue);
      expect((state.occupiedMemoryForTest as Set).contains('M'), isTrue);
      expect((state.occupiedMemoryForTest as Set).contains('G'), isTrue);
      expect((state.occupiedMemoryForTest as Set).contains('Z'), isTrue);
    });

    testWidgets('Smazání neexistující proměnné vrací false', (tester) async {
      final state = await pumpApp(tester);
      state.clearMemoryStateForTest();
      await tester.pump();

      final result = state.clearSingleMemoryVariableForTest('Q') as bool;
      expect(result, isFalse);
      expect((state.occupiedMemoryForTest as Set), isEmpty);
    });

    testWidgets('Smazání neobsazené proměnné (hodnota 0) nic neudělá', (
      tester,
    ) async {
      final state = await pumpApp(tester);
      state.clearMemoryStateForTest();
      await tester.pump();

      final result = state.clearSingleMemoryVariableForTest('A') as bool;
      expect(result, isFalse);
      expect((state.occupiedMemoryForTest as Set), isEmpty);
    });
  });

  group('Uložená nula', () {
    testWidgets('STO 0 je obsazená a lze ji smazat jednotlivě', (tester) async {
      final state = await pumpApp(tester);
      await setReaderMode(tester, state, ScreenReaderMode.off);
      state.clearMemoryStateForTest();
      state.setDisplayForTest('0', 1);
      await tester.pump();
      final ok = state.storeCurrentValueToMemory('B') as bool;
      expect(ok, isTrue);
      expect(state.memoryForTest['B'], 0.0);
      expect((state.occupiedMemoryForTest as Set).contains('B'), isTrue);
      await tester.pumpAndSettle();

      ttsLog.clear();
      final result = state.clearSingleMemoryVariableForTest('B') as bool;
      expect(result, isTrue);
      expect((state.occupiedMemoryForTest as Set).contains('B'), isFalse);
      await tester.pumpAndSettle();

      expect(ttsLog, hasLength(1));
      expect(ttsLog.single, contains('B'));
    });
  });

  group('Racionální hodnoty', () {
    testWidgets('Smazání proměnné s racionální vazbou vyčistí _rationalMemory',
      (tester) async {
      final state = await pumpApp(tester);
      await setReaderMode(tester, state, ScreenReaderMode.off);
      state.clearMemoryStateForTest();
      state.setDisplayForTest('1/3', 3);
      await tester.pump();
      final ok = state.storeCurrentValueToMemory('A') as bool;
      expect(ok, isTrue);
      expect((state.rationalMemoryForTest as Map).containsKey('A'), isTrue);
      await tester.pumpAndSettle();

      ttsLog.clear();
      final result = state.clearSingleMemoryVariableForTest('A') as bool;
      expect(result, isTrue);
      expect((state.rationalMemoryForTest as Map), isEmpty);
      expect(state.memoryForTest['A'], 0.0);
      expect((state.occupiedMemoryForTest as Set).contains('A'), isFalse);
      await tester.pumpAndSettle();
      expect(ttsLog, hasLength(1));
      expect(ttsLog.single, contains('A'));
    });
  });

  group('Hlasová oznámení (cs)', () {
    testWidgets('SR OFF: právě jedno TTS po smazání jedné proměnné', (
      tester,
    ) async {
      final state = await pumpApp(tester);
      await setReaderMode(tester, state, ScreenReaderMode.off);
      state.clearMemoryStateForTest();
      state.setMemoryForTest('A', 5.0);
      await tester.pump();
      ttsLog.clear();

      final result = state.clearSingleMemoryVariableForTest('A') as bool;
      expect(result, isTrue);
      await tester.pumpAndSettle();

      expect(ttsLog, hasLength(1));
      expect(ttsLog.single, contains('hodnota proměnné A'));
    });

    testWidgets('SR ON: právě jedno Semantics, žádné TTS', (tester) async {
      final state = await pumpApp(tester);
      await setReaderMode(tester, state, ScreenReaderMode.on);
      state.clearMemoryStateForTest();
      state.setMemoryForTest('A', 1.0);
      await tester.pump();
      ttsLog.clear();

      final semBefore = state.publishedAnnouncementCountForTest as int;
      final result = state.clearSingleMemoryVariableForTest('A') as bool;
      expect(result, isTrue);
      await tester.pumpAndSettle();

      expect(ttsLog, isEmpty);
      expect(state.publishedAnnouncementCountForTest as int,
          semBefore + 1);
      expect(
        state.lastAnnouncementForTest as String,
        contains('hodnota proměnné A'),
      );
    });
  });

  group('Persistence (restart)', () {
    testWidgets('Smazaná proměnná přežije restart pouze pokud není smazána', (
      tester,
    ) async {
      final state = await pumpApp(tester);
      state.clearMemoryStateForTest();
      state.setDisplayForTest('42', 2);
      await tester.pump();
      state.storeCurrentValueToMemory('G');
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      await tester.pumpAndSettle();
      final prefs = await SharedPreferences.getInstance();
      final occ = prefs.getStringList('memoryOccupied');
      expect(occ, contains('G'));

      // Smazat G jednotlivě.
      final result = state.clearSingleMemoryVariableForTest('G') as bool;
      expect(result, isTrue);
      await state.saveMemoryForTest();

      // Simulovat restart: vymazat stav v paměti a znovu načíst.
      state.clearMemoryStateForTest();
      await tester.pump();
      await state.reloadMemoryForTest();
      await tester.pump();

      expect(state.memoryForTest['G'], 0.0);
      expect((state.occupiedMemoryForTest as Set).contains('G'), isFalse);
    });
  });

  group('Lokalizace (en)', () {
    testWidgets('Hlasové oznámení v angličtině po smazání jedné proměnné', (
      tester,
    ) async {
      final state = await pumpApp(tester, locale: const Locale('en'));
      await setReaderMode(tester, state, ScreenReaderMode.off);
      state.clearMemoryStateForTest();
      state.setMemoryForTest('A', 5.0);
      await tester.pump();
      ttsLog.clear();

      final result = state.clearSingleMemoryVariableForTest('A') as bool;
      expect(result, isTrue);
      await tester.pumpAndSettle();

      expect(ttsLog, hasLength(1));
      expect(ttsLog.single, contains('Cleared value of variable A'));
    });
  });
}
