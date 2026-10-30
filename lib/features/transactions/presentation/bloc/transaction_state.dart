import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:ispend/core/domain/money.dart';
import 'package:ispend/features/transactions/domain/entities/transaction_entity.dart';
import 'package:ispend/features/transactions/domain/entities/transaction_filter.dart';

part 'transaction_state.freezed.dart';

enum TransactionStatus { initial, loading, loaded, failure }

@freezed
abstract class TransactionState with _$TransactionState {
  const TransactionState._();

  const factory TransactionState({
    @Default(TransactionStatus.initial) TransactionStatus status,
    @Default(<TransactionEntity>[]) List<TransactionEntity> allTransactions,
    @Default(TransactionFilter()) TransactionFilter filter,
    String? selectedTransactionId,
    String? errorMessage,
  }) = _TransactionState;

  List<TransactionEntity> get filteredTransactions {
    return allTransactions.where(filter.matches).toList();
  }

  TransactionEntity? get selectedTransaction {
    final visible = filteredTransactions;
    if (visible.isEmpty) return null;
    if (selectedTransactionId != null) {
      for (final tx in visible) {
        if (tx.id == selectedTransactionId) return tx;
      }
    }
    return visible.first;
  }

  Money get filteredTotalIncome {
    var sum = Money.zero();
    for (final tx in filteredTransactions) {
      if (tx.type.isIncome && tx.amount.currencyCode == 'USD') {
        sum = sum + tx.amount;
      }
    }
    return sum;
  }

  Money get filteredTotalExpense {
    var sum = Money.zero();
    for (final tx in filteredTransactions) {
      if (tx.type.isExpense && tx.amount.currencyCode == 'USD') {
        sum = sum + tx.amount;
      }
    }
    return sum;
  }

  Money get filteredNetCashflow => filteredTotalIncome - filteredTotalExpense;
}
