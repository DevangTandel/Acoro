import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:ispend/core/domain/money.dart';
import 'package:ispend/features/transactions/domain/entities/transaction_entity.dart';
import 'package:ispend/features/transactions/domain/entities/transaction_filter.dart';

part 'transaction_event.freezed.dart';

@freezed
sealed class TransactionEvent with _$TransactionEvent {
  const factory TransactionEvent.started() = TransactionStarted;

  const factory TransactionEvent.selected(String? transactionId) =
      TransactionSelected;

  const factory TransactionEvent.filterChanged(TransactionFilter filter) =
      TransactionFilterChanged;

  const factory TransactionEvent.searchQueryChanged(String query) =
      TransactionSearchQueryChanged;

  const factory TransactionEvent.typeFilterChanged(TransactionType? type) =
      TransactionTypeFilterChanged;

  const factory TransactionEvent.accountFilterChanged(String? accountId) =
      TransactionAccountFilterChanged;

  const factory TransactionEvent.categoryFilterChanged(String? categoryId) =
      TransactionCategoryFilterChanged;

  const factory TransactionEvent.created({
    required String title,
    required TransactionType type,
    required Money amount,
    required String accountId,
    String? destinationAccountId,
    String? categoryId,
    String? note,
    @Default(<String>[]) List<String> tags,
    String? receiptPath,
    @Default(false) bool isRecurring,
    RecurrenceFrequency? recurrenceFrequency,
    required DateTime occurredAt,
  }) = TransactionCreated;

  const factory TransactionEvent.updated(TransactionEntity transaction) =
      TransactionUpdated;

  const factory TransactionEvent.deleted(String transactionId) =
      TransactionDeleted;
}
