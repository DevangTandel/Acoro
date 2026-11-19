import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:ispend/core/domain/currency_option.dart';
import 'package:ispend/core/domain/money.dart';
import 'package:ispend/core/responsive/adaptive_layout.dart';
import 'package:ispend/core/responsive/adaptive_window_info.dart';
import 'package:ispend/core/router/app_router.dart';
import 'package:ispend/core/theme/app_theme.dart';
import 'package:ispend/core/widgets/adaptive_scaffold_shell.dart';
import 'package:ispend/core/widgets/finance_icon_registry.dart';
import 'package:ispend/core/widgets/horizontal_week_calendar_strip.dart';
import 'package:ispend/core/widgets/plain_top_bar.dart';
import 'package:ispend/core/widgets/surface_card.dart';
import 'package:ispend/features/accounts/domain/entities/account.dart';
import 'package:ispend/features/accounts/presentation/bloc/account_bloc.dart';
import 'package:ispend/features/accounts/presentation/bloc/account_state.dart';
import 'package:ispend/features/budgets/domain/entities/budget_entity.dart';
import 'package:ispend/features/budgets/presentation/cubit/budget_cubit.dart';
import 'package:ispend/features/budgets/presentation/widgets/category_budget_highlight_card.dart';
import 'package:ispend/features/categories/domain/entities/category.dart';
import 'package:ispend/features/categories/presentation/cubit/category_cubit.dart';
import 'package:ispend/features/categories/presentation/cubit/category_state.dart';
import 'package:ispend/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:ispend/features/settings/presentation/settings_currency.dart';
import 'package:ispend/features/transactions/domain/entities/transaction_entity.dart';
import 'package:ispend/features/transactions/domain/entities/transaction_filter.dart';
import 'package:ispend/features/transactions/presentation/bloc/transaction_bloc.dart';
import 'package:ispend/features/transactions/presentation/bloc/transaction_event.dart';
import 'package:ispend/features/transactions/presentation/bloc/transaction_state.dart';
import 'package:ispend/features/transactions/presentation/widgets/transaction_form_dialog.dart';

enum _TxDateScope { day, month, last30 }

class TransactionsPage extends StatefulWidget {
  const TransactionsPage({super.key});

  @override
  State<TransactionsPage> createState() => _TransactionsPageState();
}

