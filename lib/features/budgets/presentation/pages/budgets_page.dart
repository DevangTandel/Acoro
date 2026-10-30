import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:ispend/core/domain/money.dart';
import 'package:ispend/core/responsive/adaptive_layout.dart';
import 'package:ispend/core/theme/app_theme.dart';
import 'package:ispend/core/widgets/finance_icon_registry.dart';
import 'package:ispend/features/budgets/domain/entities/budget_entity.dart';
import 'package:ispend/features/budgets/presentation/cubit/budget_cubit.dart';
import 'package:ispend/features/budgets/presentation/cubit/budget_state.dart';
import 'package:ispend/features/categories/domain/entities/category.dart';
import 'package:ispend/features/categories/presentation/cubit/category_cubit.dart';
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
      appBar: AppBar(
        title: const Text('Monthly Budgets'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FilledButton.icon(
              key: const Key('set_budget_button'),
              onPressed: () => _openBudgetDialog(
                context,
                expenseCategories: expenseCategories,
              ),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Set Budget'),
            ),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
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
    final colorScheme = Theme.of(context).colorScheme;
    final financeColors = Theme.of(context).extension<FinanceColors>()!;
    final monthLabel = DateFormat.yMMMM().format(
      DateTime.utc(budgetState.year, budgetState.month),
    );
    final totalLimit = budgetState.totalMonthlyBudgetLimit;
    final overallRatio = totalLimit.minorUnits > 0
        ? (totalSpent.minorUnits / totalLimit.minorUnits).clamp(0.0, 1.0)
        : 0.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          color: colorScheme.primaryContainer.withValues(alpha: 0.45),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$monthLabel Overall Budget',
                  style: textTheme.labelLarge,
                ),
                const SizedBox(height: 6),
                Text(
                  '${totalSpent.format()} / ${totalLimit.format()}',
                  style: textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 10),
                LinearProgressIndicator(
                  value: overallRatio,
                  minHeight: 8,
                  borderRadius: BorderRadius.circular(4),
                  color: overallRatio >= 1.0
                      ? financeColors.expense
                      : overallRatio >= 0.8
                          ? financeColors.warning
                          : financeColors.income,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: progressList.isEmpty
              ? Card(
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        'No category budgets set for $monthLabel.\nTap "Set Budget" to add spending limits.',
                        style: textTheme.bodyMedium,
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                )
              : ListView.separated(
                  itemCount: progressList.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final item = progressList[index];
                    final category = categoriesById[item.budget.categoryId];
                    final barColor = switch (item.alertLevel) {
                      BudgetAlertLevel.safe => financeColors.income,
                      BudgetAlertLevel.warning => financeColors.warning,
                      BudgetAlertLevel.exceeded => financeColors.expense,
                    };
                    final statusLabel = switch (item.alertLevel) {
                      BudgetAlertLevel.safe => 'Safe',
                      BudgetAlertLevel.warning => 'Warning (80%+)',
                      BudgetAlertLevel.exceeded => 'Exceeded',
                    };

                    return Card(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () => onEditBudget(item.budget),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  CircleAvatar(
                                    radius: 16,
                                    backgroundColor: barColor.withValues(alpha: 0.15),
                                    child: Icon(
                                      FinanceIconRegistry.fromKey(
                                        category?.iconKey ?? 'category',
                                      ),
                                      size: 16,
                                      color: barColor,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      category?.name ?? 'Category',
                                      style: textTheme.titleSmall,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  Text(
                                    statusLabel,
                                    style: textTheme.labelSmall?.copyWith(
                                      color: barColor,
                                      fontWeight: FontWeight.bold,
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
                              const SizedBox(height: 8),
                              LinearProgressIndicator(
                                value: item.utilizationRatio.clamp(0.0, 1.0),
                                minHeight: 6,
                                borderRadius: BorderRadius.circular(4),
                                color: barColor,
                              ),
                              const SizedBox(height: 6),
                              Text(
                                '${item.spentAmount.format()} spent of ${item.budget.limitAmount.format()} '
                                '(${(item.utilizationRatio * 100).toStringAsFixed(0)}%)',
                                style: textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
        ),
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

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Budget Allocation vs. Spending',
              style: textTheme.titleMedium,
            ),
            const SizedBox(height: 16),
            Expanded(
              child: progressList.isEmpty
                  ? Center(
                      child: Text(
                        'Add a category budget to view allocation chart.',
                        style: textTheme.bodyMedium,
                      ),
                    )
                  : BarChart(
                      BarChartData(
                        alignment: BarChartAlignment.spaceAround,
                        gridData: const FlGridData(show: false),
                        borderData: FlBorderData(show: false),
                        titlesData: FlTitlesData(
                          topTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false),
                          ),
                          rightTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false),
                          ),
                          bottomTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              getTitlesWidget: (value, meta) {
                                final idx = value.toInt();
                                if (idx < 0 || idx >= progressList.length) {
                                  return const SizedBox.shrink();
                                }
                                final cat = categoriesById[
                                    progressList[idx].budget.categoryId];
                                final label = cat?.name ?? 'Cat';
                                return Padding(
                                  padding: const EdgeInsets.only(top: 6),
                                  child: Text(
                                    label.length > 8
                                        ? '${label.substring(0, 8)}…'
                                        : label,
                                    style: textTheme.labelSmall,
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                        barGroups: [
                          for (var i = 0; i < progressList.length; i++)
                            BarChartGroupData(
                              x: i,
                              barRods: [
                                BarChartRodData(
                                  toY: progressList[i]
                                      .budget
                                      .limitAmount
                                      .majorAmount,
                                  color: Theme.of(context)
                                      .colorScheme
                                      .outlineVariant,
                                  width: 12,
                                ),
                                BarChartRodData(
                                  toY: progressList[i].spentAmount.majorAmount,
                                  color: progressList[i].alertLevel.isExceeded
                                      ? financeColors.expense
                                      : progressList[i].alertLevel.isWarning
                                          ? financeColors.warning
                                          : financeColors.income,
                                  width: 12,
                                ),
                              ],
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

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final limit = Money.fromDecimalString(_limitController.text);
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
                decoration: const InputDecoration(
                  labelText: 'Monthly Spending Limit',
                  prefixText: r'$ ',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Enter a limit amount';
                  }
                  try {
                    final parsed = Money.fromDecimalString(value);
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
