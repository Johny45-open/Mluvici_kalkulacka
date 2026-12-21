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
}
