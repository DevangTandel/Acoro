import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:ispend/core/router/app_router.dart';
import 'package:ispend/core/theme/app_theme.dart';
import 'package:ispend/features/accounts/domain/entities/account.dart';
import 'package:ispend/features/accounts/domain/services/account_detail_calculator.dart';
import 'package:ispend/features/accounts/presentation/bloc/account_bloc.dart';
import 'package:ispend/features/accounts/presentation/widgets/account_detail_cards.dart';
import 'package:ispend/features/accounts/presentation/widgets/account_form_dialog.dart';
import 'package:ispend/features/categories/domain/entities/category.dart';
import 'package:ispend/features/categories/presentation/cubit/category_cubit.dart';
import 'package:ispend/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:ispend/features/transactions/domain/entities/transaction_entity.dart';
import 'package:ispend/features/transactions/presentation/bloc/transaction_bloc.dart';
import 'package:ispend/features/transactions/presentation/bloc/transaction_event.dart';
import 'package:ispend/features/transactions/presentation/widgets/transaction_form_dialog.dart';

/// Full-screen account detail pushed on compact devices (`← Account name`).
class AccountDetailPage extends StatelessWidget {
  const AccountDetailPage({required this.accountId, super.key});

  final String accountId;

  @override
  Widget build(BuildContext context) {
    final financeColors = Theme.of(context).extension<FinanceColors>()!;
    final accountState = context.watch<AccountBloc>().state;
    final account = accountState.accounts
        .where((a) => a.id == accountId)
        .firstOrNull;

    if (account == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Account'), centerTitle: true),
        body: const Center(child: Text('Account no longer exists.')),
      );
    }

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          key: const Key('account_detail_back_button'),
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: Text(account.name),
        centerTitle: true,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(height: 1, color: financeColors.outlineVariant),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        child: AccountDetailView(account: account),
      ),
    );
  }
}

/// Reusable `AccountDetailView` rendered inside [AccountDetailPage] on Phones
/// and directly inside the right pane of [AccountsPage] on Foldables & Tablets.
class AccountDetailView extends StatefulWidget {
  const AccountDetailView({required this.account, super.key});

  final Account account;

  @override
  State<AccountDetailView> createState() => _AccountDetailViewState();
}

class _AccountDetailViewState extends State<AccountDetailView> {
  BalanceHistoryRange _selectedRange = BalanceHistoryRange.sixMonths;
  _AccountDetailMemo? _memo;

  AccountDetailSummary _summaryFor(List<TransactionEntity> transactions) {
    final account = widget.account;
    final today = DateTime.now();
    final day = DateTime(today.year, today.month, today.day);
    final availableMinor = account.availableCredit?.minorUnits;
    final cached = _memo;
    if (cached != null &&
        cached.accountId == account.id &&
        cached.balanceMinor == account.balance.minorUnits &&
        cached.balanceCurrency == account.balance.currencyCode &&
        cached.balanceDecimals == account.balance.decimalDigits &&
        cached.availableMinor == availableMinor &&
        cached.accountType == account.type &&
        cached.transactions == transactions &&
        cached.range == _selectedRange &&
        cached.day == day) {
      return cached.summary;
    }

    final summary = AccountDetailCalculator.compute(
      account: account,
      allTransactions: transactions,
      range: _selectedRange,
    );
    _memo = _AccountDetailMemo(
      accountId: account.id,
      balanceMinor: account.balance.minorUnits,
      balanceCurrency: account.balance.currencyCode,
      balanceDecimals: account.balance.decimalDigits,
      availableMinor: availableMinor,
      accountType: account.type,
      transactions: transactions,
      range: _selectedRange,
      day: day,
      summary: summary,
    );
    return summary;
  }

