import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:ispend/core/domain/currency_option.dart';
import 'package:ispend/core/domain/money.dart';
import 'package:ispend/core/responsive/adaptive_layout.dart';
import 'package:ispend/core/theme/app_theme.dart';
import 'package:ispend/core/widgets/adaptive_scaffold_shell.dart';
import 'package:ispend/core/widgets/horizontal_week_calendar_strip.dart';
import 'package:ispend/core/widgets/plain_top_bar.dart';
import 'package:ispend/core/widgets/surface_card.dart';
import 'package:ispend/features/analytics/presentation/widgets/trends_top_cards.dart';
import 'package:ispend/features/budgets/domain/entities/budget_entity.dart';
import 'package:ispend/features/budgets/presentation/cubit/budget_cubit.dart';
import 'package:ispend/features/budgets/presentation/cubit/budget_state.dart';
import 'package:ispend/features/budgets/presentation/widgets/category_budget_highlight_card.dart';
import 'package:ispend/features/categories/domain/entities/category.dart';
import 'package:ispend/features/categories/presentation/cubit/category_cubit.dart';
import 'package:ispend/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:ispend/features/transactions/presentation/bloc/transaction_bloc.dart';

class BudgetsPage extends StatefulWidget {
  const BudgetsPage({super.key});

  @override
  State<BudgetsPage> createState() => _BudgetsPageState();
}

class _BudgetsPageState extends State<BudgetsPage> {
  int _previousMonthBudgetCount = 0;
  int? _peekYear;
  int? _peekMonth;

