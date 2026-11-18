import 'package:flutter/material.dart';

/// Spacing & radius constants (8px rhythm) — T1 fresh theme bumps card radii.
abstract final class AppSpacing {
  static const double xs = 4.0;
  static const double sm = 8.0;
  static const double md = 16.0;
  static const double lg = 24.0;
  static const double xl = 32.0;
  static const double xxl = 48.0;

  static const double radiusSm = 8.0;
  static const double radiusMd = 12.0;

  /// Default cards, lists, sheets, form chrome.
  static const double radiusLg = 14.0;

  /// Primary / hero surfaces only (Total Balance, Income/Expense tiles, net worth).
  static const double radiusXl = 28.0;
  static const double radiusFull = 9999.0;
}

/// Soft ambient shadow under white cards (fresh theme).
abstract final class AppShadows {
  static const List<BoxShadow> card = [
    BoxShadow(
      color: Color.fromRGBO(15, 23, 42, 0.07),
      blurRadius: 24,
      offset: Offset(0, 8),
      spreadRadius: -2,
    ),
  ];

  static const List<BoxShadow> cardSoft = [
    BoxShadow(
      color: Color.fromRGBO(15, 23, 42, 0.05),
      blurRadius: 16,
      offset: Offset(0, 6),
    ),
  ];

  /// Floating bottom dock (pill nav).
  static const List<BoxShadow> dock = [
    BoxShadow(
      color: Color.fromRGBO(15, 23, 42, 0.08),
      blurRadius: 28,
      offset: Offset(0, 10),
      spreadRadius: -4,
    ),
    BoxShadow(
      color: Color.fromRGBO(15, 23, 42, 0.04),
      blurRadius: 8,
      offset: Offset(0, 2),
    ),
  ];

  /// Soft elevation under the center quick-add FAB.
  /// Uses neutral slate — colored coral shadows paint a square bleed on iOS.
  static List<BoxShadow> coralFab(Color coral) => const [
        BoxShadow(
          color: Color.fromRGBO(15, 23, 42, 0.18),
          blurRadius: 14,
          offset: Offset(0, 6),
          spreadRadius: -2,
        ),
        BoxShadow(
          color: Color.fromRGBO(15, 23, 42, 0.08),
          blurRadius: 4,
          offset: Offset(0, 2),
        ),
      ];
}

