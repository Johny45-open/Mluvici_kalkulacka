import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/widgets.dart';
import 'package:mluvici_kalkulacka/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
    required Size size,
    double textScale = 1.0,
  }) async {
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = size;
    tester.platformDispatcher.localeTestValue = const Locale('cs');
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await tester.pumpWidget(
      const ScientificCalculatorApp(locale: Locale('cs')),
    );
    await tester.pumpAndSettle();
    return tester.state(find.byType(CalculatorScreen)) as dynamic;
  }

  Finder keypadGrid() => find.byKey(const ValueKey('keypad_grid'));

  Finder displayRoot() => find.byWidgetPredicate(
    (widget) =>
        widget is Container &&
        widget.decoration is BoxDecoration &&
        (widget.decoration! as BoxDecoration).color == const Color(0xFF121212),
    description: 'calculator display root',
  );

  void expectTabletPanels(
    WidgetTester tester,
    Size size, {
    required int expectedButtonCount,
  }) {
    final leftPanel = find.byKey(const ValueKey('tablet_landscape_left_panel'));
    final keypadPanel = find.byKey(
      const ValueKey('tablet_landscape_keypad_panel'),
    );
    expect(
      find.byKey(const ValueKey('tablet_landscape_layout')),
      findsOneWidget,
    );
    expect(leftPanel, findsOneWidget);
    expect(keypadPanel, findsOneWidget);

    final leftRect = tester.getRect(leftPanel);
    final keypadRect = tester.getRect(keypadPanel);
    expect(leftRect.left, lessThan(keypadRect.left));
    expect(leftRect.width, greaterThan(0));
    expect(keypadRect.width, greaterThan(0));

    final display = displayRoot();
    expect(display, findsOneWidget);
    final displayRect = tester.getRect(display);
    expect(displayRect.width, greaterThan(0));
    expect(displayRect.height, greaterThan(60));
    expect(leftRect.overlaps(displayRect), isTrue);
    expect(displayRect.left, greaterThanOrEqualTo(leftRect.left));
    expect(displayRect.right, lessThanOrEqualTo(leftRect.right));
    expect(displayRect.top, greaterThanOrEqualTo(leftRect.top));
    expect(displayRect.bottom, lessThanOrEqualTo(leftRect.bottom));

    expect(find.byType(CustomDotMatrixDisplay), findsOneWidget);
    expect(find.byType(CustomSegmentDisplay), findsWidgets);
    expect(
      tester.getSize(find.byType(CustomDotMatrixDisplay)).height,
      greaterThan(0),
    );
    expect(
      tester.getSize(find.byType(CustomSegmentDisplay).first).height,
      greaterThan(0),
    );

    expect(keypadGrid(), findsOneWidget);
    expect(
      find.ancestor(
        of: keypadGrid(),
        matching: find.byType(SingleChildScrollView),
      ),
      findsNothing,
    );
    final gridRect = tester.getRect(keypadGrid());
    expect(gridRect.left, greaterThanOrEqualTo(keypadRect.left));
    expect(gridRect.right, lessThanOrEqualTo(keypadRect.right));
    expect(gridRect.top, greaterThanOrEqualTo(keypadRect.top));
    expect(gridRect.bottom, lessThanOrEqualTo(keypadRect.bottom));

    for (var rowIndex = 0; rowIndex < 7; rowIndex++) {
      final rowFinder = find.byKey(ValueKey('keypad_row_$rowIndex'));
      expect(rowFinder, findsOneWidget);
      final row = tester.widget<Row>(rowFinder);
      expect(row.children.whereType<Expanded>(), hasLength(4));
      final rowRect = tester.getRect(rowFinder);
      expect(rowRect.left, greaterThanOrEqualTo(keypadRect.left));
      expect(rowRect.right, lessThanOrEqualTo(keypadRect.right));
      expect(rowRect.top, greaterThanOrEqualTo(keypadRect.top));
      expect(rowRect.bottom, lessThanOrEqualTo(keypadRect.bottom));
    }

    final buttons = find.descendant(
      of: keypadGrid(),
      matching: find.byWidgetPredicate(
        (widget) => widget is Semantics && widget.properties.button == true,
      ),
    );
    expect(buttons, findsNWidgets(expectedButtonCount));
    for (final button in buttons.evaluate()) {
      final rect = tester.getRect(find.byWidget(button.widget));
      expect(rect.left, greaterThanOrEqualTo(keypadRect.left));
      expect(rect.right, lessThanOrEqualTo(keypadRect.right));
      expect(rect.top, greaterThanOrEqualTo(keypadRect.top));
      expect(rect.bottom, lessThanOrEqualTo(keypadRect.bottom));
      expect(rect.left, greaterThanOrEqualTo(0));
      expect(rect.top, greaterThanOrEqualTo(0));
      expect(rect.right, lessThanOrEqualTo(size.width));
      expect(rect.bottom, lessThanOrEqualTo(size.height));
    }
  }

  testWidgets(
    'Android landscape tablets use two panels across sizes and modes',
    (tester) async {
      const sizes = <Size>[
        Size(800, 480),
        Size(960, 540),
        Size(1024, 600),
        Size(1280, 720),
      ];
      const expectedButtonCounts = <CalculatorMode, int>{
        CalculatorMode.basic: 23,
        CalculatorMode.scientific: 27,
        CalculatorMode.statistics: 25,
        CalculatorMode.electrician: 28,
        CalculatorMode.unitConversion: 15,
        CalculatorMode.time: 22,
        CalculatorMode.currency: 15,
        CalculatorMode.financial: 15,
      };
      final state = await pumpApp(tester, size: const Size(412, 860));
      state.setAndroidPlatformForLayoutForTest(true);

      for (final size in sizes) {
        tester.view.physicalSize = size;
        await tester.pumpAndSettle();

        for (final mode in CalculatorMode.values) {
          state.switchModeForTest(mode);
          await tester.pumpAndSettle();
          expectTabletPanels(
            tester,
            size,
            expectedButtonCount: expectedButtonCounts[mode]!,
          );
          expect(tester.takeException(), isNull, reason: '$size, $mode');

          if (mode == CalculatorMode.scientific) {
            state.toggleScientificPageForTest();
            await tester.pumpAndSettle();
            expectTabletPanels(tester, size, expectedButtonCount: 28);
            expect(
              tester.takeException(),
              isNull,
              reason: '$size, scientific functions',
            );
            state.toggleScientificPageForTest();
            await tester.pumpAndSettle();
          }
        }
      }
    },
  );

  testWidgets('large text keeps tablet display and keypad usable', (
    tester,
  ) async {
    final state = await pumpApp(
      tester,
      size: const Size(412, 860),
      textScale: 2.0,
    );
    state.setAndroidPlatformForLayoutForTest(true);
    tester.view.physicalSize = const Size(1024, 600);
    await tester.pumpAndSettle();
    state.switchModeForTest(CalculatorMode.basic);
    await tester.pumpAndSettle();
    expectTabletPanels(tester, const Size(1024, 600), expectedButtonCount: 23);

    state.switchModeForTest(CalculatorMode.unitConversion);
    await tester.pumpAndSettle();
    final category = find.byKey(const ValueKey('unit_category_dropdown'));
    final convert = find.byKey(const ValueKey('unit_convert_button'));
    await tester.ensureVisible(category);
    await tester.pumpAndSettle();
    await tester.ensureVisible(convert);
    await tester.pumpAndSettle();
    expect(category.hitTestable(), findsOneWidget);
    expect(convert.hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);

    state.switchModeForTest(CalculatorMode.financial);
    await tester.pumpAndSettle();
    final finSelector = find.byKey(const ValueKey('financial_method_selector'));
    await tester.ensureVisible(finSelector);
    await tester.pumpAndSettle();
    expect(finSelector.hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('portrait, phone landscape, and Windows keep vertical layout', (
    tester,
  ) async {
    for (final testCase in <({bool isAndroid, Size size})>[
      (isAndroid: true, size: const Size(480, 800)),
      (isAndroid: true, size: const Size(740, 560)),
      (isAndroid: false, size: const Size(1280, 720)),
    ]) {
      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = testCase.size;
      tester.platformDispatcher.localeTestValue = const Locale('cs');
      tester.platformDispatcher.textScaleFactorTestValue = 1.0;
      await tester.pumpWidget(
        const ScientificCalculatorApp(locale: Locale('cs')),
      );
      await tester.pumpAndSettle();
      final state = tester.state(find.byType(CalculatorScreen)) as dynamic;
      state.setAndroidPlatformForLayoutForTest(testCase.isAndroid);
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('tablet_landscape_layout')),
        findsNothing,
        reason: '${testCase.isAndroid}, ${testCase.size}',
      );
      expect(keypadGrid(), findsOneWidget);
      for (var rowIndex = 0; rowIndex < 7; rowIndex++) {
        expect(find.byKey(ValueKey('keypad_row_$rowIndex')), findsOneWidget);
      }
      expect(tester.takeException(), isNull);
    }
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
  });

  testWidgets('tablet layout preserves display accessibility focus order', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();

    final state = await pumpApp(tester, size: const Size(412, 860));
    state.setAndroidPlatformForLayoutForTest(true);
    tester.view.physicalSize = const Size(800, 480);
    await tester.pumpAndSettle();
    final mainFocus = state.mainFocusNodeForTest as FocusNode;
    final displayFocus = state.a11yProxyFocusNodeForTest as FocusNode;
    final resultFocus = state.resultFocusNodeForTest as FocusNode;
    mainFocus.requestFocus();
    await tester.pumpAndSettle();

    Future<void> tabUntil(FocusNode target) async {
      for (var i = 0; i < 60; i++) {
        if (target.hasPrimaryFocus) return;
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
      }
      fail('Tab traversal did not reach ${target.debugLabel}');
    }

    await tabUntil(displayFocus);
    expect(displayFocus.hasPrimaryFocus, isTrue);
    expect(resultFocus.hasPrimaryFocus, isFalse);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    expect(resultFocus.hasPrimaryFocus, isTrue);

    bool primaryFocusIsInKeypad() {
      final context = FocusManager.instance.primaryFocus?.context;
      if (context == null) return false;
      var isInKeypad = false;
      context.visitAncestorElements((element) {
        if (element.widget.key ==
            const ValueKey('tablet_landscape_keypad_panel')) {
          isInKeypad = true;
          return false;
        }
        return true;
      });
      return isInKeypad;
    }

    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    expect(primaryFocusIsInKeypad(), isFalse);
    for (var i = 0; i < 60 && !primaryFocusIsInKeypad(); i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
    }
    expect(primaryFocusIsInKeypad(), isTrue);

    expect(
      find.byWidgetPredicate(
        (widget) => widget is Semantics && widget.properties.label == 'Displej',
      ),
      findsOneWidget,
    );
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Semantics && widget.properties.label == 'Výsledek',
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });
}
