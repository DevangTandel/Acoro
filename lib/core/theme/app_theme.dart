import 'package:flutter/material.dart';

/// Spacing & radius constants strictly following `DESIGN.md` (8px rhythm).
abstract final class AppSpacing {
  static const double xs = 4.0;
  static const double sm = 8.0;
  static const double md = 16.0;
  static const double lg = 24.0;
  static const double xl = 32.0;
  static const double xxl = 48.0;

  static const double radiusSm = 4.0;
  static const double radiusMd = 8.0;
  static const double radiusLg = 16.0;
  static const double radiusXl = 24.0;
  static const double radiusFull = 9999.0;
}

/// Semantic financial & surface tokens from `DESIGN.md`.
/// Retains compatibility getters for existing screens while introducing
/// the `DESIGN.md` Corporate Modern palette.
@immutable
class FinanceColors extends ThemeExtension<FinanceColors> {
  const FinanceColors({
    required this.surface,
    required this.surfaceContainerLowest,
    required this.surfaceContainerLow,
    required this.surfaceContainer,
    required this.surfaceContainerHigh,
    required this.onSurface,
    required this.onSurfaceVariant,
    required this.outlineVariant,
    required this.primaryNavy,
    required this.aiAccent,
    required this.aiContainer,
    required this.income,
    required this.onIncomeContainer,
    required this.incomeContainer,
    required this.expense,
    required this.onExpenseContainer,
    required this.expenseContainer,
    required this.transfer,
    required this.warning,
    required this.tagContainer,
    required this.tagText,
  });

  final Color surface;
  final Color surfaceContainerLowest;
  final Color surfaceContainerLow;
  final Color surfaceContainer;
  final Color surfaceContainerHigh;
  final Color onSurface;
  final Color onSurfaceVariant;
  final Color outlineVariant;
  final Color primaryNavy;
  final Color aiAccent;
  final Color aiContainer;
  final Color tagContainer;
  final Color tagText;

  final Color income;
  final Color onIncomeContainer;
  final Color incomeContainer;
  final Color expense;
  final Color onExpenseContainer;
  final Color expenseContainer;
  final Color transfer;
  final Color warning;

  // Compatibility aliases used by existing widgets until Phase 5 completes
  Color get brandPurple => primaryNavy;
  Color get brandCoral => expense;
  Color get heroCardDark => primaryNavy;
  Color get softSurface => surfaceContainerLow;
  Color get mutedText => onSurfaceVariant;

  static const light = FinanceColors(
    surface: Color(0xFFF8F9FF),
    surfaceContainerLowest: Color(0xFFFFFFFF),
    surfaceContainerLow: Color(0xFFEFF4FF),
    surfaceContainer: Color(0xFFE5EEFF),
    surfaceContainerHigh: Color(0xFFDCE9FF),
    onSurface: Color(0xFF0B1C30),
    onSurfaceVariant: Color(0xFF45464D),
    outlineVariant: Color(0xFFE2E8F0),
    primaryNavy: Color(0xFF000000),
    aiAccent: Color(0xFF006C49),
    aiContainer: Color(0xFFD1FAE5),
    income: Color(0xFF006C49),
    onIncomeContainer: Color(0xFF002113),
    incomeContainer: Color(0xFF6CF8BB),
    expense: Color(0xFFBA1A1A),
    onExpenseContainer: Color(0xFF93000A),
    expenseContainer: Color(0xFFFFDAD6),
    transfer: Color(0xFF131B2E),
    warning: Color(0xFFD97706),
    tagContainer: Color.fromARGB(255, 5, 56, 7),
    tagText: Color.fromARGB(255, 251, 251, 251),
  );

