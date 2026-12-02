import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:ispend/core/domain/currency_option.dart';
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

  /// Visible rows, income, and expense for this state instance.
  ///
  /// The first read filters [allTransactions] once. Later reads on the same
  /// instance reuse that result. [copyWith] produces a new instance, which
  /// filters again. The list is unmodifiable.
  List<TransactionEntity> get filteredTransactions => _filteredLedger.visible;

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

  String get primaryCurrencyCode => allTransactions.isNotEmpty
      ? allTransactions.first.amount.currencyCode
      : CurrencyOption.fallbackCode;

  Money get filteredTotalIncome => Money(
    minorUnits: _filteredLedger.incomeMinor,
    currencyCode: primaryCurrencyCode,
  );

  Money get filteredTotalExpense => Money(
    minorUnits: _filteredLedger.expenseMinor,
    currencyCode: primaryCurrencyCode,
  );

  _FilteredLedger get _filteredLedger {
    final cached = _filteredLedgers[this];
    if (cached != null) return cached;

    final visible = List<TransactionEntity>.unmodifiable(
      allTransactions.where(filter.matches),
    );
    var incomeMinor = 0;
    var expenseMinor = 0;
    for (final tx in visible) {
      if (tx.type.isIncome) {
        incomeMinor += tx.amount.minorUnits;
      } else if (tx.type.isExpense) {
        expenseMinor += tx.amount.minorUnits;
      }
    }
    final ledger = _FilteredLedger(visible, incomeMinor, expenseMinor);
    _filteredLedgers[this] = ledger;
    return ledger;
  }

  Money get filteredNetCashflow => filteredTotalIncome - filteredTotalExpense;
}

final Expando<_FilteredLedger> _filteredLedgers = Expando<_FilteredLedger>();

class _FilteredLedger {
  const _FilteredLedger(this.visible, this.incomeMinor, this.expenseMinor);

  final List<TransactionEntity> visible;
  final int incomeMinor;
  final int expenseMinor;
}
