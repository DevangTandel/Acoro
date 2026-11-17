import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:ispend/core/theme/app_theme.dart';
import 'package:ispend/core/widgets/finance_icon_registry.dart';
import 'package:ispend/core/widgets/section_header.dart';
import 'package:ispend/core/widgets/surface_card.dart';
import 'package:ispend/features/categories/domain/entities/category.dart';
import 'package:ispend/features/settings/presentation/settings_currency.dart';
import 'package:ispend/features/transactions/domain/entities/transaction_entity.dart';

/// "Recent Transactions" section with `See History` link and a unified Level-1
/// [SurfaceCard] listing recent transactions with tabular signed amounts.
class RecentTransactionsCard extends StatelessWidget {
  const RecentTransactionsCard({
    required this.transactions,
    required this.categoriesById,
    this.onSeeHistoryTap,
    this.onTransactionTap,
    super.key,
  });

  final List<TransactionEntity> transactions;
  final Map<String, Category> categoriesById;
  final VoidCallback? onSeeHistoryTap;
  final ValueChanged<TransactionEntity>? onTransactionTap;

  @override
  Widget build(BuildContext context) {
    final financeColors = Theme.of(context).extension<FinanceColors>()!;
    final visible = transactions.take(5).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          title: 'Recent Transactions',
          actionLabel: 'See History',
          onActionTap: onSeeHistoryTap,
        ),
        const SizedBox(height: 10),
        SurfaceCard(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: 12,
          ),
          child: visible.isEmpty
              ? Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                  child: Text(
                    'No transactions recorded yet.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      color: financeColors.onSurfaceVariant,
                    ),
                  ),
                )
              : Column(
                  children: [
                    for (var i = 0; i < visible.length; i++) ...[
                      if (i > 0) const Divider(height: 20),
                      _RecentTransactionRow(
                        tx: visible[i],
                        category: visible[i].categoryId != null
                            ? categoriesById[visible[i].categoryId]
                            : null,
                        onTap: onTransactionTap != null
                            ? () => onTransactionTap!(visible[i])
                            : null,
                      ),
                    ],
                  ],
                ),
        ),
      ],
    );
  }
}

class _RecentTransactionRow extends StatelessWidget {
  const _RecentTransactionRow({required this.tx, this.category, this.onTap});

  final TransactionEntity tx;
  final Category? category;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final financeColors = Theme.of(context).extension<FinanceColors>()!;
    final currencyCode = context.watchPrimaryCurrencyCode();
    final isIncome = tx.type.isIncome;
    final isExpense = tx.type.isExpense;

    final amountColor = isIncome
        ? financeColors.income
        : isExpense
        ? financeColors.expense
        : financeColors.onSurface;

    final prefix = isIncome
        ? '+'
        : isExpense
        ? '-'
        : '⇄ ';

    final categoryLabel = tx.type.isTransfer
        ? 'Transfer'
        : (category?.name ?? 'General');
    final dateLabel = DateFormat('MMM d, yyyy').format(tx.occurredAt.toLocal());

    return InkWell(
      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: financeColors.surfaceContainerLow,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              tx.type.isTransfer
                  ? Icons.swap_horiz_rounded
                  : FinanceIconRegistry.fromKey(
                      category?.iconKey ?? 'category',
                    ),
              size: 18,
              color: isIncome ? financeColors.income : financeColors.onSurface,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tx.title,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: financeColors.onSurface,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '$categoryLabel • $dateLabel',
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    color: financeColors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const Spacer(),
          Text(
            '$prefix${tx.amount.format(currencyCode: currencyCode)}',
            overflow: TextOverflow.ellipsis,
            style: AppTheme.dataMonoStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: amountColor,
            ),
          ),
        ],
      ),
    );
  }
}
