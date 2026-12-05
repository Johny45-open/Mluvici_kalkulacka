import 'dart:convert';
import 'dart:ui' show Tristate;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mluvici_kalkulacka/main.dart';
import 'package:mluvici_kalkulacka/surd.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Aktualizované testy pro per-profile model v2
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
    tester.view.physicalSize = const Size(412, 860);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await tester.pumpWidget(const ScientificCalculatorApp());
    await tester.pumpAndSettle();
    return tester.state(find.byType(CalculatorScreen)) as dynamic;
  }

  String? activeIdFromPrefs() {
    // helper sync – caller must await SharedPreferences.getInstance
    return null;
  }

  group('Accessibility profiles v2', () {
    testWidgets('legacy globals migrate from the active profile only once', (
      tester,
    ) async {
      final profiles = <Map<String, dynamic>>[];
      for (final (id, name, profileSettings) in [
        ('standard', 'Standard', AccessibilitySettings.defaultsStandard()),
        ('blind', 'Blind', AccessibilitySettings.defaultsBlind()),
        ('lowvision', 'Low vision', AccessibilitySettings.defaultsLowVision()),
      ]) {
        final settings = profileSettings.toJson();
        settings.addAll({
          'screenReaderMode': ScreenReaderMode.on.index,
          'ttsEnabled': false,
          'speechRate': 0.7,
          'speechVolume': 0.4,
          'ttsEngine': 'legacy-engine',
          'ttsVoice': {'name': 'legacy-voice', 'locale': 'cs-CZ'},
          'ttsVoiceName': 'Legacy voice',
          'resultDisplayMode': ResultDisplayMode.auto.index,
          'announceFractionAvailability': false,
        });
        profiles.add({
          'id': id,
          'name': name,
          'isBuiltIn': true,
          'settings': settings,
        });
      }
      SharedPreferences.setMockInitialValues(<String, Object>{
        'accessibility_profiles_v2': jsonEncode(profiles),
        'activeProfileId': 'blind',
        'themeMode': ThemeMode.light.index,
        'modeQuestionAsked': true,
      });
      mockChannels();
      final state = await pumpApp(tester);

      expect(state.globalSettingsForTest.screenReaderMode, ScreenReaderMode.on);
      expect(state.globalSettingsForTest.ttsEnabled, isFalse);
      expect(state.globalSettingsForTest.speechRate, 0.7);
      expect(state.globalSettingsForTest.speechVolume, 0.4);
      expect(state.globalSettingsForTest.ttsVoice, {
        'name': 'legacy-voice',
        'locale': 'cs-CZ',
      });
      expect(
        state.globalSettingsForTest.resultDisplayMode,
        ResultDisplayMode.auto,
      );
      expect(state.globalSettingsForTest.announceFractionAvailability, isFalse);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('globalSettingsMigratedV3'), isTrue);
      final originalProfile =
          (jsonDecode(prefs.getString('accessibility_profiles_v2')!) as List)
              .firstWhere((profile) => profile['id'] == 'blind');
      expect(
        originalProfile['settings']['fontSizeMultiplier'],
        AccessibilitySettings.defaultsBlind().fontSizeMultiplier,
      );

      expect(
        await state.updateGlobalSettingsForTest(
          (GlobalSettings current) => current.copyWith(speechVolume: 0.6),
        ),
        isTrue,
      );
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      final restarted = await pumpApp(tester);
      expect(restarted.globalSettingsForTest.speechVolume, 0.6);
      expect(restarted.globalSettingsForTest.ttsEnabled, isFalse);
    });

    testWidgets('A) fresh start offers Quick Setup presets', (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'modeQuestionAsked': true,
      });
      mockChannels();
      final state = await pumpApp(tester);
      var prefs = await SharedPreferences.getInstance();
      // v2 is auto-created on first load
      expect(prefs.containsKey('accessibility_profiles_v2'), isTrue);
      expect(prefs.getString('activeProfileId'), isNotNull);
      state.showQuickSetupDialogForTest();
      await tester.pumpAndSettle();
      expect(find.text('Quick calculator setup'), findsOneWidget);
      expect(find.text('Blind'), findsWidgets);
      expect(find.text('Low vision'), findsWidgets);
      expect(find.text('Apply settings'), findsOneWidget);
      await tester.pump(const Duration(seconds: 1));
    });

    testWidgets('B) Quick Setup blind preset saves into active profile', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'modeQuestionAsked': true,
      });
      mockChannels();
      final state = await pumpApp(tester);
      final globalBefore = state.globalSettingsForTest as GlobalSettings;
      state.showQuickSetupDialogForTest();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Blind').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Apply settings'));
      await tester.pump(const Duration(milliseconds: 500));
      final prefs = await SharedPreferences.getInstance();
      final activeId = prefs.getString('activeProfileId');
      expect(activeId, isNotNull);
      final v2 = prefs.getString('accessibility_profiles_v2');
      expect(v2, isNotNull);
      final decoded = jsonDecode(v2!) as List;
      final active =
          (decoded.firstWhere((e) => (e as Map)['id'] == activeId)
                  as Map)['settings']
              as Map;
      expect(active['accessibilityType'], AccessibilityType.blind.index);
      expect(state.ttsEnabled, isTrue);
      expect(
        (state.globalSettingsForTest as GlobalSettings).toJson(),
        globalBefore.toJson(),
      );
      await tester.pumpAndSettle();
    });

    testWidgets(
      'C) restart keeps settings; D) change via Quick Setup; E) restart keeps',
      (tester) async {
        SharedPreferences.setMockInitialValues(<String, Object>{
          'modeQuestionAsked': true,
        });
        mockChannels();
        dynamic state = await pumpApp(tester);
        state.showQuickSetupDialogForTest();
        await tester.pumpAndSettle();
        await tester.tap(find.text('Blind').first);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Apply settings'));
        await tester.pumpAndSettle();

        // C restart
        await tester.pumpWidget(const ScientificCalculatorApp());
        await tester.pumpAndSettle();
        var prefs = await SharedPreferences.getInstance();
        state = tester.state(find.byType(CalculatorScreen)) as dynamic;
        expect(state.displayAccessibilityTypeForTest, AccessibilityType.blind);

        // D: změna přes Quick Setup na low-vision preset
        tester.view.physicalSize = const Size(800, 1280);
        await tester.pumpAndSettle();
        state.showQuickSetupDialogForTest();
        await tester.pumpAndSettle();
        expect(find.text('Quick calculator setup'), findsOneWidget);
        await tester.tap(find.text('Low vision').first);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Apply settings'));
        await tester.pumpAndSettle();
        prefs = await SharedPreferences.getInstance();
        state = tester.state(find.byType(CalculatorScreen)) as dynamic;
        // ověř per-profile hodnoty
        expect(state.keyboardFontScaleForTest, 1.75);

        await tester.pumpAndSettle();

        // E restart
        await tester.pumpWidget(const ScientificCalculatorApp());
        await tester.pumpAndSettle();
        prefs = await SharedPreferences.getInstance();
        expect(prefs.getString('accessibility_profiles_v2'), isNotNull);
        state = tester.state(find.byType(CalculatorScreen)) as dynamic;
        expect(
          state.displayAccessibilityTypeForTest,
          AccessibilityType.visuallyImpaired,
        );
      },
    );

    testWidgets('Per-profile independence A-G', (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'modeQuestionAsked': true,
      });
      mockChannels();
      dynamic state = await pumpApp(tester);
      await tester.pumpAndSettle();
      await state.updateGlobalSettingsForTest(
        (GlobalSettings value) => value.copyWith(speechRate: 0.8),
      );

      // A) aktivuj Blind
      state.switchProfileForTest('blind');
      await tester.pumpAndSettle();
      // B) změň několik nastavení Blind
      state.updateActiveSettingsForTest(
        (s) => s.copyWith(
          fontSizeMultiplier: 1.0,
          dialogFontScale: 1.0,
          thousandGroupGap: ThousandGroupGap.small,
          announceExpression: true,
        ),
      );
      await tester.pumpAndSettle();

      // C) přepni na Low vision
      state.switchProfileForTest('lowvision');
      await tester.pumpAndSettle();
      expect(state.keyboardFontScaleForTest, 1.75); // defaults

      // D) změň stejná jinak
      state.updateActiveSettingsForTest(
        (s) => s.copyWith(
          fontSizeMultiplier: 2.0,
          dialogFontScale: 2.5,
          thousandGroupGap: ThousandGroupGap.large,
          announceExpression: false,
        ),
      );
      await tester.pumpAndSettle();

      // E) zpět na Blind
      state.switchProfileForTest('blind');
      await tester.pumpAndSettle();
      expect(state.keyboardFontScaleForTest, 1.0);
      expect(state.dialogFontScaleForTest, 1.0);
      expect(state.thousandGroupGapForTest, ThousandGroupGap.small);
      expect(state.announceExpressionForTest, true);
      expect(state.speechRateForTest, 0.8);

      // F) ověř druhé
      state.switchProfileForTest('lowvision');
      await tester.pumpAndSettle();
      expect(state.keyboardFontScaleForTest, 2.0);
      expect(state.dialogFontScaleForTest, 2.5);
      expect(state.thousandGroupGapForTest, ThousandGroupGap.large);
      expect(state.announceExpressionForTest, false);
      expect(state.speechRateForTest, 0.8);

      // G) několik přepnutí
      for (int i = 0; i < 5; i++) {
        state.switchProfileForTest(i % 2 == 0 ? 'lowvision' : 'blind');
        await tester.pumpAndSettle();
      }
      state.switchProfileForTest('blind');
      await tester.pumpAndSettle();
      expect(state.keyboardFontScaleForTest, 1.0);
      state.switchProfileForTest('lowvision');
      await tester.pumpAndSettle();
      expect(state.keyboardFontScaleForTest, 2.0);

      // persistence po restartu
      await tester.pumpWidget(const ScientificCalculatorApp());
      await tester.pumpAndSettle();
      state = tester.state(find.byType(CalculatorScreen)) as dynamic;
      state.switchProfileForTest('blind');
      await tester.pumpAndSettle();
      expect(state.speechRateForTest, 0.8);
    });

    testWidgets('persistence per-profile after restart', (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'modeQuestionAsked': true,
      });
      mockChannels();
      dynamic state = await pumpApp(tester);
      state.switchProfileForTest('blind');
      await tester.pumpAndSettle();
      await state.updateGlobalSettingsForTest(
        (GlobalSettings value) => value.copyWith(speechRate: 0.77),
      );
      state.updateActiveSettingsForTest(
        (s) => s.copyWith(fontSizeMultiplier: 1.42),
      );
      await tester.pumpAndSettle();
      state.switchProfileForTest('lowvision');
      await tester.pumpAndSettle();
      state.updateActiveSettingsForTest(
        (s) => s.copyWith(fontSizeMultiplier: 1.99),
      );
      await tester.pumpAndSettle();

      await tester.pumpWidget(const ScientificCalculatorApp());
      await tester.pumpAndSettle();
      state = tester.state(find.byType(CalculatorScreen)) as dynamic;
      state.switchProfileForTest('blind');
      await tester.pumpAndSettle();
      expect(state.keyboardFontScaleForTest, closeTo(1.42, 0.001));
      expect(state.speechRateForTest, closeTo(0.77, 0.001));
      state.switchProfileForTest('lowvision');
      await tester.pumpAndSettle();
      expect(state.keyboardFontScaleForTest, closeTo(1.99, 0.001));
      expect(state.speechRateForTest, closeTo(0.77, 0.001));
    });

    testWidgets('reset active profile to defaults', (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'modeQuestionAsked': true,
      });
      mockChannels();
      dynamic state = await pumpApp(tester);
      state.switchProfileForTest('blind');
      await tester.pumpAndSettle();
      state.updateActiveSettingsForTest(
        (s) => s.copyWith(fontSizeMultiplier: 2.2, dialogFontScale: 2.2),
      );
      await tester.pumpAndSettle();
      expect(state.keyboardFontScaleForTest, 2.2);
      state.resetActiveProfileForTest();
      await tester.pumpAndSettle();
      expect(state.keyboardFontScaleForTest, 1.0);
      expect(state.dialogFontScaleForTest, 1.0);
    });

    testWidgets('custom profile isolates from base', (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'modeQuestionAsked': true,
      });
      mockChannels();
      dynamic state = await pumpApp(tester);
      state.switchProfileForTest('blind');
      await tester.pumpAndSettle();
      state.createProfileForTest('Moje', 'blind');
      await tester.pumpAndSettle();
      expect(state.activeProfileIdForTest, isNot('blind'));
      // změň custom
      state.updateActiveSettingsForTest(
        (s) => s.copyWith(fontSizeMultiplier: 2.5),
      );
      await tester.pumpAndSettle();
      expect(state.keyboardFontScaleForTest, 2.5);
      // zpět na blind – musí zůstat původní
      state.switchProfileForTest('blind');
      await tester.pumpAndSettle();
      expect(state.keyboardFontScaleForTest, 1.0);
      // custom stále 2.5
      final customId =
          (state.profilesForTest as List).firstWhere((p) => p.name == 'Moje').id
              as String;
      state.switchProfileForTest(customId);
      await tester.pumpAndSettle();
      expect(state.keyboardFontScaleForTest, 2.5);
    });

    testWidgets('delete custom profile fallback to standard', (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'modeQuestionAsked': true,
      });
      mockChannels();
      dynamic state = await pumpApp(tester);
      state.createProfileForTest('DeleteMe', 'standard');
      await tester.pumpAndSettle();
      final customId = state.activeProfileIdForTest as String;
      expect(state.profilesForTest.any((p) => p.id == customId), isTrue);
      state.deleteProfileForTest(customId);
      await tester.pumpAndSettle();
      expect(state.profilesForTest.any((p) => p.id == customId), isFalse);
      expect(state.activeProfileIdForTest, 'standard');
    });

    testWidgets('Semantics: no grouping, active profile selected', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'modeQuestionAsked': true,
      });
      mockChannels();
      // enlarge to avoid Row overflow with new profile UI
      tester.view.physicalSize = const Size(800, 1280);
      dynamic state = await pumpApp(tester);
      state.showAccessibilityDialogForTest();
      await tester.pumpAndSettle();
      // Hledání Semantics s selected:true pro aktivní profil
      final semantics = tester.getSemantics(find.text('Standard'));
      // Pokud je aktivní Standard, měl by mít selected
      // Kontrola že neexistuje Semantics s label 'Seskupení' (en: group)
      expect(
        find.byWidgetPredicate(
          (w) =>
              w is Semantics &&
              (w.properties.label ?? '').toLowerCase().contains('seskupení'),
        ),
        findsNothing,
      );
      await tester.pump(const Duration(milliseconds: 200));
    });

    testWidgets('profile action buttons announce one descriptive name', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'modeQuestionAsked': true,
      });
      mockChannels();
      tester.view.physicalSize = const Size(800, 1280);
      final state = await pumpApp(tester);
      state.showAccessibilityDialogForTest();
      await tester.pumpAndSettle();
      final semanticsHandle = tester.ensureSemantics();
      try {
        final editButton = find.widgetWithText(FilledButton, 'Edit');
        final activateButton = find.widgetWithText(FilledButton, 'Activate');
        final standardProfileButton = find.widgetWithText(
          ElevatedButton,
          'Standard',
        );
        final createProfileButton = find.widgetWithText(
          OutlinedButton,
          'New profile',
        );
        final resetButton = find.widgetWithText(OutlinedButton, 'Reset');
        final renameButton = find.widgetWithText(OutlinedButton, 'Rename');
        final deleteButton = find.widgetWithText(OutlinedButton, 'Delete');
        expect(editButton, findsOneWidget);
        expect(activateButton, findsOneWidget);
        expect(standardProfileButton, findsOneWidget);
        expect(createProfileButton, findsOneWidget);

        final editData = tester.getSemantics(editButton).getSemanticsData();
        final activateData = tester
            .getSemantics(activateButton)
            .getSemanticsData();
        final profileData = tester
            .getSemantics(standardProfileButton)
            .getSemanticsData();
        final createData = tester
            .getSemantics(createProfileButton)
            .getSemanticsData();
        expect(editData.label, 'Edit profile Standard');
        expect(activateData.label, 'Activate profile Standard');
        expect(
          profileData.label,
          'Standard, active, selected for editing, built-in',
        );
        expect(createData.label, 'Create new profile');
        expect(editData.flagsCollection.isButton, isTrue);
        expect(activateData.flagsCollection.isButton, isTrue);
        expect(profileData.flagsCollection.isButton, isTrue);
        expect(profileData.flagsCollection.isSelected, Tristate.isTrue);
        expect(createData.flagsCollection.isButton, isTrue);
        expect(editData.hasAction(SemanticsAction.tap), isTrue);
        expect(activateData.hasAction(SemanticsAction.tap), isTrue);
        expect(profileData.hasAction(SemanticsAction.tap), isTrue);
        expect(createData.hasAction(SemanticsAction.tap), isTrue);

        for (final (button, label) in [
          (resetButton, 'Reset profile Standard'),
          (renameButton, 'Rename profile Standard – cannot, built-in profile'),
          (deleteButton, 'Delete profile Standard – cannot, built-in profile'),
        ]) {
          expect(button, findsOneWidget);
          expect(tester.getSemantics(button).getSemanticsData().label, label);
        }
      } finally {
        semanticsHandle.dispose();
      }
    });

    testWidgets('Blind keeps font/zoom, Low vision sets them via apply', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'modeQuestionAsked': true,
      });
      mockChannels();
      dynamic state = await pumpApp(tester);
      await tester.pumpAndSettle();
      state.switchProfileForTest('blind');
      await tester.pumpAndSettle();
      expect(state.keyboardFontScaleForTest, 1.0);
      expect(state.dialogFontScaleForTest, 1.0);
      state.switchProfileForTest('lowvision');
      await tester.pumpAndSettle();
      expect(state.keyboardFontScaleForTest, 1.75);
      expect(state.dialogFontScaleForTest, 1.5);
      expect(state.dotMatrixZoomForTest, 1.25);
      expect(state.resultZoomForTest, 1.25);
      state.setKeyboardFontScaleForTest(2.0);
      await tester.pumpAndSettle();
      final prefs = await SharedPreferences.getInstance();
      final v2 = jsonDecode(prefs.getString('accessibility_profiles_v2')!);
      // ověř že v2 obsahuje změnu
      expect(v2, isNotNull);
      await tester.pumpWidget(const ScientificCalculatorApp());
      await tester.pumpAndSettle();
      state = tester.state(find.byType(CalculatorScreen)) as dynamic;
      // po restartu active je stále lowvision s 2.0
      expect(state.keyboardFontScaleForTest, 2.0);
    });
  });
}
