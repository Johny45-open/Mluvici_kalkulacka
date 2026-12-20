import 'dart:math';

class ElectricianInputException implements Exception {
  const ElectricianInputException(this.message);
  final String message;
  @override
  String toString() => 'ElectricianInputException: $message';
}

bool _isFinite(double v) => v.isFinite;

double _requireFinite(double v, String name) {
  if (!_isFinite(v)) throw ElectricianInputException('$name must be finite');
  return v;
}

double _requireNonZero(double v, String name) {
  _requireFinite(v, name);
  if (v == 0) throw ElectricianInputException('$name must not be zero');
  return v;
}

double voltage(double current, double resistance) {
  _requireFinite(current, 'current');
  _requireFinite(resistance, 'resistance');
  return current * resistance;
}

double current(double voltage, double resistance) {
  _requireFinite(voltage, 'voltage');
  _requireNonZero(resistance, 'resistance');
  return voltage / resistance;
}

double resistance(double voltage, double current) {
  _requireFinite(voltage, 'voltage');
  _requireNonZero(current, 'current');
  return voltage / current;
}

double powerUI(double voltage, double current) {
  _requireFinite(voltage, 'voltage');
  _requireFinite(current, 'current');
  return voltage * current;
}

double powerIR(double current, double resistance) {
  _requireFinite(current, 'current');
  _requireFinite(resistance, 'resistance');
  return current * current * resistance;
}

double powerUR(double voltage, double resistance) {
  _requireFinite(voltage, 'voltage');
  _requireNonZero(resistance, 'resistance');
  return voltage * voltage / resistance;
}

double reactanceCapacitive(double frequency, double capacitanceMicroFarads) {
  _requireFinite(frequency, 'frequency');
  _requireFinite(capacitanceMicroFarads, 'capacitance');
  if (frequency <= 0) throw const ElectricianInputException('frequency must be positive');
  if (capacitanceMicroFarads <= 0) throw const ElectricianInputException('capacitance must be positive');
  final c = capacitanceMicroFarads * 1e-6;
  return 1.0 / (2 * pi * frequency * c);
}

double reactanceInductive(double frequency, double inductanceMilliHenries) {
  _requireFinite(frequency, 'frequency');
  _requireFinite(inductanceMilliHenries, 'inductance');
  if (frequency <= 0) throw const ElectricianInputException('frequency must be positive');
  if (inductanceMilliHenries <= 0) throw const ElectricianInputException('inductance must be positive');
  final l = inductanceMilliHenries * 1e-3;
  return 2 * pi * frequency * l;
}

double _degToRad(double deg) => deg * pi / 180.0;

double _requireNonNegative(double v, String name) {
  _requireFinite(v, name);
  if (v < 0) throw ElectricianInputException('$name must not be negative');
  return v;
}

double _requirePhiRange(double phiDegrees) {
  _requireFinite(phiDegrees, 'phi');
  if (phiDegrees < -180 || phiDegrees > 180) {
    throw const ElectricianInputException('phi must be between -180 and 180 degrees');
  }
  return phiDegrees;
}

double activePower(double voltage, double current, double phiDegrees) {
  _requireNonNegative(voltage, 'voltage');
  _requireNonNegative(current, 'current');
  _requirePhiRange(phiDegrees);
  if (phiDegrees.abs() == 90.0) {
    return 0.0;
  }
  return voltage * current * cos(_degToRad(phiDegrees));
}

double apparentPower(double voltage, double current) {
  _requireNonNegative(voltage, 'voltage');
  _requireNonNegative(current, 'current');
  return voltage * current;
}

double reactivePower(double voltage, double current, double phiDegrees) {
  _requireNonNegative(voltage, 'voltage');
  _requireNonNegative(current, 'current');
  _requirePhiRange(phiDegrees);
  return voltage * current * sin(_degToRad(phiDegrees));
}

/// Odpor vodiče R = ρ × l / S.
/// [rho] měrný elektrický odpor v Ω·mm²/m, [length] délka v metrech,
/// [section] průřez v mm². Výsledek je v ohmech.
double wireResistance(double rho, double length, double section) {
  _requireFinite(rho, 'rho');
  _requireFinite(length, 'length');
  _requireNonZero(section, 'section');
  if (rho < 0) throw const ElectricianInputException('rho must not be negative');
  if (length < 0) throw const ElectricianInputException('length must not be negative');
  if (section < 0) throw const ElectricianInputException('section must not be negative');
  final result = rho * length / section;
  if (!result.isFinite) {
    throw const ElectricianInputException('result must be finite');
  }
  return result;
}
