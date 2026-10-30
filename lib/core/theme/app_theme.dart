import 'package:flutter/material.dart';

/// Semantic financial & brand colors matching the Plain White, Vibrant Purple,
/// Coral Orange, and Charcoal Navy design language.
@immutable
class FinanceColors extends ThemeExtension<FinanceColors> {
  const FinanceColors({
    required this.brandPurple,
    required this.brandCoral,
    required this.heroCardDark,
    required this.softSurface,
    required this.mutedText,
    required this.income,
    required this.onIncomeContainer,
    required this.incomeContainer,
    required this.expense,
    required this.onExpenseContainer,
    required this.expenseContainer,
    required this.transfer,
    required this.warning,
  });

  final Color brandPurple;
  final Color brandCoral;
  final Color heroCardDark;
  final Color softSurface;
  final Color mutedText;
  final Color income;
  final Color onIncomeContainer;
  final Color incomeContainer;
  final Color expense;
  final Color onExpenseContainer;
  final Color expenseContainer;
  final Color transfer;
  final Color warning;

  static const light = FinanceColors(
    brandPurple: Color(0xFF8B2CF5),
    brandCoral: Color(0xFFFF6B3D),
    heroCardDark: Color(0xFF232232),
    softSurface: Color(0xFFF8F9FB),
    mutedText: Color(0xFF8E929F),
    income: Color(0xFF10B981),
    onIncomeContainer: Color(0xFF065F46),
    incomeContainer: Color(0xFFD1FAE5),
    expense: Color(0xFFFF6B3D),
    onExpenseContainer: Color(0xFF7C2D12),
    expenseContainer: Color(0xFFFFEDD5),
    transfer: Color(0xFF8B2CF5),
    warning: Color(0xFFF59E0B),
  );

  static const dark = FinanceColors(
    brandPurple: Color(0xFFA855F7),
    brandCoral: Color(0xFFFF7A52),
    heroCardDark: Color(0xFF2A293D),
    softSurface: Color(0xFF1E1E2C),
    mutedText: Color(0xFF9CA3AF),
    income: Color(0xFF34D399),
    onIncomeContainer: Color(0xFFD1FAE5),
    incomeContainer: Color(0xFF064E3B),
    expense: Color(0xFFFF7A52),
    onExpenseContainer: Color(0xFFFFEDD5),
    expenseContainer: Color(0xFF7C2D12),
    transfer: Color(0xFFA855F7),
    warning: Color(0xFFFBBF24),
  );

  @override
  FinanceColors copyWith({
    Color? brandPurple,
    Color? brandCoral,
    Color? heroCardDark,
    Color? softSurface,
    Color? mutedText,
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
      brandPurple: brandPurple ?? this.brandPurple,
      brandCoral: brandCoral ?? this.brandCoral,
      heroCardDark: heroCardDark ?? this.heroCardDark,
      softSurface: softSurface ?? this.softSurface,
      mutedText: mutedText ?? this.mutedText,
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
      brandPurple: Color.lerp(brandPurple, other.brandPurple, t)!,
      brandCoral: Color.lerp(brandCoral, other.brandCoral, t)!,
      heroCardDark: Color.lerp(heroCardDark, other.heroCardDark, t)!,
      softSurface: Color.lerp(softSurface, other.softSurface, t)!,
      mutedText: Color.lerp(mutedText, other.mutedText, t)!,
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
  static const Color _primaryPurple = Color(0xFF8B2CF5);
  static const Color _secondaryCoral = Color(0xFFFF6B3D);
  static const Color _darkText = Color(0xFF18181B);
  static const Color _softCardGray = Color(0xFFF8F9FB);

  static ThemeData get lightTheme {
    final baseScheme = ColorScheme.fromSeed(
      seedColor: _primaryPurple,
      brightness: Brightness.light,
      primary: _primaryPurple,
      secondary: _secondaryCoral,
      surface: Colors.white,
      onSurface: _darkText,
    );

    return ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: Colors.white,
      colorScheme: baseScheme,
      extensions: const [FinanceColors.light],
      cardTheme: CardThemeData(
        elevation: 0,
        color: _softCardGray,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.white,
        foregroundColor: _darkText,
        centerTitle: true,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: TextStyle(
          color: _darkText,
          fontSize: 18,
          fontWeight: FontWeight.w700,
        ),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: _secondaryCoral,
        foregroundColor: Colors.white,
        elevation: 4,
        shape: CircleBorder(),
      ),
      dividerTheme: const DividerThemeData(
        color: Color(0xFFF1F2F6),
        thickness: 1,
      ),
    );
  }

  static ThemeData get darkTheme {
    final baseScheme = ColorScheme.fromSeed(
      seedColor: _primaryPurple,
      brightness: Brightness.dark,
      primary: const Color(0xFFA855F7),
      secondary: const Color(0xFFFF7A52),
      surface: const Color(0xFF14141F),
    );

    return ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: const Color(0xFF14141F),
      colorScheme: baseScheme,
      extensions: const [FinanceColors.dark],
      cardTheme: CardThemeData(
        elevation: 0,
        color: const Color(0xFF1E1E2C),
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFF14141F),
        centerTitle: true,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
    );
  }
}