/// Semantic financial & surface tokens for the ACORO fresh theme.
///
/// - Canvas: neutral soft gray (not blue-tinted)
/// - Brand: electric purple CTAs via [primaryNavy] / [brandPurple]
/// - Accent: coral FAB / chips via [brandCoral]
/// - Hero: charcoal glass via [heroCardDark]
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
    required this.brandCoral,
    required this.heroCardDark,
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

  /// Brand purple used for primary CTAs and selected accents.
  /// Named `primaryNavy` for backward compatibility with existing screens.
  final Color primaryNavy;

  /// Coral / orange accent (FAB, selected day, year chip).
  final Color brandCoral;

  /// Charcoal surface for glass balance / hero cards.
  final Color heroCardDark;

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

  Color get brandPurple => primaryNavy;
  Color get softSurface => surfaceContainerLow;
  Color get mutedText => onSurfaceVariant;

  static const light = FinanceColors(
    surface: Color(0xFFF4F5F7),
    surfaceContainerLowest: Color(0xFFFFFFFF),
    surfaceContainerLow: Color(0xFFF0F1F5),
    surfaceContainer: Color(0xFFE8EAEE),
    surfaceContainerHigh: Color(0xFFDEE1E8),
    onSurface: Color(0xFF1A1D26),
    onSurfaceVariant: Color(0xFF6B7280),
    outlineVariant: Color(0xFFE5E7EB),
    primaryNavy: Color(0xFF7C4DFF),
    brandCoral: Color(0xFFFF6B4A),
    heroCardDark: Color(0xFF252A32),
    aiAccent: Color(0xFF7C4DFF),
    aiContainer: Color(0xFFEDE7FF),
    income: Color(0xFF0F9F6E),
    onIncomeContainer: Color(0xFF064E3B),
    incomeContainer: Color(0xFFD1FAE5),
    expense: Color(0xFFE11D48),
    onExpenseContainer: Color(0xFF9F1239),
    expenseContainer: Color(0xFFFFE4E6),
    transfer: Color(0xFF4F46E5),
    warning: Color(0xFFD97706),
    tagContainer: Color(0xFFEEE9FF),
    tagText: Color(0xFF5B21B6),
  );

  static const dark = FinanceColors(
    surface: Color(0xFF12141A),
    surfaceContainerLowest: Color(0xFF1A1D26),
    surfaceContainerLow: Color(0xFF22262F),
    surfaceContainer: Color(0xFF2A2F3A),
    surfaceContainerHigh: Color(0xFF343A47),
    onSurface: Color(0xFFF3F4F6),
    onSurfaceVariant: Color(0xFF9CA3AF),
    outlineVariant: Color(0xFF343A47),
    primaryNavy: Color(0xFFA78BFA),
    brandCoral: Color(0xFFFF8A6B),
    heroCardDark: Color(0xFF2C323C),
    aiAccent: Color(0xFFA78BFA),
    aiContainer: Color(0xFF2E1065),
    income: Color(0xFF34D399),
    onIncomeContainer: Color(0xFFD1FAE5),
    incomeContainer: Color(0xFF065F46),
    expense: Color(0xFFFB7185),
    onExpenseContainer: Color(0xFFFFE4E6),
    expenseContainer: Color(0xFF9F1239),
    transfer: Color(0xFFA5B4FC),
    warning: Color(0xFFFBBF24),
    tagContainer: Color(0xFF2E1065),
    tagText: Color(0xFFE9D5FF),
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
    Color? brandCoral,
    Color? heroCardDark,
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
      brandCoral: brandCoral ?? this.brandCoral,
      heroCardDark: heroCardDark ?? this.heroCardDark,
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
      brandCoral: Color.lerp(brandCoral, other.brandCoral, t)!,
      heroCardDark: Color.lerp(heroCardDark, other.heroCardDark, t)!,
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
    Color color = const Color(0xFF1A1D26),
  }) {
    return TextStyle(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      fontFeatures: tabularNums,
      letterSpacing: -0.2,
    );
  }

  /// Style helper for uppercase `label-md` metadata headers.
  static TextStyle labelMdStyle({
    Color color = const Color(0xFF6B7280),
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
      seedColor: colors.primaryNavy,
      brightness: Brightness.light,
      primary: colors.primaryNavy,
      onPrimary: Colors.white,
      secondary: colors.brandCoral,
      onSecondary: Colors.white,
      tertiary: colors.heroCardDark,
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
        shadowColor: const Color.fromRGBO(15, 23, 42, 0.07),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: colors.surface,
        foregroundColor: colors.onSurface,
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: TextStyle(
          color: colors.onSurface,
          fontSize: 19,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: colors.brandCoral,
        foregroundColor: Colors.white,
        elevation: 4,
        shape: const CircleBorder(),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: colors.primaryNavy,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
          ),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: colors.outlineVariant,
        thickness: 1,
      ),
    );
  }

  static ThemeData get darkTheme {
    const colors = FinanceColors.dark;
    final baseScheme = ColorScheme.fromSeed(
      seedColor: colors.primaryNavy,
      brightness: Brightness.dark,
      primary: colors.primaryNavy,
      secondary: colors.brandCoral,
      tertiary: colors.heroCardDark,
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
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: colors.surface,
        foregroundColor: colors.onSurface,
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: colors.brandCoral,
        foregroundColor: Colors.white,
        elevation: 4,
        shape: const CircleBorder(),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: colors.primaryNavy,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
          ),
        ),
      ),
    );
  }
}