  static const dark = FinanceColors(
    surface: Color(0xFF0B1C30),
    surfaceContainerLowest: Color(0xFF131B2E),
    surfaceContainerLow: Color(0xFF1B263B),
    surfaceContainer: Color(0xFF213145),
    surfaceContainerHigh: Color(0xFF2B3D54),
    onSurface: Color(0xFFEAF1FF),
    onSurfaceVariant: Color(0xFFBEC6E0),
    outlineVariant: Color(0xFF2B3D54),
    primaryNavy: Color(0xFFFFFFFF),
    aiAccent: Color(0xFF4EDEA3),
    aiContainer: Color(0xFF005236),
    income: Color(0xFF4EDEA3),
    onIncomeContainer: Color(0xFF6CF8BB),
    incomeContainer: Color(0xFF005236),
    expense: Color(0xFFFFB2B9),
    onExpenseContainer: Color(0xFFFFDAD6),
    expenseContainer: Color(0xFF891933),
    transfer: Color(0xFFBEC6E0),
    warning: Color(0xFFFBBF24),
    tagContainer: Color.fromARGB(255, 51, 96, 180),
    tagText: Color.fromARGB(255, 251, 251, 251),
  );

  @override
  FinanceColors copyWith({
    Color? surface,
    Color? surfaceContainerLowest,
    Color? surfaceContainerLow,
    Color? surfaceContainer,
    Color? surfaceContainerHigh,
    Color? onSurface,
    Color? onSurfaceVariant,
    Color? outlineVariant,
    Color? primaryNavy,
    Color? aiAccent,
    Color? aiContainer,
    Color? income,
    Color? onIncomeContainer,
    Color? incomeContainer,
    Color? expense,
    Color? onExpenseContainer,
    Color? expenseContainer,
    Color? transfer,
    Color? warning,
    Color? tagContainer,
    Color? tagText,
  }) {
    return FinanceColors(
      surface: surface ?? this.surface,
      surfaceContainerLowest:
          surfaceContainerLowest ?? this.surfaceContainerLowest,
      surfaceContainerLow: surfaceContainerLow ?? this.surfaceContainerLow,
      surfaceContainer: surfaceContainer ?? this.surfaceContainer,
      surfaceContainerHigh: surfaceContainerHigh ?? this.surfaceContainerHigh,
      onSurface: onSurface ?? this.onSurface,
      onSurfaceVariant: onSurfaceVariant ?? this.onSurfaceVariant,
      outlineVariant: outlineVariant ?? this.outlineVariant,
      primaryNavy: primaryNavy ?? this.primaryNavy,
      aiAccent: aiAccent ?? this.aiAccent,
      aiContainer: aiContainer ?? this.aiContainer,
      income: income ?? this.income,
      onIncomeContainer: onIncomeContainer ?? this.onIncomeContainer,
      incomeContainer: incomeContainer ?? this.incomeContainer,
      expense: expense ?? this.expense,
      onExpenseContainer: onExpenseContainer ?? this.onExpenseContainer,
      expenseContainer: expenseContainer ?? this.expenseContainer,
      transfer: transfer ?? this.transfer,
      warning: warning ?? this.warning,
      tagContainer: tagContainer ?? this.tagContainer,
      tagText: tagText ?? this.tagText,
    );
  }

