import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:ispend/core/responsive/adaptive_layout.dart';
import 'package:ispend/core/responsive/adaptive_window_info.dart';
import 'package:ispend/core/router/app_router.dart';
import 'package:ispend/core/theme/app_theme.dart';
import 'package:ispend/core/widgets/adaptive_scaffold_shell.dart';
import 'package:ispend/core/widgets/plain_top_bar.dart';
import 'package:ispend/features/accounts/domain/entities/account.dart';
import 'package:ispend/features/accounts/presentation/bloc/account_bloc.dart';
import 'package:ispend/features/accounts/presentation/pages/account_detail_page.dart';
import 'package:ispend/features/analytics/domain/services/dashboard_metrics_calculator.dart';
import 'package:ispend/features/analytics/presentation/widgets/dashboard_middle_cards.dart';
import 'package:ispend/features/analytics/presentation/widgets/dashboard_top_cards.dart';
import 'package:ispend/features/analytics/presentation/widgets/monthly_spend_chart_card.dart';
import 'package:ispend/features/analytics/presentation/widgets/recent_transactions_card.dart';
import 'package:ispend/features/analytics/presentation/widgets/upcoming_bills_sheet.dart';
import 'package:ispend/features/budgets/domain/entities/budget_entity.dart';
import 'package:ispend/features/budgets/presentation/cubit/budget_cubit.dart';
import 'package:ispend/features/budgets/presentation/cubit/budget_state.dart';
import 'package:ispend/features/categories/domain/entities/category.dart';
import 'package:ispend/features/categories/presentation/cubit/category_cubit.dart';
import 'package:ispend/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:ispend/features/transactions/domain/entities/transaction_entity.dart';
import 'package:ispend/features/transactions/presentation/bloc/transaction_bloc.dart';
import 'package:ispend/features/transactions/presentation/widgets/transaction_form_dialog.dart';

/// Home: glass total balance → upcoming bills → month bars → recent
/// transactions → budgets.
class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

/// Budget progress and dashboard metrics for one set of Home inputs.
///
/// Reused until accounts, categories, transactions, budgets, the budget
/// month, primary currency, or the local calendar day change. Trends,
/// Accounts, and Budgets keep their own scans.
class _HomeMemo {
  const _HomeMemo({
    required this.accounts,
    required this.categories,
    required this.transactions,
    required this.budgets,
    required this.budgetYear,
    required this.budgetMonth,
    required this.primaryCurrencyCode,
    required this.day,
    required this.budgetProgressList,
    required this.metrics,
  });

  final List<Account> accounts;
  final List<Category> categories;
  final List<TransactionEntity> transactions;
  final List<BudgetEntity> budgets;
  final int budgetYear;
  final int budgetMonth;
  final String? primaryCurrencyCode;
  final DateTime day;
  final List<BudgetProgress> budgetProgressList;
  final DashboardSummaryMetrics metrics;
}

class _DashboardPageState extends State<DashboardPage> {
  _HomeMemo? _memo;

  _HomeMemo _memoFor({
    required List<Account> accounts,
    required List<Category> categories,
    required List<TransactionEntity> transactions,
    required BudgetState budgetState,
    required String? primaryCurrencyCode,
  }) {
    final today = DateTime.now();
    final day = DateTime(today.year, today.month, today.day);
    final budgets = budgetState.budgets;
    final cached = _memo;
    if (cached != null &&
        cached.accounts == accounts &&
        cached.categories == categories &&
        cached.transactions == transactions &&
        cached.budgets == budgets &&
        cached.budgetYear == budgetState.year &&
        cached.budgetMonth == budgetState.month &&
        cached.primaryCurrencyCode == primaryCurrencyCode &&
        cached.day == day) {
      return cached;
    }

    final budgetProgressList = budgetState.computeProgress(
      transactions,
      primaryCurrencyCode: primaryCurrencyCode,
    );
    final metrics = DashboardMetricsCalculator.compute(
      accounts: accounts,
      transactions: transactions,
      categories: categories,
      budgetProgressList: budgetProgressList,
      primaryCurrencyCode: primaryCurrencyCode,
    );
    final next = _HomeMemo(
      accounts: accounts,
      categories: categories,
      transactions: transactions,
      budgets: budgets,
      budgetYear: budgetState.year,
      budgetMonth: budgetState.month,
      primaryCurrencyCode: primaryCurrencyCode,
      day: day,
      budgetProgressList: budgetProgressList,
      metrics: metrics,
    );
    _memo = next;
    return next;
  }

