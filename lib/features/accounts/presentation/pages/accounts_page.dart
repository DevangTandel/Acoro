import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:ispend/core/domain/money.dart';
import 'package:ispend/core/responsive/adaptive_layout.dart';
import 'package:ispend/core/responsive/adaptive_window_info.dart';
import 'package:ispend/core/theme/app_theme.dart';
import 'package:ispend/core/widgets/adaptive_scaffold_shell.dart';
import 'package:ispend/core/widgets/plain_top_bar.dart';
import 'package:ispend/core/widgets/surface_card.dart';
import 'package:ispend/features/accounts/domain/entities/account.dart';
import 'package:ispend/features/accounts/domain/services/accounts_month_metrics.dart';
import 'package:ispend/features/accounts/presentation/bloc/account_bloc.dart';
import 'package:ispend/features/accounts/presentation/bloc/account_event.dart';
import 'package:ispend/features/accounts/presentation/bloc/account_state.dart';
import 'package:ispend/features/accounts/presentation/pages/account_detail_page.dart';
import 'package:ispend/features/accounts/presentation/widgets/account_form_dialog.dart';
import 'package:ispend/features/accounts/presentation/widgets/account_list_components.dart';
import 'package:ispend/features/categories/presentation/cubit/category_cubit.dart';
import 'package:ispend/features/categories/presentation/widgets/categories_management_sheet.dart';
import 'package:ispend/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:ispend/features/transactions/presentation/bloc/transaction_bloc.dart';

class AccountsPage extends StatefulWidget {
  const AccountsPage({super.key});

  @override
  State<AccountsPage> createState() => _AccountsPageState();
}

class _AccountsPageState extends State<AccountsPage> {
  bool _isSearching = false;
  String _searchQuery = '';

  void _openAddAccountForm(BuildContext context) {
    showAccountForm(context);
  }