  void _openBudgetDialog({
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

  Future<void> _confirmDeleteBudget(String id) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete budget?'),
        content: const Text(
          'This removes the spending limit for this category. '
          'Past transactions are not affected.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            key: const Key('confirm_delete_budget_button'),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await context.read<BudgetCubit>().deleteBudget(id);
    }
  }

  Future<void> _refreshPreviousMonthCount(BudgetState budgetState) async {
    if (_peekYear == budgetState.year && _peekMonth == budgetState.month) {
      return;
    }
    _peekYear = budgetState.year;
    _peekMonth = budgetState.month;
    final count = await context.read<BudgetCubit>().countBudgetsInPreviousMonth();
    if (!mounted) return;
    setState(() => _previousMonthBudgetCount = count);
  }

  Future<void> _copyToNextMonth() async {
    final cubit = context.read<BudgetCubit>();
    final count = await cubit.copyCurrentMonthToNext();
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    if (count == 0) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Nothing new to copy — next month already has these budgets.'),
        ),
      );
      return;
    }
    messenger.showSnackBar(
      SnackBar(content: Text('Copied $count budget${count == 1 ? '' : 's'} to next month')),
    );
  }

  Future<void> _copyFromPreviousMonth() async {
    final cubit = context.read<BudgetCubit>();
    final count = await cubit.copyPreviousMonthIntoCurrent();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          count == 0
              ? 'No budgets to copy from last month.'
              : 'Copied $count budget${count == 1 ? '' : 's'} from last month',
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
        title: 'Budgets',
        actions: [
          PopupMenuButton<String>(
            key: const Key('budgets_overflow_menu'),
            tooltip: 'Budget actions',
            onSelected: (value) {
              if (value == 'copy_next') _copyToNextMonth();
              if (value == 'copy_prev') _copyFromPreviousMonth();
            },
            itemBuilder: (context) => const [
              PopupMenuItem(
                key: Key('budgets_copy_to_next_menu_item'),
                value: 'copy_next',
                child: Text('Copy to next month'),
              ),
              PopupMenuItem(
                key: Key('budgets_copy_from_prev_menu_item'),
                value: 'copy_prev',
                child: Text('Copy from previous month'),
              ),
            ],
          ),
          IconButton(
            key: const Key('set_budget_button'),
            tooltip: 'Set Budget',
            onPressed: () => _openBudgetDialog(
              expenseCategories: expenseCategories,
            ),
            icon: const Icon(Icons.add_circle_outline_rounded),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        child: BlocConsumer<BudgetCubit, BudgetState>(
          listenWhen: (prev, next) =>
              prev.year != next.year ||
              prev.month != next.month ||
              prev.status != next.status,
          listener: (context, budgetState) {
            _refreshPreviousMonthCount(budgetState);
          },
          builder: (context, budgetState) {
            final primaryCurrency = context
                    .watch<SettingsCubit?>()
                    ?.state
                    .settings
                    .primaryCurrencyCode;
            final progressList = budgetState.computeProgress(
              txState.allTransactions,
              primaryCurrencyCode: primaryCurrency,
            );
            final categoriesById = {
              for (final c in categoryState.categories) c.id: c,
            };

            return AdaptiveSplitView(
              primaryPane: _BudgetsMasterPane(
                budgetState: budgetState,
                progressList: progressList,
                categoriesById: categoriesById,
                totalSpent: budgetState.computeTotalBudgetedSpent(
                  txState.allTransactions,
                  primaryCurrencyCode: primaryCurrency,
                ),
                expenseCategories: expenseCategories,
                previousMonthBudgetCount: _previousMonthBudgetCount,
                onEditBudget: (b) => _openBudgetDialog(
                  expenseCategories: expenseCategories,
                  existingBudget: b,
                ),
                onDeleteBudget: _confirmDeleteBudget,
                onCreateBudget: () => _openBudgetDialog(
                  expenseCategories: expenseCategories,
                ),
                onCopyFromPreviousMonth: _copyFromPreviousMonth,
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
    required this.expenseCategories,
    required this.previousMonthBudgetCount,
    required this.onEditBudget,
    required this.onDeleteBudget,
    required this.onCreateBudget,
    required this.onCopyFromPreviousMonth,
  });

  final BudgetState budgetState;
  final List<BudgetProgress> progressList;
  final Map<String, Category> categoriesById;
  final Money totalSpent;
  final List<Category> expenseCategories;
  final int previousMonthBudgetCount;
  final ValueChanged<BudgetEntity> onEditBudget;
  final ValueChanged<String> onDeleteBudget;
  final VoidCallback onCreateBudget;
  final VoidCallback onCopyFromPreviousMonth;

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
    final selectedMonthDate =
        DateTime.utc(budgetState.year, budgetState.month, 24);
    final monthLabel = DateFormat('MMMM yyyy').format(selectedMonthDate);
    final totalLimit =
        budgetState.totalMonthlyBudgetLimit(primaryCurrencyCode: currencyCode);
    final overallRatio = totalLimit.minorUnits > 0
        ? (totalSpent.minorUnits / totalLimit.minorUnits).clamp(0.0, 1.0)
        : 0.0;

    return ListView(
      padding: const EdgeInsets.only(
        bottom: AdaptiveScaffoldShell.contentBottomInset,
      ),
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
        const SizedBox(height: AppSpacing.md),
        MonthSpendStatusCard(
          totalSpent: totalSpent.format(currencyCode: currencyCode),
          utilizationRatio: overallRatio,
          monthLabel: monthLabel,
        ),
        const SizedBox(height: AppSpacing.md),
        if (progressList.isEmpty)
          SurfaceCard(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.pie_chart_outline_rounded,
                  size: 40,
                  color: financeColors.onSurface,
                ),
                const SizedBox(height: 12),
                Text(
                  'No budgets yet',
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Set a spending limit for $monthLabel to track progress.',
                  style: textTheme.bodyMedium?.copyWith(
                    color: financeColors.onSurfaceVariant,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                FilledButton.tonalIcon(
                  key: const Key('budgets_empty_set_budget_button'),
                  onPressed:
                      expenseCategories.isEmpty ? null : onCreateBudget,
                  icon: const Icon(Icons.add),
                  label: const Text('Set a budget'),
                ),
                if (previousMonthBudgetCount > 0) ...[
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    key: const Key('budgets_copy_from_previous_button'),
                    onPressed: onCopyFromPreviousMonth,
                    icon: const Icon(Icons.copy_all_outlined),
                    label: Text(
                      'Copy $previousMonthBudgetCount from last month',
                    ),
                  ),
                ],
              ],
            ),
          )
        else
          for (final item in progressList) ...[
            CategoryBudgetHighlightCard(
              progress: item,
              category: categoriesById[item.budget.categoryId],
              onTap: () => onEditBudget(item.budget),
              onDelete: () => onDeleteBudget(item.budget.id),
            ),
            const SizedBox(height: 12),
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
      financeColors.brandCoral,
      financeColors.heroCardDark,
      financeColors.brandPurple,
      financeColors.income,
    ];

    var totalSpentSum = 0.0;
    for (final p in progressList) {
      totalSpentSum +=
          p.spentAmount.majorAmount > 0 ? p.spentAmount.majorAmount : p.budget.limitAmount.majorAmount;
    }

    return SurfaceCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Budget Allocation vs. Spending',
            style: textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
              color: financeColors.onSurface,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Coral · charcoal · purple spend mix',
            style: TextStyle(
              fontSize: 12,
              color: financeColors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: progressList.isEmpty
                ? Center(
                    child: Text(
                      'Add a category budget to view allocation chart.',
                      style: textTheme.bodyMedium?.copyWith(
                        color: financeColors.onSurfaceVariant,
                      ),
                    ),
                  )
                : PieChart(
                    PieChartData(
                      sectionsSpace: 2,
                      centerSpaceRadius: 36,
                      startDegreeOffset: -90,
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
      radius: 48,
      titleStyle: const TextStyle(
        color: Colors.white,
        fontSize: 12,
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
          style: FilledButton.styleFrom(
            backgroundColor: Theme.of(context)
                .extension<FinanceColors>()!
                .brandCoral,
            foregroundColor: Colors.white,
          ),
          onPressed: _submit,
          child: const Text('Save Budget'),
        ),
      ],
    );
  }
}
