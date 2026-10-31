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
import 'package:ispend/features/categories/presentation/cubit/category_cubit.dart';
import 'package:ispend/features/transactions/domain/entities/transaction_entity.dart';
import 'package:ispend/features/transactions/presentation/bloc/transaction_bloc.dart';
import 'package:ispend/features/transactions/presentation/bloc/transaction_event.dart';
import 'package:ispend/features/transactions/presentation/widgets/transaction_form_dialog.dart';

/// Full-screen `AccountDetailPage` pushed on Compact (Mobile `< 600dp`) devices
/// with the `← FinanceFlow 🔍 👤` top navigation bar.
class AccountDetailPage extends StatelessWidget {
  const AccountDetailPage({
    required this.accountId,
    super.key,
  });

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
        appBar: AppBar(title: const Text('FinanceFlow')),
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
        title: const Text('FinanceFlow'),
        actions: [
          IconButton(
            tooltip: 'Search Transactions',
            onPressed: () {
              final txBloc = context.read<TransactionBloc?>();
              txBloc?.add(TransactionEvent.accountFilterChanged(account.id));
              final router = GoRouter.maybeOf(context);
              if (router != null) {
                Navigator.of(context).maybePop();
                router.go(AppRoutes.transactions);
              }
            },
            icon: const Icon(Icons.search_rounded),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: CircleAvatar(
              radius: 15,
              backgroundColor: financeColors.onSurface,
              child: const Icon(
                Icons.person_outline_rounded,
                size: 16,
                color: Colors.white,
              ),
            ),
          ),
        ],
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
  const AccountDetailView({
    required this.account,
    super.key,
  });

  final Account account;

  @override
  State<AccountDetailView> createState() => _AccountDetailViewState();
}

class _AccountDetailViewState extends State<AccountDetailView> {
  BalanceHistoryRange _selectedRange = BalanceHistoryRange.sixMonths;

  void _openQuickTransaction(
    BuildContext context, {
    required TransactionType initialType,
  }) {
    final accountBloc = context.read<AccountBloc?>();
    final categoryCubit = context.read<CategoryCubit?>();
    final txBloc = context.read<TransactionBloc?>();
    if (accountBloc == null || categoryCubit == null || txBloc == null) return;

    showDialog<void>(
      context: context,
      builder: (_) => BlocProvider.value(
        value: txBloc,
        child: TransactionFormDialog(
          accounts: accountBloc.state.accounts,
          categories: categoryCubit.state.categories,
          initialType: initialType,
          initialAccountId: widget.account.id,
        ),
      ),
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
    final txBloc = context.watch<TransactionBloc?>();
    final categoryCubit = context.watch<CategoryCubit?>();

    final allTransactions =
        txBloc?.state.allTransactions ?? const <TransactionEntity>[];
    final categories = categoryCubit?.state.categories ?? const [];
    final categoriesById = {for (final c in categories) c.id: c};

    final summary = AccountDetailCalculator.compute(
      account: widget.account,
      allTransactions: allTransactions,
      range: _selectedRange,
    );

    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AccountDetailHeaderCard(
            summary: summary,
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
          AccountMonthlySummaryCard(summary: summary),
          const SizedBox(height: AppSpacing.md),
          AccountBalanceHistoryCard(
            points: summary.balanceHistoryPoints,
            selectedRange: _selectedRange,
            onRangeChanged: (range) {
              setState(() => _selectedRange = range);
            },
          ),
          const SizedBox(height: AppSpacing.md),
          AccountRecentActivityCard(
            accountId: widget.account.id,
            transactions: summary.recentTransactions,
            categoriesById: categoriesById,
            onViewAllTap: () => _navigateToAllAccountTransactions(context),
          ),
        ],
      ),
    );
  }
}