  void _openAccountDetailOnMobile(BuildContext context, Account account) {
    final accountBloc = context.read<AccountBloc>();
    final categoryCubit = context.read<CategoryCubit?>();
    final txBloc = context.read<TransactionBloc?>();

    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => MultiBlocProvider(
          providers: [
            BlocProvider<AccountBloc>.value(value: accountBloc),
            if (categoryCubit != null)
              BlocProvider<CategoryCubit>.value(value: categoryCubit),
            if (txBloc != null)
              BlocProvider<TransactionBloc>.value(value: txBloc),
          ],
          child: AccountDetailPage(accountId: account.id),
        ),
      ),
    );
  }

  void _openCategoriesSheet(BuildContext context) {
    showCategoriesManagementSheet(context);
  }

  @override
  Widget build(BuildContext context) {
    final windowInfo = AdaptiveWindowInfo.of(context);
    final financeColors = Theme.of(context).extension<FinanceColors>()!;
    final txBloc = context.watch<TransactionBloc?>();
    final primaryCurrency = context
        .watch<SettingsCubit?>()
        ?.state
        .settings
        .primaryCurrencyCode;

    return Scaffold(
      appBar: PlainTopBar(
        title: 'Accounts',
        actions: [
          IconButton(
            key: const Key('open_categories_sheet_button'),
            style: IconButton.styleFrom(
              backgroundColor: financeColors.surfaceContainerLow,
              foregroundColor: financeColors.onSurface,
            ),
            icon: const Icon(Icons.category_outlined, size: 20),
            tooltip: 'Manage Categories',
            onPressed: () => _openCategoriesSheet(context),
          ),
          IconButton(
            key: const Key('accounts_search_button'),
            style: IconButton.styleFrom(
              backgroundColor: financeColors.surfaceContainerLow,
              foregroundColor: financeColors.onSurface,
            ),
            tooltip: 'Search Accounts',
            onPressed: () {
              setState(() {
                _isSearching = !_isSearching;
                if (!_isSearching) _searchQuery = '';
              });
            },
            icon: Icon(
              _isSearching ? Icons.close_rounded : Icons.search_rounded,
              size: 20,
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      floatingActionButton: FilledButton.icon(
        key: const Key('add_account_button'),
        style: FilledButton.styleFrom(
          backgroundColor: financeColors.brandCoral,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
          ),
          elevation: 2,
          shadowColor: financeColors.brandCoral.withValues(alpha: 0.4),
        ),
        onPressed: () => _openAddAccountForm(context),
        icon: const Icon(Icons.add, size: 18),
        label: const Text(
          'Add Account',
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        child: BlocBuilder<AccountBloc, AccountState>(
          builder: (context, state) {
            return AdaptiveSplitView(
              primaryPane: _AccountsMasterPane(
                state: state,
                isSearching: _isSearching,
                searchQuery: _searchQuery,
                onSearchChanged: (q) => setState(() => _searchQuery = q),
                monthlyNetCashflow: AccountsMonthMetrics.monthlyNetCashflow(
                  transactions: txBloc?.state.allTransactions ?? const [],
                  primaryCurrencyCode: primaryCurrency,
                ),
                onSelectAccount: (account) {
                  context.read<AccountBloc>().add(
                        AccountEvent.selected(account.id),
                      );
                  if (!windowInfo.showTwoPanes) {
                    _openAccountDetailOnMobile(context, account);
                  }
                },
                onCreateAccount: () => _openAddAccountForm(context),
              ),
              secondaryPane: _AccountsSecondaryDetailPane(
                selectedAccount: state.selectedAccount,
              ),
            );
          },
        ),
      ),
    );
  }
}

class _AccountsMasterPane extends StatelessWidget {
  const _AccountsMasterPane({
    required this.state,
    required this.isSearching,
    required this.searchQuery,
    required this.onSearchChanged,
    required this.onSelectAccount,
    required this.onCreateAccount,
    this.monthlyNetCashflow,
  });

  final AccountState state;
  final bool isSearching;
  final String searchQuery;
  final ValueChanged<String> onSearchChanged;
  final ValueChanged<Account> onSelectAccount;
  final VoidCallback onCreateAccount;
  final Money? monthlyNetCashflow;

  bool _matchesSearch(Account account) {
    final q = searchQuery.trim().toLowerCase();
    if (q.isEmpty) return true;
    return account.name.toLowerCase().contains(q) ||
        account.type.label.toLowerCase().contains(q);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final financeColors = Theme.of(context).extension<FinanceColors>()!;

    final visibleAssets = state.assetAccounts.where(_matchesSearch).toList();
    final visibleLiabilities =
        state.liabilityAccounts.where(_matchesSearch).toList();

    final primaryCurrency = context
            .watch<SettingsCubit?>()
            ?.state
            .settings
            .primaryCurrencyCode ??
        state.primaryCurrencyCode;
    final netWorth = state.totalNetWorthIn(primaryCurrency);
    final hasMixedCurrencies =
        state.hasAccountsOutsideCurrency(primaryCurrency);
    final monthlyDelta = monthlyNetCashflow ??
        Money.zero(currencyCode: primaryCurrency);

    final priorNetWorthMajor =
        (netWorth.majorAmount - monthlyDelta.majorAmount).abs();
    final deltaPct = monthlyDelta.isZero
        ? 0.0
        : (priorNetWorthMajor > 0
            ? ((monthlyDelta.majorAmount / priorNetWorthMajor) * 100.0)
                .clamp(-99.9, 999.9)
            : 0.0);

    return ListView(
      padding: const EdgeInsets.only(
        bottom: AdaptiveScaffoldShell.contentBottomInset,
      ),
      children: [
        if (isSearching) ...[
          TextField(
            key: const Key('accounts_search_field'),
            autofocus: true,
            decoration: InputDecoration(
              hintText: 'Filter accounts by name or type...',
              prefixIcon: const Icon(Icons.search, size: 20),
              filled: true,
              fillColor: financeColors.surfaceContainerLowest,
              isDense: true,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: financeColors.outlineVariant),
              ),
            ),
            onChanged: onSearchChanged,
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        if (hasMixedCurrencies) ...[
          SurfaceCard(
            key: const Key('accounts_mixed_currency_banner'),
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Text(
              'Some accounts use a different currency than $primaryCurrency. '
              'Totals only include $primaryCurrency accounts. '
              'Transfers across currencies are blocked.',
              style: textTheme.bodySmall?.copyWith(
                color: financeColors.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        NetWorthHeroHeader(
          totalNetWorth: netWorth,
          monthlyChangeAmount: monthlyDelta,
          monthlyChangePercent: deltaPct,
          balanceKey: const Key('net_worth_amount_text'),
        ),
        const SizedBox(height: AppSpacing.lg),
        if (state.activeAccounts.isEmpty && state.archivedAccounts.isEmpty)
          SurfaceCard(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.account_balance_wallet_outlined,
                  size: 48,
                  color: financeColors.onSurface,
                ),
                const SizedBox(height: 12),
                Text(
                  'No accounts yet',
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Add your Bank Account, Savings, Investment, or Credit Card to start tracking.',
                  style: textTheme.bodyMedium?.copyWith(
                    color: financeColors.onSurfaceVariant,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                FilledButton.tonalIcon(
                  onPressed: onCreateAccount,
                  icon: const Icon(Icons.add),
                  label: const Text('Create First Account'),
                ),
              ],
            ),
          )
        else ...[
          if (visibleAssets.isNotEmpty) ...[
            AccountGroupSection(
              title: 'Assets',
              groupTotal: state.totalAssetsIn(primaryCurrency),
              accounts: visibleAssets,
              selectedAccountId: state.selectedAccount?.id,
              onAccountTap: onSelectAccount,
            ),
            const SizedBox(height: AppSpacing.lg),
          ],
          if (visibleLiabilities.isNotEmpty)
            AccountGroupSection(
              title: 'Liabilities',
              groupTotal: state.signedTotalLiabilitiesIn(primaryCurrency),
              accounts: visibleLiabilities,
              selectedAccountId: state.selectedAccount?.id,
              onAccountTap: onSelectAccount,
            ),
          if (state.archivedAccounts.where(_matchesSearch).isNotEmpty) ...[
            const SizedBox(height: AppSpacing.lg),
            AccountGroupSection(
              title: 'Archived',
              groupTotal: Money.zero(currencyCode: primaryCurrency),
              accounts: state.archivedAccounts.where(_matchesSearch).toList(),
              selectedAccountId: state.selectedAccount?.id,
              onAccountTap: onSelectAccount,
            ),
          ],
        ],
      ],
    );
  }
}

class _AccountsSecondaryDetailPane extends StatelessWidget {
  const _AccountsSecondaryDetailPane({
    required this.selectedAccount,
  });

  final Account? selectedAccount;

  @override
  Widget build(BuildContext context) {
    if (selectedAccount == null) {
      return const SurfaceCard(
        child: Center(
          child: Text('Select an account to view balance history & activity.'),
        ),
      );
    }

    return AccountDetailView(account: selectedAccount!);
  }
}
