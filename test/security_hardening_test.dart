import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mluvici_kalkulacka/auto_import.dart';
import 'package:mluvici_kalkulacka/config_validator.dart';
import 'package:mluvici_kalkulacka/main.dart';
import 'package:mluvici_kalkulacka/surd.dart';

Map<String, dynamic> _baseContract({bool includeDevMode = true}) {
  return buildContractJson(
    profiles: [
      AccessibilityProfile(
        id: 'default',
        name: 'Výchozí',
        isBuiltIn: true,
        settings: AccessibilitySettings.defaultsStandard(),
      ),
    ],
    activeProfileId: 'default',
    themeMode: ThemeMode.system,
    isDegreeMode: true,
    defaultMode: CalculatorMode.basic,
    statsSummaryOrder: [StatsSummarySection.values.first],
    statsComputedOrder: [StatsComputedItem.values.first],
    currencyFrom: 'EUR',
    currencyTo: 'CZK',
    devEnabled: true,
    devAutoDiagnostic: true,
    devDiagnosticDurationMs: 1200,
    devPinCode: '4321',
    resultDisplayMode: ResultDisplayMode.values.first,
    resultNotationPreference: ResultNotationPreference.values.first,
    historyExactFormat: HistoryExactFormat.values.first,
    announceFractionAvailability: true,
    includeLocalDevSecrets: includeDevMode,
  );
}

void main() {
  group('DevMode export isolation', () {
    test('portable export never includes real PIN and resets devMode flags', () {
      final exported = _baseContract(includeDevMode: false);
      final devMode =
          (exported['globalSettings'] as Map<String, dynamic>)['devMode']
              as Map<String, dynamic>;

      expect(devMode['enabled'], isFalse);
      expect(devMode['autoDiagnostic'], isFalse);
      expect(devMode['diagnosticDurationMs'], 700);
      expect(devMode.containsKey('pinCode'), isFalse);
    });

    test('internal persistence snapshot preserves local devMode and PIN', () {
      final internal = _baseContract(includeDevMode: true);
      final devMode =
          (internal['globalSettings'] as Map<String, dynamic>)['devMode']
              as Map<String, dynamic>;

      expect(devMode['enabled'], isTrue);
      expect(devMode['autoDiagnostic'], isTrue);
      expect(devMode['diagnosticDurationMs'], 1200);
      expect(devMode['pinCode'], '4321');
    });
  });

  group('Validator limits against malicious configs', () {
    test('rejects excessively nested JSON', () {
      dynamic nested = <String, dynamic>{'leaf': 1};
      for (var i = 0; i < maxJsonDepth + 2; i++) {
        nested = <String, dynamic>{'child': nested};
      }
      final vr = validateContract(nested);
      expect(vr.ok, isFalse);
      expect(vr.errors.any((e) => e.code == 'max_depth'), isTrue);
    });

    test('rejects too many profiles', () {
      final contract = _baseContract(includeDevMode: false);
      final baseProfile = (contract['profiles'] as List).first as Map;
      contract['profiles'] = List.generate(
        maxProfilesCount + 1,
        (i) => {
          ...Map<String, dynamic>.from(baseProfile),
          'id': 'p_$i',
          'name': 'Profile $i',
        },
      );
      final vr = validateContract(contract);
      expect(vr.ok, isFalse);
      expect(vr.errors.any((e) => e.code == 'max_items'), isTrue);
    });

    test('rejects overly long profile id and name', () {
      final contract = _baseContract(includeDevMode: false);
      final profiles = contract['profiles'] as List;
      final first = Map<String, dynamic>.from(profiles.first as Map);
      first['id'] = 'a' * (maxIdentifierLength + 1);
      first['name'] = 'b' * (maxNameLength + 1);
      contract['profiles'] = [first];
      contract['activeProfileId'] = 'c' * (maxIdentifierLength + 1);

      final vr = validateContract(contract);
      expect(vr.ok, isFalse);
      expect(
        vr.errors.where((e) => e.code == 'max_length').length,
        greaterThanOrEqualTo(3),
      );
    });
  });

  group('Auto-import file size limit', () {
    test('rejects config file larger than maxConfigFileBytes before parsing', () async {
      final tempDir = await Directory.systemTemp.createTemp('auto_import_sec_');
      try {
        final oversizedFile = File(
          '${tempDir.path}${Platform.pathSeparator}mluvici_kalkulacka_config_v3.json',
        );
        final bytes = List<int>.filled(maxConfigFileBytes + 10, 0x20);
        await oversizedFile.writeAsBytes(bytes, flush: true);

        final outcome = await findConfigFile(tempDir.path);
        expect(outcome.status, AutoImportStatus.invalidConfiguration);
        expect(outcome.details, contains('maximum size limit'));
      } finally {
        await tempDir.delete(recursive: true);
      }
    });
  });
}
