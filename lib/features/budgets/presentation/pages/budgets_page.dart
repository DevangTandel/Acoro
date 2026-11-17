import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:ispend/core/domain/currency_option.dart';
import 'package:ispend/core/domain/money.dart';
import 'package:ispend/core/responsive/adaptive_layout.dart';
import 'package:ispend/core/theme/app_theme.dart';
import 'package:ispend/core/widgets/finance_icon_registry.dart';
import 'package:ispend/core/widgets/horizontal_week_calendar_strip.dart';
import 'package:ispend/core/widgets/plain_top_bar.dart';
import 'package:ispend/features/budgets/domain/entities/budget_entity.dart';
import 'package:ispend/features/budgets/presentation/cubit/budget_cubit.dart';
import 'package:ispend/features/budgets/presentation/cubit/budget_state.dart';
import 'package:ispend/features/categories/domain/entities/category.dart';
import 'package:ispend/features/categories/presentation/cubit/category_cubit.dart';
import 'package:ispend/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:ispend/features/transactions/presentation/bloc/transaction_bloc.dart';

class BudgetsPage extends StatelessWidget {
  const BudgetsPage({super.key});

  void _openBudgetDialog(
    BuildContext context, {
    required List<Category> expenseCategories,
    BudgetEntity? existingBudget,
  }) {
    if (expenseCategories.isEmpty) return;

    showDialog<void>(
      context: context,
      builder: (_) => BlocProvider.value(
        value: context.read<BudgetCubit>(),
        child: _BudgetFormDialog(
          expenseCategories: expenseCategories,
          existingBudget: existingBudget,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final categoryState = context.watch<CategoryCubit>().state;
    final txState = context.watch<TransactionBloc>().state;
    final expenseCategories = categoryState.expenseCategories;

    return Scaffold(
      appBar: PlainTopBar(
        title: 'Monthly Budgets',
        actions: [
          IconButton(
            key: const Key('set_budget_button'),
            tooltip: 'Set Budget',
            onPressed: () => _openBudgetDialog(
              context,
              expenseCategories: expenseCategories,
            ),
            icon: const Icon(Icons.add_circle_outline_rounded),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        child: BlocBuilder<BudgetCubit, BudgetState>(
          builder: (context, budgetState) {
            final progressList =
                budgetState.computeProgress(txState.allTransactions);
            final categoriesById = {
              for (final c in categoryState.categories) c.id: c,
            };

            return AdaptiveSplitView(
              primaryPane: _BudgetsMasterPane(
                budgetState: budgetState,
                progressList: progressList,
                categoriesById: categoriesById,
                totalSpent: budgetState
                    .computeTotalBudgetedSpent(txState.allTransactions),
                onEditBudget: (b) => _openBudgetDialog(
                  context,
                  expenseCategories: expenseCategories,
                  existingBudget: b,
                ),
                onDeleteBudget: (id) =>
                    context.read<BudgetCubit>().deleteBudget(id),
              ),
              secondaryPane: _BudgetsChartAnalyticsPane(
                progressList: progressList,
                categoriesById: categoriesById,
              ),
            );
          },
        ),
      ),
    );
  }
}

class _BudgetsMasterPane extends StatelessWidget {
  const _BudgetsMasterPane({
    required this.budgetState,
    required this.progressList,
    required this.categoriesById,
    required this.totalSpent,
    required this.onEditBudget,
    required this.onDeleteBudget,
  });

  final BudgetState budgetState;
  final List<BudgetProgress> progressList;
  final Map<String, Category> categoriesById;
  final Money totalSpent;
  final ValueChanged<BudgetEntity> onEditBudget;
  final ValueChanged<String> onDeleteBudget;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final financeColors = Theme.of(context).extension<FinanceColors>()!;
    final currencyCode = context
            .watch<SettingsCubit?>()
            ?.state
            .settings
            .primaryCurrencyCode ??
        CurrencyOption.fallbackCode;
    final selectedMonthDate = DateTime.utc(budgetState.year, budgetState.month, 24);
    final monthLabel = DateFormat('MMMM, yyyy').format(selectedMonthDate);
    final totalLimit = budgetState.totalMonthlyBudgetLimit;
    final overallRatio = totalLimit.minorUnits > 0
        ? (totalSpent.minorUnits / totalLimit.minorUnits).clamp(0.0, 1.0)
        : 0.0;
    final usedPercentStr = '${(overallRatio * 100).toStringAsFixed(2)}%';
    final remainingPercentStr =
        '${((1.0 - overallRatio) * 100).toStringAsFixed(2)}%';

    return ListView(
      children: [
        HorizontalWeekCalendarStrip(
          selectedDate: selectedMonthDate,
          onPreviousMonth: () {
            final prev = DateTime.utc(budgetState.year, budgetState.month - 1);
            context
                .read<BudgetCubit>()
                .changeMonth(year: prev.year, month: prev.month);
          },
          onNextMonth: () {
            final next = DateTime.utc(budgetState.year, budgetState.month + 1);
            context
                .read<BudgetCubit>()
                .changeMonth(year: next.year, month: next.month);
          },
        ),
        const SizedBox(height: 16),
        // Screen 3 Banner: "You have Spend $X this month." + thick purple/white pill bar
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: financeColors.softSurface,
            borderRadius: BorderRadius.circular(22),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: RichText(
                      text: TextSpan(
                        style: const TextStyle(
                          color: Color(0xFF18181B),
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          height: 1.35,
                        ),
                        children: [
                          const TextSpan(text: 'You have Spend '),
                          TextSpan(
                            text: totalSpent.format(currencyCode: currencyCode),
                            style: TextStyle(color: financeColors.brandCoral),
                          ),
                          const TextSpan(text: '\nthis month.'),
                        ],
                      ),
                    ),
                  ),
                  Text(
                    monthLabel,
                    style: TextStyle(
                      fontSize: 12,
                      color: financeColors.mutedText,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                height: 36,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Expanded(
                      flex: ((overallRatio * 100).round()).clamp(18, 82),
                      child: Container(
                        alignment: Alignment.centerLeft,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(
                          color: financeColors.brandPurple,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          usedPercentStr,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      flex: (((1.0 - overallRatio) * 100).round()).clamp(18, 82),
                      child: Container(
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Text(
                          remainingPercentStr,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFF18181B),
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (progressList.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'No category budgets set for $monthLabel.\nTap + to add spending limits.',
                style: textTheme.bodyMedium?.copyWith(
                  color: financeColors.mutedText,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          )
        else
          for (final item in progressList) ...[
            Builder(
              builder: (context) {
                final category = categoriesById[item.budget.categoryId];
                final statusLabel = switch (item.alertLevel) {
                  BudgetAlertLevel.safe => 'Safe',
                  BudgetAlertLevel.warning => 'Warning (80%+)',
                  BudgetAlertLevel.exceeded => 'Exceeded',
                };
                final barColor = switch (item.alertLevel) {
                  BudgetAlertLevel.safe => financeColors.brandPurple,
                  BudgetAlertLevel.warning => financeColors.warning,
                  BudgetAlertLevel.exceeded => financeColors.brandCoral,
                };

                // Screen 2 bottom card style: Category header, Total Spend / Total Budget, % + thick bar
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Card(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: () => onEditBudget(item.budget),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Icon(
                                    FinanceIconRegistry.fromKey(
                                      category?.iconKey ?? 'category',
                                    ),
                                    size: 20,
                                    color: financeColors.brandCoral,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        category?.name ?? 'Category',
                                        style: textTheme.titleSmall?.copyWith(
                                          fontWeight: FontWeight.w700,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      Text(
                                        statusLabel,
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: financeColors.mutedText,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(
                                    Icons.delete_outline,
                                    size: 18,
                                  ),
                                  onPressed: () =>
                                      onDeleteBudget(item.budget.id),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            Wrap(
                              alignment: WrapAlignment.spaceBetween,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: 12,
                              runSpacing: 8,
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Total Spend',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: financeColors.mutedText,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      item.spentAmount.format(
                                        currencyCode: currencyCode,
                                      ),
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w800,
                                        color: financeColors.income,
                                      ),
                                    ),
                                  ],
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Total Budget',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: financeColors.mutedText,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      item.budget.limitAmount.format(
                                        currencyCode: currencyCode,
                                      ),
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ],
                                ),
                                Text(
                                  '${(item.utilizationRatio * 100).toStringAsFixed(2)}%',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800,
                                    color: financeColors.income,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: LinearProgressIndicator(
                                value: item.utilizationRatio.clamp(0.0, 1.0),
                                minHeight: 10,
                                backgroundColor: Colors.white,
                                color: barColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
      ],
    );
  }
}

class _BudgetsChartAnalyticsPane extends StatelessWidget {
  const _BudgetsChartAnalyticsPane({
    required this.progressList,
    required this.categoriesById,
  });

  final List<BudgetProgress> progressList;
  final Map<String, Category> categoriesById;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final financeColors = Theme.of(context).extension<FinanceColors>()!;

    final slicePalette = [
      financeColors.heroCardDark,
      financeColors.brandCoral,
      financeColors.brandPurple,
      financeColors.income,
    ];

    var totalSpentSum = 0.0;
    for (final p in progressList) {
      totalSpentSum +=
          p.spentAmount.majorAmount > 0 ? p.spentAmount.majorAmount : p.budget.limitAmount.majorAmount;
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 4,
              children: [
                Text(
                  'Budget Allocation vs. Spending',
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  'View All',
                  style: TextStyle(
                    color: financeColors.mutedText,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Expanded(
              child: progressList.isEmpty
                  ? Center(
                      child: Text(
                        'Add a category budget to view allocation chart.',
                        style: textTheme.bodyMedium?.copyWith(
                          color: financeColors.mutedText,
                        ),
                      ),
                    )
                  : PieChart(
                      PieChartData(
                        sectionsSpace: 0,
                        centerSpaceRadius: 0,
                        sections: [
                          for (var i = 0; i < progressList.length; i++)
                            _buildPieSection(
                              item: progressList[i],
                              index: i,
                              totalSpentSum: totalSpentSum,
                              color: slicePalette[i % slicePalette.length],
                            ),
                        ],
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  PieChartSectionData _buildPieSection({
    required BudgetProgress item,
    required int index,
    required double totalSpentSum,
    required Color color,
  }) {
    final value = item.spentAmount.majorAmount > 0
        ? item.spentAmount.majorAmount
        : item.budget.limitAmount.majorAmount;
    final pct =
        totalSpentSum > 0 ? (value / totalSpentSum * 100).round() : 100;
    return PieChartSectionData(
      value: value,
      title: '$pct%',
      radius: 86 + (index.isEven ? 10.0 : 0.0),
      titleStyle: const TextStyle(
        color: Colors.white,
        fontSize: 14,
        fontWeight: FontWeight.w800,
      ),
      color: color,
    );
  }
}

class _BudgetFormDialog extends StatefulWidget {
  const _BudgetFormDialog({
    required this.expenseCategories,
    this.existingBudget,
  });

  final List<Category> expenseCategories;
  final BudgetEntity? existingBudget;

  @override
  State<_BudgetFormDialog> createState() => _BudgetFormDialogState();
}

class _BudgetFormDialogState extends State<_BudgetFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late String _selectedCategoryId;
  late final TextEditingController _limitController;

  @override
  void initState() {
    super.initState();
    _selectedCategoryId =
        widget.existingBudget?.categoryId ?? widget.expenseCategories.first.id;
    _limitController = TextEditingController(
      text: widget.existingBudget != null
          ? widget.existingBudget!.limitAmount.majorAmount.toStringAsFixed(2)
          : '',
    );
  }

  @override
  void dispose() {
    _limitController.dispose();
    super.dispose();
  }

  String get _currencyCode {
    return widget.existingBudget?.limitAmount.currencyCode ??
        context.read<SettingsCubit?>()?.state.settings.primaryCurrencyCode ??
        CurrencyOption.fallbackCode;
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final limit = Money.fromDecimalString(
      _limitController.text,
      currencyCode: _currencyCode,
    );
    final success = await context.read<BudgetCubit>().upsertBudget(
          categoryId: _selectedCategoryId,
          limitAmount: limit,
        );
    if (success && mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final currencyCode = _currencyCode;
    final currencySymbol = CurrencyOption.symbolFor(currencyCode);

    return AlertDialog(
      title: Text(
        widget.existingBudget != null
            ? 'Edit Category Budget'
            : 'Set Category Budget',
      ),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                key: const Key('budget_category_dropdown'),
                initialValue: _selectedCategoryId,
                decoration: const InputDecoration(
                  labelText: 'Expense Category',
                  border: OutlineInputBorder(),
                ),
                items: [
                  for (final cat in widget.expenseCategories)
                    DropdownMenuItem(
                      value: cat.id,
                      child: Text(cat.name),
                    ),
                ],
                onChanged: (val) {
                  if (val != null) {
                    setState(() => _selectedCategoryId = val);
                  }
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                key: const Key('budget_limit_field'),
                controller: _limitController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: 'Monthly Spending Limit',
                  prefixText: '$currencySymbol ',
                  border: const OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Enter a limit amount';
                  }
                  try {
                    final parsed = Money.fromDecimalString(
                      value,
                      currencyCode: currencyCode,
                    );
                    if (!parsed.isPositive) return 'Limit must be > 0';
                    return null;
                  } catch (_) {
                    return 'Invalid decimal amount';
                  }
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: const Key('save_budget_button'),
          onPressed: _submit,
          child: const Text('Save Budget'),
        ),
      ],
    );
  }
}
