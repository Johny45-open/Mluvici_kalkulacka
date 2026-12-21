import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mluvici_kalkulacka/main.dart';
import 'package:mluvici_kalkulacka/surd.dart';
import 'package:mluvici_kalkulacka/config_validator.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Regresní testy jednotného „Rychlého nastavení kalkulačky".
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

  String seedV2Json() {
    final profiles = [
      AccessibilityProfile(
        id: 'standard',
        name: 'Standard',
        isBuiltIn: true,
        settings: AccessibilitySettings.defaultsStandard(),
      ),
      AccessibilityProfile(
        id: 'blind',
        name: 'Blind',
        isBuiltIn: true,
        settings: AccessibilitySettings.defaultsBlind(),
      ),
      AccessibilityProfile(
        id: 'lowvision',
        name: 'Low vision',
        isBuiltIn: true,
        settings: AccessibilitySettings.defaultsLowVision(),
      ),
    ];
    return jsonEncode(profiles.map((p) => p.toJson()).toList());
  }

  group('first-run detekce', () {
    test('1) prazdne prefs -> first run', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final prefs = await SharedPreferences.getInstance();
      expect(await isQuickSetupFirstRun(prefs), isTrue);
    });

    test('3) stara validni instalace -> migrace, zadny onboarding', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'accessibility_profiles_v2': seedV2Json(),
        'activeProfileId': 'blind',
        'modeQuestionAsked': true,
      });
      final prefs = await SharedPreferences.getInstance();
      expect(await isQuickSetupFirstRun(prefs), isFalse);
      // Migrace markeru probehla.
      expect(prefs.getBool('quickSetupCompleted'), isTrue);
      // Konfigurace zustava nedotcena.
      expect(prefs.getString('activeProfileId'), 'blind');
    });

    test(
      '4) validace persistovane konfigurace (seed, korupce, neplatne ID)',
      () {
        final validJson = seedV2Json();
        expect(
          hasPersistedUserConfiguration(
            profilesV2Json: validJson,
            activeProfileId: 'standard',
            hasModeQuestionAsked: true,
          ),
          isTrue,
        );
        // Bez modeQuestionAsked -> false
        expect(
          hasPersistedUserConfiguration(
            profilesV2Json: validJson,
            activeProfileId: 'standard',
            hasModeQuestionAsked: false,
          ),
          isFalse,
        );
        // Neplatny JSON -> false
        expect(
          hasPersistedUserConfiguration(
            profilesV2Json: 'neplatny json',
            activeProfileId: 'standard',
            hasModeQuestionAsked: true,
          ),
          isFalse,
        );
        // Neexistujici activeProfileId -> false
        expect(
          hasPersistedUserConfiguration(
            profilesV2Json: validJson,
            activeProfileId: 'neexistujici',
            hasModeQuestionAsked: true,
          ),
          isFalse,
        );
      },
    );

    test('quickSetupCompleted == true -> nikdy first run', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'quickSetupCompleted': true,
      });
      final prefs = await SharedPreferences.getInstance();
      expect(await isQuickSetupFirstRun(prefs), isFalse);
    });
  });

  group('presety a draft', () {
    test('5) standard preset', () {
      final d = QuickSetupDraft.defaults().applyPreset(
        QuickSetupPreset.standard,
      );
      expect(d.settings.accessibilityType, AccessibilityType.none);
      expect(d.settings.fontSizeMultiplier, 1.0);
      expect(d.detectedPreset, QuickSetupPreset.standard);
    });

    test('6) blind preset', () {
      final d = QuickSetupDraft.defaults().applyPreset(QuickSetupPreset.blind);
      expect(d.settings.accessibilityType, AccessibilityType.blind);
      expect(d.settings.announceExpression, isTrue);
      expect(d.detectedPreset, QuickSetupPreset.blind);
    });

    test('7) low vision preset', () {
      final d = QuickSetupDraft.defaults().applyPreset(
        QuickSetupPreset.lowVision,
      );
      expect(d.settings.accessibilityType, AccessibilityType.visuallyImpaired);
      expect(d.settings.fontSizeMultiplier, 1.75);
      expect(d.settings.useSixteenSegment, isTrue);
      expect(d.detectedPreset, QuickSetupPreset.lowVision);
    });

    test('8) custom draft', () {
      final d = QuickSetupDraft.defaults()
          .applyPreset(QuickSetupPreset.standard)
          .copyWith(
            settings: AccessibilitySettings.defaultsStandard().copyWith(
              fontSizeMultiplier: 1.2,
            ),
          );
      expect(d.detectedPreset, QuickSetupPreset.custom);
      expect(d.settings.fontSizeMultiplier, 1.2);
    });

    test('9) draft mutace nemeni prefs', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final prefs = await SharedPreferences.getInstance();
      final before = prefs.getKeys().toSet();
      var d = QuickSetupDraft.defaults();
      d = d.applyPreset(QuickSetupPreset.blind);
      d = d.copyWith(isDegreeMode: false, defaultMode: CalculatorMode.basic);
      expect(prefs.getKeys().toSet(), before);
      expect(prefs.containsKey('quickSetupCompleted'), isFalse);
    });
  });

  group('cancel / apply protokol', () {
    test('10+11) cancel nemeni konfiguraci, jen marker', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'accessibility_profiles_v2': seedV2Json(),
        'activeProfileId': 'standard',
        'modeQuestionAsked': true,
        'isDegreeMode': true,
        'themeMode': ThemeMode.dark.index,
      });
      final prefs = await SharedPreferences.getInstance();
      await markQuickSetupSeen(prefs);
      expect(prefs.getBool('quickSetupCompleted'), isTrue);
      expect(prefs.getString('activeProfileId'), 'standard');
      expect(prefs.getBool('isDegreeMode'), isTrue);
      expect(prefs.getInt('themeMode'), ThemeMode.dark.index);
    });

    test('12+13) apply ulozi cely config, restart ho obnovi', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final prefs = await SharedPreferences.getInstance();
      final draft = QuickSetupDraft.defaults()
          .applyPreset(QuickSetupPreset.blind)
          .copyWith(
            themeMode: ThemeMode.light,
            isDegreeMode: false,
            defaultMode: CalculatorMode.basic,
            resultDisplayMode: ResultDisplayMode.text,
            globalSettings: QuickSetupDraft.defaults().globalSettings.copyWith(
              defaultElectricianCalculation: ElectricianCalculation.acPower,
            ),
          );
      final contract = buildQuickSetupContract(
        draft: draft,
        profiles: [
          AccessibilityProfile(
            id: 'standard',
            name: 'Standard',
            isBuiltIn: true,
            settings: AccessibilitySettings.defaultsStandard(),
          ),
        ],
        activeProfileId: 'standard',
        statsSummaryOrder: const [
          StatsSummarySection.header,
          StatsSummarySection.dataValues,
          StatsSummarySection.computed,
        ],
        statsComputedOrder: StatsComputedItem.values,
        currencyFrom: 'CZK',
        currencyTo: 'EUR',
        devEnabled: false,
        devAutoDiagnostic: false,
        devDiagnosticDurationMs: 700,
        devPinCode: null,
        historyExactFormat: HistoryExactFormat.numeric,
      );
      expect(validateQuickSetupContract(contract).ok, isTrue);
      final olderContract =
          jsonDecode(jsonEncode(contract)) as Map<String, dynamic>;
      (olderContract['globalSettings'] as Map<String, dynamic>)
          .remove('defaultElectricianCalculation');
      expect(validateQuickSetupContract(olderContract).ok, isTrue);
      expect(
        parseContract(olderContract)
            .globalSettings
            .defaultElectricianCalculation,
        ElectricianCalculation.resistance,
      );
      await persistCanonicalContract(prefs, contract);
      await markQuickSetupSeen(prefs);

      expect(prefs.getString('activeProfileId'), 'standard');
      expect(prefs.getBool('isDegreeMode'), isFalse);
      expect(prefs.getInt('defaultMode'), CalculatorMode.basic.index);
      expect(
        (jsonDecode(prefs.getString('globalSettingsV3')!) as Map)[
          'defaultElectricianCalculation'
        ],
        'acPower',
      );
      expect(
        (jsonDecode(prefs.getString('globalSettingsV3')!)
            as Map)['resultDisplayMode'],
        'text',
      );
      expect(prefs.getInt('themeMode'), ThemeMode.light.index);
      expect(prefs.getBool('modeQuestionAsked'), isTrue);
      expect(prefs.getBool('quickSetupCompleted'), isTrue);

      // Restart: cteni z tehoz uloziste.
      final reloaded = await SharedPreferences.getInstance();
      expect(reloaded.getBool('isDegreeMode'), isFalse);
      final snapshot =
          jsonDecode(reloaded.getString('config_contract_v3')!)
              as Map<String, dynamic>;
      final parsed = parseContract(snapshot);
      expect(parsed.isDegreeMode, isFalse);
      expect(parsed.defaultMode, CalculatorMode.basic);
      expect(parsed.resultDisplayMode, ResultDisplayMode.text);
      expect(
        parsed.globalSettings.defaultElectricianCalculation,
        ElectricianCalculation.acPower,
      );
      expect(parsed.themeMode, ThemeMode.light);
      expect(
        parsed.profiles
            .firstWhere((p) => p.id == 'standard')
            .settings
            .accessibilityType,
        AccessibilityType.blind,
      );
    });

    test('14) nevalidni kontrakt se nesmi persistovat', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final prefs = await SharedPreferences.getInstance();
      final draft = QuickSetupDraft.defaults();
      final contract = buildQuickSetupContract(
        draft: draft,
        profiles: [
          AccessibilityProfile(
            id: 'standard',
            name: 'Standard',
            isBuiltIn: true,
            settings: AccessibilitySettings.defaultsStandard(),
          ),
        ],
        activeProfileId: 'standard',
        statsSummaryOrder: const [
          StatsSummarySection.header,
          StatsSummarySection.dataValues,
          StatsSummarySection.computed,
        ],
        statsComputedOrder: StatsComputedItem.values,
        currencyFrom: 'CZK',
        currencyTo: 'EUR',
        devEnabled: false,
        devAutoDiagnostic: false,
        devDiagnosticDurationMs: 700,
        devPinCode: null,
        historyExactFormat: HistoryExactFormat.numeric,
      );
      // Poskozene globalSettings -> validace selze -> caller nesmi volat persist.
      final broken = Map<String, dynamic>.from(contract);
      broken['globalSettings'] = <String, dynamic>{
        ...Map<String, dynamic>.from(contract['globalSettings'] as Map),
        'defaultMode': 'neexistujici_rezim',
      };
      expect(validateQuickSetupContract(broken).ok, isFalse);
      expect(prefs.containsKey('accessibility_profiles_v2'), isFalse);
      expect(prefs.containsKey('quickSetupCompleted'), isFalse);
    });
  });

  group('voice fallback', () {
    final available = [
      {'name': 'Czech Voice A', 'locale': 'cs-CZ'},
      {'name': 'English Voice', 'locale': 'en-US'},
    ];

    test('15) exact voice', () {
      final r = resolveVoice({
        'name': 'Czech Voice A',
        'locale': 'cs-CZ',
      }, available);
      expect(r, {'name': 'Czech Voice A', 'locale': 'cs-CZ'});
    });

    test('16) locale fallback', () {
      final r = resolveVoice({
        'name': 'Neexistujici hlas',
        'locale': 'cs-CZ',
      }, available);
      expect(r, {'name': 'Czech Voice A', 'locale': 'cs-CZ'});
    });

    test('17) default fallback (null)', () {
      expect(resolveVoice({'name': 'X', 'locale': 'de-DE'}, available), isNull);
      expect(resolveVoice(null, available), isNull);
      expect(resolveVoice({'name': 'X', 'locale': 'de-DE'}, []), isNull);
    });

    test('18) neznamy voice nezhodi import ani validaci', () {
      final contract = buildContractJson(
        profiles: [
          AccessibilityProfile(
            id: 'standard',
            name: 'Standard',
            isBuiltIn: true,
            settings: AccessibilitySettings.defaultsStandard(),
          ),
        ],
        activeProfileId: 'standard',
        themeMode: ThemeMode.dark,
        isDegreeMode: true,
        defaultMode: CalculatorMode.scientific,
        statsSummaryOrder: const [
          StatsSummarySection.header,
          StatsSummarySection.dataValues,
          StatsSummarySection.computed,
        ],
        statsComputedOrder: StatsComputedItem.values,
        currencyFrom: 'CZK',
        currencyTo: 'EUR',
        devEnabled: false,
        devAutoDiagnostic: false,
        devDiagnosticDurationMs: 700,
        devPinCode: null,
        resultDisplayMode: ResultDisplayMode.segment,
        resultNotationPreference: ResultNotationPreference.decimal,
        historyExactFormat: HistoryExactFormat.numeric,
        announceFractionAvailability: true,
        globalSettings: GlobalSettings.defaults().copyWith(
          ttsVoice: {'name': 'Mrtvy hlas', 'locale': 'xx-XX'},
          ttsVoiceName: 'Mrtvy hlas',
        ),
      );
      expect(validateContract(contract).ok, isTrue);
      final parsed = parseContract(contract);
      final resolved = resolveVoice(parsed.globalSettings.ttsVoice, available);
      expect(resolved, isNull); // default hlas, zadny pad
    });
  });

  group('global vs profil', () {
    test('19) resultDisplayMode je pouze global', () {
      final contract = buildContractJson(
        profiles: [
          AccessibilityProfile(
            id: 'standard',
            name: 'Standard',
            isBuiltIn: true,
            settings: AccessibilitySettings.defaultsStandard(),
          ),
        ],
        activeProfileId: 'standard',
        themeMode: ThemeMode.dark,
        isDegreeMode: true,
        defaultMode: CalculatorMode.scientific,
        statsSummaryOrder: const [
          StatsSummarySection.header,
          StatsSummarySection.dataValues,
          StatsSummarySection.computed,
        ],
        statsComputedOrder: StatsComputedItem.values,
        currencyFrom: 'CZK',
        currencyTo: 'EUR',
        devEnabled: false,
        devAutoDiagnostic: false,
        devDiagnosticDurationMs: 700,
        devPinCode: null,
        resultDisplayMode: ResultDisplayMode.auto,
        resultNotationPreference: ResultNotationPreference.decimal,
        historyExactFormat: HistoryExactFormat.numeric,
        announceFractionAvailability: true,
      );
      final settings = (contract['profiles'] as List).first['settings'] as Map;
      expect(settings.containsKey('resultDisplayMode'), isFalse);
      expect((contract['globalSettings'] as Map)['resultDisplayMode'], 'auto');
      final parsed = parseContract(contract);
      expect(parsed.resultDisplayMode, ResultDisplayMode.auto);
      // Stary export s profilovym rdm se migruje do globalu.
      final legacySettings = Map<String, dynamic>.from(settings)
        ..['resultDisplayMode'] = 'text';
      final legacy = Map<String, dynamic>.from(contract)
        ..['profiles'] = [
          {
            'id': 'standard',
            'name': 'Standard',
            'isBuiltIn': true,
            'settings': legacySettings,
          },
        ]
        ..remove('globalSettings');
      final gs = Map<String, dynamic>.from(contract['globalSettings'] as Map)
        ..remove('resultDisplayMode');
      legacy['globalSettings'] = gs;
      legacy['schemaVersion'] = 2;
      expect(parseContract(legacy).resultDisplayMode, ResultDisplayMode.text);
    });

    test(
      '20) historyExactFormat zustava global (persist + contract)',
      () async {
        SharedPreferences.setMockInitialValues(<String, Object>{});
        final prefs = await SharedPreferences.getInstance();
        final draft = QuickSetupDraft.defaults();
        final contract = buildQuickSetupContract(
          draft: draft,
          profiles: [
            AccessibilityProfile(
              id: 'standard',
              name: 'Standard',
              isBuiltIn: true,
              settings: AccessibilitySettings.defaultsStandard(),
            ),
          ],
          activeProfileId: 'standard',
          statsSummaryOrder: const [
            StatsSummarySection.header,
            StatsSummarySection.dataValues,
            StatsSummarySection.computed,
          ],
          statsComputedOrder: StatsComputedItem.values,
          currencyFrom: 'CZK',
          currencyTo: 'EUR',
          devEnabled: false,
          devAutoDiagnostic: false,
          devDiagnosticDurationMs: 700,
          devPinCode: null,
          historyExactFormat: HistoryExactFormat.exact,
        );
        expect(
          (contract['globalSettings'] as Map)['historyExactFormat'],
          'exact',
        );
        await persistCanonicalContract(prefs, contract);
        expect(prefs.getString('historyExactFormat'), 'exact');
        final snapshot =
            jsonDecode(prefs.getString('config_contract_v3')!)
                as Map<String, dynamic>;
        expect(
          (snapshot['globalSettings'] as Map)['historyExactFormat'],
          'exact',
        );
      },
    );

    test('21) schema obsahuje nove globalni klice', () async {
      final raw = await rootBundle.loadString('assets/config_schema_v3.json');
      final schema = jsonDecode(raw) as Map<String, dynamic>;
      final properties = schema['properties'] as Map<String, dynamic>;
      final global = properties['globalSettings'] as Map<String, dynamic>;
      final props = global['properties'] as Map<String, dynamic>;
      expect(props.containsKey('resultDisplayMode'), isTrue);
      expect(props.containsKey('historyExactFormat'), isTrue);
    });

    test('22+23) contract + import/export round-trip', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final prefs = await SharedPreferences.getInstance();
      final draft = QuickSetupDraft.defaults()
          .applyPreset(QuickSetupPreset.lowVision)
          .copyWith(resultDisplayMode: ResultDisplayMode.auto);
      final contract = buildQuickSetupContract(
        draft: draft,
        profiles: [
          AccessibilityProfile(
            id: 'standard',
            name: 'Standard',
            isBuiltIn: true,
            settings: AccessibilitySettings.defaultsStandard(),
          ),
          AccessibilityProfile(
            id: 'blind',
            name: 'Blind',
            isBuiltIn: true,
            settings: AccessibilitySettings.defaultsBlind(),
          ),
        ],
        activeProfileId: 'blind',
        statsSummaryOrder: const [
          StatsSummarySection.header,
          StatsSummarySection.dataValues,
          StatsSummarySection.computed,
        ],
        statsComputedOrder: StatsComputedItem.values,
        currencyFrom: 'CZK',
        currencyTo: 'EUR',
        devEnabled: false,
        devAutoDiagnostic: false,
        devDiagnosticDurationMs: 700,
        devPinCode: null,
        historyExactFormat: HistoryExactFormat.numeric,
      );
      // Export -> parse -> save -> load -> export beze ztrat.
      final exported = jsonDecode(jsonEncode(contract)) as Map<String, dynamic>;
      expect(validateContract(exported).ok, isTrue);
      await persistCanonicalContract(prefs, exported);
      final snapshot =
          jsonDecode(prefs.getString('config_contract_v3')!)
              as Map<String, dynamic>;
      final reparsed = parseContract(snapshot);
      expect(reparsed.resultDisplayMode, ResultDisplayMode.auto);
      expect(reparsed.activeProfileId, 'blind');
      // Draft (lowVision preset) se aplikuje do AKTIVNIHO profilu 'blind'.
      expect(
        reparsed.profiles
            .firstWhere((p) => p.id == 'blind')
            .settings
            .fontSizeMultiplier,
        1.75,
      );
    });
  });

  /// Simulace restartu aplikace: nová instance úložiště inicializovaná
  /// hodnotami, která předchozí instance skutečně uložila (persistence).
  Future<SharedPreferences> simulateAppRestart(SharedPreferences saved) async {
    final stored = <String, Object>{};
    for (final k in saved.getKeys()) {
      final v = saved.get(k);
      if (v != null) stored[k] = v;
    }
    SharedPreferences.setMockInitialValues(stored);
    return SharedPreferences.getInstance();
  }

  Map<String, dynamic> makeContract({
    bool? announceFractionAvailability,
    String? resultNotationPreference,
    Map<String, dynamic>? extraGlobalSettings,
  }) {
    final c = buildContractJson(
      profiles: [
        AccessibilityProfile(
          id: 'standard',
          name: 'Standard',
          isBuiltIn: true,
          settings: AccessibilitySettings.defaultsStandard(),
        ),
      ],
      activeProfileId: 'standard',
      themeMode: ThemeMode.dark,
      isDegreeMode: true,
      defaultMode: CalculatorMode.scientific,
      statsSummaryOrder: const [
        StatsSummarySection.header,
        StatsSummarySection.dataValues,
        StatsSummarySection.computed,
      ],
      statsComputedOrder: StatsComputedItem.values,
      currencyFrom: 'CZK',
      currencyTo: 'EUR',
      devEnabled: false,
      devAutoDiagnostic: false,
      devDiagnosticDurationMs: 700,
      devPinCode: null,
      resultDisplayMode: ResultDisplayMode.segment,
      resultNotationPreference: ResultNotationPreference.decimal,
      historyExactFormat: HistoryExactFormat.numeric,
      announceFractionAvailability: announceFractionAvailability ?? true,
    );
    final gs = Map<String, dynamic>.from(c['globalSettings'] as Map);
    if (resultNotationPreference != null) {
      gs['resultNotationPreference'] = resultNotationPreference;
    }
    if (extraGlobalSettings != null) {
      gs.addAll(extraGlobalSettings);
    }
    c['globalSettings'] = gs;
    return c;
  }

  group('Fáze 0 – validátor a uložení konfigurace', () {
    test('T0-1) resultNotationPreference nevyvolava unknownKey', () {
      final contract = makeContract(resultNotationPreference: 'fraction');
      final res = validateContract(contract);
      expect(
        res.warnings.where(
          (w) =>
              w.code == 'unknownKey' &&
              w.path == 'globalSettings.resultNotationPreference',
        ),
        isEmpty,
      );
    });

    test('T0-2) skutecne neznama klic nadale vyvolava unknownKey', () {
      final contract = makeContract(
        extraGlobalSettings: const {'neexistujiciKlicXyz': 'hodnota'},
      );
      final res = validateContract(contract);
      expect(
        res.warnings.where(
          (w) =>
              w.code == 'unknownKey' &&
              w.path == 'globalSettings.neexistujiciKlicXyz',
        ),
        isNotEmpty,
      );
    });

    test(
      'T0-3) persistCanonicalContract ulozi announceFractionAvailability (true i false)',
      () async {
        SharedPreferences.setMockInitialValues(<String, Object>{});
        var prefs = await SharedPreferences.getInstance();
        var contract = makeContract(announceFractionAvailability: false);
        await persistCanonicalContract(prefs, contract);
        expect(
          (jsonDecode(prefs.getString('globalSettingsV3')!)
              as Map)['announceFractionAvailability'],
          isFalse,
        );

        prefs = await SharedPreferences.getInstance();
        contract = makeContract(announceFractionAvailability: true);
        await persistCanonicalContract(prefs, contract);
        expect(
          (jsonDecode(prefs.getString('globalSettingsV3')!)
              as Map)['announceFractionAvailability'],
          isTrue,
        );
      },
    );

    test(
      'T0-4) Quick Setup na false + uložení + restart zachová false',
      () async {
        SharedPreferences.setMockInitialValues(<String, Object>{});
        final prefs = await SharedPreferences.getInstance();
        final draft = QuickSetupDraft.defaults()
            .applyPreset(QuickSetupPreset.blind)
            .copyWith(announceFractionAvailability: false);
        final contract = buildQuickSetupContract(
          draft: draft,
          profiles: [
            AccessibilityProfile(
              id: 'standard',
              name: 'Standard',
              isBuiltIn: true,
              settings: AccessibilitySettings.defaultsStandard(),
            ),
          ],
          activeProfileId: 'standard',
          statsSummaryOrder: const [
            StatsSummarySection.header,
            StatsSummarySection.dataValues,
            StatsSummarySection.computed,
          ],
          statsComputedOrder: StatsComputedItem.values,
          currencyFrom: 'CZK',
          currencyTo: 'EUR',
          devEnabled: false,
          devAutoDiagnostic: false,
          devDiagnosticDurationMs: 700,
          devPinCode: null,
          historyExactFormat: HistoryExactFormat.numeric,
        );
        expect(
          (contract['globalSettings'] as Map)['announceFractionAvailability'],
          isFalse,
        );
        expect(validateQuickSetupContract(contract).ok, isTrue);
        await persistCanonicalContract(prefs, contract);
        expect(
          (jsonDecode(prefs.getString('globalSettingsV3')!)
              as Map)['announceFractionAvailability'],
          isFalse,
        );

        // Restart: nova instance uloziste z persistovanych hodnot.
        final reloaded = await simulateAppRestart(prefs);
        expect(
          (jsonDecode(reloaded.getString('globalSettingsV3')!)
              as Map)['announceFractionAvailability'],
          isFalse,
        );
      },
    );

    test('T0-5) chybějící hodnota v kontraktu použije výchozí true', () {
      final contract = makeContract(announceFractionAvailability: true);
      final gs = Map<String, dynamic>.from(contract['globalSettings'] as Map)
        ..remove('announceFractionAvailability');
      contract['globalSettings'] = gs;
      // V3 exports require the key; parsing still provides the safe default.
      expect(validateContract(contract).ok, isFalse);
      final parsed = parseContract(contract);
      expect(parsed.announceFractionAvailability, isTrue);
    });

    test(
      'T0-6) validateQuickSetupContract se chová konzistentně s validateContract',
      () {
        final valid = makeContract();
        final a = validateQuickSetupContract(valid);
        final b = validateContract(valid);
        expect(a.ok, b.ok);
        expect(a.errors.length, b.errors.length);
        expect(a.warnings.length, b.warnings.length);

        final broken = makeContract(
          extraGlobalSettings: const {'defaultMode': 'neexistujici_rezim'},
        );
        final c = validateQuickSetupContract(broken);
        final d = validateContract(broken);
        expect(c.ok, d.ok);
        expect(c.errors.length, d.errors.length);
        expect(c.warnings.length, d.warnings.length);
        expect(c.ok, isFalse);
      },
    );

    test(
      'T0-7) import konfigurace s announceFractionAvailability: false prežije restart',
      () async {
        SharedPreferences.setMockInitialValues(<String, Object>{});
        final prefs = await SharedPreferences.getInstance();
        // Simulovany import: cteni z „souboru" (JSON round-trip) s
        // vypnutym upozornovanim na zlomek.
        final imported = makeContract(announceFractionAvailability: false);
        final round = jsonDecode(jsonEncode(imported)) as Map<String, dynamic>;
        expect(validateContract(round).ok, isTrue);
        await persistCanonicalContract(prefs, round);
        expect(
          (jsonDecode(prefs.getString('globalSettingsV3')!)
              as Map)['announceFractionAvailability'],
          isFalse,
        );

        // Restart: nova instance uloziste z persistovanych hodnot.
        final reloaded = await simulateAppRestart(prefs);
        expect(
          (jsonDecode(reloaded.getString('globalSettingsV3')!)
              as Map)['announceFractionAvailability'],
          isFalse,
        );
      },
    );

    test(
      'v2 backup imports active-profile globals and re-exports canonically as v3',
      () async {
        final legacy = makeContract();
        legacy['schemaVersion'] = 2;
        legacy['activeProfileId'] = 'blind';
        final baseSettings = Map<String, dynamic>.from(
          ((legacy['profiles'] as List).first as Map)['settings'] as Map,
        );
        final standardSettings = Map<String, dynamic>.from(baseSettings)
          ..addAll({
            'screenReaderMode': 'off',
            'ttsEnabled': true,
            'speechRate': 0.3,
            'speechVolume': 0.8,
            'ttsEngine': 'standard-engine',
            'ttsVoice': {'name': 'Standard', 'locale': 'en-US'},
            'ttsVoiceName': 'Standard',
            'resultDisplayMode': 'segment',
            'announceFractionAvailability': true,
          });
        final blindSettings = Map<String, dynamic>.from(baseSettings)
          ..['accessibilityType'] = 'blind'
          ..['dialogFontScale'] = 1.6
          ..addAll({
            'screenReaderMode': 'on',
            'ttsEnabled': false,
            'speechRate': 0.75,
            'speechVolume': 0.35,
            'ttsEngine': 'blind-engine',
            'ttsVoice': {'name': 'Blind', 'locale': 'cs-CZ'},
            'ttsVoiceName': 'Blind',
            'resultDisplayMode': 'text',
            'announceFractionAvailability': false,
          });
        legacy['profiles'] = [
          {
            'id': 'standard',
            'name': 'Standard',
            'isBuiltIn': true,
            'settings': standardSettings,
          },
          {
            'id': 'blind',
            'name': 'Blind',
            'isBuiltIn': true,
            'settings': blindSettings,
          },
        ];
        final globals =
            Map<String, dynamic>.from(legacy['globalSettings'] as Map)..addAll({
              'statsDisplayConfig': StatsDisplayConfig.defaults().toJson(),
            });
        for (final key in [
          'screenReaderMode',
          'ttsEnabled',
          'speechRate',
          'speechVolume',
          'ttsEngine',
          'ttsVoice',
          'ttsVoiceName',
          'resultDisplayMode',
          'announceFractionAvailability',
        ]) {
          globals.remove(key);
        }
        legacy['globalSettings'] = globals;

        final validation = validateContract(legacy);
        expect(
          validation.ok,
          isTrue,
          reason: validation.errors
              .map((error) => '${error.path}: ${error.message} (${error.code})')
              .join('\n'),
        );
        final imported = parseContract(legacy);
        expect(imported.globalSettings.screenReaderMode, ScreenReaderMode.on);
        expect(imported.globalSettings.ttsEnabled, isFalse);
        expect(imported.globalSettings.speechRate, 0.75);
        expect(imported.globalSettings.speechVolume, 0.35);
        expect(imported.globalSettings.ttsVoice, {
          'name': 'Blind',
          'locale': 'cs-CZ',
        });
        expect(
          imported.globalSettings.resultDisplayMode,
          ResultDisplayMode.text,
        );
        expect(imported.globalSettings.announceFractionAvailability, isFalse);
        expect(
          imported.profiles
              .firstWhere((p) => p.id == 'blind')
              .settings
              .dialogFontScale,
          1.6,
        );

        final v1 = jsonDecode(jsonEncode(legacy)) as Map<String, dynamic>;
        v1['schemaVersion'] = 1;
        final v1Globals = Map<String, dynamic>.from(v1['globalSettings'] as Map)
          ..remove('statsDisplayConfig')
          ..['statsComputedOrder'] = [
            'mean',
            'sum',
            'variance',
            'sd',
            'median',
            'min',
            'max',
            'mode',
            'cv',
            'wmean',
          ];
        v1['globalSettings'] = v1Globals;
        expect(validateContract(v1).ok, isTrue);
        final importedV1 = parseContract(v1);
        expect(importedV1.globalSettings.ttsEnabled, isFalse);
        expect(importedV1.globalSettings.speechRate, 0.75);
        expect(
          importedV1.globalSettings.resultDisplayMode,
          ResultDisplayMode.text,
        );

        SharedPreferences.setMockInitialValues(<String, Object>{});
        final oldPrefs = await SharedPreferences.getInstance();
        await persistCanonicalContract(oldPrefs, legacy);
        final exported =
            jsonDecode(oldPrefs.getString('config_contract_v3')!)
                as Map<String, dynamic>;
        expect(exported['schemaVersion'], 3);
        expect(
          ((exported['profiles'] as List).last as Map)['settings'].containsKey(
            'ttsEnabled',
          ),
          isFalse,
        );
        final newPrefs = await simulateAppRestart(oldPrefs);
        await persistCanonicalContract(newPrefs, exported);
        final restored = parseContract(
          jsonDecode(newPrefs.getString('config_contract_v3')!)
              as Map<String, dynamic>,
        );
        expect(restored.globalSettings.ttsEnabled, isFalse);
        expect(restored.globalSettings.speechRate, 0.75);
        expect(restored.globalSettings.speechVolume, 0.35);
        expect(restored.globalSettings.ttsVoiceName, 'Blind');
        expect(
          restored.globalSettings.resultDisplayMode,
          ResultDisplayMode.text,
        );
        expect(
          restored.profiles
              .firstWhere((p) => p.id == 'blind')
              .settings
              .dialogFontScale,
          1.6,
        );
      },
    );
  });

  group('startup widget', () {
    testWidgets(
      '2) first run zobrazi Quick Setup pouze jednou s úvodem a tlačítkem Skip setup',
      (tester) async {
        SharedPreferences.setMockInitialValues(<String, Object>{});
        mockChannels();
        await pumpApp(tester);
        await tester.pump(const Duration(seconds: 3));
        await tester.pumpAndSettle();
        expect(find.text('Quick calculator setup'), findsOneWidget);
        expect(find.text('Apply settings'), findsOneWidget);
        expect(find.text('Skip setup'), findsOneWidget);
        expect(
          find.text(
            'Welcome to Talking Calculator. Swipe right or left with one finger to move between controls, and double-tap to activate them.\n\nFind button 2 and activate it, then Plus, then 3, and finally the Equals button. The result should be 5. The result is always a separate element. Use To start, One character left, One character right, and To end to adjust the cursor. Change modes by choosing a mode name in the mode selector.\n\nChoose an accessibility preset here. You can adjust advanced settings later in the expandable section or in More options. Reopen the guide from More options through Help.',
          ),
          findsOneWidget,
        );
        expect(find.text('Advanced settings'), findsOneWidget);

        // Přeskočit: dialog zmizi, marker se ulozi, konfigurace se nemění.
        await tester.tap(find.text('Skip setup'));
        await tester.pumpAndSettle();
        expect(find.text('Quick calculator setup'), findsNothing);
        var prefs = await SharedPreferences.getInstance();
        expect(prefs.getBool('quickSetupCompleted'), isTrue);

        // Restart: dialog se uz neukaze.
        await tester.pumpWidget(const ScientificCalculatorApp());
        await tester.pump(const Duration(seconds: 3));
        await tester.pumpAndSettle();
        expect(find.text('Quick calculator setup'), findsNothing);
        prefs = await SharedPreferences.getInstance();
        expect(prefs.getBool('quickSetupCompleted'), isTrue);
      },
    );

    testWidgets('stara instalace neukazuje onboarding', (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'accessibility_profiles_v2': seedV2Json(),
        'activeProfileId': 'standard',
        'modeQuestionAsked': true,
      });
      mockChannels();
      await pumpApp(tester);
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      expect(find.text('Quick calculator setup'), findsNothing);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('activeProfileId'), 'standard');
    });

    testWidgets('poškozená nebo neúplná konfigurace se nedetekuje jako validní', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'accessibility_profiles_v2': '{invalid json',
        'activeProfileId': 'standard',
        'modeQuestionAsked': true,
      });
      mockChannels();
      await pumpApp(tester);
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      // Protože je JSON poškozený, detekce selže a spustí se onboarding (first run).
      expect(find.text('Quick calculator setup'), findsOneWidget);
    });

    testWidgets('apply z dialogu ulozi blind preset', (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      mockChannels();
      await pumpApp(tester);
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      expect(find.text('Quick calculator setup'), findsOneWidget);
      // Predvolba Nevidomy (prvni vyskyt 'Blind' patri predvolbam).
      final blindSegment = find.text('Blind').first;
      await tester.ensureVisible(blindSegment);
      await tester.pumpAndSettle();
      await tester.tap(blindSegment);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Apply settings'));
      await tester.pumpAndSettle();
      expect(find.text('Quick calculator setup'), findsNothing);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('quickSetupCompleted'), isTrue);
      final v2 =
          jsonDecode(prefs.getString('accessibility_profiles_v2')!) as List;
      final active =
          (v2.firstWhere(
                    (e) =>
                        (e as Map)['id'] == prefs.getString('activeProfileId'),
                  )
                  as Map)['settings']
              as Map;
      expect(active['accessibilityType'], AccessibilityType.blind.index);
    });
  });
}