  @override
  Widget build(BuildContext context) {
    final accountState = context.watch<AccountBloc>().state;
    final categoryState = context.watch<CategoryCubit>().state;
    final txState = context.watch<TransactionBloc>().state;
    final budgetState = context.watch<BudgetCubit>().state;
    final primaryCurrencyCode = context.select<SettingsCubit?, String?>(
      (cubit) => cubit?.state.settings.primaryCurrencyCode,
    );
    final memo = _memoFor(
      accounts: accountState.accounts,
      categories: categoryState.categories,
      transactions: txState.allTransactions,
      budgetState: budgetState,
      primaryCurrencyCode: primaryCurrencyCode,
    );
    final categoriesById = {for (final c in memo.categories) c.id: c};
    final accountsById = {for (final a in memo.accounts) a.id: a};
    final metrics = memo.metrics;
    final budgetProgressList = memo.budgetProgressList;

    final windowInfo = AdaptiveWindowInfo.of(context);

    return Scaffold(
      appBar: const PlainTopBar(title: 'Home', showTrendButton: true),
      body: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        child: windowInfo.showTwoPanes
            ? AdaptiveSplitView(
                primaryPane: _DashboardPrimaryPane(
                  metrics: metrics,
                  recentTransactions: memo.transactions,
                  categoriesById: categoriesById,
                  accountsById: accountsById,
                  accounts: memo.accounts,
                  primaryCurrencyCode: primaryCurrencyCode,
                ),
                secondaryPane: _DashboardSecondaryPane(
                  metrics: metrics,
                  budgetProgressList: budgetProgressList,
                  categoriesById: categoriesById,
                  accounts: memo.accounts,
                  primaryCurrencyCode: primaryCurrencyCode,
                ),
              )
            : _DashboardSingleColumnView(
                metrics: metrics,
                budgetProgressList: budgetProgressList,
                categoriesById: categoriesById,
                accountsById: accountsById,
                accounts: memo.accounts,
                recentTransactions: memo.transactions,
                primaryCurrencyCode: primaryCurrencyCode,
              ),
      ),
    );
  }
}

class _DashboardSingleColumnView extends StatelessWidget {
  const _DashboardSingleColumnView({
    required this.metrics,
    required this.budgetProgressList,
    required this.categoriesById,
    required this.accountsById,
    required this.accounts,
    required this.recentTransactions,
    this.primaryCurrencyCode,
  });

