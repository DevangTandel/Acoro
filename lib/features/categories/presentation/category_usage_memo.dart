import 'package:ispend/features/categories/domain/entities/category.dart';
import 'package:ispend/features/categories/domain/services/category_usage_stats.dart';
import 'package:ispend/features/transactions/domain/entities/transaction_entity.dart';

/// Usage totals for one category type.
///
/// Recomputed when the ledger, the type, or the UTC day changes. A new
/// category id also recomputes so its row is not stuck at zero. Search
/// filters names against the cached map.
class CategoryUsageMemo {
  List<TransactionEntity>? _transactions;
  CategoryType? _type;
  DateTime? _day;
  Map<String, CategoryUsageStat>? _stats;

  /// How many times [CategoryUsageStats.forType] ran.
  int scanCount = 0;

  Map<String, CategoryUsageStat> lookup({
    required CategoryType type,
    required List<Category> categories,
    required List<TransactionEntity> transactions,
  }) {
    final now = DateTime.now().toUtc();
    final day = DateTime.utc(now.year, now.month, now.day);
    final cached = _stats;
    if (cached != null &&
        _type == type &&
        _transactions == transactions &&
        _day == day &&
        _covers(cached, categories)) {
      return cached;
    }

    scanCount++;
    final stats = CategoryUsageStats.forType(
      type: type,
      categories: categories,
      transactions: transactions,
    );
    _transactions = transactions;
    _type = type;
    _day = day;
    _stats = stats;
    return stats;
  }

  bool _covers(
    Map<String, CategoryUsageStat> stats,
    List<Category> categories,
  ) {
    for (final category in categories) {
      if (!stats.containsKey(category.id)) return false;
    }
    return true;
  }
}
