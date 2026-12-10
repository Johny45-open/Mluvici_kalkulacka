import 'package:flutter_test/flutter_test.dart';
import 'package:mluvici_kalkulacka/electrician_calculations.dart';

void main() {
  group('Ohm', () {
    test('voltage', () => expect(voltage(2, 3), 6));
    test('current', () => expect(current(6, 3), 2));
    test('resistance', () => expect(resistance(6, 2), 3));
    test('current zero resistance throws', () => expect(() => current(6, 0), throwsA(isA<ElectricianInputException>())));
  });
  group('Power', () {
    test('P=UI', () => expect(powerUI(10, 2), 20));
    test('P=I2R', () => expect(powerIR(2, 5), 20));
    test('P=U2/R', () => expect(powerUR(10, 5), 20));
    test('powerUR zero R throws', () => expect(() => powerUR(10, 0), throwsA(isA<ElectricianInputException>())));
  });
  group('Reactance', () {
    test('Xc', () => expect(reactanceCapacitive(50, 10), closeTo(1/(2*3.141592653589793*50*10e-6), 1e-6)));
    test('Xc f=0 throws', () => expect(() => reactanceCapacitive(0, 10), throwsA(isA<ElectricianInputException>())));
    test('Xc C=0 throws', () => expect(() => reactanceCapacitive(50, 0), throwsA(isA<ElectricianInputException>())));
    test('XL', () => expect(reactanceInductive(50, 100), closeTo(2*3.141592653589793*50*0.1, 1e-6)));
  });
  group('Power triangle', () {
    test('S', () => expect(apparentPower(10, 2), 20));
    test('P', () => expect(activePower(10, 2, 60), closeTo(10, 1e-9)));
    test('Q', () => expect(reactivePower(10, 2, 30), closeTo(10, 1e-9)));
  });
  group('Wire', () {
    test('R', () => expect(wireResistance(0.0175, 100, 2.5), closeTo(0.7, 1e-9)));
    test('zero section throws', () => expect(() => wireResistance(0.0175, 100, 0), throwsA(isA<ElectricianInputException>())));
    test('negative throws', () => expect(() => wireResistance(-1, 100, 2.5), throwsA(isA<ElectricianInputException>())));
  });
  group('Finite', () {
    test('NaN throws', () => expect(() => voltage(double.nan, 1), throwsA(isA<ElectricianInputException>())));
    test('Infinity throws', () => expect(() => voltage(double.infinity, 1), throwsA(isA<ElectricianInputException>())));
  });
}
