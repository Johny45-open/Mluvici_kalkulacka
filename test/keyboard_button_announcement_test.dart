import 'dart:async';
import 'package:flutter/foundation.dart'
    show debugDefaultTargetPlatformOverride;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mluvici_kalkulacka/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Testovací sada pro ověření implementace podle:
/// plans/keyboard_screen_reader_announcement_plan.md
///
/// Spolehlivé oznámení stisknutých tlačítek klávesnice při aktivní čtečce
/// obrazovky (TalkBack / NVDA). Scénáře 1 až 8 (A až H).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final List<String> ttsLog = [];
  bool? accessibilityMockResult = false;
  bool hangDetection = false;

  setUp(() {
    ttsLog.clear();
    accessibilityMockResult = false;
    hangDetection = false;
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
        if (hangDetection) {
          await Completer<bool?>().future;
          return null;
        }
        return accessibilityMockResult;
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
  }) async {
    tester.view.physicalSize = const Size(412, 860);
    tester.view.devicePixelRatio = 1.0;
    tester.platformDispatcher.localeTestValue = locale;
    tester.platformDispatcher.textScaleFactorTestValue = 1.0;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);

    await tester.pumpWidget(ScientificCalculatorApp(locale: locale));
    await tester.pumpAndSettle();
    final state = tester.state(find.byType(CalculatorScreen)) as dynamic;
    (state.mainFocusNodeForTest as FocusNode).requestFocus();
    await tester.pumpAndSettle();
    return state;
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

  String displayValue(WidgetTester tester) {
    final fields = find.descendant(
      of: find.byType(CalculatorScreen),
      matching: find.byType(EditableText),
    );
    if (fields.evaluate().isNotEmpty) {
      return tester.widget<EditableText>(fields.first).controller.text;
    }
    final finder = find.descendant(
      of: find.byType(CalculatorScreen),
      matching: find.byWidgetPredicate(
        (w) =>
            w is Semantics &&
            (w.properties.label == 'Displej' ||
                w.properties.label == 'Display'),
      ),
    );
    expect(finder, findsOneWidget);
    return tester.widget<Semantics>(finder.first).properties.value ?? '';
  }

  SemanticsNode periodButtonNode(WidgetTester tester, SemanticsAction action) {
    final finder = find.byWidgetPredicate((widget) {
      if (widget is! Semantics) return false;
      final label = (widget.properties.label ?? '').toLowerCase();
      final hasAction = action == SemanticsAction.tap
          ? widget.properties.onTap != null
          : widget.properties.onLongPress != null;
      return (label.contains('tři tečky') ||
              label.contains('three dots') ||
              label.contains('period')) &&
          hasAction;
    });
    expect(
      finder,
      findsOneWidget,
      reason: 'Tlačítko periody nemá akci $action',
    );
    return tester.getSemantics(finder);
  }

  void performPeriodButtonAction(WidgetTester tester, SemanticsAction action) {
    final node = periodButtonNode(tester, action);
    node.owner!.performAction(node.id, action);
  }

  Finder periodFieldFinder() => find.byWidgetPredicate((widget) {
    if (widget is! TextField) return false;
    return widget.decoration?.labelText?.toLowerCase().startsWith('period') ??
        false;
  });

  Finder periodConfirmButtonFinder() => find.descendant(
    of: find.byType(AlertDialog),
    matching: find.byType(FilledButton),
  );

  group('Spolehlivé oznámení stisknutých tlačítek (scénáře A-H)', () {
    testWidgets(
      'M+ a … zveřejňují sémantickou akci dlouhého stisku bez duplicitního onTap',
      (tester) async {
        final handle = tester.ensureSemantics();
        final state = await pumpApp(tester);
        state.switchModeForTest(CalculatorMode.basic);
        await tester.pumpAndSettle();

        final semWidgets = tester
            .widgetList<Semantics>(
              find.byWidgetPredicate(
                (w) =>
                    w is Semantics &&
                    (w.properties.label?.contains('Tři tečky') == true ||
                        w.properties.label?.contains('Period') == true ||
                        w.properties.label?.contains('period') == true),
              ),
            )
            .toList();
        expect(semWidgets.length, 1);
        expect(semWidgets.single.properties.onLongPress, isNotNull);
        expect(semWidgets.single.properties.onTap, isNotNull);

        state.switchModeForTest(CalculatorMode.statistics);
        await tester.pumpAndSettle();
        final mPlusWidgets = tester
            .widgetList<Semantics>(
              find.byWidgetPredicate(
                (w) =>
                    w is Semantics &&
                    (w.properties.label?.contains('Přidat') == true ||
                        w.properties.label?.contains('Add') == true),
              ),
            )
            .toList();
        expect(mPlusWidgets, isNotEmpty);
        expect(mPlusWidgets.single.properties.onLongPress, isNotNull);
        expect(mPlusWidgets.single.properties.onTap, isNotNull);

        final nodes = <SemanticsNode>[];
        void visit(SemanticsNode node) {
          final d = node.getSemanticsData();
          if (d.hasAction(SemanticsAction.longPress)) nodes.add(node);
          node.visitChildren((child) {
            visit(child);
            return true;
          });
        }

        visit(tester.binding.pipelineOwner.semanticsOwner!.rootSemanticsNode!);
        expect(nodes, isNotEmpty);

        handle.dispose();
        expect(state, isNotNull);
      },
    );

    testWidgets(
      '1. TalkBack ON – stisk číslice 7: Semantics oznámení a nulový ttsLog',
      (tester) async {
        final state = await pumpApp(tester);
        await setReaderMode(tester, state, ScreenReaderMode.on);
        expect(state.isScreenReaderActiveForTest, isTrue);

        final countBefore = state.publishedAnnouncementCountForTest as int;
        ttsLog.clear();

        await state.handleButtonPressedForTest('7');
        await tester.pumpAndSettle();

        expect(
          ttsLog,
          isEmpty,
          reason: 'Při aktivní čtečce nesmí běžet paralelní TTS',
        );
        expect(state.lastAnnouncementForTest as String, '7');
        expect(state.publishedAnnouncementCountForTest as int, countBefore + 1);
        expect(displayValue(tester), '7');
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      '2. TalkBack ON – posloupnost 7, +, 3: každá akce vygeneruje právě jedno Semantics oznámení',
      (tester) async {
        final state = await pumpApp(tester);
        await setReaderMode(tester, state, ScreenReaderMode.on);
        expect(state.isScreenReaderActiveForTest, isTrue);

        ttsLog.clear();
        final countBefore = state.publishedAnnouncementCountForTest as int;

        await state.handleButtonPressedForTest('7');
        await tester.pumpAndSettle();
        expect(ttsLog, isEmpty);
        expect(state.lastAnnouncementForTest as String, '7');
        expect(state.publishedAnnouncementCountForTest as int, countBefore + 1);

        await state.handleButtonPressedForTest('+');
        await tester.pumpAndSettle();
        expect(ttsLog, isEmpty);
        expect(state.lastAnnouncementForTest as String, 'Plus');
        expect(state.publishedAnnouncementCountForTest as int, countBefore + 2);

        await state.handleButtonPressedForTest('3');
        await tester.pumpAndSettle();
        expect(ttsLog, isEmpty);
        expect(state.lastAnnouncementForTest as String, '3');
        expect(state.publishedAnnouncementCountForTest as int, countBefore + 3);

        expect(displayValue(tester), '7 plus 3');
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      '3. TalkBack OFF – stisk 7: právě jedno TTS volání, žádné Semantics publikování pro tlačítko',
      (tester) async {
        final state = await pumpApp(tester);
        await setReaderMode(tester, state, ScreenReaderMode.off);
        expect(state.isScreenReaderActiveForTest, isFalse);

        final semBefore = state.publishedAnnouncementCountForTest as int;
        ttsLog.clear();

        await state.handleButtonPressedForTest('7');
        await tester.pumpAndSettle();

        expect(ttsLog, hasLength(1), reason: 'TTS log: $ttsLog');
        expect(ttsLog.single, '7');
        expect(state.publishedAnnouncementCountForTest as int, semBefore);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('4. Auto + detekce true: chování shodné s SR ON', (
      tester,
    ) async {
      accessibilityMockResult = true;
      hangDetection = false;

      final state = await pumpApp(tester);
      await setReaderMode(tester, state, ScreenReaderMode.auto);
      await tester.pumpAndSettle();

      expect(state.isScreenReaderActiveForTest, isTrue);

      final countBefore = state.publishedAnnouncementCountForTest as int;
      ttsLog.clear();

      await state.handleButtonPressedForTest('7');
      await tester.pumpAndSettle();

      expect(ttsLog, isEmpty);
      expect(state.lastAnnouncementForTest as String, '7');
      expect(state.publishedAnnouncementCountForTest as int, countBefore + 1);
      expect(tester.takeException(), isNull);
    });

    testWidgets('5. Auto + UNKNOWN: bezpečný režim bez duplicitního hlasu', (
      tester,
    ) async {
      hangDetection = true;
      final state = await pumpApp(tester);
      await setReaderMode(tester, state, ScreenReaderMode.auto);
      await tester.pumpAndSettle();

      expect(state.isScreenReaderActiveForTest, isNull);

      final countBefore = state.publishedAnnouncementCountForTest as int;
      ttsLog.clear();

      await state.handleButtonPressedForTest('7');
      await tester.pumpAndSettle();

      expect(ttsLog, isEmpty, reason: 'V UNKNOWN stavu nesmí běžet TTS');
      expect(
        state.publishedAnnouncementCountForTest as int,
        countBefore,
        reason: 'V UNKNOWN stavu se stisk tlačítka nepublikuje přes Semantics',
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      '6. Tlačítka DEL a C: správná a právě jedna hláška odpovídající akci',
      (tester) async {
        final state = await pumpApp(tester);
        await setReaderMode(tester, state, ScreenReaderMode.on);

        state.setDisplayForTest('12', 2);
        await tester.pumpAndSettle();

        ttsLog.clear();
        final countBeforeDel = state.publishedAnnouncementCountForTest as int;

        await state.handleButtonPressedForTest('DEL');
        await tester.pumpAndSettle();

        expect(ttsLog, isEmpty);
        expect(state.lastAnnouncementForTest as String, contains('Smazáno'));
        expect(
          state.publishedAnnouncementCountForTest as int,
          countBeforeDel + 1,
        );
        expect(state.displayForTest, '1');

        ttsLog.clear();
        final countBeforeC = state.publishedAnnouncementCountForTest as int;

        await state.handleButtonPressedForTest('C');
        await tester.pumpAndSettle();

        expect(ttsLog, isEmpty);
        expect(state.lastAnnouncementForTest as String, contains('Vymazáno'));
        expect(
          state.publishedAnnouncementCountForTest as int,
          countBeforeC + 1,
        );
        expect(state.displayForTest, '');
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      '7. Fyzická klávesnice: silent=true i KeyEvent při TalkBack ON',
      (tester) async {
        final state = await pumpApp(tester);
        await setReaderMode(tester, state, ScreenReaderMode.on);

        // 7a: silent: true nevydá žádné oznámení
        final countBeforeSilent =
            state.publishedAnnouncementCountForTest as int;
        ttsLog.clear();
        state.append('5', silent: true);
        await tester.pumpAndSettle();

        expect(ttsLog, isEmpty);
        expect(
          state.publishedAnnouncementCountForTest as int,
          countBeforeSilent,
        );

        // 7b: fyzická klávesnice přes KeyEvent: propouští se do čtečky (ignored)
        // a používá silent: true, aby nedošlo k dvojímu čtení s odečítačem.
        final countBeforeKey = state.publishedAnnouncementCountForTest as int;
        ttsLog.clear();

        final result = state.handleKeyEventForTest(
          const KeyDownEvent(
            physicalKey: PhysicalKeyboardKey.digit7,
            logicalKey: LogicalKeyboardKey.digit7,
            timeStamp: Duration.zero,
            character: '7',
          ),
        );
        await tester.pumpAndSettle();

        expect(result, KeyEventResult.ignored);
        expect(ttsLog, isEmpty);
        expect(state.publishedAnnouncementCountForTest as int, countBeforeKey);
        expect(state.displayForTest, '57');
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('8. Displej vs. tlačítko: kontrola duplicity hlášek', (
      tester,
    ) async {
      final state = await pumpApp(tester);
      await setReaderMode(tester, state, ScreenReaderMode.on);

      ttsLog.clear();
      final countBefore = state.publishedAnnouncementCountForTest as int;

      await state.handleButtonPressedForTest('7');
      await tester.pumpAndSettle();

      // Právě jedno oznámení — změna v EditableText nevytváří druhý liveRegion event
      expect(state.publishedAnnouncementCountForTest as int, countBefore + 1);
      expect(state.displayForTest, '7');
      expect(state.a11yProxyValueForTest.text, '7');
      expect(ttsLog, isEmpty);
      expect(tester.takeException(), isNull);
    });

    group('Oznámení periodického tlačítka', () {
      testWidgets(
        'krátký stisk přes Semantics callback změní periodu a publikuje právě jednou',
        (tester) async {
          final handle = tester.ensureSemantics();
          final state = await pumpApp(tester);
          state.switchModeForTest(CalculatorMode.basic);
          await setReaderMode(tester, state, ScreenReaderMode.on);
          state.setDisplayForTest('1.23', 4);
          await tester.pumpAndSettle();

          final countBefore = state.publishedAnnouncementCountForTest as int;
          ttsLog.clear();
          performPeriodButtonAction(tester, SemanticsAction.tap);
          await tester.pumpAndSettle();

          expect(displayValue(tester), '1,2, 3 periodických');
          expect(
            state.publishedAnnouncementCountForTest as int,
            countBefore + 1,
          );
          expect(
            state.lastAnnouncementForTest as String,
            state.sentenceToSpeechForTest(
              state.spokenForDisplayForTest('1.2(3)'),
            ),
          );
          expect(ttsLog, isEmpty);
          expect(tester.takeException(), isNull);
          handle.dispose();
        },
      );

      testWidgets(
        'krátký stisk na prázdném displeji oznámí chybu přes Semantics',
        (tester) async {
          final handle = tester.ensureSemantics();
          final state = await pumpApp(tester);
          state.switchModeForTest(CalculatorMode.basic);
          await setReaderMode(tester, state, ScreenReaderMode.on);
          expect(displayValue(tester), isEmpty);

          final countBefore = state.publishedAnnouncementCountForTest as int;
          ttsLog.clear();
          performPeriodButtonAction(tester, SemanticsAction.tap);
          await tester.pumpAndSettle();

          expect(displayValue(tester), isEmpty);
          expect(find.byType(AlertDialog), findsNothing);
          expect(
            state.publishedAnnouncementCountForTest as int,
            countBefore + 1,
          );
          expect(
            state.lastAnnouncementForTest as String,
            state.sentenceToSpeechForTest('Nejprve zadejte číslo.'),
          );
          expect(ttsLog, isEmpty);
          expect(tester.takeException(), isNull);
          handle.dispose();
        },
      );

      testWidgets(
        'dlouhý stisk přes Semantics otevře pojmenovaný dialog s fokusem na periodě',
        (tester) async {
          final handle = tester.ensureSemantics();
          debugDefaultTargetPlatformOverride = TargetPlatform.windows;
          addTearDown(() => debugDefaultTargetPlatformOverride = null);

          final state = await pumpApp(tester);
          state.switchModeForTest(CalculatorMode.basic);
          await setReaderMode(tester, state, ScreenReaderMode.on);
          state.setDisplayForTest('1.23', 4);
          await tester.pumpAndSettle();

          final countBefore = state.publishedAnnouncementCountForTest as int;
          ttsLog.clear();
          performPeriodButtonAction(tester, SemanticsAction.longPress);
          await tester.pumpAndSettle();

          expect(find.byType(AlertDialog), findsOneWidget);
          expect(find.text('Upravit periodu'), findsOneWidget);
          final routeSemantics = tester.widgetList<Semantics>(
            find.byWidgetPredicate(
              (widget) =>
                  widget is Semantics &&
                  widget.properties.scopesRoute == true &&
                  widget.properties.namesRoute == true &&
                  widget.properties.label == 'Upravit periodu',
            ),
          );
          // Vnější uzel (showAppDialog) i vnitřní uzel (AlertDialog
          // .semanticLabel) nesou týž název – žádný uzel trasy nesmí
          // nést frameworkové výchozí jméno dialogu.
          expect(routeSemantics, isNotEmpty);
          final routeInfo = tester
              .widgetList<Semantics>(
                find.byWidgetPredicate(
                  (widget) =>
                      widget is Semantics &&
                      widget.properties.namesRoute == true,
                ),
              )
              .map((s) => 'label=${s.properties.label}')
              .toList();
          // Uzel s label==null patří nadpisu AppBar aplikace, ne dialogu.
          final dialogRouteLabels = routeInfo
              .where((i) => i != 'label=null')
              .map((i) => i.substring('label='.length));
          expect(
            dialogRouteLabels.where((l) => l != 'Upravit periodu'),
            isEmpty,
            reason: 'uzly trasy dialogu: $routeInfo',
          );
          expect(
            dialogRouteLabels.where(
              (l) => l == 'Upozornění' || l == 'Alert' || l == 'Dialog',
            ),
            isEmpty,
            reason: 'výchozí jméno dialogu nesmí přetékat do čtečky',
          );
          expect(periodFieldFinder(), findsOneWidget);
          final periodEditable = tester.widget<EditableText>(
            find.descendant(
              of: periodFieldFinder(),
              matching: find.byType(EditableText),
            ),
          );
          expect(periodEditable.focusNode.hasFocus, isTrue);
          expect(
            state.publishedAnnouncementCountForTest as int,
            countBefore + 1,
            reason: 'Windows route fallback musí oznámit dialog právě jednou',
          );
          expect(
            state.lastAnnouncementForTest as String,
            contains('Upravit periodu'),
          );
          expect(ttsLog, isEmpty);
          expect(tester.takeException(), isNull);
          handle.dispose();
        },
      );

      testWidgets(
        'potvrzení uloží periodu a při aktivní čtečce publikuje právě jednou',
        (tester) async {
          final handle = tester.ensureSemantics();
          final state = await pumpApp(tester);
          state.switchModeForTest(CalculatorMode.basic);
          await setReaderMode(tester, state, ScreenReaderMode.on);
          state.setDisplayForTest('1.23', 4);
          await tester.pumpAndSettle();

          performPeriodButtonAction(tester, SemanticsAction.longPress);
          await tester.pumpAndSettle();
          await tester.enterText(periodFieldFinder(), '4');
          await tester.pumpAndSettle();

          final countBefore = state.publishedAnnouncementCountForTest as int;
          ttsLog.clear();
          await tester.tap(periodConfirmButtonFinder());
          await tester.pumpAndSettle();

          expect(find.byType(AlertDialog), findsNothing);
          expect(displayValue(tester), '1,23, 4 periodických');
          expect(
            state.publishedAnnouncementCountForTest as int,
            countBefore + 1,
          );
          expect(
            state.lastAnnouncementForTest as String,
            state.sentenceToSpeechForTest(
              state.spokenForDisplayForTest('1.23(4)'),
            ),
          );
          expect(ttsLog, isEmpty);
          expect(tester.takeException(), isNull);
          handle.dispose();
        },
      );

      testWidgets('dlouhý stisk bez čísla publikuje chybu při aktivní čtečce', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        final state = await pumpApp(tester);
        state.switchModeForTest(CalculatorMode.basic);
        await setReaderMode(tester, state, ScreenReaderMode.on);
        await tester.pumpAndSettle();

        final countBefore = state.publishedAnnouncementCountForTest as int;
        ttsLog.clear();
        performPeriodButtonAction(tester, SemanticsAction.longPress);
        await tester.pumpAndSettle();

        expect(find.byType(AlertDialog), findsNothing);
        expect(state.publishedAnnouncementCountForTest as int, countBefore + 1);
        expect(
          state.lastAnnouncementForTest as String,
          state.sentenceToSpeechForTest('Nejprve zadejte číslo.'),
        );
        expect(ttsLog, isEmpty);

        state.setDisplayForTest('1+', 2);
        await tester.pumpAndSettle();
        performPeriodButtonAction(tester, SemanticsAction.longPress);
        await tester.pumpAndSettle();

        expect(state.publishedAnnouncementCountForTest as int, countBefore + 2);
        expect(
          state.lastAnnouncementForTest as String,
          state.sentenceToSpeechForTest(
            'Nelze najít číslo pro úpravu periody.',
          ),
        );
        expect(ttsLog, isEmpty);
        expect(tester.takeException(), isNull);
        handle.dispose();
      });

      testWidgets(
        'validace prázdné a příliš dlouhé periody publikuje přes live region dialogu',
        (tester) async {
          final handle = tester.ensureSemantics();
          final state = await pumpApp(tester);
          state.switchModeForTest(CalculatorMode.basic);
          await setReaderMode(tester, state, ScreenReaderMode.on);
          state.setDisplayForTest('1.23', 4);
          await tester.pumpAndSettle();

          performPeriodButtonAction(tester, SemanticsAction.longPress);
          await tester.pumpAndSettle();

          final confirmButton = periodConfirmButtonFinder();
          var countBefore = state.publishedAnnouncementCountForTest as int;
          ttsLog.clear();
          await tester.tap(confirmButton);
          await tester.pumpAndSettle();

          expect(
            state.publishedAnnouncementCountForTest as int,
            countBefore + 1,
          );
          expect(
            state.lastAnnouncementForTest as String,
            state.sentenceToSpeechForTest('Perioda nesmí být prázdná.'),
          );
          // Živý uzel je sourozenec AlertDialog (centrálně v trase
          // showAppDialog), proto se hledá přes predicate, nikoli jako
          // potomek AlertDialog. Globální oblast má jiný klíč/label.
          expect(
            find.byWidgetPredicate(
              (widget) =>
                  widget is Semantics &&
                  widget.properties.liveRegion == true &&
                  widget.properties.label ==
                      state.lastAnnouncementForTest as String,
            ),
            findsOneWidget,
          );

          tester.widget<TextField>(periodFieldFinder()).controller!.text =
              '1234567890';
          await tester.pumpAndSettle();
          countBefore = state.publishedAnnouncementCountForTest as int;
          await tester.tap(confirmButton);
          await tester.pumpAndSettle();

          expect(
            state.publishedAnnouncementCountForTest as int,
            countBefore + 1,
          );
          expect(
            state.lastAnnouncementForTest as String,
            state.sentenceToSpeechForTest(
              'Perioda může mít maximálně 9 číslic.',
            ),
          );
          expect(ttsLog, isEmpty);
          expect(tester.takeException(), isNull);
          handle.dispose();
        },
      );

      testWidgets('ScreenReaderMode.off potvrdí periodu pouze vlastním TTS', (
        tester,
      ) async {
        final state = await pumpApp(tester);
        state.switchModeForTest(CalculatorMode.basic);
        await setReaderMode(tester, state, ScreenReaderMode.off);
        state.setDisplayForTest('1.23', 4);
        await tester.pumpAndSettle();

        performPeriodButtonAction(tester, SemanticsAction.longPress);
        await tester.pumpAndSettle();
        await tester.enterText(periodFieldFinder(), '4');
        await tester.pumpAndSettle();

        final countBefore = state.publishedAnnouncementCountForTest as int;
        ttsLog.clear();
        await tester.tap(periodConfirmButtonFinder());
        await tester.pumpAndSettle();

        expect(displayValue(tester), '1,23, 4 periodických');
        expect(ttsLog, hasLength(1));
        expect(
          ttsLog.single,
          state.sentenceToSpeechForTest(
            state.spokenForDisplayForTest('1.23(4)'),
          ),
        );
        expect(state.publishedAnnouncementCountForTest as int, countBefore);
        expect(tester.takeException(), isNull);
      });

      testWidgets(
        'ScreenReaderMode.auto používá Semantics jen při detekci true',
        (tester) async {
          accessibilityMockResult = true;
          final handle = tester.ensureSemantics();
          final state = await pumpApp(tester);
          state.switchModeForTest(CalculatorMode.basic);
          await setReaderMode(tester, state, ScreenReaderMode.auto);
          expect(state.isScreenReaderActiveForTest, isTrue);
          state.setDisplayForTest('1.23', 4);
          await tester.pumpAndSettle();

          performPeriodButtonAction(tester, SemanticsAction.longPress);
          await tester.pumpAndSettle();
          await tester.enterText(periodFieldFinder(), '4');
          await tester.pumpAndSettle();

          final countBefore = state.publishedAnnouncementCountForTest as int;
          ttsLog.clear();
          await tester.tap(periodConfirmButtonFinder());
          await tester.pumpAndSettle();
          expect(
            state.publishedAnnouncementCountForTest as int,
            countBefore + 1,
          );
          expect(ttsLog, isEmpty);
          expect(tester.takeException(), isNull);
          handle.dispose();
        },
      );

      testWidgets('ScreenReaderMode.auto/UNKNOWN zůstává bez TTS i Semantics', (
        tester,
      ) async {
        hangDetection = true;
        final handle = tester.ensureSemantics();
        final state = await pumpApp(tester);
        state.switchModeForTest(CalculatorMode.basic);
        await setReaderMode(tester, state, ScreenReaderMode.auto);
        expect(state.isScreenReaderActiveForTest, isNull);
        state.setDisplayForTest('1.23', 4);
        await tester.pumpAndSettle();

        performPeriodButtonAction(tester, SemanticsAction.longPress);
        await tester.pumpAndSettle();
        await tester.enterText(periodFieldFinder(), '4');
        await tester.pumpAndSettle();

        final countBefore = state.publishedAnnouncementCountForTest as int;
        ttsLog.clear();
        await tester.tap(periodConfirmButtonFinder());
        await tester.pumpAndSettle();

        expect(state.publishedAnnouncementCountForTest as int, countBefore);
        expect(ttsLog, isEmpty);
        expect(displayValue(tester), '1,23, 4 periodických');
        expect(tester.takeException(), isNull);
        handle.dispose();
      });
    });
  });
}
