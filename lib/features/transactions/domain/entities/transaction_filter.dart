import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:ispend/features/transactions/domain/entities/transaction_entity.dart';

part 'transaction_filter.freezed.dart';

@freezed
abstract class TransactionFilter with _$TransactionFilter {
  const TransactionFilter._();

  const factory TransactionFilter({
    @Default('') String searchQuery,
    TransactionType? type,
    String? accountId,
    String? categoryId,
    DateTime? startDate,
    DateTime? endDate,
  }) = _TransactionFilter;

  bool matches(TransactionEntity tx) {
    if (type != null && tx.type != type) {
      return false;
    }

    if (accountId != null &&
        tx.accountId != accountId &&
        tx.destinationAccountId != accountId) {
      return false;
    }

    if (categoryId != null && tx.categoryId != categoryId) {
      return false;
    }

    if (startDate != null && tx.occurredAt.isBefore(startDate!)) {
      return false;
    }

    if (endDate != null && tx.occurredAt.isAfter(endDate!)) {
      return false;
    }

    final query = searchQuery.trim().toLowerCase();
    if (query.isNotEmpty) {
      final matchesTitle = tx.title.toLowerCase().contains(query);
      final matchesNote = (tx.note ?? '').toLowerCase().contains(query);
      if (!matchesTitle && !matchesNote) {
        return false;
      }
    }

    return true;
  }
}
