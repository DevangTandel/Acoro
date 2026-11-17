import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:ispend/core/theme/app_theme.dart';
import 'package:ispend/core/widgets/finance_icon_registry.dart';
import 'package:ispend/core/widgets/surface_card.dart';
import 'package:ispend/features/accounts/domain/services/account_detail_calculator.dart';
import 'package:ispend/features/categories/domain/entities/category.dart';
import 'package:ispend/features/settings/presentation/settings_currency.dart';
import 'package:ispend/features/transactions/domain/entities/transaction_entity.dart';

/// Card 1: Hero Account Balance Card (`AccountDetailHeaderCard`)
/// Shows Account Name (`Emergency Fund`), masked subtitle (`Savings • ****4829`),
/// `⋮` menu action, `Current Balance` (`$45,280.00`), and `Available Balance`.
class AccountDetailHeaderCard extends StatelessWidget {
  const AccountDetailHeaderCard({
    required this.summary,
    this.onMorePressed,
    super.key,
  });

  final AccountDetailSummary summary;
  final VoidCallback? onMorePressed;

  @override
  Widget build(BuildContext context) {
    final financeColors = Theme.of(context).extension<FinanceColors>()!;
    final currencyCode = context.watchPrimaryCurrencyCode();

    return SurfaceCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      summary.account.name,
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: financeColors.onSurface,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      summary.maskedSubtitle,
                      style: TextStyle(
                        fontSize: 12,
                        color: financeColors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                key: const Key('account_detail_more_button'),
                visualDensity: VisualDensity.compact,
                onPressed: onMorePressed,
                icon: Icon(
                  Icons.more_vert_rounded,
                  size: 20,
                  color: financeColors.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Text(
            'Current Balance',
            style: TextStyle(
              fontSize: 12,
              color: financeColors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              summary.account.balance.format(currencyCode: currencyCode),
              key: const Key('account_detail_current_balance_text'),
              style: AppTheme.dataMonoStyle(
                fontSize: 32,
                fontWeight: FontWeight.w800,
                color: financeColors.onSurface,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Available Balance',
            style: TextStyle(
              fontSize: 12,
              color: financeColors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            summary.availableBalance.format(currencyCode: currencyCode),
            key: const Key('account_detail_available_balance_text'),
            style: AppTheme.dataMonoStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: financeColors.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}

/// Card 2: Quick Action Buttons Card (`+ Deposit Funds`, `⇄ Transfer`, `✎ Edit`)
/// (Reconcile button omitted per user instruction for v1).
class AccountQuickActionsCard extends StatelessWidget {
  const AccountQuickActionsCard({
    required this.onDepositTap,
    required this.onTransferTap,
    required this.onEditTap,
    super.key,
  });

  final VoidCallback onDepositTap;
  final VoidCallback onTransferTap;
  final VoidCallback onEditTap;

  @override
  Widget build(BuildContext context) {
    final financeColors = Theme.of(context).extension<FinanceColors>()!;

    return SurfaceCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 46,
            child: FilledButton.icon(
              key: const Key('account_detail_deposit_button'),
              style: FilledButton.styleFrom(
                backgroundColor: financeColors.onSurface,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onPressed: onDepositTap,
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text(
                'Deposit Funds',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 44,
            child: OutlinedButton.icon(
              key: const Key('account_detail_transfer_button'),
              style: OutlinedButton.styleFrom(
                foregroundColor: financeColors.onSurface,
                side: BorderSide(color: financeColors.outlineVariant),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onPressed: onTransferTap,
              icon: const Icon(Icons.swap_horiz_rounded, size: 18),
              label: const Text(
                'Transfer',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 40,
            child: OutlinedButton.icon(
              key: const Key('account_detail_edit_button'),
              style: OutlinedButton.styleFrom(
                foregroundColor: financeColors.onSurface,
                side: BorderSide(color: financeColors.outlineVariant),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onPressed: onEditTap,
              icon: const Icon(Icons.edit_outlined, size: 16),
              label: const Text(
                'Edit',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Card 3: `This Month` Cashflow Summary Card (`↓ Money In`, `↑ Money Out`, `Net Change`).
class AccountMonthlySummaryCard extends StatelessWidget {
  const AccountMonthlySummaryCard({
    required this.summary,
    super.key,
  });

  final AccountDetailSummary summary;

  @override
  Widget build(BuildContext context) {
    final financeColors = Theme.of(context).extension<FinanceColors>()!;
    final currencyCode = context.watchPrimaryCurrencyCode();
    final net = summary.thisMonthNetChange;
    final netPrefix = net.isNegative ? '' : '+';

    return SurfaceCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'This Month',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: financeColors.onSurface,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Icon(
                Icons.arrow_downward_rounded,
                size: 16,
                color: financeColors.onSurface,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Money In',
                  style: TextStyle(
                    fontSize: 13,
                    color: financeColors.onSurfaceVariant,
                  ),
                ),
              ),
              Text(
                '+${summary.thisMonthMoneyIn.format(currencyCode: currencyCode)}',
                style: AppTheme.dataMonoStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: financeColors.onSurface,
                ),
              ),
            ],
          ),
          const Divider(height: 22),
          Row(
            children: [
              Icon(
                Icons.arrow_upward_rounded,
                size: 16,
                color: financeColors.onSurface,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Money Out',
                  style: TextStyle(
                    fontSize: 13,
                    color: financeColors.onSurfaceVariant,
                  ),
                ),
              ),
              Text(
                '-${summary.thisMonthMoneyOut.format(currencyCode: currencyCode)}',
                style: AppTheme.dataMonoStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: financeColors.onSurface,
                ),
              ),
            ],
          ),
          const Divider(height: 22),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Net Change',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: financeColors.onSurface,
                ),
              ),
              Text(
                '$netPrefix${net.format(currencyCode: currencyCode)}',
                style: AppTheme.dataMonoStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: financeColors.onSurface,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Card 4: `Balance History` Curved Line Chart Card with `1M` | `6M` | `YTD` selector.
class AccountBalanceHistoryCard extends StatelessWidget {
  const AccountBalanceHistoryCard({
    required this.points,
    required this.selectedRange,
    required this.onRangeChanged,
    super.key,
  });

  final List<double> points;
  final BalanceHistoryRange selectedRange;
  final ValueChanged<BalanceHistoryRange> onRangeChanged;

  @override
  Widget build(BuildContext context) {
    final financeColors = Theme.of(context).extension<FinanceColors>()!;

    var minY = points.isNotEmpty ? points.first : 0.0;
    var maxY = points.isNotEmpty ? points.first : 1000.0;
    for (final p in points) {
      if (p < minY) minY = p;
      if (p > maxY) maxY = p;
    }
    final span = (maxY - minY).abs();
    final effectiveMinY = span > 0 ? minY - (span * 0.25) : minY * 0.8;
    final effectiveMaxY =
        span > 0 ? maxY + (span * 0.15) : (maxY > 0 ? maxY * 1.2 : 1000.0);

    return SurfaceCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.sm,
            runSpacing: 6,
            children: [
              Text(
                'Balance\nHistory',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  height: 1.2,
                  color: financeColors.onSurface,
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final range in BalanceHistoryRange.values) ...[
                    GestureDetector(
                      key: Key('balance_history_range_${range.name}'),
                      onTap: () => onRangeChanged(range),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: selectedRange == range
                              ? financeColors.surfaceContainerHigh
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          range.label,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: selectedRange == range
                                ? FontWeight.w800
                                : FontWeight.w500,
                            color: selectedRange == range
                                ? financeColors.onSurface
                                : financeColors.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 150,
            child: LineChart(
              LineChartData(
                minY: effectiveMinY,
                maxY: effectiveMaxY,
                borderData: FlBorderData(show: false),
                titlesData: const FlTitlesData(show: false),
                lineTouchData: const LineTouchData(enabled: false),
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  getDrawingHorizontalLine: (_) => FlLine(
                    color: financeColors.outlineVariant.withValues(alpha: 0.6),
                    strokeWidth: 1,
                  ),
                ),
                lineBarsData: [
                  LineChartBarData(
                    isCurved: true,
                    curveSmoothness: 0.35,
                    color: financeColors.onSurface,
                    barWidth: 2.5,
                    dotData: const FlDotData(show: false),
                    belowBarData: BarAreaData(
                      show: true,
                      color:
                          financeColors.surfaceContainerLow.withValues(alpha: 0.7),
                    ),
                    spots: [
                      for (var i = 0; i < points.length; i++)
                        FlSpot(i.toDouble(), points[i]),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Card 5: `Recent Activity` Feed for the selected account with `View All →` link.
class AccountRecentActivityCard extends StatelessWidget {
  const AccountRecentActivityCard({
    required this.accountId,
    required this.transactions,
    required this.categoriesById,
    this.onViewAllTap,
    this.onTransactionTap,
    super.key,
  });

  final String accountId;
  final List<TransactionEntity> transactions;
  final Map<String, Category> categoriesById;
  final VoidCallback? onViewAllTap;
  final ValueChanged<TransactionEntity>? onTransactionTap;

  @override
  Widget build(BuildContext context) {
    final financeColors = Theme.of(context).extension<FinanceColors>()!;
    final visible = transactions.take(5).toList();

    return SurfaceCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.sm,
            children: [
              Text(
                'Recent Activity',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: financeColors.onSurface,
                ),
              ),
              InkWell(
                key: const Key('account_detail_view_all_activity_button'),
                borderRadius: BorderRadius.circular(6),
                onTap: onViewAllTap,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 2,
                  ),
                  child: Text(
                    'View All →',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: financeColors.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (visible.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
              child: Text(
                'No recent activity for this account.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  color: financeColors.onSurfaceVariant,
                ),
              ),
            )
          else
            for (var i = 0; i < visible.length; i++) ...[
              if (i > 0) const Divider(height: 22),
              _AccountActivityRow(
                tx: visible[i],
                accountId: accountId,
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
    );
  }
}

class _AccountActivityRow extends StatelessWidget {
  const _AccountActivityRow({
    required this.tx,
    required this.accountId,
    this.category,
    this.onTap,
  });

  final TransactionEntity tx;
  final String accountId;
  final Category? category;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final financeColors = Theme.of(context).extension<FinanceColors>()!;
    final currencyCode = context.watchPrimaryCurrencyCode();
    final deltaMinor =
        AccountDetailCalculator.signedDeltaMinorForAccount(tx, accountId);
    final isInflow = deltaMinor > 0;
    final prefix = isInflow ? '+' : '-';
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
              shape: BoxShape.circle,
            ),
            child: Icon(
              tx.type.isTransfer
                  ? Icons.account_balance_outlined
                  : FinanceIconRegistry.fromKey(
                      category?.iconKey ?? 'home',
                    ),
              size: 18,
              color: financeColors.onSurface,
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
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: financeColors.onSurface,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  dateLabel,
                  style: TextStyle(
                    fontSize: 11,
                    color: financeColors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              '$prefix${tx.amount.format(currencyCode: currencyCode)}',
              overflow: TextOverflow.ellipsis,
              style: AppTheme.dataMonoStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: financeColors.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
