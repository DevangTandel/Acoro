import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:ispend/core/domain/currency_option.dart';
import 'package:ispend/core/theme/app_theme.dart';
import 'package:ispend/core/widgets/finance_icon_registry.dart';
import 'package:ispend/core/widgets/section_header.dart';
import 'package:ispend/core/widgets/surface_card.dart';
import 'package:ispend/features/analytics/domain/services/dashboard_metrics_calculator.dart';
import 'package:ispend/features/budgets/domain/entities/budget_entity.dart';
import 'package:ispend/features/categories/domain/entities/category.dart';
import 'package:ispend/features/settings/presentation/cubit/settings_cubit.dart';

/// Reusable bill/reminder card row used inside [PlanningAndBillsSection].
class BillReminderTile extends StatelessWidget {
  const BillReminderTile({
    required this.item,
    this.primaryCurrencyCode,
    this.onTap,
    this.actionLabel,
    this.onActionTap,
    super.key,
  });

  final PlannedBillItem item;
  final String? primaryCurrencyCode;
  final VoidCallback? onTap;

  /// Optional secondary action under the due label (e.g. "Log payment").
  final String? actionLabel;
  final VoidCallback? onActionTap;

  @override
  Widget build(BuildContext context) {
    final financeColors = Theme.of(context).extension<FinanceColors>()!;
    final currencyCode = primaryCurrencyCode ?? CurrencyOption.fallbackCode;
    final accentColor = item.isUrgent
        ? financeColors.expense
        : financeColors.onSurfaceVariant;

    return SurfaceCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: 12,
      ),
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: item.isUrgent
                  ? financeColors.expenseContainer
                  : financeColors.surfaceContainerLow,
              shape: BoxShape.circle,
            ),
            child: Icon(
              FinanceIconRegistry.fromKey(item.iconKey),
              size: 18,
              color: accentColor,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: financeColors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  item.amount.format(currencyCode: currencyCode),
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.dataMonoStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: financeColors.onSurface,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                item.dueLabel,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: accentColor,
                ),
              ),
              if (actionLabel != null && onActionTap != null) ...[
                const SizedBox(height: 4),
                InkWell(
                  key: Key('bill_action_${item.accountId ?? item.title}'),
                  borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                  onTap: onActionTap,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xs,
                      vertical: 2,
                    ),
                    child: Text(
                      actionLabel!,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: financeColors.income,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

/// Home "Upcoming" section: recurring bills due soon, then credit/loan balances.
///
/// Recurring rows have a real due date; credit/loan rows only show a balance
/// owed (no due date is stored), so they live in their own block.
class PlanningAndBillsSection extends StatelessWidget {
  const PlanningAndBillsSection({
    required this.plannedBills,
    this.primaryCurrencyCode,
    this.nextRecurringBill,
    this.otherCurrencyBillCount = 0,
    this.onBillTap,
    this.onBillAction,
    this.onViewAllTap,
    this.onSetUpRepeatTap,
    super.key,
  });

  final String? primaryCurrencyCode;

  /// Max rows shown per block before collapsing into a "+N more" link.
  static const int maxDueSoonRows = 5;
  static const int maxLiabilityRows = 3;

  /// Label of the secondary action on credit/loan rows.
  static const String liabilityActionLabel = 'Log payment';

  final List<PlannedBillItem> plannedBills;

  /// Soonest recurring bill beyond the 7-day window (for the empty state).
  final PlannedBillItem? nextRecurringBill;

  /// Recurring bills in the window skipped because of a different currency.
  final int otherCurrencyBillCount;

  /// Row tapped (recurring → edit template, liability → account detail).
  final ValueChanged<PlannedBillItem>? onBillTap;

  /// Secondary action on a liability row ("Log payment").
  final ValueChanged<PlannedBillItem>? onBillAction;

  /// "View all" / "+N more" — opens the full list.
  final VoidCallback? onViewAllTap;
  final VoidCallback? onSetUpRepeatTap;

  @override
  Widget build(BuildContext context) {
    final financeColors = Theme.of(context).extension<FinanceColors>()!;
    final dueSoon = [
      for (final b in plannedBills)
        if (b.kind == PlannedBillKind.recurring) b,
    ];
    final liabilities = [
      for (final b in plannedBills)
        if (b.kind == PlannedBillKind.liability) b,
    ];

    return Column(
      key: const Key('dashboard_planning_bills'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          title: 'Upcoming',
          actionLabel: plannedBills.isNotEmpty && onViewAllTap != null
              ? 'View all'
              : null,
          onActionTap: onViewAllTap,
        ),
        const SizedBox(height: 10),
        if (dueSoon.isEmpty)
          _NoDueSoonCard(
            nextBill: nextRecurringBill,
            onNextBillTap: nextRecurringBill != null && onBillTap != null
                ? () => onBillTap!(nextRecurringBill!)
                : null,
            onSetUpRepeatTap: onSetUpRepeatTap,
          )
        else
          _BillBlock(
            blockKey: 'dashboard_due_soon',
            label: 'Due in the next 7 days',
            items: dueSoon,
            maxRows: maxDueSoonRows,
            moreNoun: 'due soon',
            primaryCurrencyCode: primaryCurrencyCode,
            onBillTap: onBillTap,
            onMoreTap: onViewAllTap,
          ),
        if (liabilities.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          _BillBlock(
            blockKey: 'dashboard_credit_loans',
            label: 'Credit & loans',
            items: liabilities,
            maxRows: maxLiabilityRows,
            moreNoun: 'balances',
            primaryCurrencyCode: primaryCurrencyCode,
            onBillTap: onBillTap,
            onBillAction: onBillAction,
            actionLabel: liabilityActionLabel,
            onMoreTap: onViewAllTap,
          ),
        ],
        if (otherCurrencyBillCount > 0) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            key: const Key('dashboard_other_currency_bills'),
            otherCurrencyBillCount == 1
                ? '1 more bill is in another currency and isn’t shown here.'
                : '$otherCurrencyBillCount more bills are in other '
                      'currencies and aren’t shown here.',
            style: TextStyle(
              fontSize: 12,
              color: financeColors.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );
  }
}

class _BillBlock extends StatelessWidget {
  const _BillBlock({
    required this.blockKey,
    required this.label,
    required this.items,
    required this.maxRows,
    required this.moreNoun,
    this.primaryCurrencyCode,
    this.onBillTap,
    this.onBillAction,
    this.actionLabel,
    this.onMoreTap,
  });

  final String blockKey;
  final String label;
  final List<PlannedBillItem> items;
  final int maxRows;
  final String moreNoun;
  final String? primaryCurrencyCode;
  final ValueChanged<PlannedBillItem>? onBillTap;
  final ValueChanged<PlannedBillItem>? onBillAction;
  final String? actionLabel;
  final VoidCallback? onMoreTap;

  @override
  Widget build(BuildContext context) {
    final financeColors = Theme.of(context).extension<FinanceColors>()!;
    final visible = items.take(maxRows).toList();
    final hidden = items.length - visible.length;

    return Column(
      key: Key(blockKey),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          label.toUpperCase(),
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.1,
            color: financeColors.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        for (final bill in visible) ...[
          BillReminderTile(
            item: bill,
            primaryCurrencyCode: primaryCurrencyCode,
            onTap: onBillTap == null ? null : () => onBillTap!(bill),
            actionLabel: actionLabel,
            onActionTap: onBillAction == null
                ? null
                : () => onBillAction!(bill),
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
        if (hidden > 0)
          Align(
            alignment: Alignment.centerRight,
            child: InkWell(
              borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
              onTap: onMoreTap,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.xs,
                  vertical: 4,
                ),
                child: Text(
                  '+$hidden more $moreNoun',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: financeColors.income,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _NoDueSoonCard extends StatelessWidget {
  const _NoDueSoonCard({
    this.nextBill,
    this.onNextBillTap,
    this.onSetUpRepeatTap,
  });

  /// When the user already has recurring bills, name the next one instead of
  /// asking them to set one up.
  final PlannedBillItem? nextBill;
  final VoidCallback? onNextBillTap;
  final VoidCallback? onSetUpRepeatTap;

  @override
  Widget build(BuildContext context) {
    final financeColors = Theme.of(context).extension<FinanceColors>()!;
    final next = nextBill;
    final hasNext = next != null;
    return SurfaceCard(
      key: const Key('dashboard_no_bills_due'),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: 12,
      ),
      onTap: hasNext ? onNextBillTap : onSetUpRepeatTap,
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: financeColors.surfaceContainerLow,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.event_available_outlined,
              size: 18,
              color: financeColors.onSurfaceVariant,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'No bills due in the next 7 days',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: financeColors.onSurface,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  hasNext
                      ? 'Next: ${next.title} · ${next.dueLabel.replaceFirst('Due ', '')}'
                      : 'Mark rent or subscriptions as Repeat to see them here.',
                  key: const Key('dashboard_no_bills_due_subtitle'),
                  style: TextStyle(
                    fontSize: 12,
                    color: financeColors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          if (!hasNext && onSetUpRepeatTap != null) ...[
            const SizedBox(width: AppSpacing.sm),
            Text(
              'Set up',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: financeColors.income,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// "Budget Progress" card with `Edit Budgets` link, per-category progress bars
/// (including `"Over budget by $X"` alert), `Largest Expense`, and 6-bar mini `Spending Trend`.
class BudgetProgressSummaryCard extends StatelessWidget {
  const BudgetProgressSummaryCard({
    required this.budgetProgressList,
    required this.categoriesById,
    required this.spendingTrendBars,
    this.largestExpenseTitle,
    this.largestExpenseFormatted,
    this.onEditBudgetsTap,
    super.key,
  });

  final List<BudgetProgress> budgetProgressList;
  final Map<String, Category> categoriesById;
  final List<double> spendingTrendBars;
  final String? largestExpenseTitle;
  final String? largestExpenseFormatted;
  final VoidCallback? onEditBudgetsTap;

  @override
  Widget build(BuildContext context) {
    final financeColors = Theme.of(context).extension<FinanceColors>()!;
    final visibleBudgets = budgetProgressList.take(3).toList();

    return SurfaceCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeader(
            title: 'Budget Progress',
            actionLabel: 'Edit Budgets',
            onActionTap: onEditBudgetsTap,
          ),
          const SizedBox(height: 14),
          if (visibleBudgets.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
              child: Text(
                'No monthly budgets set yet. Tap Edit Budgets to configure limits.',
                style: TextStyle(
                  fontSize: 12,
                  color: financeColors.onSurfaceVariant,
                ),
              ),
            )
          else
            for (final item in visibleBudgets) ...[
              _BudgetProgressRow(
                item: item,
                categoryName:
                    categoriesById[item.budget.categoryId]?.name ?? 'Category',
              ),
              const SizedBox(height: 12),
            ],
          const Divider(height: 20),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.end,
            spacing: AppSpacing.md,
            runSpacing: AppSpacing.sm,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Largest Expense',
                    style: TextStyle(
                      fontSize: 11,
                      color: financeColors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    largestExpenseTitle != null &&
                            largestExpenseFormatted != null
                        ? '$largestExpenseTitle ($largestExpenseFormatted)'
                        : 'None this month',
                    style: AppTheme.dataMonoStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: financeColors.onSurface,
                    ),
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Spending Trend',
                    style: TextStyle(
                      fontSize: 11,
                      color: financeColors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 6),
                  _MiniSpendingTrendSparkBars(bars: spendingTrendBars),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BudgetProgressRow extends StatelessWidget {
  const _BudgetProgressRow({required this.item, required this.categoryName});

  final BudgetProgress item;
  final String categoryName;

  @override
  Widget build(BuildContext context) {
    final financeColors = Theme.of(context).extension<FinanceColors>()!;
    final currencyCode =
        context.watch<SettingsCubit?>()?.state.settings.primaryCurrencyCode ??
        CurrencyOption.fallbackCode;
    final isOver = item.alertLevel.isExceeded;
    final barColor = isOver
        ? financeColors.expense
        : item.alertLevel.isWarning
        ? financeColors.warning
        : financeColors.income;

    final overageAmount = isOver
        ? (item.spentAmount - item.budget.limitAmount).format(
            currencyCode: currencyCode,
          )
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              flex: 2,
              child: Text(
                categoryName,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: financeColors.onSurface,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              flex: 3,
              child: Text(
                '${item.spentAmount.format(currencyCode: currencyCode)} / '
                '${item.budget.limitAmount.format(currencyCode: currencyCode)}',
                textAlign: TextAlign.end,
                overflow: TextOverflow.ellipsis,
                style: AppTheme.dataMonoStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: financeColors.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
          child: LinearProgressIndicator(
            value: item.utilizationRatio.clamp(0.0, 1.0),
            minHeight: 7,
            backgroundColor: financeColors.surfaceContainerLow,
            color: barColor,
          ),
        ),
        if (overageAmount != null) ...[
          const SizedBox(height: 4),
          Text(
            'Over budget by $overageAmount',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: financeColors.expense,
            ),
          ),
        ],
      ],
    );
  }
}

class _MiniSpendingTrendSparkBars extends StatelessWidget {
  const _MiniSpendingTrendSparkBars({required this.bars});

  final List<double> bars;

  @override
  Widget build(BuildContext context) {
    final financeColors = Theme.of(context).extension<FinanceColors>()!;

    return SizedBox(
      height: 24,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < bars.length; i++) ...[
            if (i > 0) const SizedBox(width: 4),
            Container(
              width: 10,
              height: (24 * bars[i].clamp(0.18, 1.0)),
              decoration: BoxDecoration(
                color: i == 4
                    ? financeColors.expense.withValues(alpha: 0.65)
                    : i == 2
                    ? financeColors.income
                    : financeColors.income.withValues(alpha: 0.35),
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// "Goals & Wealth" card with nested tonal `Investment Value` box (`+4.2%` pill)
/// and `Emergency Fund` progress bar (`80% Reached`).
class GoalsAndWealthCard extends StatelessWidget {
  const GoalsAndWealthCard({required this.metrics, super.key});

  final DashboardSummaryMetrics metrics;

  @override
  Widget build(BuildContext context) {
    final financeColors = Theme.of(context).extension<FinanceColors>()!;
    final currencyCode =
        context.watch<SettingsCubit?>()?.state.settings.primaryCurrencyCode ??
        CurrencyOption.fallbackCode;
    final ratio = metrics.emergencyFundRatio;
    final pctReached = (ratio * 100).round();

    return SurfaceCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionHeader(title: 'Goals & Wealth'),
          const SizedBox(height: 12),
          SurfaceCard(
            tier: SurfaceCardTier.tonalLow,
            padding: const EdgeInsets.all(14),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Investment Value',
                      style: TextStyle(
                        fontSize: 12,
                        color: financeColors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      metrics.investmentValue.format(
                        currencyCode: currencyCode,
                      ),
                      style: AppTheme.dataMonoStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: financeColors.onSurface,
                      ),
                    ),
                  ],
                ),
                if (metrics.investmentGrowthPercent != 0)
                  StatusPillBadge(
                    label:
                        '${metrics.investmentGrowthPercent > 0 ? '+' : ''}${metrics.investmentGrowthPercent.toStringAsFixed(1)}%',
                    color: metrics.investmentGrowthPercent >= 0
                        ? financeColors.income
                        : financeColors.expense,
                    icon: metrics.investmentGrowthPercent >= 0
                        ? Icons.trending_up_rounded
                        : Icons.trending_down_rounded,
                  ),
              ],
            ),
          ),
          if (metrics.emergencyFundTarget.isPositive) ...[
            const SizedBox(height: 14),
            Text(
              'Cash buffer (est.)',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: financeColors.onSurface,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              'Heuristic: liquid cash vs ~3× this month\'s expenses — not a goal you set.',
              style: TextStyle(
                fontSize: 11,
                height: 1.35,
                color: financeColors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 6),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: AppSpacing.sm,
              children: [
                Text(
                  'Progress',
                  style: TextStyle(
                    fontSize: 11,
                    color: financeColors.onSurfaceVariant,
                  ),
                ),
                Text(
                  '${metrics.emergencyFundSaved.format(currencyCode: currencyCode)} / '
                  '${metrics.emergencyFundTarget.format(currencyCode: currencyCode)}',
                  style: AppTheme.dataMonoStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: financeColors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
              child: LinearProgressIndicator(
                value: ratio,
                minHeight: 8,
                backgroundColor: financeColors.surfaceContainerLow,
                color: financeColors.primaryNavy,
              ),
            ),
            const SizedBox(height: 6),
            Align(
              alignment: Alignment.centerRight,
              child: Text(
                '$pctReached% of estimate',
                style: AppTheme.dataMonoStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: financeColors.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
