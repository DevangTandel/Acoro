import 'package:flutter/material.dart';

/// Semantic financial colors (Income, Expense, Transfer, Budget Warning)
/// registered as a ThemeExtension for clean access across Light & Dark themes.
@immutable
class FinanceColors extends ThemeExtension<FinanceColors> {
  const FinanceColors({
    required this.income,
    required this.onIncomeContainer,
    required this.incomeContainer,
    required this.expense,
    required this.onExpenseContainer,
    required this.expenseContainer,
    required this.transfer,
    required this.warning,
  });

  final Color income;
  final Color onIncomeContainer;
  final Color incomeContainer;
  final Color expense;
  final Color onExpenseContainer;
  final Color expenseContainer;
  final Color transfer;
  final Color warning;

  static const light = FinanceColors(
    income: Color(0xFF15803D),
    onIncomeContainer: Color(0xFF052E16),
    incomeContainer: Color(0xFFDCFCE7),
    expense: Color(0xFFB91C1C),
    onExpenseContainer: Color(0xFF450A0A),
    expenseContainer: Color(0xFFFEE2E2),
    transfer: Color(0xFF1D4ED8),
    warning: Color(0xFFD97706),
  );

  static const dark = FinanceColors(
    income: Color(0xFF4ADE80),
    onIncomeContainer: Color(0xFFDCFCE7),
    incomeContainer: Color(0xFF14532D),
    expense: Color(0xFFF87171),
    onExpenseContainer: Color(0xFFFEE2E2),
    expenseContainer: Color(0xFF7F1D1D),
    transfer: Color(0xFF60A5FA),
    warning: Color(0xFFFBBF24),
  );

  @override
  FinanceColors copyWith({
    Color? income,
    Color? onIncomeContainer,
    Color? incomeContainer,
    Color? expense,
    Color? onExpenseContainer,
    Color? expenseContainer,
    Color? transfer,
    Color? warning,
  }) {
    return FinanceColors(
      income: income ?? this.income,
      onIncomeContainer: onIncomeContainer ?? this.onIncomeContainer,
      incomeContainer: incomeContainer ?? this.incomeContainer,
      expense: expense ?? this.expense,
      onExpenseContainer: onExpenseContainer ?? this.onExpenseContainer,
      expenseContainer: expenseContainer ?? this.expenseContainer,
      transfer: transfer ?? this.transfer,
      warning: warning ?? this.warning,
    );
  }

  @override
  FinanceColors lerp(ThemeExtension<FinanceColors>? other, double t) {
    if (other is! FinanceColors) return this;
    return FinanceColors(
      income: Color.lerp(income, other.income, t)!,
      onIncomeContainer:
          Color.lerp(onIncomeContainer, other.onIncomeContainer, t)!,
      incomeContainer: Color.lerp(incomeContainer, other.incomeContainer, t)!,
      expense: Color.lerp(expense, other.expense, t)!,
      onExpenseContainer:
          Color.lerp(onExpenseContainer, other.onExpenseContainer, t)!,
      expenseContainer:
          Color.lerp(expenseContainer, other.expenseContainer, t)!,
      transfer: Color.lerp(transfer, other.transfer, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
    );
  }
}

abstract final class AppTheme {
  static const Color _seedColor = Color(0xFF0F766E); // Deep Teal

  static ThemeData get lightTheme {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: _seedColor,
      brightness: Brightness.light,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      extensions: const [FinanceColors.light],
      cardTheme: CardThemeData(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: colorScheme.outlineVariant),
        ),
      ),
      appBarTheme: const AppBarTheme(
        centerTitle: false,
        scrolledUnderElevation: 0,
      ),
    );
  }

  static ThemeData get darkTheme {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: _seedColor,
      brightness: Brightness.dark,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      extensions: const [FinanceColors.dark],
      cardTheme: CardThemeData(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: colorScheme.outlineVariant),
        ),
      ),
      appBarTheme: const AppBarTheme(
        centerTitle: false,
        scrolledUnderElevation: 0,
      ),
    );
  }
}
