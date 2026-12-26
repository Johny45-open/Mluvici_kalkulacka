import 'dart:math';

enum FinancialMethod { simple, compound }

enum FinancialErrorKind {
  invalidFormat,
  invalidNumber,
  nonFinite,
  negativePrincipal,
  taxOutOfRange,
  negativeInterest,
  yearsNotInteger,
  negativeYears,
  overflow,
  other,
}

class FinancialInputException implements Exception {
  const FinancialInputException(
    this.message, {
    this.kind = FinancialErrorKind.other,
  });
  final String message;
  final FinancialErrorKind kind;
  @override
  String toString() => 'FinancialInputException: $message';
}

bool _isFinite(double v) => v.isFinite;

double _requireFinite(double v, String name) {
  if (!_isFinite(v)) {
    throw FinancialInputException(
      '$name must be finite',
      kind: FinancialErrorKind.nonFinite,
    );
  }
  return v;
}

double _requireNonNegative(
  double v,
  String name, {
  FinancialErrorKind negativeKind = FinancialErrorKind.other,
}) {
  _requireFinite(v, name);
  if (v < 0) {
    throw FinancialInputException(
      '$name must not be negative',
      kind: negativeKind,
    );
  }
  return v;
}

/// Čistá roční úroková sazba po zdanění.
/// r = (u / 100) × (1 - d / 100)
double netAnnualRate(double annualInterestPercent, double taxPercent) {
  _requireNonNegative(
    annualInterestPercent,
    'annualInterestPercent',
    negativeKind: FinancialErrorKind.negativeInterest,
  );
  _requireFinite(taxPercent, 'taxPercent');
  if (taxPercent < 0 || taxPercent > 100) {
    throw const FinancialInputException(
      'taxPercent must be between 0 and 100',
      kind: FinancialErrorKind.taxOutOfRange,
    );
  }
  final r = (annualInterestPercent / 100.0) * (1.0 - taxPercent / 100.0);
  if (!r.isFinite) {
    throw const FinancialInputException(
      'result must be finite',
      kind: FinancialErrorKind.overflow,
    );
  }
  return r;
}

/// Jednoduché úročení: Kn = K0 × (1 + n × r)
double simpleInterest({
  required double principal,
  required double taxPercent,
  required double annualInterestPercent,
  required int years,
}) {
  _requireNonNegative(
    principal,
    'principal',
    negativeKind: FinancialErrorKind.negativePrincipal,
  );
  _requireFinite(taxPercent, 'taxPercent');
  if (taxPercent < 0 || taxPercent > 100) {
    throw const FinancialInputException(
      'taxPercent must be between 0 and 100',
      kind: FinancialErrorKind.taxOutOfRange,
    );
  }
  _requireNonNegative(
    annualInterestPercent,
    'annualInterestPercent',
    negativeKind: FinancialErrorKind.negativeInterest,
  );
  if (years < 0) {
    throw const FinancialInputException(
      'years must not be negative',
      kind: FinancialErrorKind.negativeYears,
    );
  }
  final r = netAnnualRate(annualInterestPercent, taxPercent);
  final result = principal * (1.0 + years * r);
  if (!result.isFinite) {
    throw const FinancialInputException(
      'result must be finite',
      kind: FinancialErrorKind.overflow,
    );
  }
  return result;
}

/// Složené úročení: Kn = K0 × (1 + r)^n
double compoundInterest({
  required double principal,
  required double taxPercent,
  required double annualInterestPercent,
  required int years,
}) {
  _requireNonNegative(
    principal,
    'principal',
    negativeKind: FinancialErrorKind.negativePrincipal,
  );
  _requireFinite(taxPercent, 'taxPercent');
  if (taxPercent < 0 || taxPercent > 100) {
    throw const FinancialInputException(
      'taxPercent must be between 0 and 100',
      kind: FinancialErrorKind.taxOutOfRange,
    );
  }
  _requireNonNegative(
    annualInterestPercent,
    'annualInterestPercent',
    negativeKind: FinancialErrorKind.negativeInterest,
  );
  if (years < 0) {
    throw const FinancialInputException(
      'years must not be negative',
      kind: FinancialErrorKind.negativeYears,
    );
  }
  final r = netAnnualRate(annualInterestPercent, taxPercent);
  final result = principal * pow(1.0 + r, years);
  if (!result.isFinite) {
    throw const FinancialInputException(
      'result must be finite',
      kind: FinancialErrorKind.overflow,
    );
  }
  return result;
}

/// Parsuje vstup "K0;d;u;n". Vrací strukturované hodnoty.
class FinancialInputs {
  final double principal;
  final double taxPercent;
  final double annualInterestPercent;
  final int years;
  const FinancialInputs({
    required this.principal,
    required this.taxPercent,
    required this.annualInterestPercent,
    required this.years,
  });
}

FinancialInputs parseFinancialInput(String input) {
  final parts = input.split(';');
  if (parts.length != 4) {
    throw const FinancialInputException(
      'expected 4 values separated by ;',
      kind: FinancialErrorKind.invalidFormat,
    );
  }
  final k0 = double.tryParse(parts[0].trim().replaceAll(',', '.'));
  final d = double.tryParse(parts[1].trim().replaceAll(',', '.'));
  final u = double.tryParse(parts[2].trim().replaceAll(',', '.'));
  final nRaw = parts[3].trim().replaceAll(',', '.');
  final nDouble = double.tryParse(nRaw);
  if (k0 == null || d == null || u == null || nDouble == null) {
    throw const FinancialInputException(
      'invalid numeric value',
      kind: FinancialErrorKind.invalidNumber,
    );
  }
  if (!k0.isFinite || !d.isFinite || !u.isFinite || !nDouble.isFinite) {
    throw const FinancialInputException(
      'value must be finite',
      kind: FinancialErrorKind.nonFinite,
    );
  }
  if (nDouble != nDouble.truncateToDouble()) {
    throw const FinancialInputException(
      'years must be an integer',
      kind: FinancialErrorKind.yearsNotInteger,
    );
  }
  final n = nDouble.toInt();
  if (k0 < 0) {
    throw const FinancialInputException(
      'principal must not be negative',
      kind: FinancialErrorKind.negativePrincipal,
    );
  }
  if (d < 0 || d > 100) {
    throw const FinancialInputException(
      'tax must be between 0 and 100',
      kind: FinancialErrorKind.taxOutOfRange,
    );
  }
  if (u < 0) {
    throw const FinancialInputException(
      'interest must not be negative',
      kind: FinancialErrorKind.negativeInterest,
    );
  }
  if (n < 0) {
    throw const FinancialInputException(
      'years must not be negative',
      kind: FinancialErrorKind.negativeYears,
    );
  }
  return FinancialInputs(
    principal: k0,
    taxPercent: d,
    annualInterestPercent: u,
    years: n,
  );
}