  void _openQuickTransaction(
    BuildContext context, {
    required TransactionType initialType,
  }) {
    final accountBloc = context.read<AccountBloc?>();
    final categoryCubit = context.read<CategoryCubit?>();
    final txBloc = context.read<TransactionBloc?>();
    if (accountBloc == null || categoryCubit == null || txBloc == null) return;

    showTransactionForm(
      context,
      accounts: accountBloc.state.accounts,
      categories: categoryCubit.state.categories,
      initialType: initialType,
      initialAccountId: widget.account.id,
      allTransactions: txBloc.state.allTransactions,
    );
  }

  void _openEditAccount(BuildContext context) {
    showAccountForm(context, existingAccount: widget.account);
  }

  void _navigateToAllAccountTransactions(BuildContext context) {
    final txBloc = context.read<TransactionBloc?>();
    txBloc?.add(TransactionEvent.accountFilterChanged(widget.account.id));
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      if (Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      }
      router.go(AppRoutes.transactions);
    }
  }

  @override
  Widget build(BuildContext context) {
    final allTransactions =
        context.watch<TransactionBloc?>()?.state.allTransactions ??
        const <TransactionEntity>[];
    final primaryCurrencyCode = context.select<SettingsCubit?, String?>(
      (cubit) => cubit?.state.settings.primaryCurrencyCode,
    );
    final summary = _summaryFor(allTransactions);

    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AccountDetailHeaderCard(
            summary: summary,
            primaryCurrencyCode: primaryCurrencyCode,
            onMorePressed: () => _openEditAccount(context),
          ),
          const SizedBox(height: AppSpacing.md),
          AccountQuickActionsCard(
            onDepositTap: () => _openQuickTransaction(
              context,
              initialType: TransactionType.income,
            ),
            onTransferTap: () => _openQuickTransaction(
              context,
              initialType: TransactionType.transfer,
            ),
            onEditTap: () => _openEditAccount(context),
          ),
          const SizedBox(height: AppSpacing.md),
          AccountMonthlySummaryCard(
            summary: summary,
            primaryCurrencyCode: primaryCurrencyCode,
          ),
          const SizedBox(height: AppSpacing.md),
          AccountBalanceHistoryCard(
            points: summary.balanceHistoryPoints,
            selectedRange: _selectedRange,
            onRangeChanged: (range) {
              setState(() => _selectedRange = range);
            },
          ),
          const SizedBox(height: AppSpacing.md),
          _AccountActivitySection(
            accountId: widget.account.id,
            transactions: summary.recentTransactions,
            primaryCurrencyCode: primaryCurrencyCode,
            onViewAllTap: () => _navigateToAllAccountTransactions(context),
          ),
        ],
      ),
    );
  }
}

class _AccountDetailMemo {
  const _AccountDetailMemo({
    required this.accountId,
    required this.balanceMinor,
    required this.balanceCurrency,
    required this.balanceDecimals,
    required this.availableMinor,
    required this.accountType,
    required this.transactions,
    required this.range,
    required this.day,
    required this.summary,
  });

  final String accountId;
  final int balanceMinor;
  final String balanceCurrency;
  final int balanceDecimals;
  final int? availableMinor;
  final AccountType accountType;
  final List<TransactionEntity> transactions;
  final BalanceHistoryRange range;
  final DateTime day;
  final AccountDetailSummary summary;
}

/// Recent activity is the only account-detail section that reads categories.
class _AccountActivitySection extends StatelessWidget {
  const _AccountActivitySection({
    required this.accountId,
    required this.transactions,
    required this.onViewAllTap,
    this.primaryCurrencyCode,
  });

  final String accountId;
  final List<TransactionEntity> transactions;
  final VoidCallback onViewAllTap;
  final String? primaryCurrencyCode;

  @override
  Widget build(BuildContext context) {
    final categories = context.select<CategoryCubit?, List<Category>>(
      (cubit) => cubit?.state.categories ?? const <Category>[],
    );
    return AccountRecentActivityCard(
      accountId: accountId,
      transactions: transactions,
      primaryCurrencyCode: primaryCurrencyCode,
      categoriesById: {
        for (final category in categories) category.id: category,
      },
      onViewAllTap: onViewAllTap,
    );
  }
}
