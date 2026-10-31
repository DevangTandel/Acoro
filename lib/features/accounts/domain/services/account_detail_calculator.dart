import 'package:flutter/foundation.dart';
import 'package:ispend/core/domain/money.dart';
import 'package:ispend/features/accounts/domain/entities/account.dart';
import 'package:ispend/features/transactions/domain/entities/transaction_entity.dart';

/// Time-range selector for the `Balance History` chart on the Account Detail screen.
enum BalanceHistoryRange {
  oneMonth('1M'),
  sixMonths('6M'),
  yearToDate('YTD');

  const BalanceHistoryRange(this.label);

  final String label;
}

/// Complete immutable snapshot of metrics for a single [Account] on the Account Detail screen.
@immutable
class AccountDetailSummary {
  const AccountDetailSummary({
    required this.account,
    required this.maskedSubtitle,
    required this.availableBalance,
    required this.thisMonthMoneyIn,
    required this.thisMonthMoneyOut,
    required this.thisMonthNetChange,
    required this.range,
    required this.balanceHistoryPoints,
    required this.recentTransactions,
  });

  final Account account;
  final String maskedSubtitle;
  final Money availableBalance;

  final Money thisMonthMoneyIn;
  final Money thisMonthMoneyOut;
  final Money thisMonthNetChange;

  final BalanceHistoryRange range;
  final List<double> balanceHistoryPoints;
  final List<TransactionEntity> recentTransactions;
}

/// Pure, stateless domain calculator that derives all metrics needed by the
/// Account Detail screen (`This Month`, `Balance History`, and `Recent Activity`).
abstract final class AccountDetailCalculator {
  static AccountDetailSummary compute({
    required Account account,
    required List<TransactionEntity> allTransactions,
    BalanceHistoryRange range = BalanceHistoryRange.sixMonths,
    DateTime? referenceDate,
  }) {
    final now = (referenceDate ?? DateTime.now()).toUtc();
    final currency = account.balance.currencyCode;
    final decimals = account.balance.decimalDigits;

    // 1. Filter transactions belonging to this account (as source or transfer destination)
    final accountTransactions = <TransactionEntity>[];
    var monthInMinor = 0;
    var monthOutMinor = 0;

    for (final tx in allTransactions) {
      final isSource = tx.accountId == account.id;
      final isDestination =
          tx.type.isTransfer && tx.destinationAccountId == account.id;
      if (!isSource && !isDestination) continue;

      accountTransactions.add(tx);

      final txUtc = tx.occurredAt.toUtc();
      if (txUtc.year == now.year && txUtc.month == now.month) {
        if (isSource) {
          if (tx.type.isIncome) {
            monthInMinor += tx.amount.minorUnits;
          } else if (tx.type.isExpense || tx.type.isTransfer) {
            monthOutMinor += tx.amount.minorUnits;
          }
        } else if (isDestination) {
          monthInMinor += tx.amount.minorUnits;
        }
      }
    }

    // Ensure newest-first order
    accountTransactions.sort((a, b) => b.occurredAt.compareTo(a.occurredAt));

    final thisMonthIn = Money(
      minorUnits: monthInMinor,
      currencyCode: currency,
      decimalDigits: decimals,
    );
    final thisMonthOut = Money(
      minorUnits: monthOutMinor,
      currencyCode: currency,
      decimalDigits: decimals,
    );
    final thisMonthNet = thisMonthIn - thisMonthOut;

    // 2. Reconstruct Balance History curve points over the selected range
    final historyPoints = _buildBalanceHistoryCurve(
      account: account,
      accountTransactions: accountTransactions,
      range: range,
      now: now,
    );

    // 3. Available balance & masked subtitle (e.g. "Savings • ****4829")
    final available = account.availableCredit ?? account.balance;
    final maskedSuffix = _deterministicLastFour(account.id);
    final maskedSubtitle = '${account.type.label} • ****$maskedSuffix';

    return AccountDetailSummary(
      account: account,
      maskedSubtitle: maskedSubtitle,
      availableBalance: available,
      thisMonthMoneyIn: thisMonthIn,
      thisMonthMoneyOut: thisMonthOut,
      thisMonthNetChange: thisMonthNet,
      range: range,
      balanceHistoryPoints: historyPoints,
      recentTransactions: accountTransactions,
    );
  }

  /// Signed balance impact of [tx] on [accountId] (positive when money enters the account,
  /// negative when money leaves the account).
  static int signedDeltaMinorForAccount(
    TransactionEntity tx,
    String accountId,
  ) {
    if (tx.type.isTransfer) {
      if (tx.destinationAccountId == accountId) {
        return tx.amount.minorUnits;
      }
      if (tx.accountId == accountId) {
        return -tx.amount.minorUnits;
      }
      return 0;
    }
    if (tx.accountId != accountId) return 0;
    return tx.type.isIncome ? tx.amount.minorUnits : -tx.amount.minorUnits;
  }

  static List<double> _buildBalanceHistoryCurve({
    required Account account,
    required List<TransactionEntity> accountTransactions,
    required BalanceHistoryRange range,
    required DateTime now,
  }) {
    const sampleCount = 7;
    final totalDays = switch (range) {
      BalanceHistoryRange.oneMonth => 30,
      BalanceHistoryRange.sixMonths => 180,
      BalanceHistoryRange.yearToDate =>
        now.difference(DateTime.utc(now.year, 1, 1)).inDays.clamp(30, 365),
    };

    final stepDays = (totalDays / (sampleCount - 1)).ceil().clamp(1, 90);
    final currentMajor = account.balance.majorAmount;

    if (accountTransactions.isEmpty) {
      // Smooth realistic baseline curve leading up to current balance when no historical txs exist yet
      final base = currentMajor.abs() > 0 ? currentMajor.abs() : 1000.0;
      const factors = [0.62, 0.65, 0.63, 0.76, 0.72, 0.96, 1.0];
      return [for (final f in factors) base * f];
    }

    // Reconstruct historical balance at each checkpoint by walking backward from current balance
    final points = List<double>.filled(sampleCount, currentMajor);
    for (var i = sampleCount - 2; i >= 0; i--) {
      final checkpointDate =
          now.subtract(Duration(days: (sampleCount - 1 - i) * stepDays));
      var netDeltaAfterCheckpointMinor = 0;
      for (final tx in accountTransactions) {
        if (tx.occurredAt.toUtc().isAfter(checkpointDate)) {
          netDeltaAfterCheckpointMinor +=
              signedDeltaMinorForAccount(tx, account.id);
        }
      }
      final historicalMinor =
          account.balance.minorUnits - netDeltaAfterCheckpointMinor;
      final historicalMoney = Money(
        minorUnits: historicalMinor,
        currencyCode: account.balance.currencyCode,
        decimalDigits: account.balance.decimalDigits,
      );
      points[i] = historicalMoney.majorAmount;
    }

    return points;
  }

  static String _deterministicLastFour(String id) {
    var hash = 0;
    for (final codeUnit in id.codeUnits) {
      hash = ((hash * 31) + codeUnit) & 0x7FFFFFFF;
    }
    final fourDigits = 1000 + (hash % 9000);
    return '$fourDigits';
  }
}