class _TransactionsPageState extends State<TransactionsPage> {
  late DateTime _selectedDate;
  _TxDateScope _dateScope = _TxDateScope.month;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedDate = DateTime(now.year, now.month, now.day);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _syncBudgetMonth();
      _pushFilter();
    });
  }

  void _syncBudgetMonth() {
    final cubit = context.read<BudgetCubit>();
    if (cubit.state.year != _selectedDate.year ||
        cubit.state.month != _selectedDate.month) {
      cubit.changeMonth(year: _selectedDate.year, month: _selectedDate.month);
    }
  }

  void _shiftMonth(int delta) {
    setState(() {
      final nextMonth = DateTime(
        _selectedDate.year,
        _selectedDate.month + delta,
        1,
      );
      final lastDay = DateTime(nextMonth.year, nextMonth.month + 1, 0).day;
      final day = _selectedDate.day.clamp(1, lastDay);
      _selectedDate = DateTime(nextMonth.year, nextMonth.month, day);
      _dateScope = _TxDateScope.month;
    });
    _syncBudgetMonth();
    _pushFilter(type: context.read<TransactionBloc>().state.filter.type);
  }

  void _selectDay(DateTime day) {
    setState(() {
      _selectedDate = DateTime(day.year, day.month, day.day);
      _dateScope = _TxDateScope.day;
    });
    _syncBudgetMonth();
    _pushFilter(type: context.read<TransactionBloc>().state.filter.type);
  }

  void _pushFilter({TransactionType? type}) {
    final bloc = context.read<TransactionBloc>();
    final current = bloc.state.filter;
    late final DateTime start;
    late final DateTime end;
    switch (_dateScope) {
      case _TxDateScope.last30:
        end = DateTime.now().toUtc();
        start = end.subtract(const Duration(days: 30));
      case _TxDateScope.day:
        final startLocal = DateTime(
          _selectedDate.year,
          _selectedDate.month,
          _selectedDate.day,
        );
        final endLocal = startLocal
            .add(const Duration(days: 1))
            .subtract(const Duration(milliseconds: 1));
        start = startLocal.toUtc();
        end = endLocal.toUtc();
      case _TxDateScope.month:
        final startLocal = DateTime(_selectedDate.year, _selectedDate.month);
        final endLocal = DateTime(
          _selectedDate.year,
          _selectedDate.month + 1,
        ).subtract(const Duration(milliseconds: 1));
        start = startLocal.toUtc();
        end = endLocal.toUtc();
    }

    bloc.add(
      TransactionEvent.filterChanged(
        TransactionFilter(
          searchQuery: current.searchQuery,
          type: type,
          accountId: current.accountId,
          categoryId: current.categoryId,
          startDate: start,
          endDate: end,
        ),
      ),
    );
  }

  void _setTypeFilter(TransactionType? type) {
    if (_dateScope == _TxDateScope.last30) {
      setState(() => _dateScope = _TxDateScope.month);
    }
    _pushFilter(type: type);
  }

  void _toggleLast30Days() {
    setState(() {
      _dateScope = _dateScope == _TxDateScope.last30
          ? _TxDateScope.month
          : _TxDateScope.last30;
    });
    _pushFilter(type: null);
  }

  void _openTransactionForm(
    BuildContext context, {
    required List<Account> accounts,
    required List<Category> categories,
    TransactionEntity? existing,
  }) {
    showTransactionForm(
      context,
      accounts: accounts,
      categories: categories,
      existingTransaction: existing,
      allTransactions: context.read<TransactionBloc>().state.allTransactions,
    );
  }

  @override
  Widget build(BuildContext context) {
    final windowInfo = AdaptiveWindowInfo.of(context);
    final accountState = context.watch<AccountBloc>().state;
    final categoryState = context.watch<CategoryCubit>().state;
    final budgetState = context.watch<BudgetCubit>().state;
    final financeColors = Theme.of(context).extension<FinanceColors>()!;
    final txState = context.watch<TransactionBloc>().state;
    final primaryCurrency = context
        .watch<SettingsCubit?>()
        ?.state
        .settings
        .primaryCurrencyCode;
    final budgetProgress = budgetState.computeProgress(
      txState.allTransactions,
      primaryCurrencyCode: primaryCurrency,
    );
    budgetProgress.sort(
      (a, b) => b.utilizationRatio.compareTo(a.utilizationRatio),
    );
    final highlightBudget = budgetProgress.isEmpty
        ? null
        : budgetProgress.first;

    return Scaffold(
      backgroundColor: financeColors.surface,
      appBar: PlainTopBar(
        title: 'Transactions',
        actions: [
          IconButton(
            key: const Key('tx_export_button'),
            tooltip: 'Export',
            style: IconButton.styleFrom(
              backgroundColor: financeColors.surfaceContainerLow,
              foregroundColor: financeColors.onSurface,
            ),
            onPressed: () => context.push(AppRoutes.settings),
            icon: const Icon(Icons.download_outlined, size: 20),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        child: AdaptiveSplitView(
          primaryPane: _TransactionsMasterPane(
            txState: txState,
            accountState: accountState,
            categoryState: categoryState,
            selectedDate: _selectedDate,
            dateScope: _dateScope,
            highlightBudget: highlightBudget,
            onPreviousMonth: () => _shiftMonth(-1),
            onNextMonth: () => _shiftMonth(1),
            onDateSelected: _selectDay,
            onTypeFilter: _setTypeFilter,
            onToggleLast30Days: _toggleLast30Days,
            onSelectTransaction: (tx) {
              context.read<TransactionBloc>().add(
                TransactionEvent.selected(tx.id),
              );
              if (!windowInfo.showTwoPanes) {
                _openTransactionForm(
                  context,
                  accounts: accountState.accounts,
                  categories: categoryState.categories,
                  existing: tx,
                );
              }
            },
            onBudgetTap: () => context.go(AppRoutes.budgets),
            onAddTransaction: () => _openTransactionForm(
              context,
              accounts: accountState.accounts,
              categories: categoryState.categories,
            ),
          ),
          secondaryPane: _TransactionDetailInspectorPane(
            selectedTransaction: txState.selectedTransaction,
            accounts: accountState.accounts,
            categories: categoryState.categories,
            onEdit: (tx) => _openTransactionForm(
              context,
              accounts: accountState.accounts,
              categories: categoryState.categories,
              existing: tx,
            ),
            onDelete: (txId) => context.read<TransactionBloc>().add(
              TransactionEvent.deleted(txId),
            ),
          ),
        ),
      ),
    );
  }
}

class _TransactionsMasterPane extends StatelessWidget {
  const _TransactionsMasterPane({
    required this.txState,
    required this.accountState,
    required this.categoryState,
    required this.selectedDate,
    required this.dateScope,
    required this.onPreviousMonth,
    required this.onNextMonth,
    required this.onDateSelected,
    required this.onTypeFilter,
    required this.onToggleLast30Days,
    required this.onSelectTransaction,
    this.highlightBudget,
    this.onBudgetTap,
    this.onAddTransaction,
  });

  final TransactionState txState;
  final AccountState accountState;
  final CategoryState categoryState;
  final DateTime selectedDate;
  final _TxDateScope dateScope;
  final BudgetProgress? highlightBudget;
  final VoidCallback onPreviousMonth;
  final VoidCallback onNextMonth;
  final ValueChanged<DateTime> onDateSelected;
  final ValueChanged<TransactionType?> onTypeFilter;
  final VoidCallback onToggleLast30Days;
  final ValueChanged<TransactionEntity> onSelectTransaction;
  final VoidCallback? onBudgetTap;
  final VoidCallback? onAddTransaction;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final financeColors = Theme.of(context).extension<FinanceColors>()!;
    final transactions = txState.filteredTransactions;
    final currencyCode =
        context.watch<SettingsCubit?>()?.state.settings.primaryCurrencyCode ??
        (txState.allTransactions.isNotEmpty
            ? txState.primaryCurrencyCode
            : CurrencyOption.fallbackCode);
    final categoriesById = {for (final c in categoryState.categories) c.id: c};
    final accountsById = {for (final a in accountState.accounts) a.id: a};
    final grouped = _groupByMonth(transactions);
    final insight = _spendingInsight(
      transactions: transactions,
      categoriesById: categoriesById,
    );
    final last30Days = dateScope == _TxDateScope.last30;
    final accountLabel = accountState.selectedAccount?.name ?? 'Bank Account';

    return ListView(
      padding: const EdgeInsets.only(
        bottom: AdaptiveScaffoldShell.contentBottomInset,
      ),
      children: [
        HorizontalWeekCalendarStrip(
          selectedDate: selectedDate,
          onDateSelected: onDateSelected,
          onPreviousMonth: onPreviousMonth,
          onNextMonth: onNextMonth,
        ),
        const SizedBox(height: AppSpacing.md),
        Row(
          children: [
            Expanded(
              child: _ColoredSummaryBankCard(
                title: 'Total Income',
                amount: txState.filteredTotalIncome.format(
                  currencyCode: currencyCode,
                ),
                color: financeColors.brandPurple,
                accountLabel: accountLabel,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _ColoredSummaryBankCard(
                title: 'Total Expense',
                amount: txState.filteredTotalExpense.format(
                  currencyCode: currencyCode,
                ),
                color: financeColors.brandCoral,
                accountLabel: accountLabel,
              ),
            ),
          ],
        ),
        if (highlightBudget != null) ...[
          const SizedBox(height: AppSpacing.md),
          CategoryBudgetHighlightCard(
            progress: highlightBudget!,
            category: categoriesById[highlightBudget!.budget.categoryId],
            onTap: onBudgetTap,
          ),
        ],
        const SizedBox(height: AppSpacing.md),
        TextField(
          key: const Key('tx_search_field'),
          decoration: InputDecoration(
            hintText: 'Search transactions, merchants...',
            hintStyle: TextStyle(color: financeColors.onSurfaceVariant),
            prefixIcon: Icon(
              Icons.search,
              size: 20,
              color: financeColors.onSurfaceVariant,
            ),
            suffixIcon: Icon(
              Icons.tune_rounded,
              size: 20,
              color: financeColors.onSurfaceVariant,
            ),
            filled: true,
            fillColor: financeColors.surfaceContainerLow,
            isDense: true,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
              borderSide: BorderSide.none,
            ),
          ),
          onChanged: (query) => context.read<TransactionBloc>().add(
            TransactionEvent.searchQueryChanged(query),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _FilterChip(
                key: const Key('tx_filter_all'),
                label: 'All',
                selected: !last30Days && txState.filter.type == null,
                onTap: () => onTypeFilter(null),
              ),
              const SizedBox(width: 8),
              _FilterChip(
                key: const Key('tx_filter_income'),
                label: 'Income',
                selected:
                    !last30Days &&
                    txState.filter.type == TransactionType.income,
                onTap: () => onTypeFilter(TransactionType.income),
              ),
              const SizedBox(width: 8),
              _FilterChip(
                key: const Key('tx_filter_expenses'),
                label: 'Expenses',
                selected:
                    !last30Days &&
                    txState.filter.type == TransactionType.expense,
                onTap: () => onTypeFilter(TransactionType.expense),
              ),
              const SizedBox(width: 8),
              _FilterChip(
                key: const Key('tx_filter_last_30_days'),
                label: 'Last 30 Days',
                selected: last30Days,
                onTap: onToggleLast30Days,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        if (transactions.isEmpty)
          SurfaceCard(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.receipt_long_outlined,
                  size: 40,
                  color: financeColors.onSurface,
                ),
                const SizedBox(height: 12),
                Text(
                  txState.allTransactions.isEmpty
                      ? 'No transactions yet'
                      : 'No matches',
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  txState.allTransactions.isEmpty
                      ? 'Log an income, expense, or transfer to start your history.'
                      : 'No transactions match the current filter.',
                  style: textTheme.bodyMedium?.copyWith(
                    color: financeColors.mutedText,
                  ),
                  textAlign: TextAlign.center,
                ),
                if (txState.allTransactions.isEmpty &&
                    onAddTransaction != null) ...[
                  const SizedBox(height: 16),
                  FilledButton.tonalIcon(
                    key: const Key('tx_empty_add_button'),
                    onPressed: accountState.accounts.isEmpty
                        ? null
                        : onAddTransaction,
                    icon: const Icon(Icons.add),
                    label: const Text('Add transaction'),
                  ),
                ],
              ],
            ),
          )
        else ...[
          for (final entry in grouped) ...[
            _MonthSectionHeader(
              month: entry.key,
              net: _monthNet(entry.value, currencyCode: currencyCode),
            ),
            const SizedBox(height: AppSpacing.sm),
            for (final tx in entry.value)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: _HistoryTransactionCard(
                  transaction: tx,
                  category: tx.categoryId != null
                      ? categoriesById[tx.categoryId]
                      : null,
                  account: accountsById[tx.accountId],
                  isSelected: txState.selectedTransaction?.id == tx.id,
                  onTap: () => onSelectTransaction(tx),
                ),
              ),
            const SizedBox(height: AppSpacing.sm),
          ],
          if (insight != null) ...[
            _SpendingInsightCard(message: insight),
            const SizedBox(height: AppSpacing.lg),
          ],
        ],
      ],
    );
  }

  static List<MapEntry<DateTime, List<TransactionEntity>>> _groupByMonth(
    List<TransactionEntity> transactions,
  ) {
    final map = <DateTime, List<TransactionEntity>>{};
    final sorted = [...transactions]
      ..sort((a, b) => b.occurredAt.compareTo(a.occurredAt));
    for (final tx in sorted) {
      final local = tx.occurredAt.toLocal();
      final key = DateTime(local.year, local.month);
      map.putIfAbsent(key, () => []).add(tx);
    }
    final keys = map.keys.toList()..sort((a, b) => b.compareTo(a));
    return [for (final key in keys) MapEntry(key, map[key]!)];
  }

  static Money _monthNet(
    List<TransactionEntity> txs, {
    required String currencyCode,
  }) {
    var minor = 0;
    for (final tx in txs) {
      if (tx.type.isIncome) {
        minor += tx.amount.minorUnits;
      } else if (tx.type.isExpense) {
        minor -= tx.amount.minorUnits;
      }
    }
    return Money(minorUnits: minor, currencyCode: currencyCode);
  }

  static String? _spendingInsight({
    required List<TransactionEntity> transactions,
    required Map<String, Category> categoriesById,
  }) {
    final expenses = transactions.where((tx) => tx.type.isExpense).toList();
    if (expenses.length < 2) return null;

    final byCategory = <String, int>{};
    for (final tx in expenses) {
      final id = tx.categoryId ?? 'uncategorized';
      byCategory[id] = (byCategory[id] ?? 0) + tx.amount.minorUnits;
    }
    if (byCategory.isEmpty) return null;

    final top = byCategory.entries.reduce((a, b) => a.value >= b.value ? a : b);
    final total = byCategory.values.fold<int>(0, (s, v) => s + v);
    if (total <= 0) return null;
    final pct = ((top.value / total) * 100).round().clamp(1, 99);
    final name = categoriesById[top.key]?.name ?? 'this category';
    return 'Your spending on $name makes up about $pct% of expenses '
        'in this period. Consider adjusting that budget if it feels high.';
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final financeColors = Theme.of(context).extension<FinanceColors>()!;
    return Material(
      color: selected
          ? financeColors.primaryNavy
          : financeColors.surfaceContainer,
      borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Text(
            label,
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 13,
              color: selected ? Colors.white : financeColors.onSurface,
            ),
          ),
        ),
      ),
    );
  }
}

