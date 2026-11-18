import 'package:flutter/material.dart';
import 'package:ispend/core/theme/app_theme.dart';
import 'package:ispend/core/widgets/finance_icon_registry.dart';
import 'package:ispend/features/budgets/domain/entities/budget_entity.dart';
import 'package:ispend/features/categories/domain/entities/category.dart';
import 'package:ispend/features/settings/presentation/settings_currency.dart';

/// Reference-style category budget card: icon, spend/limit, thick purple track + %.
class CategoryBudgetHighlightCard extends StatelessWidget {
  const CategoryBudgetHighlightCard({
    required this.progress,
    this.category,
    this.statusLabel,
    this.onTap,
    this.onDelete,
    super.key,
  });

  final BudgetProgress progress;
  final Category? category;
  final String? statusLabel;
  final VoidCallback? onTap;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final financeColors = Theme.of(context).extension<FinanceColors>()!;
    final currencyCode = context.watchPrimaryCurrencyCode();
    final ratio = progress.utilizationRatio.clamp(0.0, 1.0);
    final percentLabel =
        '${(progress.utilizationRatio * 100).clamp(0, 999).toStringAsFixed(2)}%';
    final barColor = progress.alertLevel.isExceeded
        ? financeColors.expense
        : progress.alertLevel.isWarning
            ? financeColors.warning
            : financeColors.brandPurple;
    final resolvedStatus = statusLabel ??
        switch (progress.alertLevel) {
          BudgetAlertLevel.safe => 'Safe',
          BudgetAlertLevel.warning => 'Warning (80%+)',
          BudgetAlertLevel.exceeded => 'Exceeded',
        };

    return Material(
      key: const Key('category_budget_highlight_card'),
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        child: Ink(
          decoration: BoxDecoration(
            color: financeColors.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            boxShadow: AppShadows.cardSoft,
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: financeColors.brandCoral.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        FinanceIconRegistry.fromKey(
                          category?.iconKey ?? 'category',
                        ),
                        size: 22,
                        color: financeColors.brandCoral,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            category?.name ?? 'Category',
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: financeColors.onSurface,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            resolvedStatus,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: financeColors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (onDelete != null)
                      IconButton(
                        key: const Key('category_budget_delete_button'),
                        tooltip: 'Delete budget',
                        icon: Icon(
                          Icons.delete_outline,
                          size: 18,
                          color: financeColors.onSurfaceVariant,
                        ),
                        onPressed: onDelete,
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Total Spend',
                            style: TextStyle(
                              fontSize: 12,
                              color: financeColors.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            progress.spentAmount.format(
                              currencyCode: currencyCode,
                            ),
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: financeColors.income,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Total Budget',
                            style: TextStyle(
                              fontSize: 12,
                              color: financeColors.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            progress.budget.limitAmount.format(
                              currencyCode: currencyCode,
                            ),
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: financeColors.onSurface,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      percentLabel,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: financeColors.onSurface,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
                  child: SizedBox(
                    height: 12,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        ColoredBox(color: financeColors.surfaceContainer),
                        FractionallySizedBox(
                          alignment: Alignment.centerLeft,
                          widthFactor: ratio <= 0 ? 0.02 : ratio,
                          child: ColoredBox(color: barColor),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
