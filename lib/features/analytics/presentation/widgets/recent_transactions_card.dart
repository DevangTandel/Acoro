import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:ispend/core/domain/currency_option.dart';
import 'package:ispend/core/theme/app_theme.dart';
import 'package:ispend/core/widgets/finance_icon_registry.dart';
import 'package:ispend/core/widgets/section_header.dart';
import 'package:ispend/features/accounts/domain/entities/account.dart';
import 'package:ispend/features/categories/domain/entities/category.dart';
import 'package:ispend/features/transactions/domain/entities/transaction_entity.dart';

/// "Transactions" section — dense soft rows with circular category avatars.
class RecentTransactionsCard extends StatelessWidget {
  const RecentTransactionsCard({
    required this.transactions,
    required this.categoriesById,
    this.accountsById = const {},
    this.primaryCurrencyCode,
    this.onSeeHistoryTap,
    this.onTransactionTap,
    super.key,
  });

  final List<TransactionEntity> transactions;
  final Map<String, Category> categoriesById;
  final Map<String, Account> accountsById;
  final String? primaryCurrencyCode;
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
          title: 'Transactions',
          actionLabel: 'See All',
          onActionTap: onSeeHistoryTap,
        ),
        const SizedBox(height: 8),
        if (visible.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
            child: Text(
              'No transactions recorded yet.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: financeColors.onSurfaceVariant,
              ),
            ),
          )
        else
          for (var i = 0; i < visible.length; i++) ...[
            if (i > 0) const SizedBox(height: 6),
            _RecentTransactionRow(
              tx: visible[i],
              primaryCurrencyCode: primaryCurrencyCode,
              category: visible[i].categoryId != null
                  ? categoriesById[visible[i].categoryId]
                  : null,
              account: accountsById[visible[i].accountId],
              onTap: onTransactionTap != null
                  ? () => onTransactionTap!(visible[i])
                  : null,
            ),
          ],
      ],
    );
  }
}

class _RecentTransactionRow extends StatelessWidget {
  const _RecentTransactionRow({
    required this.tx,
    this.primaryCurrencyCode,
    this.category,
    this.account,
    this.onTap,
  });

  final TransactionEntity tx;
  final String? primaryCurrencyCode;
  final Category? category;
  final Account? account;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final financeColors = Theme.of(context).extension<FinanceColors>()!;
    final currencyCode = primaryCurrencyCode ?? CurrencyOption.fallbackCode;
    final isIncome = tx.type.isIncome;
    final isExpense = tx.type.isExpense;

    final amountColor = isIncome
        ? financeColors.income
        : isExpense
        ? financeColors.onSurface
        : financeColors.onSurface;

    final prefix = isIncome
        ? '+'
        : isExpense
        ? '-'
        : '⇄ ';

    final subtitle = tx.type.isTransfer
        ? 'Transfer'
        : (account?.name ?? category?.name ?? 'General');
    final dateLabel = DateFormat('d MMM').format(tx.occurredAt.toLocal());

    final avatarColor = isIncome
        ? financeColors.income.withValues(alpha: 0.14)
        : financeColors.brandPurple.withValues(alpha: 0.12);
    final iconColor = isIncome
        ? financeColors.income
        : financeColors.brandPurple;

    return Material(
      color: financeColors.surfaceContainerLowest,
      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: avatarColor,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                ),
                child: Icon(
                  tx.type.isTransfer
                      ? Icons.swap_horiz_rounded
                      : FinanceIconRegistry.fromKey(
                          category?.iconKey ?? 'category',
                        ),
                  size: 20,
                  color: iconColor,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                flex: 3,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tx.title,
                      overflow: TextOverflow.ellipsis,
                      maxLines: 1,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        height: 1.2,
                        color: financeColors.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      overflow: TextOverflow.ellipsis,
                      maxLines: 1,
                      style: TextStyle(
                        fontSize: 11,
                        height: 1.2,
                        color: financeColors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              Expanded(
                flex: 1,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: Text(
                        '$prefix${tx.amount.format(currencyCode: currencyCode)}',
                        maxLines: 1,
                        style: AppTheme.dataMonoStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: amountColor,
                        ),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      dateLabel,
                      textAlign: TextAlign.end,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10,
                        height: 1.2,
                        color: financeColors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
