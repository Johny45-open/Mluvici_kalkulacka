import 'package:flutter/foundation.dart'
    show debugDefaultTargetPlatformOverride;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mluvici_kalkulacka/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final List<String> ttsLog = [];

  setUp(() {
    ttsLog.clear();
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(const MethodChannel('flutter_tts'), (
      MethodCall call,
    ) async {
      if (call.method == 'speak') {
        ttsLog.add(call.arguments.toString());
        return 1;
      }
      if (call.method == 'getLanguages') return ['cs-CZ', 'en-US'];
      if (call.method == 'getVoices') {
        return [
          {'name': 'cs-cz-voice', 'locale': 'cs-CZ'},
        ];
      }
      if (call.method == 'isLanguageAvailable') return 1;
      return 1;
    });
    messenger.setMockMethodCallHandler(
      const MethodChannel('com.example.mluvici_kalkulacka/accessibility'),
      (MethodCall call) async {
        if (call.method == 'isScreenReaderEnabled') return true;
        return null;
      },
    );
    messenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/package_info'),
      (MethodCall call) async => <String, dynamic>{
        'appName': 'Mluvící kalkulačka',
        'packageName': 'com.example.mluvici_kalkulacka',
        'version': '1.0.0',
        'buildNumber': '1',
      },
    );
  });

  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets(
    'First run with active Android TalkBack publishes welcome message exactly once even when Quick Setup opens',
    (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      try {
        SharedPreferences.setMockInitialValues(<String, Object>{});

        await tester.pumpWidget(const ScientificCalculatorApp());
        // Nechat doběhnout inicializaci TTS, postFrameCallback i 2200ms Quick Setup timer.
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pump(const Duration(milliseconds: 2500));
        await tester.pumpAndSettle();

        final dynamic state = tester.state(find.byType(CalculatorScreen));

        final int count = state.publishedAnnouncementCountForTest as int;
        final String? last = state.lastAnnouncementForTest as String?;

        // Uvítací zpráva musela být publikována přes Semantics právě jednou,
        // a nikoli přes vlastní TTS.
        expect(count, 1);
        expect(
          last,
          anyOf(
            contains('Vítejte v Mluvící kalkulačce'),
            contains('Welcome to the talking calculator'),
          ),
        );
        expect(ttsLog, isEmpty);

        // Quick Setup dialog je otevřený – zavřeme/dokončíme ho a ověříme, že
        // aplikace pokračuje a zpráva se nezopakuje.
        expect(find.byType(AlertDialog), findsOneWidget);
        final doneButton = find.widgetWithText(TextButton, 'Hotovo');
        if (doneButton.evaluate().isNotEmpty) {
          await tester.tap(doneButton);
        } else {
          await tester.tap(find.byType(TextButton).last);
        }
        await tester.pumpAndSettle();

        expect(find.byType(AlertDialog), findsNothing);
        expect(state.publishedAnnouncementCountForTest as int, 1);
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    },
  );

  testWidgets(
    'Subsequent run with already configured app publishes welcome message once and does not open Quick Setup',
    (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      try {
        SharedPreferences.setMockInitialValues(<String, Object>{
          'quickSetupCompleted': true,
          'modeQuestionAsked': true,
        });

        await tester.pumpWidget(const ScientificCalculatorApp());
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pump(const Duration(milliseconds: 2500));
        await tester.pumpAndSettle();

        final dynamic state = tester.state(find.byType(CalculatorScreen));

        expect(state.publishedAnnouncementCountForTest as int, 1);
        expect(
          state.lastAnnouncementForTest as String?,
          anyOf(
            contains('Vítejte v Mluvící kalkulačce'),
            contains('Welcome to the talking calculator'),
          ),
        );
        expect(find.byType(AlertDialog), findsNothing);
        expect(ttsLog, isEmpty);
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    },
  );
}
