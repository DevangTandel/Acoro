import 'dart:math' as math;

import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:intl/intl.dart';

part 'money.freezed.dart';
part 'money.g.dart';

/// Represents a monetary value stored in integer minor units (e.g., cents/paise)
/// to eliminate IEEE-754 floating-point precision errors in financial math.
@freezed
abstract class Money with _$Money implements Comparable<Money> {
  const Money._();

  const factory Money({
    required int minorUnits,
    @Default('USD') String currencyCode,
    @Default(2) int decimalDigits,
  }) = _Money;

  factory Money.zero({
    String currencyCode = 'USD',
    int decimalDigits = 2,
  }) =>
      Money(
        minorUnits: 0,
        currencyCode: currencyCode,
        decimalDigits: decimalDigits,
      );

  /// Parses a user-entered decimal string (e.g. "125.50" or "-42.5") into [Money]
  /// without floating-point drift.
  factory Money.fromDecimalString(
    String input, {
    String currencyCode = 'USD',
    int decimalDigits = 2,
  }) {
    final trimmed = input.trim().replaceAll(',', '');
    if (trimmed.isEmpty) {
      throw const FormatException('Amount cannot be empty');
    }

    final isNegative = trimmed.startsWith('-');
    final unsigned = isNegative || trimmed.startsWith('+')
        ? trimmed.substring(1)
        : trimmed;

    final parts = unsigned.split('.');
    if (parts.length > 2) {
      throw FormatException('Invalid amount format: $input');
    }

    final majorPartStr = parts[0].isEmpty ? '0' : parts[0];
    final majorUnits = int.parse(majorPartStr);

    var fractionUnits = 0;
    if (parts.length == 2 && decimalDigits > 0) {
      final rawFraction = parts[1];
      if (rawFraction.length > decimalDigits) {
        throw FormatException(
          'Too many decimal places (max $decimalDigits): $input',
        );
      }
      final paddedFraction = rawFraction.padRight(decimalDigits, '0');
      fractionUnits = int.parse(paddedFraction);
    } else if (parts.length == 2 && decimalDigits == 0 && parts[1].isNotEmpty) {
      throw FormatException('Currency $currencyCode does not support decimals');
    }

    final scaleFactor = math.pow(10, decimalDigits).toInt();
    final totalMinor = (majorUnits * scaleFactor) + fractionUnits;

    return Money(
      minorUnits: isNegative ? -totalMinor : totalMinor,
      currencyCode: currencyCode,
      decimalDigits: decimalDigits,
    );
  }

  factory Money.fromJson(Map<String, dynamic> json) => _$MoneyFromJson(json);

  bool get isZero => minorUnits == 0;
  bool get isPositive => minorUnits > 0;
  bool get isNegative => minorUnits < 0;

  double get majorAmount {
    final scaleFactor = math.pow(10, decimalDigits);
    return minorUnits / scaleFactor;
  }

  Money operator +(Money other) {
    _assertSameCurrency(other);
    return copyWith(minorUnits: minorUnits + other.minorUnits);
  }

  Money operator -(Money other) {
    _assertSameCurrency(other);
    return copyWith(minorUnits: minorUnits - other.minorUnits);
  }

  Money operator -() => copyWith(minorUnits: -minorUnits);

  Money abs() => copyWith(minorUnits: minorUnits.abs());

  String format({String? locale}) {
    final formatter = NumberFormat.simpleCurrency(
      locale: locale,
      name: currencyCode,
      decimalDigits: decimalDigits,
    );
    return formatter.format(majorAmount);
  }

  void _assertSameCurrency(Money other) {
    if (currencyCode != other.currencyCode ||
        decimalDigits != other.decimalDigits) {
      throw ArgumentError(
        'Cannot operate on different currencies: '
        '$currencyCode ($decimalDigits) vs ${other.currencyCode} (${other.decimalDigits})',
      );
    }
  }

  @override
  int compareTo(Money other) {
    _assertSameCurrency(other);
    return minorUnits.compareTo(other.minorUnits);
  }
}