  final DashboardSummaryMetrics metrics;
  final List<BudgetProgress> budgetProgressList;
  final Map<String, Category> categoriesById;
  final Map<String, Account> accountsById;
  final List<Account> accounts;
  final List<TransactionEntity> recentTransactions;
  final String? primaryCurrencyCode;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.only(
        bottom: AdaptiveScaffoldShell.contentBottomInset,
      ),
      children: [
        HeroBalanceCarousel(
          metrics: metrics,
          accounts: accounts,
          primaryCurrencyCode: primaryCurrencyCode,
          balanceKey: const Key('dashboard_net_worth_text'),
          onAccountTap: (_) => context.go(AppRoutes.accounts),
        ),
        const SizedBox(height: AppSpacing.lg),
        _HomeUpcomingBills(
          metrics: metrics,
          accounts: accounts,
          categories: categoriesById.values.toList(),
          primaryCurrencyCode: primaryCurrencyCode,
        ),
        const SizedBox(height: AppSpacing.lg),
        MonthlySpendBarChartCard(
          transactions: recentTransactions,
          primaryCurrencyCode: primaryCurrencyCode,
          onSeeTrendsTap: () => context.push(AppRoutes.trends),
        ),
        const SizedBox(height: AppSpacing.lg),
        RecentTransactionsCard(
          transactions: recentTransactions,
          categoriesById: categoriesById,
          accountsById: accountsById,
          primaryCurrencyCode: primaryCurrencyCode,
          onSeeHistoryTap: () => context.go(AppRoutes.transactions),
        ),
        const SizedBox(height: AppSpacing.lg),
        BudgetProgressSummaryCard(
          budgetProgressList: budgetProgressList,
          categoriesById: categoriesById,
          spendingTrendBars: metrics.spendingTrendBars,
          largestExpenseTitle: metrics.largestExpenseTitle,
          largestExpenseFormatted: metrics.largestExpenseAmount?.format(
            currencyCode: primaryCurrencyCode,
          ),
          onEditBudgetsTap: () => context.go(AppRoutes.budgets),
        ),
      ],
    );
  }
}

class _DashboardPrimaryPane extends StatelessWidget {
  const _DashboardPrimaryPane({
    required this.metrics,
    required this.recentTransactions,
    required this.categoriesById,
    required this.accountsById,
    required this.accounts,
    this.primaryCurrencyCode,
  });

  final DashboardSummaryMetrics metrics;
  final List<TransactionEntity> recentTransactions;
  final Map<String, Category> categoriesById;
  final Map<String, Account> accountsById;
  final List<Account> accounts;
  final String? primaryCurrencyCode;

  @override
  Widget build(BuildContext context) {
    return ListView(
      children: [
        HeroBalanceCarousel(
          metrics: metrics,
          accounts: accounts,
          primaryCurrencyCode: primaryCurrencyCode,
          balanceKey: const Key('dashboard_net_worth_text'),
          onAccountTap: (_) => context.go(AppRoutes.accounts),
        ),
        const SizedBox(height: AppSpacing.lg),
        MonthlySpendBarChartCard(
          transactions: recentTransactions,
          primaryCurrencyCode: primaryCurrencyCode,
          onSeeTrendsTap: () => context.push(AppRoutes.trends),
        ),
        const SizedBox(height: AppSpacing.lg),
        RecentTransactionsCard(
          transactions: recentTransactions,
          categoriesById: categoriesById,
          accountsById: accountsById,
          primaryCurrencyCode: primaryCurrencyCode,
          onSeeHistoryTap: () => context.go(AppRoutes.transactions),
        ),
      ],
    );
  }
}

/// Upcoming recurring bills + credit/loan balances, wired to navigation.
class _HomeUpcomingBills extends StatelessWidget {
  const _HomeUpcomingBills({
    required this.metrics,
    required this.accounts,
    required this.categories,
    this.primaryCurrencyCode,
  });

  final DashboardSummaryMetrics metrics;
  final List<Account> accounts;
  final List<Category> categories;
  final String? primaryCurrencyCode;

  /// Recurring row → edit its template; credit/loan row → account detail.
  void _openBill(BuildContext context, PlannedBillItem bill) {
    switch (bill.kind) {
      case PlannedBillKind.recurring:
        final txs = context.read<TransactionBloc>().state.allTransactions;
        final template = txs
            .where((t) => t.id == bill.transactionId)
            .firstOrNull;
        if (template == null) return;
        showTransactionForm(
          context,
          accounts: accounts,
          categories: categories,
          existingTransaction: template,
          allTransactions: txs,
        );
      case PlannedBillKind.liability:
        final account = accounts
            .where((a) => a.id == bill.accountId)
            .firstOrNull;
        if (account == null) return;
        final accountBloc = context.read<AccountBloc>();
        final categoryCubit = context.read<CategoryCubit?>();
        final txBloc = context.read<TransactionBloc>();
        Navigator.of(context).push<void>(
          MaterialPageRoute(
            builder: (_) => MultiBlocProvider(
              providers: [
                BlocProvider<AccountBloc>.value(value: accountBloc),
                if (categoryCubit != null)
                  BlocProvider<CategoryCubit>.value(value: categoryCubit),
                BlocProvider<TransactionBloc>.value(value: txBloc),
              ],
              child: AccountDetailPage(accountId: account.id),
            ),
          ),
        );
    }
  }

