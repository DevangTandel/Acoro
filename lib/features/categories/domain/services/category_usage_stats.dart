import 'package:ispend/features/categories/domain/entities/category.dart';
import 'package:ispend/features/transactions/domain/entities/transaction_entity.dart';

class CategoryUsageStat {
  const CategoryUsageStat({
    required this.transactionCount,
    required this.sharePercent,
    required this.amountMinor,
  });

  final int transactionCount;
  final int sharePercent;
  final int amountMinor;

  String get subtitle {
    if (transactionCount == 0) return '0 transactions • 0%';
    return '$transactionCount transactions • $sharePercent%';
  }
}

/// Deterministic category usage + insight helpers for the Categories screen.
abstract final class CategoryUsageStats {
  static Map<String, CategoryUsageStat> forType({
    required CategoryType type,
    required List<Category> categories,
    required List<TransactionEntity> transactions,
    DateTime? now,
  }) {
    final clock = now ?? DateTime.now().toUtc();
    final monthStart = DateTime.utc(clock.year, clock.month);
    final monthEnd = DateTime.utc(clock.year, clock.month + 1);

    final monthTx = transactions.where((tx) {
      if (tx.categoryId == null) return false;
      if (type.isExpense && !tx.type.isExpense) return false;
      if (type.isIncome && !tx.type.isIncome) return false;
      return !tx.occurredAt.isBefore(monthStart) &&
          tx.occurredAt.isBefore(monthEnd);
    }).toList();

    final totalMinor = monthTx.fold<int>(
      0,
      (sum, tx) => sum + tx.amount.minorUnits.abs(),
    );

    final byCategory = <String, ({int count, int amount})>{};
    for (final tx in monthTx) {
      final id = tx.categoryId!;
      final prev = byCategory[id];
      byCategory[id] = (
        count: (prev?.count ?? 0) + 1,
        amount: (prev?.amount ?? 0) + tx.amount.minorUnits.abs(),
      );
    }

    return {
      for (final cat in categories)
        cat.id: () {
          final data = byCategory[cat.id];
          final amount = data?.amount ?? 0;
          final count = data?.count ?? 0;
          final share = totalMinor <= 0
              ? 0
              : ((amount / totalMinor) * 100).round();
          return CategoryUsageStat(
            transactionCount: count,
            sharePercent: share,
            amountMinor: amount,
          );
        }(),
    };
  }

  /// Returns a short insight, or null when there isn't enough signal.
  static String? insight({
    required CategoryType type,
    required List<Category> categories,
    required List<TransactionEntity> transactions,
    DateTime? now,
  }) {
    final clock = now ?? DateTime.now().toUtc();
    final thisMonth = forType(
      type: type,
      categories: categories,
      transactions: transactions,
      now: clock,
    );
    final lastMonthClock = DateTime.utc(clock.year, clock.month - 1, 15);
    final lastMonth = forType(
      type: type,
      categories: categories,
      transactions: transactions,
      now: lastMonthClock,
    );

    Category? top;
    var topDelta = 0;
    for (final cat in categories.where((c) => c.type == type)) {
      final current = thisMonth[cat.id]?.amountMinor ?? 0;
      final previous = lastMonth[cat.id]?.amountMinor ?? 0;
      if (previous <= 0 || current <= 0) continue;
      final delta = (((current - previous) / previous) * 100).round();
      if (delta > topDelta) {
        topDelta = delta;
        top = cat;
      }
    }

    if (top == null || topDelta < 10) return null;
    final label = type.isExpense ? 'spending' : 'income';
    return "I've noticed your '${top.name}' $label is $topDelta% higher "
        'this month. Want me to set a smart alert?';
  }
}