  @override
  FinanceColors lerp(ThemeExtension<FinanceColors>? other, double t) {
    if (other is! FinanceColors) return this;
    return FinanceColors(
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceContainerLowest: Color.lerp(
        surfaceContainerLowest,
        other.surfaceContainerLowest,
        t,
      )!,
      surfaceContainerLow: Color.lerp(
        surfaceContainerLow,
        other.surfaceContainerLow,
        t,
      )!,
      surfaceContainer: Color.lerp(
        surfaceContainer,
        other.surfaceContainer,
        t,
      )!,
      surfaceContainerHigh: Color.lerp(
        surfaceContainerHigh,
        other.surfaceContainerHigh,
        t,
      )!,
      onSurface: Color.lerp(onSurface, other.onSurface, t)!,
      onSurfaceVariant: Color.lerp(
        onSurfaceVariant,
        other.onSurfaceVariant,
        t,
      )!,
      outlineVariant: Color.lerp(outlineVariant, other.outlineVariant, t)!,
      primaryNavy: Color.lerp(primaryNavy, other.primaryNavy, t)!,
      aiAccent: Color.lerp(aiAccent, other.aiAccent, t)!,
      aiContainer: Color.lerp(aiContainer, other.aiContainer, t)!,
      income: Color.lerp(income, other.income, t)!,
      onIncomeContainer: Color.lerp(
        onIncomeContainer,
        other.onIncomeContainer,
        t,
      )!,
      incomeContainer: Color.lerp(incomeContainer, other.incomeContainer, t)!,
      expense: Color.lerp(expense, other.expense, t)!,
      onExpenseContainer: Color.lerp(
        onExpenseContainer,
        other.onExpenseContainer,
        t,
      )!,
      expenseContainer: Color.lerp(
        expenseContainer,
        other.expenseContainer,
        t,
      )!,
      transfer: Color.lerp(transfer, other.transfer, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      tagContainer: Color.lerp(tagContainer, other.tagContainer, t)!,
      tagText: Color.lerp(tagText, other.tagText, t)!,
    );
  }
}

abstract final class AppTheme {
  static const List<FontFeature> tabularNums = [FontFeature.tabularFigures()];

  /// Style helper for `data-mono` tabular currency and percentage strings.
  static TextStyle dataMonoStyle({
    double fontSize = 14,
    FontWeight fontWeight = FontWeight.w600,
    Color color = const Color(0xFF0B1C30),
  }) {
    return TextStyle(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      fontFeatures: tabularNums,
      letterSpacing: -0.2,
    );
  }

  /// Style helper for uppercase `label-md` metadata headers (`CURRENT BALANCE`, `INCOME`, etc.).
  static TextStyle labelMdStyle({
    Color color = const Color(0xFF45464D),
    double fontSize = 11,
  }) {
    return TextStyle(
      fontSize: fontSize,
      fontWeight: FontWeight.w600,
      color: color,
      letterSpacing: 0.6,
    );
  }

  static ThemeData get lightTheme {
    const colors = FinanceColors.light;
    final baseScheme = ColorScheme.fromSeed(
      seedColor: colors.income,
      brightness: Brightness.light,
      primary: colors.primaryNavy,
      onPrimary: Colors.white,
      secondary: colors.income,
      onSecondary: Colors.white,
      error: colors.expense,
      surface: colors.surface,
      onSurface: colors.onSurface,
    );

    return ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: colors.surface,
      colorScheme: baseScheme,
      extensions: const [FinanceColors.light],
      cardTheme: CardThemeData(
        elevation: 0,
        color: colors.surfaceContainerLowest,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
          side: BorderSide(color: colors.outlineVariant),
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFFF8F9FF),
        foregroundColor: Color(0xFF0B1C30),
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: TextStyle(
          color: Color(0xFF0B1C30),
          fontSize: 19,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
        ),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: Color(0xFF000000),
        foregroundColor: Colors.white,
        elevation: 4,
        shape: CircleBorder(),
      ),
      dividerTheme: const DividerThemeData(
        color: Color(0xFFE2E8F0),
        thickness: 1,
      ),
    );
  }

  static ThemeData get darkTheme {
    const colors = FinanceColors.dark;
    final baseScheme = ColorScheme.fromSeed(
      seedColor: colors.income,
      brightness: Brightness.dark,
      primary: colors.primaryNavy,
      secondary: colors.income,
      error: colors.expense,
      surface: colors.surface,
      onSurface: colors.onSurface,
    );

    return ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: colors.surface,
      colorScheme: baseScheme,
      extensions: const [FinanceColors.dark],
      cardTheme: CardThemeData(
        elevation: 0,
        color: colors.surfaceContainerLowest,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
          side: BorderSide(color: colors.outlineVariant),
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFF0B1C30),
        foregroundColor: Color(0xFFEAF1FF),
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
    );
  }
}