class _MonthSectionHeader extends StatelessWidget {
  const _MonthSectionHeader({required this.month, required this.net});

  final DateTime month;
  final Money net;

  @override
  Widget build(BuildContext context) {
    final financeColors = Theme.of(context).extension<FinanceColors>()!;
    final currencyCode = context.watchPrimaryCurrencyCode();
    final label = DateFormat('MMMM yyyy').format(month).toUpperCase();
    final signed = net.isNegative
        ? '-${net.abs().format(currencyCode: currencyCode)}'
        : net.isPositive
        ? '+${net.format(currencyCode: currencyCode)}'
        : net.format(currencyCode: currencyCode);

    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
              color: financeColors.onSurfaceVariant,
            ),
          ),
        ),
        Text(
          signed,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w800,
            color: net.isNegative
                ? financeColors.expense
                : financeColors.income,
          ),
        ),
      ],
    );
  }
}

class _HistoryTransactionCard extends StatelessWidget {
  const _HistoryTransactionCard({
    required this.transaction,
    required this.category,
    required this.isSelected,
    required this.onTap,
    this.account,
  });

  final TransactionEntity transaction;
  final Category? category;
  final Account? account;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final financeColors = Theme.of(context).extension<FinanceColors>()!;
    final currencyCode = context.watchPrimaryCurrencyCode();
    final isIncome = transaction.type.isIncome;
    final amountColor = isIncome
        ? financeColors.income
        : financeColors.onSurface;
    final amountText = switch (transaction.type) {
      TransactionType.expense =>
        '-${transaction.amount.format(currencyCode: currencyCode)}',
      TransactionType.income =>
        '+${transaction.amount.format(currencyCode: currencyCode)}',
      TransactionType.transfer => transaction.amount.format(
        currencyCode: currencyCode,
      ),
    };
    final dateLabel = DateFormat(
      'd MMM',
    ).format(transaction.occurredAt.toLocal());
    final subtitle = transaction.type.isTransfer
        ? 'Transfer'
        : (account?.name ?? category?.name ?? 'General');
    final avatarColor = isIncome
        ? financeColors.income.withValues(alpha: 0.14)
        : financeColors.brandPurple.withValues(alpha: 0.12);
    final iconColor = isIncome
        ? financeColors.income
        : financeColors.brandPurple;

