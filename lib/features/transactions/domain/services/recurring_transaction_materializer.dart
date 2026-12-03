import 'package:injectable/injectable.dart';
import 'package:ispend/features/transactions/domain/entities/transaction_entity.dart';
import 'package:ispend/features/transactions/domain/repositories/transaction_repository.dart';
import 'package:ispend/features/transactions/domain/services/recurring_schedule.dart';
import 'package:uuid/uuid.dart';

/// Creates missing ledger rows for recurring templates through "today" local.
@LazySingleton()
class RecurringTransactionMaterializer {
  RecurringTransactionMaterializer(this._repository);

  final TransactionRepository _repository;
  static const _uuid = Uuid();

  /// Returns how many new transactions were written.
  Future<int> materializeDue({DateTime? nowLocal}) async {
    final loaded = await _repository.getTransactions();
    final all = loaded.dataOrNull;
    if (all == null) return 0;
    return _materialize(all, nowLocal ?? DateTime.now());
  }

  Future<int> _materialize(
    List<TransactionEntity> all,
    DateTime nowLocal,
  ) async {
    final instancesByTemplate = _instancesByRecurringTemplate(all);
    final templates = all.where(
      (t) =>
          t.isRecurring &&
          t.recurrenceFrequency != null &&
          t.recurringOfId == null &&
          !t.type.isTransfer,
    );

    var created = 0;
    for (final template in templates) {
      final freq = template.recurrenceFrequency!;
      final series = [template, ...?instancesByTemplate[template.id]];
      final last = series
          .map((t) => t.occurredAt)
          .reduce((a, b) => a.isAfter(b) ? a : b);

      final dueDates = RecurringSchedule.dueOccurrenceDatesUtc(
        lastOccurredUtc: last,
        frequency: freq,
        throughLocal: nowLocal,
      );

      for (final occurredAt in dueDates) {
        final instance = TransactionEntity(
          id: 'tx_${_uuid.v4()}',
          title: template.title,
          type: template.type,
          amount: template.amount,
          accountId: template.accountId,
          destinationAccountId: null,
          categoryId: template.categoryId,
          note: template.note,
          tags: template.tags,
          receiptPath: null,
          isRecurring: false,
          recurrenceFrequency: null,
          recurringOfId: template.id,
          occurredAt: occurredAt,
          createdAt: DateTime.now().toUtc(),
        );
        final result = await _repository.createTransaction(instance);
        final ok = result.fold(onSuccess: (_) => true, onFailure: (_) => false);
        if (!ok) break;
        created++;
      }
    }
    return created;
  }
}

/// Upcoming reminder rows for Home (next occurrence within [withinDays], or up
/// to [overdueWithinDays] days in the past when not yet posted).
class RecurringUpcomingBill {
  const RecurringUpcomingBill({
    required this.template,
    required this.nextOccurredAt,
  });

  final TransactionEntity template;
  final DateTime nextOccurredAt;
}

List<RecurringUpcomingBill> upcomingRecurringBills({
  required List<TransactionEntity> transactions,
  required DateTime nowLocal,
  int withinDays = 7,
  int overdueWithinDays = 0,
}) {
  final end = DateTime(
    nowLocal.year,
    nowLocal.month,
    nowLocal.day,
  ).add(Duration(days: withinDays));
  // Calendar-day arithmetic (not Duration) so DST shifts can't skip a day.
  final earliest = DateTime(
    nowLocal.year,
    nowLocal.month,
    nowLocal.day - overdueWithinDays,
  );
  final instancesByTemplate = _instancesByRecurringTemplate(transactions);

  final bills = <RecurringUpcomingBill>[];
  for (final template in transactions) {
    if (!template.isRecurring ||
        template.recurrenceFrequency == null ||
        template.recurringOfId != null ||
        template.type.isTransfer) {
      continue;
    }
    final series = [template, ...?instancesByTemplate[template.id]];
    final last = series
        .map((t) => t.occurredAt)
        .reduce((a, b) => a.isAfter(b) ? a : b);
    final next = RecurringSchedule.upcomingAfter(
      last,
      template.recurrenceFrequency!,
    );
    final nextDay = DateTime(
      next.toLocal().year,
      next.toLocal().month,
      next.toLocal().day,
    );
    if (nextDay.isBefore(earliest) || nextDay.isAfter(end)) continue;
    bills.add(RecurringUpcomingBill(template: template, nextOccurredAt: next));
  }
  bills.sort((a, b) => a.nextOccurredAt.compareTo(b.nextOccurredAt));
  return bills;
}

/// One pass: generated rows grouped by the template id in [TransactionEntity.recurringOfId].
Map<String, List<TransactionEntity>> _instancesByRecurringTemplate(
  List<TransactionEntity> transactions,
) {
  final byTemplateId = <String, List<TransactionEntity>>{};
  for (final tx in transactions) {
    final templateId = tx.recurringOfId;
    if (templateId == null) continue;
    (byTemplateId[templateId] ??= <TransactionEntity>[]).add(tx);
  }
  return byTemplateId;
}
