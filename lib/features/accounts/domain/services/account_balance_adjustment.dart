import 'package:ispend/core/domain/money.dart';
import 'package:ispend/features/accounts/domain/entities/account.dart';
import 'package:ispend/features/categories/domain/services/adjustment_categories.dart';
import 'package:ispend/features/transactions/domain/entities/transaction_entity.dart';

/// Builds a ledger transaction that moves an account balance to a target.
class AccountBalanceAdjustment {
  const AccountBalanceAdjustment._();

  /// Returns null when [targetBalance] already matches [account.balance].
  static TransactionEntity? buildTransaction({
    required Account account,
    required Money targetBalance,
    required String transactionId,
    DateTime? occurredAt,
    DateTime? createdAt,
  }) {
    if (targetBalance.currencyCode != account.balance.currencyCode) {
      throw ArgumentError('Target currency must match the account currency');
    }
    final deltaMinor = targetBalance.minorUnits - account.balance.minorUnits;
    if (deltaMinor == 0) return null;

    final now = DateTime.now().toUtc();
    final at = occurredAt ?? now;
    final isIncrease = deltaMinor > 0;
    return TransactionEntity(
      id: transactionId,
      title: 'Balance adjustment',
      type: isIncrease ? TransactionType.income : TransactionType.expense,
      amount: Money(
        minorUnits: deltaMinor.abs(),
        currencyCode: account.balance.currencyCode,
      ),
      accountId: account.id,
      categoryId: AdjustmentCategories.idFor(isIncrease: isIncrease),
      note: 'Opening / statement balance adjustment',
      tags: const ['adjustment'],
      occurredAt: at,
      createdAt: createdAt ?? now,
    );
  }
}
