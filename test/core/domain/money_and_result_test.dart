import 'package:flutter_test/flutter_test.dart';
import 'package:ispend/core/domain/money.dart';
import 'package:ispend/core/error/app_failure.dart';
import 'package:ispend/core/error/result.dart';

void main() {
  group('Money Value Object', () {
    test('parses decimal strings accurately without floating point drift', () {
      final amount = Money.fromDecimalString('125.50');
      expect(amount.minorUnits, 12550);
      expect(amount.majorAmount, 125.50);
      expect(amount.isPositive, isTrue);

      final singleDecimal = Money.fromDecimalString('42.5');
      expect(singleDecimal.minorUnits, 4250);

      final negative = Money.fromDecimalString('-19.99');
      expect(negative.minorUnits, -1999);
      expect(negative.isNegative, isTrue);
    });

    test('performs exact addition and subtraction in minor units', () {
      // Classic IEEE-754 float trap: 0.1 + 0.2 == 0.30000000000000004
      final a = Money.fromDecimalString('0.10');
      final b = Money.fromDecimalString('0.20');
      final sum = a + b;

      expect(sum.minorUnits, 30);
      expect(sum.majorAmount, 0.30);
      expect((sum - a).minorUnits, 20);
    });

    test('throws ArgumentError when operating on mismatched currencies', () {
      const usd = Money(minorUnits: 1000, currencyCode: 'USD');
      const inr = Money(minorUnits: 1000, currencyCode: 'INR');

      expect(() => usd + inr, throwsArgumentError);
      expect(() => usd.compareTo(inr), throwsArgumentError);
    });

    test('throws FormatException on invalid decimal input', () {
      expect(() => Money.fromDecimalString(''), throwsFormatException);
      expect(() => Money.fromDecimalString('10.999'), throwsFormatException);
      expect(() => Money.fromDecimalString('10.2.3'), throwsFormatException);
    });
  });

  group('Result<T> & AppFailure', () {
    test('Success folds and exposes data correctly', () {
      const result = Result<int>.success(42);
      expect(result.isSuccess, isTrue);
      expect(result.isFailure, isFalse);
      expect(result.dataOrNull, 42);
      expect(result.failureOrNull, isNull);

      final folded = result.fold(
        onSuccess: (v) => 'Value: $v',
        onFailure: (_) => 'Error',
      );
      expect(folded, 'Value: 42');
    });

    test('FailureResult folds and exposes AppFailure correctly', () {
      const failure = AppFailure.validation(
        message: 'Invalid account name',
        field: 'name',
      );
      const result = Result<int>.failure(failure);

      expect(result.isSuccess, isFalse);
      expect(result.isFailure, isTrue);
      expect(result.dataOrNull, isNull);
      expect(result.failureOrNull, failure);
    });
  });
}
