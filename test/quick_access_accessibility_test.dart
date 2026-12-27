import 'dart:async';
import 'dart:convert';
import 'dart:ui' show Tristate;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mluvici_kalkulacka/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const dialogLiveRegionKey = ValueKey<String>(
    'dialog_announcement_live_region',
  );
  const globalLiveRegionKey = ValueKey<String>(
    'global_announcement_live_region',
  );

  final List<String> ttsLog = <String>[];
  bool? accessibilityMockResult = false;
  bool hangAccessibilityDetection = false;

  setUp(() {
    ttsLog.clear();
    accessibilityMockResult = false;
    hangAccessibilityDetection = false;
    SharedPreferences.setMockInitialValues(<String, Object>{
      'modeQuestionAsked': true,
      'quickSetupCompleted': true,
      'quickAccessFunctions': <String>[],
      'globalSettingsV3': jsonEncode(
        GlobalSettings.defaults()
            .copyWith(screenReaderMode: ScreenReaderMode.on)
            .toJson(),
      ),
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
        if (hangAccessibilityDetection) {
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

  Future<dynamic> openQuickAccess(
    WidgetTester tester, {
    required Locale locale,
    ScreenReaderMode mode = ScreenReaderMode.on,
    bool? accessibilityResult = false,
    bool hangDetection = false,
  }) async {
    accessibilityMockResult = accessibilityResult;
    hangAccessibilityDetection = hangDetection;
    SharedPreferences.setMockInitialValues(<String, Object>{
      'modeQuestionAsked': true,
      'quickSetupCompleted': true,
      'quickAccessFunctions': <String>[],
      'globalSettingsV3': jsonEncode(
        GlobalSettings.defaults().copyWith(screenReaderMode: mode).toJson(),
      ),
    });
    tester.view.physicalSize = const Size(412, 860);
    tester.view.devicePixelRatio = 1.0;
    tester.platformDispatcher.localeTestValue = locale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);

    await tester.pumpWidget(ScientificCalculatorApp(locale: locale));
    await tester.pumpAndSettle();
    final state = tester.state(find.byType(CalculatorScreen)) as dynamic;
    (state.mainFocusNodeForTest as FocusNode).requestFocus();
    await tester.pump();
    state.switchModeForTest(CalculatorMode.scientific);
    await tester.pump();
    final bool? expectedActive = switch (mode) {
      ScreenReaderMode.on => true,
      ScreenReaderMode.off => false,
      ScreenReaderMode.auto => hangDetection ? null : accessibilityResult,
    };
    expect(state.isScreenReaderActiveForTest, expectedActive);
    state.showAdvancedDialogForTest();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(
      find.text(
        locale.languageCode == 'en' ? 'Quick access' : 'Rychlý přístup',
      ),
    );
    await tester.pumpAndSettle();
    // Každý dialog otevřený přes showAppDialog dostává oznamovací oblast
    // automaticky (centrálně v showAppDialog), bez ručního vkládání do
    // actions. Oblast je sourozenec AlertDialog (oba leží ve stavbě
    // dialogové trasy), proto se počítá přes celý strom: tolik oblastí,
    // kolik je otevřených dialogů. Transientní Semantics uzel s klíčem
    // dialogLiveRegionKey vzniká až při prvním publikování (prázdný
    // controller renderuje jen SizedBox), proto zde ověřujeme přítomnost
    // samotných regionů; uzel a jeho label ověřuje
    // expectDialogLiveRegionMessage po konkrétní akci.
    final dialogCount = find.byType(AlertDialog).evaluate().length;
    expect(dialogCount, greaterThan(0), reason: 'musí být otevřený dialog');
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget.runtimeType.toString() == '_DialogAnnouncementRegion',
      ),
      findsNWidgets(dialogCount),
      reason:
          'každý otevřený dialog musí mít vlastní '
          '_DialogAnnouncementRegion (centrálně ze showAppDialog)',
    );
    return state;
  }

  Finder chip(String label) =>
      find.ancestor(of: find.text(label), matching: find.byType(FilterChip));

  Future<void> tapChip(WidgetTester tester, String label) async {
    final finder = chip(label);
    expect(finder, findsOneWidget);
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  }

  Future<List<String>?> savedFunctions() async =>
      (await SharedPreferences.getInstance()).getStringList(
        'quickAccessFunctions',
      );

  Future<void> expectAnnouncement(
    dynamic state,
    int previousCount,
    String message,
  ) async {
    expect(state.publishedAnnouncementCountForTest as int, previousCount + 1);
    expect(state.lastAnnouncementForTest as String, message);
  }

  /// Oznamovací oblast dialogu. Oblast je sourozenec AlertDialog (centrálně
  /// v trase showAppDialog), proto se hledá přes svůj klíč; jiný klíč než
  /// dialogová oblast má jen globální oblast, takže v dialogovém kontextu
  /// (žádný dialog není zavřený) jde vždy o oblast právě otevřeného dialogu.
  Finder dialogLiveRegion() => find.byKey(dialogLiveRegionKey);

  void expectDialogLiveRegionMessage(WidgetTester tester, String message) {
    final finder = dialogLiveRegion();
    expect(finder, findsOneWidget);
    final data = tester.getSemantics(finder).getSemanticsData();
    expect(data.flagsCollection.isLiveRegion, isTrue);
    expect(data.label, message);
  }

  Future<void> tapMoveButton(
    WidgetTester tester,
    String label, {
    required bool up,
  }) async {
    final row = find.byKey(ValueKey<String>('quick_access_$label'));
    expect(row, findsOneWidget);
    final button = find.descendant(
      of: row,
      matching: find.byIcon(up ? Icons.arrow_upward : Icons.arrow_downward),
    );
    expect(button, findsOneWidget);
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    await tester.tap(button);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  }

  void expectAnnouncementContains(
    dynamic state,
    int previousCount,
    String substring,
  ) {
    expect(state.publishedAnnouncementCountForTest as int, previousCount + 1);
    expect(state.lastAnnouncementForTest as String, contains(substring));
  }

  testWidgets('Čeština: Sinus, Kosinus a Tangens a právě jedno oznámení', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    try {
      final state = await openQuickAccess(tester, locale: const Locale('cs'));

      expect(find.text('π'), findsOneWidget);
      expect(tester.widget<Text>(find.text('π')).semanticsLabel, 'Pí');
      expect(tester.getSemantics(chip('π')).getSemanticsData().label, 'Pí');
      expect(
        tester.getSemantics(chip('SIN')).getSemanticsData().label,
        'Sinus',
      );
      final beforePi = state.publishedAnnouncementCountForTest as int;
      await tapChip(tester, 'π');
      await expectAnnouncement(
        state,
        beforePi,
        'Přidáno do rychlého přístupu: Pí.',
      );
      expect(tester.getSemantics(chip('π')).getSemanticsData().label, 'Pí');
      expect(
        tester.getSemantics(chip('SIN')).getSemanticsData().label,
        'Sinus',
      );
      final beforeAdd = state.publishedAnnouncementCountForTest as int;
      await tapChip(tester, 'SIN');
      expect(await savedFunctions(), contains('SIN'));
      await expectAnnouncement(
        state,
        beforeAdd,
        'Přidáno do rychlého přístupu: Sinus.',
      );
      var data = tester.getSemantics(chip('SIN')).getSemanticsData();
      expect(data.label, 'Sinus');
      expect(data.flagsCollection.isSelected, Tristate.isTrue);

      final beforeRemove = state.publishedAnnouncementCountForTest as int;
      await tapChip(tester, 'SIN');
      expect(await savedFunctions(), isNot(contains('SIN')));
      await expectAnnouncement(
        state,
        beforeRemove,
        'Odebráno z rychlého přístupu: Sinus.',
      );
      data = tester.getSemantics(chip('SIN')).getSemanticsData();
      expect(data.flagsCollection.isSelected, Tristate.isFalse);

      for (final (label, name) in [('COS', 'Kosinus'), ('TAN', 'Tangens')]) {
        final before = state.publishedAnnouncementCountForTest as int;
        await tapChip(tester, label);
        await expectAnnouncement(
          state,
          before,
          'Přidáno do rychlého přístupu: $name.',
        );
        expect(tester.getSemantics(chip(label)).getSemanticsData().label, name);
        expect(await savedFunctions(), contains(label));
      }
    } finally {
      semantics.dispose();
    }
  });

  testWidgets('English: Sine add and remove each announce once', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    try {
      final state = await openQuickAccess(tester, locale: const Locale('en'));

      expect(find.text('π'), findsOneWidget);
      expect(tester.widget<Text>(find.text('π')).semanticsLabel, 'Pi');
      expect(tester.getSemantics(chip('π')).getSemanticsData().label, 'Pi');
      expect(tester.getSemantics(chip('SIN')).getSemanticsData().label, 'Sine');
      final beforePi = state.publishedAnnouncementCountForTest as int;
      await tapChip(tester, 'π');
      await expectAnnouncement(state, beforePi, 'Added to quick access: Pi.');
      expect(tester.getSemantics(chip('π')).getSemanticsData().label, 'Pi');
      final beforeAdd = state.publishedAnnouncementCountForTest as int;
      await tapChip(tester, 'SIN');
      expect(await savedFunctions(), contains('SIN'));
      await expectAnnouncement(
        state,
        beforeAdd,
        'Added to quick access: Sine.',
      );
      var data = tester.getSemantics(chip('SIN')).getSemanticsData();
      expect(data.label, 'Sine');
      expect(data.flagsCollection.isSelected, Tristate.isTrue);

      final beforeRemove = state.publishedAnnouncementCountForTest as int;
      await tapChip(tester, 'SIN');
      expect(await savedFunctions(), isNot(contains('SIN')));
      await expectAnnouncement(
        state,
        beforeRemove,
        'Removed from quick access: Sine.',
      );
      data = tester.getSemantics(chip('SIN')).getSemanticsData();
      expect(data.flagsCollection.isSelected, Tristate.isFalse);
    } finally {
      semantics.dispose();
    }
  });

  testWidgets('Arkus funkce a faktoriál jsou dostupné v Rychlém přístupu', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    try {
      final state = await openQuickAccess(tester, locale: const Locale('cs'));

      expect(
        tester.getSemantics(chip('ASIN')).getSemanticsData().label,
        'Arkus sinus',
      );
      expect(
        tester.getSemantics(chip('!')).getSemanticsData().label,
        'Faktoriál',
      );
      expect(
        tester.getSemantics(chip('°→RAD')).getSemanticsData().label,
        'Převod stupňů na radiány',
      );
      await tapChip(tester, 'ASIN');
      expect(await savedFunctions(), contains('ASIN'));
      await state.handleButtonPressedForTest('ASIN');

      expect(state.displayForTest, 'ASIN(');
    } finally {
      semantics.dispose();
    }
  });

  testWidgets('Live region exists inside AlertDialog', (tester) async {
    final semantics = tester.ensureSemantics();
    try {
      final state = await openQuickAccess(tester, locale: const Locale('cs'));
      await tapChip(tester, 'SIN');
      // Transientní region vytvoří Semantics uzel až při publikování;
      // po akci musí být uvnitř AlertDialogu, živý a s textem oznámení.
      expectDialogLiveRegionMessage(
        tester,
        'Přidáno do rychlého přístupu: Sinus.',
      );
      // Stejná zpráva nesmí zároveň viset v globálním live regionu.
      final globalFinder = find.byKey(globalLiveRegionKey);
      if (globalFinder.evaluate().isNotEmpty) {
        expect(
          tester.getSemantics(globalFinder).getSemanticsData().label,
          isNot('Přidáno do rychlého přístupu: Sinus.'),
        );
      }
      expect(state.publishedAnnouncementCountForTest as int, greaterThan(0));
    } finally {
      semantics.dispose();
    }
  });

  testWidgets('Move up announces new position', (tester) async {
    final semantics = tester.ensureSemantics();
    try {
      final state = await openQuickAccess(tester, locale: const Locale('cs'));
      for (final label in ['SIN', 'COS', 'TAN']) {
        await tapChip(tester, label);
      }
      expect(await savedFunctions(), ['SIN', 'COS', 'TAN']);

      final before = state.publishedAnnouncementCountForTest as int;
      await tapMoveButton(tester, 'COS', up: true);
      expectAnnouncementContains(
        state,
        before,
        'Kosinus přesunuto nahoru na pozici 1 z 3',
      );
      expect(await savedFunctions(), ['COS', 'SIN', 'TAN']);
      expect(ttsLog, isEmpty);
      expect(
        tester
            .getSemantics(find.byKey(const ValueKey('quick_access_COS')))
            .getSemanticsData()
            .label,
        'Kosinus, pozice 1 z 3',
      );
    } finally {
      semantics.dispose();
    }
  });

  testWidgets('Move down announces new position', (tester) async {
    final semantics = tester.ensureSemantics();
    try {
      final state = await openQuickAccess(tester, locale: const Locale('cs'));
      for (final label in ['SIN', 'COS', 'TAN']) {
        await tapChip(tester, label);
      }
      expect(await savedFunctions(), ['SIN', 'COS', 'TAN']);

      final before = state.publishedAnnouncementCountForTest as int;
      await tapMoveButton(tester, 'SIN', up: false);
      expectAnnouncementContains(
        state,
        before,
        'Sinus přesunuto dolů na pozici 2 z 3',
      );
      expect(await savedFunctions(), ['COS', 'SIN', 'TAN']);
      expect(ttsLog, isEmpty);
      expect(
        tester
            .getSemantics(find.byKey(const ValueKey('quick_access_SIN')))
            .getSemanticsData()
            .label,
        'Sinus, pozice 2 z 3',
      );
    } finally {
      semantics.dispose();
    }
  });

  testWidgets('ScreenReaderMode ON uses Semantics channel', (tester) async {
    final semantics = tester.ensureSemantics();
    try {
      final state = await openQuickAccess(
        tester,
        locale: const Locale('cs'),
        mode: ScreenReaderMode.on,
      );
      ttsLog.clear();
      final before = state.publishedAnnouncementCountForTest as int;
      await tapChip(tester, 'SIN');
      await expectAnnouncement(
        state,
        before,
        'Přidáno do rychlého přístupu: Sinus.',
      );
      expect(ttsLog, isEmpty);
      expectDialogLiveRegionMessage(
        tester,
        'Přidáno do rychlého přístupu: Sinus.',
      );
    } finally {
      semantics.dispose();
    }
  });

  testWidgets('ScreenReaderMode OFF uses TTS', (tester) async {
    final semantics = tester.ensureSemantics();
    try {
      final state = await openQuickAccess(
        tester,
        locale: const Locale('cs'),
        mode: ScreenReaderMode.off,
      );
      expect(state.isScreenReaderActiveForTest, isFalse);
      ttsLog.clear();
      final before = state.publishedAnnouncementCountForTest as int;
      await tapChip(tester, 'SIN');
      await tester.pumpAndSettle();
      expect(ttsLog, ['Přidáno do rychlého přístupu: Sinus.']);
      expect(state.publishedAnnouncementCountForTest as int, before);
      expect(await savedFunctions(), contains('SIN'));
    } finally {
      semantics.dispose();
    }
  });

  testWidgets('ScreenReaderMode AUTO with active reader uses Semantics', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    try {
      final state = await openQuickAccess(
        tester,
        locale: const Locale('cs'),
        mode: ScreenReaderMode.auto,
        accessibilityResult: true,
      );
      expect(state.isScreenReaderActiveForTest, isTrue);
      ttsLog.clear();
      final before = state.publishedAnnouncementCountForTest as int;
      await tapChip(tester, 'SIN');
      await expectAnnouncement(
        state,
        before,
        'Přidáno do rychlého přístupu: Sinus.',
      );
      expect(ttsLog, isEmpty);
      expectDialogLiveRegionMessage(
        tester,
        'Přidáno do rychlého přístupu: Sinus.',
      );
    } finally {
      semantics.dispose();
    }
  });

  testWidgets('ScreenReaderMode AUTO with unknown detection stays silent', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    try {
      final state = await openQuickAccess(
        tester,
        locale: const Locale('cs'),
        mode: ScreenReaderMode.auto,
        hangDetection: true,
      );
      expect(state.isScreenReaderActiveForTest, isNull);
      ttsLog.clear();
      final before = state.publishedAnnouncementCountForTest as int;
      await tapChip(tester, 'SIN');
      await tester.pumpAndSettle();
      // Bezpečné chování proti double-speech: žádné TTS ani Semantics,
      // ale samotná akce (přidání funkce) proběhne a uloží se.
      expect(ttsLog, isEmpty);
      expect(state.publishedAnnouncementCountForTest as int, before);
      expect(dialogLiveRegion(), findsNothing);
      expect(await savedFunctions(), contains('SIN'));
    } finally {
      semantics.dispose();
    }
  });

  testWidgets('Exactly one announcement per action', (tester) async {
    final semantics = tester.ensureSemantics();
    try {
      final state = await openQuickAccess(tester, locale: const Locale('cs'));
      ttsLog.clear();

      Future<void> step(
        Future<void> Function() action,
        String expectedMessage,
      ) async {
        final before = state.publishedAnnouncementCountForTest as int;
        await action();
        expect(
          state.publishedAnnouncementCountForTest as int,
          before + 1,
          reason: 'Právě jedno oznámení pro: $expectedMessage',
        );
        expect(
          state.lastAnnouncementForTest as String,
          contains(expectedMessage),
        );
      }

      await step(
        () => tapChip(tester, 'SIN'),
        'Přidáno do rychlého přístupu: Sinus.',
      );
      await step(
        () => tapChip(tester, 'COS'),
        'Přidáno do rychlého přístupu: Kosinus.',
      );
      await step(
        () => tapChip(tester, 'TAN'),
        'Přidáno do rychlého přístupu: Tangens.',
      );
      await step(
        () => tapMoveButton(tester, 'COS', up: true),
        'Kosinus přesunuto nahoru na pozici 1 z 3',
      );
      await step(
        () => tapMoveButton(tester, 'COS', up: false),
        'Kosinus přesunuto dolů na pozici 2 z 3',
      );
      await step(
        () => tapChip(tester, 'SIN'),
        'Odebráno z rychlého přístupu: Sinus.',
      );

      expect(ttsLog, isEmpty);
      expect(await savedFunctions(), ['COS', 'TAN']);
    } finally {
      semantics.dispose();
    }
  });
}
