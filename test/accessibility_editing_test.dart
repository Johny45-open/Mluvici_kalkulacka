import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mluvici_kalkulacka/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
            call.method == 'isScreenReaderEnabled')
          return false;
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

  group('Editing draft', () {
    testWidgets('editing a profile does not change global settings', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'modeQuestionAsked': true,
        'themeMode': ThemeMode.light.index,
      });
      mockChannels();
      dynamic state = await pumpApp(tester);
      await tester.pumpAndSettle(const Duration(milliseconds: 500));
      final beforeV2 = (await SharedPreferences.getInstance()).getString(
        'accessibility_profiles_v2',
      );
      state.startEditingForTest('standard');
      await tester.pumpAndSettle();
      state.updateEditingForTest(
        (AccessibilitySettings s) => s.copyWith(
          dialogFontScale: 2.0,
          accessibilityType: AccessibilityType.visuallyImpaired,
        ),
      );
      await tester.pumpAndSettle();
      expect(state.dialogFontScaleNotifierForTest.value, 2.0);
      expect(state.themeModeForTest, ThemeMode.light);
      expect(state.globalSettingsForTest.speechRate, 0.5);
      expect(
        state.profilesForTest
            .firstWhere((p) => p.id == 'standard')
            .settings
            .dialogFontScale,
        1.0,
      );
      final midV2 = (await SharedPreferences.getInstance()).getString(
        'accessibility_profiles_v2',
      );
      expect(midV2, beforeV2);
      state.discardEditingForTest();
      await tester.pumpAndSettle();
      expect(state.editingDraftForTest, isNull);
      expect(state.dialogFontScaleNotifierForTest.value, 1.0);
      expect(state.themeModeForTest, ThemeMode.light);
      final afterV2 = (await SharedPreferences.getInstance()).getString(
        'accessibility_profiles_v2',
      );
      expect(afterV2, beforeV2);
    });

    testWidgets(
      'souhrn změn editoru používá lokalizované názvy, ne enum.name',
      (tester) async {
        SharedPreferences.setMockInitialValues(<String, Object>{
          'modeQuestionAsked': true,
          'themeMode': ThemeMode.light.index,
        });
        mockChannels();
        final spoken = <String>[];
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(const MethodChannel('flutter_tts'), (
              call,
            ) async {
              if (call.method == 'speak') {
                // flutter_tts předává text jako prostý řetězec (ne mapu).
                spoken.add(call.arguments?.toString() ?? '');
              }
              return 1;
            });

        dynamic state = await pumpApp(tester);
        await tester.pumpAndSettle(const Duration(milliseconds: 500));
        state.showAccessibilityDialogForTest();
        await tester.pumpAndSettle();
        final editButton = find.text('Upravit').evaluate().isNotEmpty
            ? find.text('Upravit')
            : find.text('Edit');
        await tester.tap(editButton);
        await tester.pumpAndSettle();
        await tester.pump(const Duration(milliseconds: 100));
        await tester.pumpAndSettle();

        // Okamžité hlášky segmentů editoru (souhrn při Uložit se nehlásí).
        Future<void> tapSegment<T>(List<String> labels) async {
          Finder? finder;
          for (final label in labels) {
            final candidate = find.descendant(
              of: find.byType(SegmentedButton<T>),
              matching: find.text(label),
            );
            if (candidate.evaluate().isNotEmpty) {
              finder = candidate;
              break;
            }
          }
          expect(finder, isNotNull, reason: 'Segment $T nebyl nalezen');
          await tester.scrollUntilVisible(
            finder!,
            250,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.pumpAndSettle();
          await tester.tap(finder);
          await tester.pumpAndSettle();
        }

        spoken.clear();
        await tapSegment<DialogSize>(['Široký', 'Wide']);
        await tapSegment<ThousandGroupGap>(['Velká', 'Large']);
        await tester.pumpAndSettle();

        final allSpoken = spoken.join('\n');
        // Lokalita aplikace závisí na platformě testu – akceptujeme CS i EN
        // lokalizované názvy, technické názvy enumů nikdy.
        expect(allSpoken, anyOf(contains('Široký'), contains('Wide')));
        expect(allSpoken, anyOf(contains('Velká'), contains('Large')));
        for (final technical in [
          'wide',
          'large',
          'visuallyImpaired',
          'compact',
          'fullscreen',
        ]) {
          expect(
            allSpoken.contains(technical),
            isFalse,
            reason:
                'Technický název enumu "$technical" se nesmí hlásit: $spoken',
          );
        }
        state.discardEditingForTest();
      },
    );
  });
}
