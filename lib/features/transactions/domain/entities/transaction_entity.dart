import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:ispend/core/domain/money.dart';

part 'transaction_entity.freezed.dart';
part 'transaction_entity.g.dart';

enum TransactionType {
  expense('Expense'),
  income('Income'),
  transfer('Transfer');

  const TransactionType(this.label);

  final String label;

  bool get isExpense => this == TransactionType.expense;
  bool get isIncome => this == TransactionType.income;
  bool get isTransfer => this == TransactionType.transfer;
}

enum RecurrenceFrequency {
  daily('Daily'),
  weekly('Weekly'),
  monthly('Monthly');

  const RecurrenceFrequency(this.label);

  final String label;
}

@freezed
abstract class TransactionEntity with _$TransactionEntity {
  const TransactionEntity._();

  const factory TransactionEntity({
    required String id,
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
    /// When set, this row is a generated occurrence of the template with this id.
    String? recurringOfId,
    required DateTime occurredAt,
    required DateTime createdAt,
  }) = _TransactionEntity;

  factory TransactionEntity.fromJson(Map<String, dynamic> json) =>
      _$TransactionEntityFromJson(json);
}
