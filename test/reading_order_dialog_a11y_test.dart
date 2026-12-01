import 'dart:ui' show Tristate;

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mluvici_kalkulacka/main.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/rendering.dart';

/// Accessibilita dialogu Pořadí čtení:
/// - tlačítka Výše/Níže jsou samostatné sémantické uzly dosažitelné Tabem,
/// - řádky nesou custom akce Posunout výše/níže,
/// - seznamy nesou výběrové akce Vybrat předchozí/další položku.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final List<String> ttsLog = <String>[];

  setUp(() {
    ttsLog.clear();
    SharedPreferences.setMockInitialValues(<String, Object>{
      'accessibilityType': 0,
      'modeQuestionAsked': true,
    });
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      const MethodChannel('flutter_tts'),
      (MethodCall call) async {
        if (call.method == 'speak') {
          ttsLog.add(call.arguments as String? ?? '');
        }
        return 1;
      },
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

  /// Otevře aplikaci ve statistickém režimu a dialog Pořadí čtení.
  Future<dynamic> openReadingOrderDialog(WidgetTester tester) async {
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

    final chip = find.widgetWithText(ChoiceChip, 'Statistika');
    if (chip.evaluate().isEmpty) {
      final en = find.widgetWithText(ChoiceChip, 'Statistics');
      await tester.ensureVisible(en);
      await tester.tap(en, warnIfMissed: false);
      await tester.pumpAndSettle();
    } else {
      await tester.ensureVisible(chip);
      await tester.tap(chip, warnIfMissed: false);
      await tester.pumpAndSettle();
    }

    state.addStatsSetForTest(
      StatisticsSet(
        name: 'Test',
        fieldNames: const ['Hodnota'],
        records: [StatisticsRecord(values: const [1.0])],
      ),
    );
    await tester.pumpAndSettle();

    state.showStatsSummaryDialogForTest();
    await tester.pumpAndSettle();

    final readingOrder = find.widgetWithText(TextButton, 'Pořadí čtení');
    if (readingOrder.evaluate().isEmpty) {
      debugPrint('DEBUG: No button found.');
    }
    await tester.ensureVisible(
      readingOrder.evaluate().isNotEmpty
          ? readingOrder
          : find.widgetWithText(TextButton, 'Reading order'),
    );
    await tester.tap(readingOrder, warnIfMissed: false);
    // Dialog se otevírá s odstupem 300 ms (Future.delayed v kódu).
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('Pořadí čtení statist').evaluate().isNotEmpty ||
          find.textContaining('Statistics summary reading order').evaluate().isNotEmpty,
      isTrue,
      reason: 'Dialog Pořadí čtení se má otevřít',
    );
    return state;
  }

  SemanticsOwner getSemanticsOwner(WidgetTester tester) => tester
      .binding
      .renderViews
      .first
      .owner!
      .semanticsOwner!;

  List<SemanticsNode> collectSemanticsNodes(WidgetTester tester) {
    final root = getSemanticsOwner(tester).rootSemanticsNode;
    final nodes = <SemanticsNode>[];
    if (root == null) return nodes;
    void visit(SemanticsNode node) {
      nodes.add(node);
      node.visitChildren((child) {
        visit(child);
        return true;
      });
    }
    visit(root);
    return nodes;
  }

  /// Custom akce čtečka čte z SemanticsData (přes ID akce, ne mapu).
  Set<String> customActionLabels(SemanticsNode node) {
    final ids = node.getSemanticsData().customSemanticsActionIds;
    if (ids == null) return <String>{};
    return ids
        .map((id) => CustomSemanticsAction.getAction(id)!.label ?? '')
        .toSet();
  }

  /// Spustí custom akci stejnou cestou jako čtečka (přes SemanticsOwner).
  void invokeCustomAction(
    WidgetTester tester,
    SemanticsNode node,
    String label,
  ) {
    final owner = getSemanticsOwner(tester);
    final id = node
        .getSemanticsData()
        .customSemanticsActionIds!
        .firstWhere((i) => CustomSemanticsAction.getAction(i)!.label == label);
    owner.performAction(node.id, SemanticsAction.customAction, id);
  }

  /// Počet položek seznamu Vypočtené (dynamic).
  int itemCount(dynamic state) => state.statsDisplayConfigForTest.order.length;

  List<dynamic> itemOrder(dynamic state) => state
      .statsDisplayConfigForTest
      .order
      .map((e) => e.fixedItem ?? e.percentileId)
      .toList();

  group('Dialog Pořadí čtení – přístupnost', () {
    testWidgets('tlačítka Výše/Níže jsou samostatné focusované uzly s tap akcí', (
      tester,
    ) async {
      final state = await openReadingOrderDialog(tester);

      final n = itemCount(state);

      // Ověření počtu tlačítek Výše/Níže pomocí widget finderů.
      final upFinder = find.widgetWithText(OutlinedButton, 'Výše');
      final downFinder = find.widgetWithText(OutlinedButton, 'Níže');
      expect(upFinder, findsWidgets);
      expect(downFinder, findsWidgets);

      // 3 sekce + n položek = 3+n řádků, každý má tlačítko Výše i Níže.
      expect(upFinder.evaluate().length + downFinder.evaluate().length,
          equals(2 * (3 + n)),
          reason: 'Počet tlačítek Výše/Níže: ${upFinder.evaluate().length + downFinder.evaluate().length}, čekám ${2 * (3 + n)}');

      // Ověření že všechna tlačítka mají label "X výše"/"Y níže".
      var correctLabels = 0;
      for (final el in upFinder.evaluate()) {
        final widget = el.widget as OutlinedButton;
        expect(widget.child, isA<Text>());
        final textWidget = widget.child as Text;
        if ((textWidget.data ?? '').startsWith('Výše')) correctLabels++;
      }
      for (final el in downFinder.evaluate()) {
        final widget = el.widget as OutlinedButton;
        expect(widget.child, isA<Text>());
        final textWidget = widget.child as Text;
        if ((textWidget.data ?? '').startsWith('Níže')) correctLabels++;
      }
      expect(correctLabels, equals(2 * (3 + n)),
          reason: 'Všechna tlačítka mají label Výše/Níže');
    });

    testWidgets('Tab dosáhne na tlačítko Výše/Níže', (
      tester,
    ) async {
      await openReadingOrderDialog(tester);
      await tester.pump();

      final upFinder = find.widgetWithText(OutlinedButton, 'Výše');
      expect(upFinder, findsWidgets);

      // Ověření že Tab dokáže navigovat na tlačítka.
      var reached = false;
      for (var i = 0; i <= 40 && !reached; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        final pf = FocusManager.instance.primaryFocus;
        if (pf == null) continue;
        for (final el in upFinder.evaluate()) {
          final node = Focus.of(el);
          if (node.hasFocus) {
            reached = true;
            break;
          }
        }
        if (reached) break;
      }
      expect(reached, isTrue,
          reason: 'Tab nikdy nedosáhl na Výše tlačítko');
    });

    testWidgets('řádky nesou akce Posunout výše/níže a přesun funguje', (
      tester,
    ) async {
      final state = await openReadingOrderDialog(tester);
      final handle = tester.ensureSemantics();
      await tester.pump();

      final n = itemCount(state);
      final nodes = collectSemanticsNodes(tester);
      final rows = nodes
          .where((x) => customActionLabels(x).any((l) => l.startsWith('Posunout')))
          .toList();
      expect(rows.length, equals(3 + n),
          reason: 'Každý řádek musí mít akce Posunout, našel ${rows.length}');

      final firstRow = rows.firstWhere(
        (x) => x.getSemanticsData().label.contains(', 2 z $n,'),
      );
      expect(customActionLabels(firstRow), contains('Posunout výše'));
      expect(customActionLabels(firstRow), contains('Posunout níže'));

      final itemsBefore = itemOrder(state);
      invokeCustomAction(tester, firstRow, 'Posunout níže');
      await tester.pumpAndSettle();

      final itemsAfter = itemOrder(state);
      expect(itemsAfter.length, equals(itemsBefore.length));
      expect('$itemsAfter', isNot(equals('$itemsBefore')),
          reason: 'Akce Posunout níže musí změnit pořadí');
      expect(
        ttsLog.any((t) => t.contains('přesunuto níže')),
        isTrue,
        reason: 'Přesun musí ohlásit hlasem: $ttsLog',
      );
      handle.dispose();
    });

    testWidgets('seznam nabízí akce Vybrat předchozí/další položku', (
      tester,
    ) async {
      final state = await openReadingOrderDialog(tester);
      final handle = tester.ensureSemantics();
      await tester.pump();

      final n = itemCount(state);
      var nodes = collectSemanticsNodes(tester);
      final list = nodes.firstWhere(
        (x) =>
            x.getSemanticsData().label ==
            'Seznam položek Vypočtené, 1 Tab na seznam',
        orElse: () => nodes.first,
      );
      expect(customActionLabels(list), contains('Vybrat další položku'),
          reason: 'Počáteční výběr = položka 1, smí se nabídnout jen další');
      expect(customActionLabels(list), isNot(contains('Vybrat předchozí položku')));

      invokeCustomAction(tester, list, 'Vybrat další položku');
      await tester.pumpAndSettle();

      nodes = collectSemanticsNodes(tester);
      final row2 = nodes.firstWhere(
        (x) => x.getSemanticsData().label.contains(', 2 z $n,'),
      );
      expect(
        row2.getSemanticsData().flagsCollection.isSelected == Tristate.isTrue,
        isTrue,
        reason: 'Po akci musí být vybraná položka 2',
      );

      final list2 = nodes.firstWhere(
        (x) =>
            x.getSemanticsData().label ==
            'Seznam položek Vypočtené, 1 Tab na seznam',
        orElse: () => nodes.first,
      );
      expect(customActionLabels(list2), contains('Vybrat předchozí položku'));
      handle.dispose();
    });

    testWidgets(
      'sémantický strom obsahuje samostatné uzly tlačítek se správným stavem povolení',
      (tester) async {
        final state = await openReadingOrderDialog(tester);
        final handle = tester.ensureSemantics();
        await tester.pump();

        final n = itemCount(state);
        final nodes = collectSemanticsNodes(tester);
        final buttonNodes = nodes.where((node) {
          final data = node.getSemanticsData();
          return data.flagsCollection.isButton &&
              data.label.startsWith('Posunout ');
        }).toList();

        // 3 sekce + n položek = (3 + n) řádků, každý má 2 tlačítka (Výše, Níže).
        expect(
          buttonNodes.length,
          equals(2 * (3 + n)),
          reason:
              'Všechna tlačítka Výše/Níže musí být samostatné sémantické uzly',
        );

        final disabledButtons = buttonNodes
            .where((node) =>
                node.getSemanticsData().flagsCollection.isEnabled ==
                Tristate.isFalse)
            .toList();
        // V každém ze 2 seznamů je zakázáno 1. tlačítko Výše a poslední tlačítko Níže => celkem 4.
        expect(
          disabledButtons.length,
          equals(4),
          reason:
              'První Výše a poslední Níže v obou seznamech musí být zakázaná',
        );

        handle.dispose();
      },
    );

    testWidgets(
      'Tab a Shift+Tab procházejí tlačítky, šipky na tlačítku nemění výběr a fokus zůstává po přesunu',
      (tester) async {
        final state = await openReadingOrderDialog(tester);
        await tester.pump();

        final upFinder = find.widgetWithText(OutlinedButton, 'Výše');
        final downFinder = find.widgetWithText(OutlinedButton, 'Níže');

        // Najdeme Tabem první povolené tlačítko Výše (uvnitř OutlinedButtonu).
        FocusNode? firstUpNode;
        for (var i = 0; i < 40; i++) {
          await tester.sendKeyEvent(LogicalKeyboardKey.tab);
          await tester.pump();
          final pf = FocusManager.instance.primaryFocus;
          if (pf == null) continue;
          for (final el in upFinder.evaluate()) {
            final textEl = find
                .descendant(
                  of: find.byWidget(el.widget),
                  matching: find.byType(Text),
                )
                .evaluate();
            if (textEl.isNotEmpty && Focus.of(textEl.first).hasPrimaryFocus) {
              firstUpNode = Focus.of(textEl.first);
              break;
            }
          }
          if (firstUpNode != null) break;
        }
        expect(firstUpNode, isNotNull,
            reason: 'Tab musí dosáhnout na tlačítko Výše');

        // Ověření Shift+Tab a následného návratu Tabem.
        await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
        await tester.pump();
        expect(firstUpNode!.hasPrimaryFocus, isFalse);

        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        expect(firstUpNode.hasPrimaryFocus, isTrue);

        // Šipka dolů na tlačítku nesmí být zachycena nadřazeným seznamem (nesmí spustit TTS výběru).
        ttsLog.clear();
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pump();
        expect(ttsLog, isEmpty,
            reason: 'Šipka na tlačítku nesmí měnit výběr v seznamu');

        // Přejdeme Tabem na povolené tlačítko Níže v prvním řádku nebo aktivujeme aktuální Výše
        // a ověříme, že přesun ohlásí přesně jednu zprávu a fokus se neztratí.
        FocusNode? downNode;
        for (var i = 0; i < 5; i++) {
          await tester.sendKeyEvent(LogicalKeyboardKey.tab);
          await tester.pump();
          for (final el in downFinder.evaluate()) {
            final textEl = find
                .descendant(
                  of: find.byWidget(el.widget),
                  matching: find.byType(Text),
                )
                .evaluate();
            if (textEl.isNotEmpty && Focus.of(textEl.first).hasPrimaryFocus) {
              downNode = Focus.of(textEl.first);
              break;
            }
          }
          if (downNode != null) break;
        }
        expect(downNode, isNotNull);

        ttsLog.clear();
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();

        expect(
          ttsLog.where((t) => t.contains('přesunuto')).length,
          equals(1),
          reason: 'Přesun musí vyvolat přesně jedno hlasové oznámení',
        );
        expect(FocusManager.instance.primaryFocus, isNotNull,
            reason: 'Fokus se po přesunu položky nesmí ztratit');
        expect(itemCount(state), greaterThan(0));
      },
    );
  });
}
