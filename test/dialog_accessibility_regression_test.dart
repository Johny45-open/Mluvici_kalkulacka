import 'dart:ui' show Tristate;

import 'package:flutter/foundation.dart'
    show debugDefaultTargetPlatformOverride;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mluvici_kalkulacka/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final List<String> ttsLog = <String>[];

  setUp(() {
    ttsLog.clear();
    SharedPreferences.setMockInitialValues(<String, Object>{
      'modeQuestionAsked': true,
    });
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('flutter_tts'), (
          MethodCall call,
        ) async {
          if (call.method == 'speak') {
            ttsLog.add(call.arguments as String? ?? '');
          }
          return 1;
        });
  });

  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('flutter_tts'), null);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockDecodedMessageHandler<dynamic>(
          SystemChannels.accessibility,
          null,
        );
  });

  List<String> captureWindowsAnnouncements() {
    final announcements = <String>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockDecodedMessageHandler<dynamic>(SystemChannels.accessibility, (
          dynamic message,
        ) async {
          if (message is Map && message['type'] == 'announce') {
            final data = message['data'];
            if (data is Map && data['message'] is String) {
              announcements.add(data['message'] as String);
            }
          }
          return null;
        });
    return announcements;
  }

  Future<dynamic> pumpApp(
    WidgetTester tester, {
    required ScreenReaderMode mode,
  }) async {
    await tester.pumpWidget(
      const ScientificCalculatorApp(locale: Locale('cs')),
    );
    await tester.pump();
    final state = tester.state(find.byType(CalculatorScreen)) as dynamic;
    state.updateGlobalSettingsForTest(
      (GlobalSettings s) =>
          s.copyWith(screenReaderMode: mode, ttsEnabled: true),
    );
    await tester.pump(const Duration(seconds: 1));
    ttsLog.clear();
    return state;
  }

  group('Regrese přístupnosti dialogů (Windows)', () {
    testWidgets(
      'Android + ON: prázdná historie publikuje jedno oznámení do dialogového live regionu',
      (tester) async {
        debugDefaultTargetPlatformOverride = TargetPlatform.android;
        addTearDown(() => debugDefaultTargetPlatformOverride = null);
        final semantics = tester.ensureSemantics();
        final focusEvents = <Map<Object?, Object?>>[];
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockDecodedMessageHandler<dynamic>(
              SystemChannels.accessibility,
              (dynamic message) async {
                if (message is Map && message['type'] == 'focus') {
                  focusEvents.add(Map<Object?, Object?>.from(message));
                }
                return null;
              },
            );
        addTearDown(() {
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
              .setMockDecodedMessageHandler<dynamic>(
                SystemChannels.accessibility,
                null,
              );
        });

        final state = await pumpApp(tester, mode: ScreenReaderMode.on);
        final announcementsBefore =
            state.publishedAnnouncementCountForTest as int;
        ttsLog.clear();
        state.showHistoryDialogForTest();
        await tester.pumpAndSettle();

        final emptyText = find.text('Historie je prázdná.');
        expect(emptyText, findsOneWidget);
        final tree =
            tester.binding.pipelineOwner.semanticsOwner!.rootSemanticsNode!;
        var emptyStateAccessible = false;
        void visit(SemanticsNode node) {
          if (node.getSemanticsData().label.contains('Historie je prázdná.')) {
            emptyStateAccessible = true;
          }
          node.visitChildren((child) {
            visit(child);
            return true;
          });
        }

        visit(tree);
        expect(emptyStateAccessible, isTrue);
        expect(
          state.publishedAnnouncementCountForTest,
          announcementsBefore + 1,
        );
        expect(state.lastAnnouncementForTest, 'Historie je prázdná.');
        final liveRegion = find.byKey(
          const ValueKey<String>('dialog_announcement_live_region'),
        );
        expect(liveRegion, findsOneWidget);
        final liveData = tester.getSemantics(liveRegion).getSemanticsData();
        expect(liveData.label, 'Historie je prázdná.');
        expect(liveData.hasFlag(SemanticsFlag.isLiveRegion), isTrue);
        expect(focusEvents, isEmpty);
        expect(ttsLog, isEmpty);
        await tester.pump(const Duration(seconds: 5));
        expect(
          find.byKey(const ValueKey<String>('dialog_announcement_live_region')),
          findsNothing,
        );
        expect(find.text('Historie je prázdná.'), findsOneWidget);
        expect(
          state.publishedAnnouncementCountForTest,
          announcementsBefore + 1,
        );
        expect(tester.takeException(), isNull);
        semantics.dispose();
      },
    );

    testWidgets(
      'Android + OFF: prázdná historie zazní jednou přes vlastní TTS',
      (tester) async {
        debugDefaultTargetPlatformOverride = TargetPlatform.android;
        addTearDown(() => debugDefaultTargetPlatformOverride = null);
        final events = <Map<Object?, Object?>>[];
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockDecodedMessageHandler<dynamic>(
              SystemChannels.accessibility,
              (dynamic message) async {
                if (message is Map && message['type'] == 'focus') {
                  events.add(Map<Object?, Object?>.from(message));
                }
                return null;
              },
            );
        addTearDown(() {
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
              .setMockDecodedMessageHandler<dynamic>(
                SystemChannels.accessibility,
                null,
              );
        });

        final state = await pumpApp(tester, mode: ScreenReaderMode.off);
        state.showHistoryDialogForTest();
        await tester.pumpAndSettle();

        expect(ttsLog, hasLength(1));
        expect(ttsLog.single, 'Historie je prázdná.');
        expect(events, isEmpty);
      },
    );

    testWidgets('Android + ON: neprázdná historie nemění přístupnostní fokus', (
      tester,
    ) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      final events = <Map<Object?, Object?>>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockDecodedMessageHandler<dynamic>(SystemChannels.accessibility, (
            dynamic message,
          ) async {
            if (message is Map && message['type'] == 'focus') {
              events.add(Map<Object?, Object?>.from(message));
            }
            return null;
          });
      addTearDown(() {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockDecodedMessageHandler<dynamic>(
              SystemChannels.accessibility,
              null,
            );
      });

      final state = await pumpApp(tester, mode: ScreenReaderMode.on);
      state.addHistoryEntryForTest(
        CalculationHistoryEntry(expression: '2+2', numericResult: '4'),
      );
      final announcementsBefore =
          state.publishedAnnouncementCountForTest as int;
      state.showHistoryDialogForTest();
      await tester.pumpAndSettle();

      expect(find.text('Historie je prázdná.'), findsNothing);
      expect(events, isEmpty);
      expect(state.publishedAnnouncementCountForTest, announcementsBefore);
      expect(ttsLog, isEmpty);
    });

    testWidgets('Android + AUTO: detekovaný TalkBack použije live region', (
      tester,
    ) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      const accessibilityChannel = MethodChannel(
        'com.example.mluvici_kalkulacka/accessibility',
      );
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(
        accessibilityChannel,
        (_) async => true,
      );
      addTearDown(
        () => messenger.setMockMethodCallHandler(accessibilityChannel, null),
      );

      final state = await pumpApp(tester, mode: ScreenReaderMode.auto);
      await state.refreshAccessibilityStateForTest();
      expect(state.isScreenReaderActiveForTest, isTrue);
      final before = state.publishedAnnouncementCountForTest as int;
      state.showHistoryDialogForTest();
      await tester.pumpAndSettle();

      expect(state.publishedAnnouncementCountForTest, before + 1);
      expect(
        tester
            .getSemantics(
              find.byKey(
                const ValueKey<String>('dialog_announcement_live_region'),
              ),
            )
            .getSemanticsData()
            .label,
        'Historie je prázdná.',
      );
      expect(ttsLog, isEmpty);
    });

    testWidgets(
      'Android: zavření před callbackem zruší fokus prázdného stavu',
      (tester) async {
        debugDefaultTargetPlatformOverride = TargetPlatform.android;
        addTearDown(() => debugDefaultTargetPlatformOverride = null);
        final events = <Map<Object?, Object?>>[];
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockDecodedMessageHandler<dynamic>(
              SystemChannels.accessibility,
              (dynamic message) async {
                if (message is Map && message['type'] == 'focus') {
                  events.add(Map<Object?, Object?>.from(message));
                }
                return null;
              },
            );
        addTearDown(() {
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
              .setMockDecodedMessageHandler<dynamic>(
                SystemChannels.accessibility,
                null,
              );
        });

        final state = await pumpApp(tester, mode: ScreenReaderMode.on);
        state.showHistoryDialogForTest();
        await tester.pump();
        Navigator.of(state.contextForTest as BuildContext).pop();
        await tester.pumpAndSettle();

        expect(find.byType(AlertDialog), findsNothing);
        expect(events, isEmpty);
        expect(ttsLog, isEmpty);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Windows + ON: Nápověda po ustálení fokusu odešle celý obsah každé karty přes accessibility kanál',
      (tester) async {
        debugDefaultTargetPlatformOverride = TargetPlatform.windows;
        addTearDown(() => debugDefaultTargetPlatformOverride = null);
        final announcements = captureWindowsAnnouncements();
        final state = await pumpApp(tester, mode: ScreenReaderMode.on);

        state.showTutorialDialogForTest();
        await tester.pumpAndSettle();
        await tester.pump(const Duration(milliseconds: 300));

        final openingMessages = announcements
            .where((message) => message.contains('Návod otevřen.'))
            .toList();
        expect(openingMessages, hasLength(1));
        expect(openingMessages.single, contains('Základní ovládání:'));
        expect(openingMessages.single, contains('Globální zkratky:'));
        expect(ttsLog, isEmpty);

        announcements.clear();
        await tester.tap(find.text('Čtečka obrazovky'));
        await tester.pumpAndSettle();
        await tester.pump(const Duration(milliseconds: 300));

        final selectedMessages = announcements
            .where((message) => message.startsWith('Karta 2 z 11:'))
            .toList();
        expect(selectedMessages, hasLength(1));
        expect(selectedMessages.single, contains('Režim čtečky obrazovky'));
        expect(selectedMessages.single, contains('Omezení a tipy:'));
        expect(ttsLog, isEmpty);
      },
    );

    testWidgets(
      'Globální nastavení má jednu zastávku Tab, ovládá se klávesnicí a zachovává sémantiku',
      (tester) async {
        debugDefaultTargetPlatformOverride = TargetPlatform.windows;
        addTearDown(() => debugDefaultTargetPlatformOverride = null);
        final semantics = tester.ensureSemantics();
        try {
          final state = await pumpApp(tester, mode: ScreenReaderMode.off);
          state.showAccessibilityDialogForTest();
          await tester.pumpAndSettle();

          final headerText = find.text('Globální nastavení').first;
          final headerInkWell = find.ancestor(
            of: headerText,
            matching: find.byType(InkWell),
          );
          expect(headerInkWell, findsOneWidget);
          final headerFocus = Focus.of(tester.element(headerInkWell));
          expect(headerFocus.canRequestFocus, isTrue);
          expect(headerFocus.skipTraversal, isFalse);

          List<SemanticsNode> allSemanticsNodes() {
            final root =
                tester.binding.pipelineOwner.semanticsOwner!.rootSemanticsNode!;
            final nodes = <SemanticsNode>[];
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

          SemanticsNode findHeaderButtonNode() {
            final nodes = allSemanticsNodes().where((node) {
              final data = node.getSemanticsData();
              return data.label == 'Globální nastavení' &&
                  data.flagsCollection.isButton == true;
            }).toList();
            expect(nodes, hasLength(1));
            return nodes.single;
          }

          List<SemanticsNode> headerSubtreeNodes() {
            final nodes = <SemanticsNode>[];
            void visit(SemanticsNode node) {
              nodes.add(node);
              node.visitChildren((child) {
                visit(child);
                return true;
              });
            }

            visit(findHeaderButtonNode());
            return nodes;
          }

          void expectOneFocusedSemanticsNodeOnHeader() {
            final headerNode = findHeaderButtonNode();
            final focusNodes = headerSubtreeNodes().where(
              (node) =>
                  node.getSemanticsData().flagsCollection.isFocused !=
                  Tristate.none,
            );
            expect(focusNodes.map((node) => node.id), [headerNode.id]);
          }

          final headerSemantics = find.byWidgetPredicate(
            (widget) =>
                widget is Semantics &&
                widget.properties.label == 'Globální nastavení',
          );
          final semanticsData = tester
              .getSemantics(headerSemantics)
              .getSemanticsData();
          expect(semanticsData.label, 'Globální nastavení');
          expect(semanticsData.flagsCollection.isButton, isTrue);
          expect(semanticsData.flagsCollection.isExpanded, Tristate.isFalse);
          expect(semanticsData.hasAction(SemanticsAction.tap), isTrue);
          expect(semanticsData.hasAction(SemanticsAction.expand), isTrue);
          expectOneFocusedSemanticsNodeOnHeader();
          expect(
            find.byType(DropdownButtonFormField<CalculatorMode>),
            findsNothing,
            reason: 'Obsah sbalené sekce nesmí být dostupný.',
          );

          // Z hlavičky získáme skutečný předchozí cíl traversal; návrat na
          // hlavičku pak musí vyžadovat právě jeden běžný Tab.
          headerFocus.requestFocus();
          await tester.pump();
          await tester.sendKeyDownEvent(LogicalKeyboardKey.shift);
          await tester.sendKeyEvent(LogicalKeyboardKey.tab);
          await tester.sendKeyUpEvent(LogicalKeyboardKey.shift);
          await tester.pump();
          final previousFocus = FocusManager.instance.primaryFocus;
          expect(previousFocus, isNotNull);
          expect(previousFocus, isNot(headerFocus));

          await tester.sendKeyEvent(LogicalKeyboardKey.tab);
          await tester.pump();
          expect(FocusManager.instance.primaryFocus, same(headerFocus));
          expectOneFocusedSemanticsNodeOnHeader();

          await tester.sendKeyEvent(LogicalKeyboardKey.tab);
          await tester.pump();
          final nextFocus = FocusManager.instance.primaryFocus;
          expect(nextFocus, isNotNull);
          expect(nextFocus, isNot(headerFocus));

          await tester.sendKeyDownEvent(LogicalKeyboardKey.shift);
          await tester.sendKeyEvent(LogicalKeyboardKey.tab);
          await tester.sendKeyUpEvent(LogicalKeyboardKey.shift);
          await tester.pump();
          expect(FocusManager.instance.primaryFocus, same(headerFocus));

          await tester.sendKeyEvent(LogicalKeyboardKey.enter);
          await tester.pumpAndSettle();
          expect(
            find.byType(DropdownButtonFormField<CalculatorMode>),
            findsOneWidget,
          );
          var expandedData = tester
              .getSemantics(headerSemantics)
              .getSemanticsData();
          expect(expandedData.flagsCollection.isExpanded, Tristate.isTrue);
          expect(expandedData.hasAction(SemanticsAction.collapse), isTrue);
          expect(expandedData.hasAction(SemanticsAction.expand), isFalse);
          expect(FocusManager.instance.primaryFocus, same(headerFocus));
          expectOneFocusedSemanticsNodeOnHeader();

          await tester.sendKeyEvent(LogicalKeyboardKey.tab);
          await tester.pump();
          final firstChildFocusContext =
              FocusManager.instance.primaryFocus?.context;
          expect(
            firstChildFocusContext
                ?.findAncestorWidgetOfExactType<SegmentedButton<ThemeMode>>(),
            isNotNull,
            reason:
                'Tab z hlavičky má přejít na první globální ovládací prvek.',
          );
          await tester.sendKeyDownEvent(LogicalKeyboardKey.shift);
          await tester.sendKeyEvent(LogicalKeyboardKey.tab);
          await tester.sendKeyUpEvent(LogicalKeyboardKey.shift);
          await tester.pump();
          expect(FocusManager.instance.primaryFocus, same(headerFocus));

          await tester.sendKeyEvent(LogicalKeyboardKey.space);
          await tester.pumpAndSettle();
          expect(
            find.byType(DropdownButtonFormField<CalculatorMode>),
            findsNothing,
          );
          var collapsedData = tester
              .getSemantics(headerSemantics)
              .getSemanticsData();
          expect(collapsedData.flagsCollection.isExpanded, Tristate.isFalse);
          expect(FocusManager.instance.primaryFocus, same(headerFocus));
          expectOneFocusedSemanticsNodeOnHeader();

          await tester.sendKeyEvent(LogicalKeyboardKey.space);
          await tester.pumpAndSettle();
          expect(
            find.byType(DropdownButtonFormField<CalculatorMode>),
            findsOneWidget,
          );
          expandedData = tester
              .getSemantics(headerSemantics)
              .getSemanticsData();
          expect(expandedData.flagsCollection.isExpanded, Tristate.isTrue);
          expect(FocusManager.instance.primaryFocus, same(headerFocus));
          expectOneFocusedSemanticsNodeOnHeader();
          expect(tester.takeException(), isNull);
        } finally {
          semantics.dispose();
        }
      },
    );

    testWidgets('Globální nastavení zůstává otevřené po změnách hodnot', (
      tester,
    ) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      final semantics = tester.ensureSemantics();
      final state = await pumpApp(tester, mode: ScreenReaderMode.off);
      state.showAccessibilityDialogForTest();
      await tester.pumpAndSettle();

      await tester.tap(find.text('Globální nastavení').first);
      await tester.pumpAndSettle();
      expect(
        find.byType(DropdownButtonFormField<CalculatorMode>),
        findsOneWidget,
      );

      final startup = find.byType(DropdownButtonFormField<CalculatorMode>);
      await tester.ensureVisible(startup);
      tester
          .widget<DropdownButtonFormField<CalculatorMode>>(startup)
          .onChanged!(CalculatorMode.electrician);
      await tester.pumpAndSettle();
      expect(
        find.byType(DropdownButtonFormField<CalculatorMode>),
        findsOneWidget,
      );

      final calculation = find.byType(
        DropdownButtonFormField<ElectricianCalculation>,
      );
      await tester.ensureVisible(calculation);
      tester
          .widget<DropdownButtonFormField<ElectricianCalculation>>(calculation)
          .onChanged!(ElectricianCalculation.values.last);
      await tester.pumpAndSettle();
      expect(calculation, findsOneWidget);

      final focusableControls = find.byType(SegmentedButton<ThemeMode>);
      await tester.ensureVisible(focusableControls);
      tester
          .widget<SegmentedButton<ThemeMode>>(focusableControls)
          .onSelectionChanged!({ThemeMode.dark});
      await tester.pumpAndSettle();
      expect(calculation, findsOneWidget);

      // Fokus zůstává na ovládacím prvku při překreslení nastavení.
      expect(FocusManager.instance.primaryFocus, isNotNull);

      final globalHeader = find.text('Globální nastavení').first;
      final globalHeaderSemantics = find.byWidgetPredicate(
        (widget) =>
            widget is Semantics &&
            widget.properties.label == 'Globální nastavení',
      );
      await tester.ensureVisible(globalHeader);
      await tester.pumpAndSettle();
      final semanticsData = tester
          .getSemantics(globalHeaderSemantics)
          .getSemanticsData();
      expect(semanticsData.hasAction(SemanticsAction.tap), isTrue);
      expect(semanticsData.hasFlag(SemanticsFlag.isButton), isTrue);
      expect(semanticsData.hasFlag(SemanticsFlag.hasExpandedState), isTrue);
      expect(
        find.byType(DropdownButtonFormField<CalculatorMode>),
        findsOneWidget,
      );
      expect(
        find.byType(DropdownButtonFormField<ElectricianCalculation>),
        findsOneWidget,
      );
      await tester.tap(globalHeader);
      await tester.pumpAndSettle();
      expect(calculation, findsNothing);
      await tester.tap(globalHeader);
      await tester.pumpAndSettle();
      expect(calculation, findsOneWidget);
      expect(tester.takeException(), isNull);
      semantics.dispose();
    });

    testWidgets(
      'Windows + ON: otevření prázdné historie oznamuje přes SystemChannels.accessibility a bez TTS',
      (tester) async {
        debugDefaultTargetPlatformOverride = TargetPlatform.windows;
        addTearDown(() => debugDefaultTargetPlatformOverride = null);
        final announcements = captureWindowsAnnouncements();
        final state = await pumpApp(tester, mode: ScreenReaderMode.on);

        state.showHistoryDialogForTest();
        await tester.pumpAndSettle();

        expect(
          tester.widget<AlertDialog>(find.byType(AlertDialog)).semanticLabel,
          'Historie výpočtů',
        );
        expect(announcements.any((m) => m == 'Historie výpočtů'), isFalse);
        expect(
          announcements.any(
            (m) =>
                m.toLowerCase().contains('prázdná') ||
                m.toLowerCase().contains('empty'),
          ),
          isTrue,
        );
        expect(ttsLog, isEmpty);
      },
    );

    testWidgets(
      'Windows + ON: nastavení přístupnosti nevysloví název trasy duplicitně',
      (tester) async {
        debugDefaultTargetPlatformOverride = TargetPlatform.windows;
        addTearDown(() => debugDefaultTargetPlatformOverride = null);
        final announcements = captureWindowsAnnouncements();
        final state = await pumpApp(tester, mode: ScreenReaderMode.on);

        state.showAccessibilityDialogForTest();
        await tester.pumpAndSettle();

        expect(
          tester.widget<AlertDialog>(find.byType(AlertDialog)).semanticLabel,
          'Nastavení přístupnosti',
        );
        expect(
          announcements.where((m) => m == 'Nastavení přístupnosti').length,
          0,
        );
        expect(ttsLog, isEmpty);
      },
    );

    testWidgets(
      'Windows + ON: editor profilu nevysloví název trasy duplicitně',
      (tester) async {
        debugDefaultTargetPlatformOverride = TargetPlatform.windows;
        addTearDown(() => debugDefaultTargetPlatformOverride = null);
        final announcements = captureWindowsAnnouncements();
        final state = await pumpApp(tester, mode: ScreenReaderMode.on);

        state.showAccessibilityDialogForTest();
        await tester.pumpAndSettle();
        announcements.clear();
        ttsLog.clear();

        final editButton = find.text('Upravit').evaluate().isNotEmpty
            ? find.text('Upravit')
            : find.text('Edit');
        await tester.tap(editButton);
        await tester.pumpAndSettle();

        final editor = tester
            .widgetList<AlertDialog>(find.byType(AlertDialog))
            .last;
        expect(
          editor.semanticLabel,
          anyOf(startsWith('Upravit profil: '), startsWith('Edit profile: ')),
        );
        expect(
          announcements.any(
            (m) =>
                m.startsWith('Upravit profil ') ||
                m.startsWith('Edit profile '),
          ),
          isFalse,
        );
        expect(ttsLog, isEmpty);
      },
    );

    testWidgets(
      'Windows + ON: smazání posledního záznamu historie oznamuje přes systémovou událost a vypne Vymazat historii',
      (tester) async {
        debugDefaultTargetPlatformOverride = TargetPlatform.windows;
        addTearDown(() => debugDefaultTargetPlatformOverride = null);
        final semantics = tester.ensureSemantics();
        try {
          final announcements = captureWindowsAnnouncements();
          final state = await pumpApp(tester, mode: ScreenReaderMode.on);

          state.addHistoryEntryForTest(
            CalculationHistoryEntry(expression: '2+3', numericResult: '5'),
          );
          state.showHistoryDialogForTest();
          await tester.pumpAndSettle();
          announcements.clear();
          ttsLog.clear();
          final beforeDelete = state.publishedAnnouncementCountForTest as int;

          await tester.tap(find.byIcon(Icons.delete_outline).first);
          await tester.pumpAndSettle();

          expect(
            announcements.any(
              (m) =>
                  m.toLowerCase().contains('prázdná') ||
                  m.toLowerCase().contains('empty'),
            ),
            isTrue,
          );
          expect(
            state.publishedAnnouncementCountForTest as int,
            beforeDelete + 1,
          );
          expect(
            (state.lastAnnouncementForTest as String).toLowerCase(),
            anyOf(contains('prázdná'), contains('empty')),
          );
          // Windows používá přímou systémovou událost. Dialogová live
          // oblast zůstane prázdná, takže nevznikne druhé oznámení.
          final liveRegion = find.byKey(
            const ValueKey<String>('dialog_announcement_live_region'),
          );
          expect(liveRegion, findsNothing);
          expect(ttsLog, isEmpty);

          final clearButton = tester.widget<TextButton>(
            find
                .descendant(
                  of: find.byType(AlertDialog),
                  matching: find.byType(TextButton),
                )
                .first,
          );
          expect(clearButton.onPressed, isNull);
        } finally {
          semantics.dispose();
        }
      },
    );

    testWidgets(
      'Windows + ON: opakovaný text v otevřeném dialogu odešle dvě systémové události',
      (tester) async {
        debugDefaultTargetPlatformOverride = TargetPlatform.windows;
        addTearDown(() => debugDefaultTargetPlatformOverride = null);
        final announcements = captureWindowsAnnouncements();
        final state = await pumpApp(tester, mode: ScreenReaderMode.on);
        state.showHistoryDialogForTest();
        await tester.pumpAndSettle();
        announcements.clear();
        ttsLog.clear();

        await state.announceEventForTest(
          'Motiv aplikace změněn na tmavý.',
          category: SpeechCategory.settings,
        );
        await tester.pump();
        await state.announceEventForTest(
          'Motiv aplikace změněn na tmavý.',
          category: SpeechCategory.settings,
        );
        await tester.pump();

        expect(
          announcements
              .where((message) => message == 'Motiv aplikace změněn na tmavý.')
              .length,
          2,
        );
        expect(ttsLog, isEmpty);
        expect(
          find.byKey(const ValueKey<String>('dialog_announcement_live_region')),
          findsNothing,
        );
      },
    );

    testWidgets(
      'Windows + OFF / AUTO (UNKNOWN): režimy čtečky při otevření prázdné historie',
      (tester) async {
        debugDefaultTargetPlatformOverride = TargetPlatform.windows;
        addTearDown(() => debugDefaultTargetPlatformOverride = null);
        final announcements = captureWindowsAnnouncements();

        // OFF -> právě 1 TTS, žádné Semantics announce
        final stateOff = await pumpApp(tester, mode: ScreenReaderMode.off);
        stateOff.showHistoryDialogForTest();
        await tester.pumpAndSettle();
        expect(announcements, isEmpty);
        expect(ttsLog, hasLength(1));

        await tester.tap(
          find
              .descendant(
                of: find.byType(AlertDialog),
                matching: find.byType(TextButton),
              )
              .last,
        );
        await tester.pumpAndSettle();

        // AUTO (UNKNOWN před detekcí) -> ticho (žádné Semantics announce ani TTS)
        announcements.clear();
        ttsLog.clear();
        final stateAutoUnknown = await pumpApp(
          tester,
          mode: ScreenReaderMode.auto,
        );
        stateAutoUnknown.showHistoryDialogForTest();
        await tester.pumpAndSettle();
        expect(
          announcements.where(
            (m) =>
                m.toLowerCase().contains('empty') ||
                m.toLowerCase().contains('prázdná'),
          ),
          isEmpty,
        );
        expect(ttsLog, isEmpty);

        await tester.tap(
          find
              .descendant(
                of: find.byType(AlertDialog),
                matching: find.byType(TextButton),
              )
              .last,
        );
        await tester.pumpAndSettle();
        stateAutoUnknown.addHistoryEntryForTest(
          CalculationHistoryEntry(expression: '2+2', numericResult: '4'),
        );
        stateAutoUnknown.showHistoryDialogForTest();
        await tester.pumpAndSettle();
        announcements.clear();
        ttsLog.clear();

        await tester.tap(find.text('Obnovit výpočet').first);
        await tester.pumpAndSettle();

        expect(announcements, isEmpty);
        expect(ttsLog, isEmpty);
      },
    );

    testWidgets(
      'Windows + ON: obnovení historie oznámí přes Semantics právě jednou',
      (tester) async {
        debugDefaultTargetPlatformOverride = TargetPlatform.windows;
        addTearDown(() => debugDefaultTargetPlatformOverride = null);
        final announcements = captureWindowsAnnouncements();
        final state = await pumpApp(tester, mode: ScreenReaderMode.on);
        state.addHistoryEntryForTest(
          CalculationHistoryEntry(expression: '√(72)', numericResult: '6√2'),
        );
        state.showHistoryDialogForTest();
        await tester.pumpAndSettle();
        announcements.clear();
        ttsLog.clear();
        final before = state.publishedAnnouncementCountForTest as int;

        await tester.tap(find.text('Obnovit výpočet').first);
        await tester.pumpAndSettle();

        expect(state.displayForTest, '√(72)');
        expect(state.cursorForTest, state.displayForTest.length);
        expect(state.mainFocusNodeForTest.hasFocus, isTrue);
        expect(state.mainFocusNodeForTest.hasPrimaryFocus, isTrue);
        expect(
          announcements.where(
            (message) =>
                message.contains('Výpočet byl obnoven: odmocnina ze 72.'),
          ),
          hasLength(1),
        );
        expect(state.publishedAnnouncementCountForTest as int, before + 1);
        expect(ttsLog, isEmpty);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Windows + OFF/AUTO: obnovení použije správný kanál právě jednou',
      (tester) async {
        debugDefaultTargetPlatformOverride = TargetPlatform.windows;
        addTearDown(() => debugDefaultTargetPlatformOverride = null);
        final announcements = captureWindowsAnnouncements();
        final stateOff = await pumpApp(tester, mode: ScreenReaderMode.off);
        stateOff.addHistoryEntryForTest(
          CalculationHistoryEntry(expression: '2+3', numericResult: '5'),
        );
        stateOff.showHistoryDialogForTest();
        await tester.pumpAndSettle();
        announcements.clear();
        ttsLog.clear();
        final before = stateOff.publishedAnnouncementCountForTest as int;

        await tester.tap(find.text('Obnovit výpočet').first);
        await tester.pumpAndSettle();

        expect(ttsLog, hasLength(1));
        expect(ttsLog.single, contains('Výpočet byl obnoven: 2 plus 3.'));
        expect(announcements, isEmpty);
        expect(stateOff.publishedAnnouncementCountForTest as int, before);

        announcements.clear();
        ttsLog.clear();
        const accessibilityChannel = MethodChannel(
          'com.example.mluvici_kalkulacka/accessibility',
        );
        final messenger =
            TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
        messenger.setMockMethodCallHandler(
          accessibilityChannel,
          (MethodCall call) async => true,
        );
        addTearDown(
          () => messenger.setMockMethodCallHandler(accessibilityChannel, null),
        );
        final stateAuto = await pumpApp(tester, mode: ScreenReaderMode.auto);
        await stateAuto.refreshAccessibilityStateForTest();
        expect(stateAuto.isScreenReaderActiveForTest, isTrue);
        stateAuto.addHistoryEntryForTest(
          CalculationHistoryEntry(expression: '4+1', numericResult: '5'),
        );
        stateAuto.showHistoryDialogForTest();
        await tester.pumpAndSettle();
        announcements.clear();
        ttsLog.clear();
        final autoBefore = stateAuto.publishedAnnouncementCountForTest as int;

        await tester.tap(find.text('Obnovit výpočet').first);
        await tester.pumpAndSettle();

        expect(
          announcements.where(
            (message) => message.contains('Výpočet byl obnoven: 4 plus 1.'),
          ),
          hasLength(1),
        );
        expect(ttsLog, isEmpty);
        expect(
          stateAuto.publishedAnnouncementCountForTest as int,
          autoBefore + 1,
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Windows + ON: výběr staré varianty dokončí obnovu jedním oznámením',
      (tester) async {
        debugDefaultTargetPlatformOverride = TargetPlatform.windows;
        addTearDown(() => debugDefaultTargetPlatformOverride = null);
        final announcements = captureWindowsAnnouncements();
        final state = await pumpApp(tester, mode: ScreenReaderMode.on);
        state.addHistoryEntryForTest(
          CalculationHistoryEntry.fromSurd(
            'PWR_P(12;4)',
            '48 W',
            electricianOperation: 'PWR_P',
            originalInput: '12;4',
          ),
        );
        state.showHistoryDialogForTest();
        await tester.pumpAndSettle();
        announcements.clear();
        ttsLog.clear();
        final before = state.publishedAnnouncementCountForTest as int;

        await tester.tap(find.text('Obnovit výpočet').first);
        await tester.pumpAndSettle();
        expect(find.text('Výpočet výkonu'), findsOneWidget);
        expect(announcements, isEmpty);
        expect(ttsLog, isEmpty);

        await tester.tap(find.text('Napětí a proud (U × I)'));
        await tester.pumpAndSettle();

        expect(state.electricianPowerVariantForTest, 'voltageCurrent');
        expect(state.displayForTest, '12;4');
        expect(state.cursorForTest, state.displayForTest.length);
        expect(state.mainFocusNodeForTest.hasPrimaryFocus, isTrue);
        expect(
          announcements.where(
            (message) =>
                message.contains('Výpočet byl obnoven: výkon, napětí a proud.'),
          ),
          hasLength(1),
        );
        expect(state.publishedAnnouncementCountForTest as int, before + 1);
        expect(ttsLog, isEmpty);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Windows + ON: otázka vymazání historie jednou v systémových oznámeních, žádné TTS',
      (tester) async {
        debugDefaultTargetPlatformOverride = TargetPlatform.windows;
        addTearDown(() => debugDefaultTargetPlatformOverride = null);
        final announcements = captureWindowsAnnouncements();
        final state = await pumpApp(tester, mode: ScreenReaderMode.on);
        state.addHistoryEntryForTest(
          CalculationHistoryEntry(expression: '2+2', numericResult: '4'),
        );
        announcements.clear();
        ttsLog.clear();
        state.showClearHistoryConfirmationForTest();
        await tester.pumpAndSettle();

        expect(
          announcements.where(
            (m) => m == 'Opravdu chcete smazat celou historii výpočtů?',
          ),
          hasLength(1),
        );
        expect(ttsLog, isEmpty);
        // Samostatné oznámení nadpisu není duplicita otázky.
        expect(announcements.any((m) => m == 'Potvrzení'), isTrue);
        expect(
          tester.widget<AlertDialog>(find.byType(AlertDialog)).semanticLabel,
          'Potvrzení',
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Android + ON: otázka vymazání historie do dialogového live regionu',
      (tester) async {
        debugDefaultTargetPlatformOverride = TargetPlatform.android;
        addTearDown(() => debugDefaultTargetPlatformOverride = null);
        final state = await pumpApp(tester, mode: ScreenReaderMode.on);
        state.addHistoryEntryForTest(
          CalculationHistoryEntry(expression: '2+2', numericResult: '4'),
        );
        state.showClearHistoryConfirmationForTest();
        await tester.pumpAndSettle();

        final liveRegion = find.byKey(
          const ValueKey<String>('dialog_announcement_live_region'),
        );
        expect(liveRegion, findsOneWidget);
        final liveData = tester.getSemantics(liveRegion).getSemanticsData();
        expect(
          liveData.label,
          'Opravdu chcete smazat celou historii výpočtů?',
        );
        expect(liveData.hasFlag(SemanticsFlag.isLiveRegion), isTrue);
        expect(ttsLog, isEmpty);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Windows + OFF: otázka vymazání historie jednou přes vlastní TTS, žádné Semantics',
      (tester) async {
        debugDefaultTargetPlatformOverride = TargetPlatform.windows;
        addTearDown(() => debugDefaultTargetPlatformOverride = null);
        final announcements = captureWindowsAnnouncements();
        final state = await pumpApp(tester, mode: ScreenReaderMode.off);
        state.showClearHistoryConfirmationForTest();
        await tester.pumpAndSettle();

        expect(ttsLog, hasLength(1));
        expect(
          ttsLog.single,
          'Opravdu chcete smazat celou historii výpočtů?',
        );
        expect(announcements, isEmpty);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'AUTO + UNKNOWN: žádné předčasné oznámení přes TTS ani Semantics',
      (tester) async {
        debugDefaultTargetPlatformOverride = TargetPlatform.windows;
        addTearDown(() => debugDefaultTargetPlatformOverride = null);
        final announcements = captureWindowsAnnouncements();
        final state = await pumpApp(
          tester,
          mode: ScreenReaderMode.auto,
        );
        state.showClearHistoryConfirmationForTest();
        await tester.pumpAndSettle();

        expect(ttsLog, isEmpty);
        expect(announcements, isEmpty);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Tlačítka Ano/Ne: Ano smaže historii, Ne ji zachová a zavře dialog',
      (tester) async {
        debugDefaultTargetPlatformOverride = TargetPlatform.windows;
        addTearDown(() => debugDefaultTargetPlatformOverride = null);
        final state = await pumpApp(tester, mode: ScreenReaderMode.on);
        state.addHistoryEntryForTest(
          CalculationHistoryEntry(expression: '2+2', numericResult: '4'),
        );
        expect(state.historyForTest, hasLength(1));
        state.showClearHistoryConfirmationForTest();
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsOneWidget);
        // Přístupný nadpis a názvy obou tlačítek.
        expect(
          tester.widget<AlertDialog>(find.byType(AlertDialog)).semanticLabel,
          'Potvrzení',
        );
        expect(
          find.descendant(
            of: find.byType(AlertDialog),
            matching: find.text('ANO, SMAZAT'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byType(AlertDialog),
            matching: find.text('NE, ZŮSTAT'),
          ),
          findsOneWidget,
        );

        // Ano -> historie smazána, dialog zavřen.
        await tester.tap(
          find.descendant(
            of: find.byType(AlertDialog),
            matching: find.byType(TextButton),
          ).first,
        );
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsNothing);
        expect(state.historyForTest, isEmpty);

        // Ne -> dialog zavřen, historie zachována.
        state.addHistoryEntryForTest(
          CalculationHistoryEntry(expression: '3+3', numericResult: '6'),
        );
        state.showClearHistoryConfirmationForTest();
        await tester.pumpAndSettle();
        await tester.tap(
          find.descendant(
            of: find.byType(AlertDialog),
            matching: find.byType(TextButton),
          ).last,
        );
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsNothing);
        expect(state.historyForTest, hasLength(1));
        expect(tester.takeException(), isNull);
      },
    );
  });
}