  /// Opens a transfer into the card/loan, prefilled with the balance owed and
  /// a same-currency liquid account as the source (user can change both).
  void _logPayment(BuildContext context, PlannedBillItem bill) {
    final target = accounts.where((a) => a.id == bill.accountId).firstOrNull;
    if (target == null) return;
    final source = accounts
        .where(
          (a) =>
              a.id != target.id &&
              !a.isArchived &&
              a.balance.currencyCode == target.balance.currencyCode &&
              switch (a.type) {
                AccountType.cash ||
                AccountType.bankAccount ||
                AccountType.savings ||
                AccountType.wallet => true,
                _ => false,
              },
        )
        .firstOrNull;
    showTransactionForm(
      context,
      accounts: accounts,
      categories: categories,
      initialType: TransactionType.transfer,
      initialAccountId: source?.id,
      initialDestinationAccountId: target.id,
      initialAmount: bill.amount,
      allTransactions: context.read<TransactionBloc>().state.allTransactions,
    );
  }

  @override
  Widget build(BuildContext context) {
    return PlanningAndBillsSection(
      plannedBills: metrics.plannedBills,
      primaryCurrencyCode: primaryCurrencyCode,
      nextRecurringBill: metrics.nextRecurringBill,
      otherCurrencyBillCount: metrics.otherCurrencyBillCount,
      onBillTap: (bill) => _openBill(context, bill),
      onBillAction: (bill) => _logPayment(context, bill),
      onViewAllTap: () => showUpcomingBillsSheet(
        context,
        bills: metrics.plannedBills,
        primaryCurrencyCode: primaryCurrencyCode,
        onBillTap: (bill) => _openBill(context, bill),
        onBillAction: (bill) => _logPayment(context, bill),
      ),
      onSetUpRepeatTap: () => showTransactionForm(
        context,
        accounts: accounts,
        categories: categories,
        initialType: TransactionType.expense,
      ),
    );
  }
}

class _DashboardSecondaryPane extends StatelessWidget {
  const _DashboardSecondaryPane({
    required this.metrics,
    required this.budgetProgressList,
    required this.categoriesById,
    required this.accounts,
    this.primaryCurrencyCode,
  });

  final DashboardSummaryMetrics metrics;
  final List<BudgetProgress> budgetProgressList;
  final Map<String, Category> categoriesById;
  final List<Account> accounts;
  final String? primaryCurrencyCode;

  @override
  Widget build(BuildContext context) {
    return ListView(
      children: [
        _HomeUpcomingBills(
          metrics: metrics,
          accounts: accounts,
          categories: categoriesById.values.toList(),
          primaryCurrencyCode: primaryCurrencyCode,
        ),
        const SizedBox(height: AppSpacing.lg),
        BudgetProgressSummaryCard(
          budgetProgressList: budgetProgressList,
          categoriesById: categoriesById,
          spendingTrendBars: metrics.spendingTrendBars,
          largestExpenseTitle: metrics.largestExpenseTitle,
          largestExpenseFormatted: metrics.largestExpenseAmount?.format(
            currencyCode: primaryCurrencyCode,
          ),
          onEditBudgetsTap: () => context.go(AppRoutes.budgets),
        ),
      ],
    );
  }
}
