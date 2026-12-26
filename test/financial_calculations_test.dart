import 'package:flutter_test/flutter_test.dart';
import 'package:mluvici_kalkulacka/financial_calculations.dart';

void main() {
  group('Financial calculations', () {
    test('simpleInterest test example 10000;15;5;3 == 11275', () {
      final result = simpleInterest(
        principal: 10000,
        taxPercent: 15,
        annualInterestPercent: 5,
        years: 3,
      );
      expect(result, closeTo(11275.0, 1e-9));
    });

    test('compoundInterest test example 10000;15;5;3 ~= 11329.95515625', () {
      final result = compoundInterest(
        principal: 10000,
        taxPercent: 15,
        annualInterestPercent: 5,
        years: 3,
      );
      expect(result, closeTo(11329.95515625, 1e-9));
    });

    test('0% tax gives full annual interest', () {
      expect(
        simpleInterest(
          principal: 1000,
          taxPercent: 0,
          annualInterestPercent: 10,
          years: 2,
        ),
        closeTo(1200.0, 1e-9),
      );
      expect(
        compoundInterest(
          principal: 1000,
          taxPercent: 0,
          annualInterestPercent: 10,
          years: 2,
        ),
        closeTo(1210.0, 1e-9),
      );
    });

    test('100% tax leaves principal unchanged', () {
      expect(
        simpleInterest(
          principal: 5000,
          taxPercent: 100,
          annualInterestPercent: 12,
          years: 5,
        ),
        closeTo(5000.0, 1e-9),
      );
      expect(
        compoundInterest(
          principal: 5000,
          taxPercent: 100,
          annualInterestPercent: 12,
          years: 5,
        ),
        closeTo(5000.0, 1e-9),
      );
    });

    test('0% interest leaves principal unchanged', () {
      expect(
        simpleInterest(
          principal: 5000,
          taxPercent: 15,
          annualInterestPercent: 0,
          years: 5,
        ),
        closeTo(5000.0, 1e-9),
      );
      expect(
        compoundInterest(
          principal: 5000,
          taxPercent: 15,
          annualInterestPercent: 0,
          years: 5,
        ),
        closeTo(5000.0, 1e-9),
      );
    });

    test('0 years leaves principal unchanged', () {
      expect(
        simpleInterest(
          principal: 5000,
          taxPercent: 15,
          annualInterestPercent: 5,
          years: 0,
        ),
        closeTo(5000.0, 1e-9),
      );
      expect(
        compoundInterest(
          principal: 5000,
          taxPercent: 15,
          annualInterestPercent: 5,
          years: 0,
        ),
        closeTo(5000.0, 1e-9),
      );
    });

    test('invalid inputs throw FinancialInputException', () {
      expect(
        () => parseFinancialInput('10000;15;5'),
        throwsA(isA<FinancialInputException>()),
      );
      expect(
        () => parseFinancialInput('abc;15;5;3'),
        throwsA(isA<FinancialInputException>()),
      );
      expect(
        () => parseFinancialInput('-100;15;5;3'),
        throwsA(
          isA<FinancialInputException>().having(
            (e) => e.kind,
            'kind',
            FinancialErrorKind.negativePrincipal,
          ),
        ),
      );
      expect(
        () => parseFinancialInput('100;-1;5;3'),
        throwsA(
          isA<FinancialInputException>().having(
            (e) => e.kind,
            'kind',
            FinancialErrorKind.taxOutOfRange,
          ),
        ),
      );
      expect(
        () => parseFinancialInput('100;101;5;3'),
        throwsA(
          isA<FinancialInputException>().having(
            (e) => e.kind,
            'kind',
            FinancialErrorKind.taxOutOfRange,
          ),
        ),
      );
      expect(
        () => parseFinancialInput('100;15;-5;3'),
        throwsA(
          isA<FinancialInputException>().having(
            (e) => e.kind,
            'kind',
            FinancialErrorKind.negativeInterest,
          ),
        ),
      );
      expect(
        () => parseFinancialInput('100;15;5;-1'),
        throwsA(
          isA<FinancialInputException>().having(
            (e) => e.kind,
            'kind',
            FinancialErrorKind.negativeYears,
          ),
        ),
      );
    });

    test('fractional years throw FinancialInputException', () {
      expect(
        () => parseFinancialInput('10000;15;5;3.5'),
        throwsA(
          isA<FinancialInputException>().having(
            (e) => e.kind,
            'kind',
            FinancialErrorKind.yearsNotInteger,
          ),
        ),
      );
    });

    test('NaN and Infinity inputs throw FinancialInputException', () {
      expect(
        () => simpleInterest(
          principal: double.nan,
          taxPercent: 15,
          annualInterestPercent: 5,
          years: 3,
        ),
        throwsA(isA<FinancialInputException>()),
      );
      expect(
        () => compoundInterest(
          principal: double.infinity,
          taxPercent: 15,
          annualInterestPercent: 5,
          years: 3,
        ),
        throwsA(isA<FinancialInputException>()),
      );
      expect(
        () => parseFinancialInput('NaN;15;5;3'),
        throwsA(isA<FinancialInputException>()),
      );
      expect(
        () => parseFinancialInput('Infinity;15;5;3'),
        throwsA(isA<FinancialInputException>()),
      );
    });

    test('result overflow throws FinancialInputException', () {
      expect(
        () => compoundInterest(
          principal: 1e308,
          taxPercent: 0,
          annualInterestPercent: 100,
          years: 10,
        ),
        throwsA(
          isA<FinancialInputException>().having(
            (e) => e.kind,
            'kind',
            FinancialErrorKind.overflow,
          ),
        ),
      );
    });
  });
}
