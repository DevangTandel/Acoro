import 'package:ispend/features/categories/domain/entities/category.dart';
import 'package:ispend/features/transactions/domain/entities/transaction_entity.dart';

/// Deterministic edit-mode insight comparing a transaction to same-month peers.
abstract final class TransactionAiInsight {
  /// Returns a single insight sentence, or `null` when there is not enough data.
  static String? forTransaction({
    required TransactionEntity transaction,
    required List<TransactionEntity> allTransactions,
    required Map<String, Category> categoriesById,
  }) {
    if (transaction.type.isTransfer) return null;

    final monthStart = DateTime.utc(
      transaction.occurredAt.year,
      transaction.occurredAt.month,
    );
    final monthEnd = DateTime.utc(
      transaction.occurredAt.year,
      transaction.occurredAt.month + 1,
    );

    final peers = allTransactions.where((tx) {
      if (tx.id == transaction.id) return false;
      if (tx.type != transaction.type) return false;
      if (tx.occurredAt.isBefore(monthStart) || !tx.occurredAt.isBefore(monthEnd)) {
        return false;
      }
      final sameTitle = tx.title.toLowerCase() == transaction.title.toLowerCase();
      final sameCategory = transaction.categoryId != null &&
          tx.categoryId == transaction.categoryId;
      return sameTitle || sameCategory;
    }).toList();

    if (peers.length < 2) return null;

    final avgMinor = peers
            .map((tx) => tx.amount.minorUnits)
            .fold<int>(0, (sum, v) => sum + v) /
        peers.length;
    if (avgMinor <= 0) return null;

    final current = transaction.amount.minorUnits.toDouble();
    final pctDiff = ((current - avgMinor) / avgMinor * 100).round();
    if (pctDiff == 0) return null;

    final label = _peerLabel(
      transaction: transaction,
      categoriesById: categoriesById,
      peers: peers,
    );
    final direction = pctDiff > 0 ? 'higher' : 'lower';
    final absPct = pctDiff.abs();

    return 'This transaction is $absPct% $direction than your average '
        '$label this month.';
  }

  static String _peerLabel({
    required TransactionEntity transaction,
    required Map<String, Category> categoriesById,
    required List<TransactionEntity> peers,
  }) {
    final titleMatches = peers
        .where(
          (tx) => tx.title.toLowerCase() == transaction.title.toLowerCase(),
        )
        .length;
    if (titleMatches >= 2 && transaction.title.trim().isNotEmpty) {
      return transaction.title.trim();
    }
    final catName = categoriesById[transaction.categoryId]?.name;
    if (catName != null && catName.isNotEmpty) return catName;
    return 'similar spend';
  }

}
