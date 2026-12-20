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
    test('P = 398.37 W for 230 V, 2 A, 30 deg', () {
      expect(activePower(230, 2, 30), closeTo(398.3716857, 1e-2));
    });
    test('P = 0.0 W for 230 V, 2 A, 90 deg', () {
      expect(activePower(230, 2, 90), equals(0.0));
    });
    test('P = 0.0 W for 230 V, 2 A, -90 deg', () {
      expect(activePower(230, 2, -90), equals(0.0));
    });
    test('S = 460 VA for 230 V, 2 A', () {
      expect(apparentPower(230, 2), 460.0);
    });
    test('Q = 230 var for 230 V, 2 A, 30 deg', () {
      expect(reactivePower(230, 2, 30), closeTo(230.0, 1e-9));
    });
    test('Q = -230 var for 230 V, 2 A, -30 deg', () {
      expect(reactivePower(230, 2, -30), closeTo(-230.0, 1e-9));
    });
    test('phi = 0 deg', () {
      expect(activePower(230, 2, 0), 460.0);
      expect(reactivePower(230, 2, 0), 0.0);
    });
    test('zero RMS values allowed', () {
      expect(activePower(0, 2, 30), 0.0);
      expect(apparentPower(230, 0), 0.0);
      expect(reactivePower(0, 0, 30), 0.0);
    });
    test('negative RMS values throw', () {
      expect(() => activePower(-230, 2, 30), throwsA(isA<ElectricianInputException>()));
      expect(() => apparentPower(230, -2), throwsA(isA<ElectricianInputException>()));
      expect(() => reactivePower(-230, 2, 30), throwsA(isA<ElectricianInputException>()));
    });
    test('phi out of range throws', () {
      expect(() => activePower(230, 2, 181), throwsA(isA<ElectricianInputException>()));
      expect(() => reactivePower(230, 2, -181), throwsA(isA<ElectricianInputException>()));
    });
  });
  group('Wire', () {
    test('R', () => expect(wireResistance(0.0175, 100, 2.5), closeTo(0.7, 1e-9)));
    test('zero section throws', () => expect(() => wireResistance(0.0175, 100, 0), throwsA(isA<ElectricianInputException>())));
    test('negative throws', () => expect(() => wireResistance(-1, 100, 2.5), throwsA(isA<ElectricianInputException>())));
    test('other section', () => expect(wireResistance(0.0175, 100, 1.5), closeTo(0.0175 * 100 / 1.5, 1e-9)));
    test('other length', () => expect(wireResistance(0.028, 250, 4), closeTo(1.75, 1e-9)));
    test('zero rho yields zero', () => expect(wireResistance(0, 100, 2.5), 0.0));
    test('zero length yields zero', () => expect(wireResistance(0.0175, 0, 2.5), 0.0));
    test('negative length throws', () => expect(() => wireResistance(0.0175, -100, 2.5), throwsA(isA<ElectricianInputException>())));
    test('negative section throws', () => expect(() => wireResistance(0.0175, 100, -2.5), throwsA(isA<ElectricianInputException>())));
    test('negative zero section throws', () => expect(() => wireResistance(0.0175, 100, -0.0), throwsA(isA<ElectricianInputException>())));
    test('NaN in each parameter throws', () {
      expect(() => wireResistance(double.nan, 100, 2.5), throwsA(isA<ElectricianInputException>()));
      expect(() => wireResistance(0.0175, double.nan, 2.5), throwsA(isA<ElectricianInputException>()));
      expect(() => wireResistance(0.0175, 100, double.nan), throwsA(isA<ElectricianInputException>()));
    });
    test('infinity in each parameter throws', () {
      expect(() => wireResistance(double.infinity, 100, 2.5), throwsA(isA<ElectricianInputException>()));
      expect(() => wireResistance(0.0175, double.negativeInfinity, 2.5), throwsA(isA<ElectricianInputException>()));
      expect(() => wireResistance(0.0175, 100, double.infinity), throwsA(isA<ElectricianInputException>()));
    });
    test('overflow result throws', () => expect(() => wireResistance(1e308, 10, 1), throwsA(isA<ElectricianInputException>())));
    test('tiny section overflow throws', () => expect(() => wireResistance(0.0175, 100, 1e-310), throwsA(isA<ElectricianInputException>())));
    test('underflow to zero is finite', () => expect(wireResistance(1e-300, 1e-300, 1), 0.0));
    test('large finite result', () => expect(wireResistance(0.0175, 1e6, 0.01), closeTo(1.75e6, 1e-3)));
  });
  group('Finite', () {
    test('NaN throws', () => expect(() => voltage(double.nan, 1), throwsA(isA<ElectricianInputException>())));
    test('Infinity throws', () => expect(() => voltage(double.infinity, 1), throwsA(isA<ElectricianInputException>())));
  });
}
