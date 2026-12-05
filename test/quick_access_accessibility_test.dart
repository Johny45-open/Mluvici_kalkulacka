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

  setUp(() {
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

  Future<dynamic> openQuickAccess(
    WidgetTester tester, {
    required Locale locale,
  }) async {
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
    expect(state.isScreenReaderActiveForTest, isTrue);
    state.showAdvancedDialogForTest();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(
      find.text(
        locale.languageCode == 'en' ? 'Quick access' : 'Rychlý přístup',
      ),
    );
    await tester.pumpAndSettle();
    return state;
  }

  Finder chip(String label) =>
      find.ancestor(of: find.text(label), matching: find.byType(FilterChip));

  Future<void> tapChip(WidgetTester tester, String label) async {
    final finder = chip(label);
    expect(finder, findsOneWidget);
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
}
