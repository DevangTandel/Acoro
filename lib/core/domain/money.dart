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

  /// Max signed 64-bit magnitude for [minorUnits] storage/display safety.
  static final BigInt _maxAbsMinor = BigInt.parse('9223372036854775807');

  /// Parses a user-entered decimal string (e.g. "125.50" or "-42.5") into [Money]
  /// without floating-point drift. Rejects amounts that overflow 64-bit minor units.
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
    if (!RegExp(r'^\d+$').hasMatch(majorPartStr)) {
      throw FormatException('Invalid amount format: $input');
    }

    var fractionUnits = 0;
    if (parts.length == 2 && decimalDigits > 0) {
      final rawFraction = parts[1];
      if (rawFraction.length > decimalDigits) {
        throw FormatException(
          'Too many decimal places (max $decimalDigits): $input',
        );
      }
      if (rawFraction.isNotEmpty && !RegExp(r'^\d+$').hasMatch(rawFraction)) {
        throw FormatException('Invalid amount format: $input');
      }
      final paddedFraction = rawFraction.padRight(decimalDigits, '0');
      fractionUnits = int.parse(paddedFraction);
    } else if (parts.length == 2 && decimalDigits == 0 && parts[1].isNotEmpty) {
      throw FormatException('Currency $currencyCode does not support decimals');
    }

    final scaleFactor = math.pow(10, decimalDigits).toInt();
    // Use BigInt so we detect overflow instead of silently wrapping at int64.
    final totalMinorBig =
        BigInt.parse(majorPartStr) * BigInt.from(scaleFactor) +
            BigInt.from(fractionUnits);
    if (totalMinorBig > _maxAbsMinor) {
      throw const FormatException('Amount is too large');
    }

    final totalMinor = totalMinorBig.toInt();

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

  int get _scaleFactor => math.pow(10, decimalDigits).toInt();

  /// Exact decimal string (e.g. `125.50`) without IEEE-754 conversion.
  String toDecimalString() {
    final scale = _scaleFactor;
    final negative = minorUnits < 0;
    final absMinor = minorUnits.abs();
    final major = absMinor ~/ scale;
    if (decimalDigits <= 0) {
      return negative ? '-$major' : '$major';
    }
    final fraction =
        (absMinor % scale).toString().padLeft(decimalDigits, '0');
    final body = '$major.$fraction';
    return negative ? '-$body' : body;
  }

  static String _groupDigits(String digits) {
    if (digits.length <= 3) return digits;
    final buffer = StringBuffer();
    final offset = digits.length % 3;
    if (offset > 0) {
      buffer.write(digits.substring(0, offset));
    }
    for (var i = offset; i < digits.length; i += 3) {
      if (buffer.isNotEmpty) buffer.write(',');
      buffer.write(digits.substring(i, i + 3));
    }
    return buffer.toString();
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

  /// Formats for display without converting through [double] (safe for large ints).
  /// Pass [currencyCode] to override the stored code (e.g. Settings primary).
  String format({String? locale, String? currencyCode}) {
    final code = currencyCode ?? this.currencyCode;
    final symbol = NumberFormat.simpleCurrency(name: code).currencySymbol;
    final scale = _scaleFactor;
    final negative = minorUnits < 0;
    final absMinor = minorUnits.abs();
    final majorDigits = (absMinor ~/ scale).toString();
    final groupedMajor = _groupDigits(majorDigits);
    final body = decimalDigits > 0
        ? '$groupedMajor.${(absMinor % scale).toString().padLeft(decimalDigits, '0')}'
        : groupedMajor;
    return negative ? '-$symbol$body' : '$symbol$body';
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
