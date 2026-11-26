/// IDs of the built-in "Adjustment" categories used for balance corrections.
///
/// Categories are typed (income vs expense), so there is one of each. Both are
/// shown to the user as "Adjustment".
abstract final class AdjustmentCategories {
  static const String name = 'Adjustment';
  static const String incomeId = 'cat_adjustment_income';
  static const String expenseId = 'cat_adjustment_expense';

  /// Category for a balance change: income when the balance went up.
  static String idFor({required bool isIncrease}) =>
      isIncrease ? incomeId : expenseId;
}
