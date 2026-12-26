import 'package:flutter_test/flutter_test.dart';
import 'package:mluvici_kalkulacka/main.dart';

void main() {
  test('legacy history formats remain readable', () {
    final oldPipe = CalculationHistoryEntry.fromStorageString('2+2|4');
    final oldEquals = CalculationHistoryEntry.fromStorageString('3+3=6');
    final oldJson = CalculationHistoryEntry.fromStorageString(
      '{"v":1,"exp":"4+1","res":"5","dbl":5}',
    );

    expect(oldPipe.expression, '2+2');
    expect(oldPipe.numericResult, '4');
    expect(oldPipe.success, isTrue);
    expect(oldEquals.expression, '3+3');
    expect(oldJson.originalInput, isNull);
    expect(oldJson.electricianVariant, isNull);
  });

  test('failed and successful electrician entries round trip', () {
    final failed = CalculationHistoryEntry.fromSurd(
      'PWR_P(12;)',
      '',
      mode: 'electrician',
      originalInput: '12;',
      electricianOperation: 'PWR_P',
      electricianVariant: 'voltageCurrent',
      success: false,
      errorMessage: 'Zadejte dvě hodnoty.',
    );
    final restored = CalculationHistoryEntry.fromStorageString(
      failed.toStorageString(),
    );

    expect(restored.success, isFalse);
    expect(restored.numericResult, isEmpty);
    expect(restored.resultDouble, isNull);
    expect(restored.originalInput, '12;');
    expect(restored.electricianOperation, 'PWR_P');
    expect(restored.electricianVariant, 'voltageCurrent');
    expect(restored.errorMessage, 'Zadejte dvě hodnoty.');

    final success = CalculationHistoryEntry.fromSurd(
      'AC_Q(230;2;30)',
      '230 var',
      numericValue: 230,
      mode: 'electrician',
      originalInput: '230;2;30',
      electricianOperation: 'AC_Q',
      electricianVariant: 'reactive',
    );
    final successRestored = CalculationHistoryEntry.fromStorageString(
      success.toStorageString(),
    );
    expect(successRestored.success, isTrue);
    expect(successRestored.originalInput, '230;2;30');
    expect(successRestored.electricianVariant, 'reactive');
  });

  test('currency and unit conversion entries round trip and keep legacy compatibility', () {
    final currency = CalculationHistoryEntry.fromSurd(
      '100.0 CZK → EUR',
      '4.073',
      numericValue: 4.073,
      mode: 'currency',
      conversionFrom: 'CZK',
      conversionTo: 'EUR',
      conversionInputValue: 100.0,
    );
    final currencyRestored = CalculationHistoryEntry.fromStorageString(
      currency.toStorageString(),
    );
    expect(currencyRestored.mode, 'currency');
    expect(currencyRestored.conversionCategory, isNull);
    expect(currencyRestored.conversionFrom, 'CZK');
    expect(currencyRestored.conversionTo, 'EUR');
    expect(currencyRestored.conversionInputValue, 100.0);
    expect(currencyRestored.resultDouble, 4.073);

    final unit = CalculationHistoryEntry.fromSurd(
      '2.0 W → kW',
      '0.002',
      numericValue: 0.002,
      mode: 'unitConversion',
      conversionCategory: 'Výkon',
      conversionFrom: 'W',
      conversionTo: 'kW',
      conversionInputValue: 2.0,
    );
    final unitRestored = CalculationHistoryEntry.fromStorageString(
      unit.toStorageString(),
    );
    expect(unitRestored.mode, 'unitConversion');
    expect(unitRestored.conversionCategory, 'Výkon');
    expect(unitRestored.conversionFrom, 'W');
    expect(unitRestored.conversionTo, 'kW');
    expect(unitRestored.conversionInputValue, 2.0);
    expect(unitRestored.resultDouble, 0.002);

    final legacyCurrency = CalculationHistoryEntry.fromStorageString(
      '100.0 CZK → EUR|4.073',
    );
    expect(legacyCurrency.mode, isNull);
    expect(legacyCurrency.conversionFrom, isNull);
    expect(legacyCurrency.expression, '100.0 CZK → EUR');
    expect(legacyCurrency.numericResult, '4.073');
  });

  test('financial entries round trip and keep legacy json compatibility', () {
    final oldJson = CalculationHistoryEntry.fromStorageString(
      '{"v":1,"exp":"1+1","res":"2","dbl":2.0}',
    );
    expect(oldJson.financialMethod, isNull);

    final compound = CalculationHistoryEntry.fromSurd(
      'FIN_COMPOUND(10000;15;5;3)',
      '11329.96',
      numericValue: 11329.95515625,
      mode: 'financial',
      originalInput: '10000;15;5;3',
      financialMethod: 'compound',
    );
    final compoundRestored = CalculationHistoryEntry.fromStorageString(
      compound.toStorageString(),
    );
    expect(compoundRestored.mode, 'financial');
    expect(compoundRestored.originalInput, '10000;15;5;3');
    expect(compoundRestored.financialMethod, 'compound');
    expect(compoundRestored.resultDouble, closeTo(11329.95515625, 1e-9));
    expect(compoundRestored.numericResult, '11329.96');
    expect(compoundRestored.success, isTrue);

    final failed = CalculationHistoryEntry.fromSurd(
      'FIN_SIMPLE(100;120;5;3)',
      '',
      mode: 'financial',
      originalInput: '100;120;5;3',
      financialMethod: 'simple',
      success: false,
      errorMessage: 'Daň z úroku musí být v rozsahu 0 až 100 procent.',
    );
    final failedRestored = CalculationHistoryEntry.fromStorageString(
      failed.toStorageString(),
    );
    expect(failedRestored.mode, 'financial');
    expect(failedRestored.financialMethod, 'simple');
    expect(failedRestored.success, isFalse);
    expect(
      failedRestored.errorMessage,
      'Daň z úroku musí být v rozsahu 0 až 100 procent.',
    );
  });
}
