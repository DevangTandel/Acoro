import 'package:ispend/core/domain/currency_option.dart';
import 'package:ispend/core/domain/local_calendar.dart';
import 'package:ispend/core/domain/money.dart';
import 'package:ispend/features/transactions/domain/entities/transaction_entity.dart';

/// Accounts hero "this month" net — independent of Transactions filters.
abstract final class AccountsMonthMetrics {
  /// Income − expense for the current local month in [primaryCurrencyCode].
  static Money monthlyNetCashflow({
    required List<TransactionEntity> transactions,
    String? primaryCurrencyCode,
    DateTime? referenceDate,
  }) {
    final currency = primaryCurrencyCode ?? CurrencyOption.fallbackCode;
    final (year, month) =
        LocalCalendar.currentYearMonth(reference: referenceDate);

    var minor = 0;
    for (final tx in transactions) {
      if (tx.amount.currencyCode != currency) continue;
      if (!LocalCalendar.isInLocalMonth(tx.occurredAt, year, month)) continue;
      if (tx.type.isIncome) {
        minor += tx.amount.minorUnits;
      } else if (tx.type.isExpense) {
        minor -= tx.amount.minorUnits;
      }
    }
    return Money(minorUnits: minor, currencyCode: currency);
  }
}