    return Material(
      color: isSelected
          ? financeColors.brandPurple.withValues(alpha: 0.08)
          : financeColors.surfaceContainerLowest,
      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: avatarColor,
                  shape: BoxShape.circle,
                  border: isSelected
                      ? Border.all(color: financeColors.brandPurple, width: 1.5)
                      : null,
                ),
                child: Icon(
                  transaction.type.isTransfer
                      ? Icons.swap_horiz_rounded
                      : FinanceIconRegistry.fromKey(
                          category?.iconKey ?? 'category',
                        ),
                  color: iconColor,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      transaction.title,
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
              const SizedBox(width: 8),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: Text(
                        amountText,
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

class _SpendingInsightCard extends StatelessWidget {
  const _SpendingInsightCard({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final financeColors = Theme.of(context).extension<FinanceColors>()!;
    return SurfaceCard(
      tier: SurfaceCardTier.aiLayer,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'This month',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: financeColors.aiAccent,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            message,
            style: TextStyle(
              fontSize: 14,
              height: 1.4,
              color: financeColors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          FilledButton(
            key: const Key('tx_adjust_budget_button'),
            style: FilledButton.styleFrom(
              backgroundColor: financeColors.aiAccent,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
              ),
            ),
            onPressed: () => context.go(AppRoutes.budgets),
            child: const Text('Adjust Budget'),
          ),
        ],
      ),
    );
  }
}

class _ColoredSummaryBankCard extends StatelessWidget {
  const _ColoredSummaryBankCard({
    required this.title,
    required this.amount,
    required this.color,
    required this.accountLabel,
  });

  final String title;
  final String amount;
  final Color color;
  final String accountLabel;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        boxShadow: AppShadows.cardSoft,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            amount,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _TransactionDetailInspectorPane extends StatelessWidget {
  const _TransactionDetailInspectorPane({
    required this.selectedTransaction,
    required this.accounts,
    required this.categories,
    required this.onEdit,
    required this.onDelete,
  });

  final TransactionEntity? selectedTransaction;
  final List<Account> accounts;
  final List<Category> categories;
  final ValueChanged<TransactionEntity> onEdit;
  final ValueChanged<String> onDelete;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final currencyCode = context.watchPrimaryCurrencyCode();
    final tx = selectedTransaction;

    if (tx == null) {
      return Card(
        child: Center(
          child: Text(
            'Select a transaction to inspect details',
            style: textTheme.bodyMedium,
          ),
        ),
      );
    }

    final accountsById = {for (final a in accounts) a.id: a};
    final categoriesById = {for (final c in categories) c.id: c};
    final sourceAcc = accountsById[tx.accountId];
    final destAcc = tx.destinationAccountId != null
        ? accountsById[tx.destinationAccountId]
        : null;
    final category = tx.categoryId != null
        ? categoriesById[tx.categoryId]
        : null;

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
              runSpacing: 8,
              children: [
                Text(tx.title, style: textTheme.headlineSmall),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      key: const Key('edit_selected_tx_button'),
                      icon: const Icon(Icons.edit_outlined),
                      tooltip: 'Edit Transaction',
                      onPressed: () => onEdit(tx),
                    ),
                    IconButton(
                      key: const Key('delete_selected_tx_button'),
                      icon: const Icon(Icons.delete_outline),
                      tooltip: 'Delete Transaction',
                      onPressed: () => onDelete(tx.id),
                    ),
                  ],
                ),
              ],
            ),
            const Divider(height: 24),
            Text(
              tx.amount.format(currencyCode: currencyCode),
              style: textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            _DetailRow(label: 'Type', value: tx.type.label),
            _DetailRow(
              label: tx.type.isTransfer ? 'From Account' : 'Account',
              value: sourceAcc?.name ?? tx.accountId,
            ),
            if (tx.type.isTransfer)
              _DetailRow(
                label: 'To Account',
                value: destAcc?.name ?? (tx.destinationAccountId ?? '-'),
              )
            else
              _DetailRow(
                label: 'Category',
                value: category?.name ?? 'Uncategorized',
              ),
            _DetailRow(
              label: 'Date',
              value: DateFormat.yMMMd().format(tx.occurredAt.toLocal()),
            ),
            if (tx.note != null && tx.note!.isNotEmpty)
              _DetailRow(label: 'Note', value: tx.note!),
          ],
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 110, child: Text(label, style: textTheme.bodySmall)),
          Expanded(child: Text(value, style: textTheme.bodyMedium)),
        ],
      ),
    );
  }
}
