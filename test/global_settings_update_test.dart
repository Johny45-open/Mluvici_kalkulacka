import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mluvici_kalkulacka/l10n/app_localizations.dart';
import 'package:mluvici_kalkulacka/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('starší globalSettingsV3 bez Elektro předvolby použije Odpor', () {
    final oldSettings = GlobalSettings.defaults().toJson()
      ..remove('defaultElectricianCalculation');
    expect(
      GlobalSettings.fromJson(oldSettings).defaultElectricianCalculation,
      ElectricianCalculation.resistance,
    );
    oldSettings['defaultElectricianCalculation'] = 'futureValue';
    expect(
      GlobalSettings.fromJson(oldSettings).defaultElectricianCalculation,
      ElectricianCalculation.resistance,
    );
  });

  void mockChannels({List<String>? spoken}) {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(const MethodChannel('flutter_tts'), (
      call,
    ) async {
      if (call.method == 'speak') {
        spoken?.add(call.arguments?.toString() ?? '');
      }
      return 1;
    });
    messenger.setMockMethodCallHandler(
      const MethodChannel('com.example.mluvici_kalkulacka/accessibility'),
      (call) async => false,
    );
    messenger.setMockMethodCallHandler(
      const MethodChannel('dev.fluttercommunity.plus/package_info'),
      (call) async => <String, Object>{
        'appName': 'calculator',
        'packageName': 'test',
        'version': '1.0.0',
        'buildNumber': '1',
      },
    );
  }

  Future<dynamic> pumpApp(WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({
      'modeQuestionAsked': true,
      'themeMode': ThemeMode.light.index,
    });
    mockChannels();
    await tester.pumpWidget(const ScientificCalculatorApp());
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpAndSettle();
    return tester.state(find.byType(CalculatorScreen)) as dynamic;
  }

  testWidgets(
    'globální nastavení se aplikuje optimisticky před dokončením uložení',
    (tester) async {
      final dynamic state = await pumpApp(tester);

      final future = state.updateGlobalSettingsForTest(
        (GlobalSettings s) => s.copyWith(speechRate: 0.9),
      );
      // Bez await/pump: hodnota už musí být ve stavu (okamžitá UI odezva).
      expect(state.globalSettingsForTest.speechRate, 0.9);

      expect(await future, isTrue);
      await tester.pumpAndSettle();
      final prefs = await SharedPreferences.getInstance();
      final saved =
          jsonDecode(prefs.getString('globalSettingsV3')!)
              as Map<String, dynamic>;
      expect(saved['speechRate'], 0.9);
    },
  );

  testWidgets('výchozí Elektro výpočet se uloží a načte z globalSettingsV3', (
    tester,
  ) async {
    final dynamic state = await pumpApp(tester);
    expect(
      state.globalSettingsForTest.defaultElectricianCalculation,
      ElectricianCalculation.resistance,
    );
    final activeCalculation = state.selectedElectricianCalculationForTest;
    expect(
      await state.updateGlobalSettingsForTest(
        (GlobalSettings s) => s.copyWith(
          defaultElectricianCalculation: ElectricianCalculation.acPower,
        ),
      ),
      isTrue,
    );
    expect(state.selectedElectricianCalculationForTest, activeCalculation);
    await tester.pumpAndSettle();
    final prefs = await SharedPreferences.getInstance();
    final saved =
        jsonDecode(prefs.getString('globalSettingsV3')!)
            as Map<String, dynamic>;
    expect(saved['defaultElectricianCalculation'], 'acPower');

    await state.reloadGlobalSettingsForTest();
    expect(
      state.globalSettingsForTest.defaultElectricianCalculation,
      ElectricianCalculation.acPower,
    );
  });

  testWidgets('dvě souběžné změny různých polí se navzájem nepřepíšou', (
    tester,
  ) async {
    final dynamic state = await pumpApp(tester);

    final first = state.updateGlobalSettingsForTest(
      (GlobalSettings s) => s.copyWith(speechRate: 0.8),
    );
    final second = state.updateGlobalSettingsForTest(
      (GlobalSettings s) => s.copyWith(speechVolume: 0.4),
    );
    expect(await first, isTrue);
    expect(await second, isTrue);
    await tester.pumpAndSettle();

    expect(state.globalSettingsForTest.speechRate, 0.8);
    expect(state.globalSettingsForTest.speechVolume, 0.4);

    final prefs = await SharedPreferences.getInstance();
    final saved =
        jsonDecode(prefs.getString('globalSettingsV3')!)
            as Map<String, dynamic>;
    expect(saved['speechRate'], 0.8);
    expect(saved['speechVolume'], 0.4);
  });

  testWidgets('selhání uložení motivu vrátí předchozí hodnotu a ohlásí chybu', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'modeQuestionAsked': true,
      'themeMode': ThemeMode.dark.index,
    });
    final spoken = <String>[];
    mockChannels(spoken: spoken);

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('cs'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: CalculatorScreen(
          themeMode: ThemeMode.dark,
          onThemeModeChanged: (_) async => throw StateError('persist failed'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpAndSettle();
    final dynamic state =
        tester.state(find.byType(CalculatorScreen)) as dynamic;
    expect(state.globalSettingsForTest.themeMode, ThemeMode.dark);

    // Zapnout režim čtečky, aby chybová hláška šla sémantickým kanálem
    // a bylo ji možné v testu pozorovat (jinak jde do TTS).
    expect(
      await state.updateGlobalSettingsForTest(
        (GlobalSettings s) => s.copyWith(screenReaderMode: ScreenReaderMode.on),
      ),
      isTrue,
    );
    await tester.pumpAndSettle();
    final countBefore = state.publishedAnnouncementCountForTest as int;

    final saved = await state.updateGlobalSettingsForTest(
      (GlobalSettings s) => s.copyWith(themeMode: ThemeMode.light),
    );
    await tester.pumpAndSettle();

    expect(saved, isFalse);
    expect(
      state.globalSettingsForTest.themeMode,
      ThemeMode.dark,
      reason: 'Po selhání musí rollback vrátit předchozí motiv',
    );
    expect(
      state.publishedAnnouncementCountForTest as int,
      greaterThan(countBefore),
      reason: 'Chyba uložení se musí uživateli oznámit',
    );
    expect(
      state.lastAnnouncementForTest as String,
      anyOf(contains('nepodařilo uložit'), contains('could not be saved')),
    );
  });
}
