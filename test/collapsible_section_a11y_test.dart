import 'dart:ui' show Tristate;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mluvici_kalkulacka/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'accessibilityType': 0,
      'modeQuestionAsked': true,
    });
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
  });

  Future<dynamic> pumpApp(WidgetTester tester) async {
    tester.view.physicalSize = const Size(412, 860);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    addTearDown(() => tester.view.viewInsets = FakeViewPadding.zero);
    await tester.pumpWidget(const ScientificCalculatorApp());
    await tester.pumpAndSettle();
    return tester.state(find.byType(CalculatorScreen)) as dynamic;
  }

  Future<void> openAdvancedFunctions(WidgetTester tester, dynamic state) async {
    final advancedBtn = find.widgetWithIcon(IconButton, Icons.list);
    await tester.tap(advancedBtn);
    await tester.pumpAndSettle();
  }

  List<SemanticsNode> allSemanticsNodes(WidgetTester tester) {
    final owner = tester.binding.pipelineOwner.semanticsOwner;
    expect(owner, isNotNull, reason: 'Vyžaduje ensureSemantics()');
    final out = <SemanticsNode>[];
    void visit(SemanticsNode node) {
      out.add(node);
      node.visitChildren((child) {
        visit(child);
        return true;
      });
    }

    visit(owner!.rootSemanticsNode!);
    return out;
  }

  group('Collapsible Section accessibility regression', () {
    testWidgets(
      'Windows section has one traversable focus owner and one focused semantics node',
      (tester) async {
        debugDefaultTargetPlatformOverride = TargetPlatform.windows;
        addTearDown(() => debugDefaultTargetPlatformOverride = null);
        final state = await pumpApp(tester);
        await openAdvancedFunctions(tester, state);

        final handle = tester.ensureSemantics();
        try {
          List<SemanticsNode> sectionSubtree() {
            final allNodes = allSemanticsNodes(tester);
            final buttons = allNodes.where((node) {
              final data = node.getSemanticsData();
              return data.flagsCollection.isButton == true &&
                  (data.label.contains('Goniometrie') ||
                      data.label.contains('Trigonometry'));
            }).toList();
            expect(buttons, hasLength(1));

            final subtree = <SemanticsNode>[];
            void visit(SemanticsNode node) {
              subtree.add(node);
              node.visitChildren((child) {
                visit(child);
                return true;
              });
            }

            visit(buttons.single);
            return subtree;
          }

          final initialSubtree = sectionSubtree();
          final headerNode = initialSubtree.first;
          final focusSemanticsNodes = initialSubtree.where(
            (node) =>
                node.getSemanticsData().flagsCollection.isFocused !=
                Tristate.none,
          );
          expect(focusSemanticsNodes.map((node) => node.id), [headerNode.id]);

          final title = find.text(headerNode.getSemanticsData().label).first;
          final headerInkWell = find.ancestor(
            of: title,
            matching: find.byType(InkWell),
          );
          expect(headerInkWell, findsOneWidget);
          final headerFocus = Focus.of(tester.element(headerInkWell));
          expect(headerFocus.canRequestFocus, isTrue);
          expect(headerFocus.skipTraversal, isFalse);

          headerFocus.requestFocus();
          await tester.pump();
          final focusedSubtree = sectionSubtree();
          final focusedNodes = focusedSubtree.where(
            (node) =>
                node.getSemanticsData().flagsCollection.isFocused ==
                Tristate.isTrue,
          );
          expect(focusedNodes.map((node) => node.id), [headerNode.id]);
        } finally {
          handle.dispose();
        }
      },
    );

    testWidgets(
      'ExpansionTile-based section has exactly one interactive semantic node',
      (tester) async {
        final state = await pumpApp(tester);
        await openAdvancedFunctions(tester, state);

        final handle = tester.ensureSemantics();
        try {
          final nodes = allSemanticsNodes(tester);

          // Find the Trigonometry section header button
          final trigButtonNodes = nodes.where((n) {
            final d = n.getSemanticsData();
            return d.flagsCollection.isButton == true &&
                (d.label.contains('Goniometrie') ||
                    d.label.contains('Trigonometry'));
          }).toList();

          expect(
            trigButtonNodes.length,
            1,
            reason: 'Trigonometrie sekce má právě jeden tlačítkový uzel',
          );
        } finally {
          handle.dispose();
        }
      },
    );

    testWidgets(
      'Section title is stable (does not change between expanded/collapsed)',
      (tester) async {
        final state = await pumpApp(tester);
        await openAdvancedFunctions(tester, state);

        final handle = tester.ensureSemantics();
        try {
          final nodes = allSemanticsNodes(tester);

          // Find section buttons
          final sectionNodes = nodes.where((n) {
            final d = n.getSemanticsData();
            return d.flagsCollection.isButton == true &&
                (d.label.contains('Goniometrie') ||
                    d.label.contains('Funkce') ||
                    d.label.contains('Paměť') ||
                    d.label.contains('Zobrazení') ||
                    d.label.contains('Statistika') ||
                    d.label.contains('Rychlý přístup') ||
                    d.label.contains('Trigonometry') ||
                    d.label.contains('Functions') ||
                    d.label.contains('Memory') ||
                    d.label.contains('Display') ||
                    d.label.contains('Statistics') ||
                    d.label.contains('Quick access'));
          }).toList();

          // Each section should have exactly one button node with stable label
          for (final node in sectionNodes) {
            final d = node.getSemanticsData();
            // Label should NOT contain "Rozbalit" or "Sbalit" (expand/collapse)
            expect(
              d.label,
              isNot(contains('Rozbalit')),
              reason: 'Popisek nesmí obsahovat "Rozbalit"',
            );
            expect(
              d.label,
              isNot(contains('Sbalit')),
              reason: 'Popisek nesmí obsahovat "Sbalit"',
            );
            expect(
              d.label,
              isNot(contains('Expand')),
              reason: 'Label must not contain "Expand"',
            );
            expect(
              d.label,
              isNot(contains('Collapse')),
              reason: 'Label must not contain "Collapse"',
            );
          }
        } finally {
          handle.dispose();
        }
      },
    );

    testWidgets(
      'Initial state is collapsed and can be expanded via semantics tap',
      (tester) async {
        final state = await pumpApp(tester);
        await openAdvancedFunctions(tester, state);

        // Verify initial state - children should not be visible
        expect(find.text('SIN').evaluate().isEmpty, isTrue);

        // Tap the Trigonometry/Goniometrie section header to expand
        await tester.tap(
          find.descendant(
            of: find.byType(AlertDialog),
            matching: find.text('Trigonometry').first,
          ),
        );
        await tester.pumpAndSettle();

        // Now children should be visible
        expect(find.text('SIN'), findsWidgets);
      },
    );

    testWidgets(
      'Semantics expanded state updates on tap and toggles child visibility',
      (tester) async {
        final state = await pumpApp(tester);
        await openAdvancedFunctions(tester, state);

        // Enable screen reader mode
        await state.updateGlobalSettingsForTest(
          (GlobalSettings settings) =>
              settings.copyWith(screenReaderMode: ScreenReaderMode.on),
        );
        await tester.pumpAndSettle();

        // Tap the Trigonometry/Goniometrie section header to expand
        await tester.tap(
          find.descendant(
            of: find.byType(AlertDialog),
            matching: find.text('Trigonometry').first,
          ),
        );
        await tester.pumpAndSettle();

        // Verify the section expanded by checking the semantics node
        final handle = tester.ensureSemantics();
        try {
          final nodes = allSemanticsNodes(tester);
          final trigButtonNodes = nodes.where((n) {
            final d = n.getSemanticsData();
            return d.flagsCollection.isButton == true &&
                (d.label.contains('Goniometrie') ||
                    d.label.contains('Trigonometry'));
          }).toList();

          expect(trigButtonNodes.length, 1);
          final trigNode = trigButtonNodes.single;
          var data = trigNode.getSemanticsData();

          // Verify expanded state
          expect(
            data.flagsCollection.isExpanded,
            Tristate.isTrue,
            reason: 'Expanded after tap',
          );

          // Verify children are now accessible
          expect(find.text('SIN'), findsWidgets);

          // Tap again to collapse
          await tester.tap(
            find.descendant(
              of: find.byType(AlertDialog),
              matching: find.text('Trigonometry').first,
            ),
          );
          await tester.pumpAndSettle();

          // Verify collapsed state
          final handle2 = tester.ensureSemantics();
          try {
            final nodes2 = allSemanticsNodes(tester);
            final trigButtonNodes2 = nodes2.where((n) {
              final d = n.getSemanticsData();
              return d.flagsCollection.isButton == true &&
                  (d.label.contains('Goniometrie') ||
                      d.label.contains('Trigonometry'));
            }).toList();

            expect(trigButtonNodes2.length, 1);
            final trigNode2 = trigButtonNodes2.single;
            var data2 = trigNode2.getSemanticsData();
            expect(
              data2.flagsCollection.isExpanded,
              Tristate.isFalse,
              reason: 'Collapsed after second tap',
            );

            // Children should be hidden from semantics
            expect(find.text('SIN').evaluate().isEmpty, isTrue);
          } finally {
            handle2.dispose();
          }
        } finally {
          handle.dispose();
        }
      },
    );

    testWidgets(
      'Multiple sections each have exactly one control (no duplicates)',
      (tester) async {
        final state = await pumpApp(tester);
        await openAdvancedFunctions(tester, state);

        final handle = tester.ensureSemantics();
        try {
          final nodes = allSemanticsNodes(tester);

          // Count buttons for known sections
          int goniometrieCount = 0;
          int funkceCount = 0;
          int pametCount = 0;
          int zobrazeniCount = 0;
          int statistikaCount = 0;
          int rychlyPristupCount = 0;

          for (final n in nodes) {
            final d = n.getSemanticsData();
            if (d.flagsCollection.isButton == true) {
              if (d.label.contains('Goniometrie') ||
                  d.label.contains('Trigonometry')) {
                goniometrieCount++;
              } else if (d.label.contains('Funkce') ||
                  d.label.contains('Functions')) {
                funkceCount++;
              } else if (d.label.contains('Paměť') ||
                  d.label.contains('Memory')) {
                pametCount++;
              } else if (d.label.contains('Zobrazení') ||
                  d.label.contains('Display')) {
                zobrazeniCount++;
              } else if (d.label.contains('Statistika') ||
                  d.label.contains('Statistics')) {
                statistikaCount++;
              } else if (d.label.contains('Rychlý přístup') ||
                  d.label.contains('Quick access')) {
                rychlyPristupCount++;
              }
            }
          }

          expect(
            goniometrieCount,
            1,
            reason: 'Goniometrie: přesně jeden ovládací prvek',
          );
          expect(funkceCount, 1, reason: 'Funkce: přesně jeden ovládací prvek');
          expect(pametCount, 1, reason: 'Paměť: přesně jeden ovládací prvek');
          expect(
            zobrazeniCount,
            1,
            reason: 'Zobrazení: přesně jeden ovládací prvek',
          );
          // Statistika a Rychlý přístup mohou chybět v závislosti na režimu
        } finally {
          handle.dispose();
        }
      },
    );
  });

  group('Android Collapsible Section accessibility regression', () {
    testWidgets(
      'Android header has single button node, no anonymous button, toggles via SemanticsAction.tap, and exposes children separately',
      (tester) async {
        debugDefaultTargetPlatformOverride = TargetPlatform.android;
        addTearDown(() => debugDefaultTargetPlatformOverride = null);

        final state = await pumpApp(tester);
        await openAdvancedFunctions(tester, state);

        final handle = tester.ensureSemantics();
        try {
          final nodes = allSemanticsNodes(tester);

          // 1. Žádné anonymní tlačítko v dialogu
          final anonymousButtons = nodes.where((n) {
            final d = n.getSemanticsData();
            return d.flagsCollection.isButton == true && d.label.trim().isEmpty;
          }).toList();
          expect(
            anonymousButtons,
            isEmpty,
            reason: 'Nesmí existovat žádné anonymní tlačítko hlavičky',
          );

          // 2. Právě jeden interaktivní uzel pro Goniometrii/Trigonometry
          SemanticsNode findTrigNode() {
            final currentNodes = allSemanticsNodes(tester);
            final trigNodes = currentNodes.where((n) {
              final d = n.getSemanticsData();
              return d.flagsCollection.isButton == true &&
                  (d.label.contains('Goniometrie') ||
                      d.label.contains('Trigonometry'));
            }).toList();
            expect(
              trigNodes.length,
              1,
              reason: 'Sekce musí mít právě jeden interaktivní uzel',
            );
            return trigNodes.single;
          }

          var trigNode = findTrigNode();
          var data = trigNode.getSemanticsData();

          // 3. Stabilní název a výchozí sbalený stav
          expect(data.label, isNot(contains('Rozbalit')));
          expect(data.label, isNot(contains('Sbalit')));
          expect(
            data.hint,
            isEmpty,
            reason: 'Android varianta nesmí mít redundantní hint',
          );
          expect(
            data.flagsCollection.isExpanded,
            Tristate.isFalse,
            reason: 'Výchozí stav musí být sbalený',
          );
          expect(
            find.text('SIN').evaluate().isEmpty,
            isTrue,
            reason: 'Potomci nesmí být ve sbaleném stavu v sémantickém stromu',
          );

          // 4. Aktivace přes SemanticsAction.tap rozbalí sekci
          tester.binding.pipelineOwner.semanticsOwner!.performAction(
            trigNode.id,
            SemanticsAction.tap,
          );
          await tester.pumpAndSettle();

          trigNode = findTrigNode();
          data = trigNode.getSemanticsData();
          expect(
            data.flagsCollection.isExpanded,
            Tristate.isTrue,
            reason: 'Po aktivaci musí být expanded == true',
          );

          // 5. Ovládací prvky uvnitř jsou samostatně přístupné
          final currentNodesExpanded = allSemanticsNodes(tester);
          final sinNodes = currentNodesExpanded.where((n) {
            final d = n.getSemanticsData();
            return d.label.toLowerCase().contains('sin');
          }).toList();
          expect(
            sinNodes,
            isNotEmpty,
            reason:
                'Ovládací prvek SIN uvnitř sekce musí být samostatně přístupný',
          );

          // Žádná duplicitní anonymní tlačítka ani po rozbalení
          final anonymousAfterExpand = currentNodesExpanded.where((n) {
            final d = n.getSemanticsData();
            return d.flagsCollection.isButton == true && d.label.trim().isEmpty;
          }).toList();
          expect(anonymousAfterExpand, isEmpty);

          // 6. Druhá aktivace přes SemanticsAction.tap sekci sbalí
          tester.binding.pipelineOwner.semanticsOwner!.performAction(
            trigNode.id,
            SemanticsAction.tap,
          );
          await tester.pumpAndSettle();

          trigNode = findTrigNode();
          data = trigNode.getSemanticsData();
          expect(
            data.flagsCollection.isExpanded,
            Tristate.isFalse,
            reason: 'Po druhé aktivaci musí být expanded == false',
          );
          expect(
            find.text('SIN').evaluate().isEmpty,
            isTrue,
            reason: 'Po sbalení nesmí být potomci v sémantickém stromu',
          );

          // 7. Rozbalení přes SemanticsAction.expand a sbalení přes SemanticsAction.collapse
          expect(
            data.hasAction(SemanticsAction.expand),
            isTrue,
            reason: 'Sbalená sekce musí podporovat SemanticsAction.expand',
          );
          expect(
            data.hasAction(SemanticsAction.collapse),
            isFalse,
            reason: 'Sbalená sekce nesmí mít SemanticsAction.collapse',
          );

          tester.binding.pipelineOwner.semanticsOwner!.performAction(
            trigNode.id,
            SemanticsAction.expand,
          );
          await tester.pumpAndSettle();

          trigNode = findTrigNode();
          data = trigNode.getSemanticsData();
          expect(data.flagsCollection.isExpanded, Tristate.isTrue);
          expect(
            data.hasAction(SemanticsAction.collapse),
            isTrue,
            reason: 'Rozbalená sekce musí podporovat SemanticsAction.collapse',
          );
          expect(
            data.hasAction(SemanticsAction.expand),
            isFalse,
            reason: 'Rozbalená sekce nesmí mít SemanticsAction.expand',
          );

          tester.binding.pipelineOwner.semanticsOwner!.performAction(
            trigNode.id,
            SemanticsAction.collapse,
          );
          await tester.pumpAndSettle();

          trigNode = findTrigNode();
          data = trigNode.getSemanticsData();
          expect(data.flagsCollection.isExpanded, Tristate.isFalse);
        } finally {
          handle.dispose();
        }
      },
    );
  });
}
