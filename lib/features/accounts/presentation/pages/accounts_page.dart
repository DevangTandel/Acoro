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
import 'package:ispend/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:ispend/features/transactions/domain/entities/transaction_entity.dart';
import 'package:ispend/features/transactions/presentation/bloc/transaction_bloc.dart';

class AccountsPage extends StatefulWidget {
  const AccountsPage({super.key});

  @override
  State<AccountsPage> createState() => _AccountsPageState();
}

class _AccountsPageState extends State<AccountsPage> {
  bool _isSearching = false;
  String _searchQuery = '';
  _MonthCashflowMemo? _cashflowMemo;

  /// This month's net, reused until the ledger, currency, or local day changes.
  Money _monthlyNetCashflow({
    required List<TransactionEntity> transactions,
    required String? primaryCurrencyCode,
  }) {
    final today = DateTime.now();
    final day = DateTime(today.year, today.month, today.day);
    final cached = _cashflowMemo;
    if (cached != null &&
        cached.transactions == transactions &&
        cached.primaryCurrencyCode == primaryCurrencyCode &&
        cached.day == day) {
      return cached.cashflow;
    }

    final cashflow = AccountsMonthMetrics.monthlyNetCashflow(
      transactions: transactions,
      primaryCurrencyCode: primaryCurrencyCode,
    );
    _cashflowMemo = _MonthCashflowMemo(
      transactions: transactions,
      primaryCurrencyCode: primaryCurrencyCode,
      day: day,
      cashflow: cashflow,
    );
    return cashflow;
  }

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

  @override
  Widget build(BuildContext context) {
    final windowInfo = AdaptiveWindowInfo.of(context);
    final financeColors = Theme.of(context).extension<FinanceColors>()!;
    final txBloc = context.watch<TransactionBloc?>();
    final settingsCurrencyCode = context.select<SettingsCubit?, String?>(
      (cubit) => cubit?.state.settings.primaryCurrencyCode,
    );
    final transactions =
        txBloc?.state.allTransactions ?? const <TransactionEntity>[];

    return Scaffold(
      appBar: PlainTopBar(
        title: 'Accounts',
        actions: [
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
                settingsCurrencyCode: settingsCurrencyCode,
                monthlyNetCashflow: _monthlyNetCashflow(
                  transactions: transactions,
                  primaryCurrencyCode: settingsCurrencyCode,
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
    this.settingsCurrencyCode,
    this.monthlyNetCashflow,
  });

  final AccountState state;
  final bool isSearching;
  final String searchQuery;
  final ValueChanged<String> onSearchChanged;
  final ValueChanged<Account> onSelectAccount;
  final VoidCallback onCreateAccount;
  final String? settingsCurrencyCode;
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
    final visibleLiabilities = state.liabilityAccounts
        .where(_matchesSearch)
        .toList();

    final primaryCurrency = settingsCurrencyCode ?? state.primaryCurrencyCode;
    final netWorth = state.totalNetWorthIn(primaryCurrency);
    final hasMixedCurrencies = state.hasAccountsOutsideCurrency(
      primaryCurrency,
    );
    final monthlyDelta =
        monthlyNetCashflow ?? Money.zero(currencyCode: primaryCurrency);

    final priorNetWorthMajor = (netWorth.majorAmount - monthlyDelta.majorAmount)
        .abs();
    final deltaPct = monthlyDelta.isZero
        ? 0.0
        : (priorNetWorthMajor > 0
              ? ((monthlyDelta.majorAmount / priorNetWorthMajor) * 100.0).clamp(
                  -99.9,
                  999.9,
                )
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
          primaryCurrencyCode: primaryCurrency,
          monthlyChangeAmount: monthlyDelta,
          monthlyChangePercent: deltaPct,
          assetsTotal: state.totalAssetsIn(primaryCurrency),
          liabilitiesTotal: state.signedTotalLiabilitiesIn(primaryCurrency),
          assetCount: state.assetAccounts.length,
          liabilityCount: state.liabilityAccounts.length,
          balanceKey: const Key('net_worth_amount_text'),
        ),
        const SizedBox(height: AppSpacing.md),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            key: const Key('add_account_button'),
            style: FilledButton.styleFrom(
              backgroundColor: financeColors.brandCoral,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
              ),
              elevation: 0,
            ),
            onPressed: onCreateAccount,
            icon: const Icon(Icons.add, size: 18),
            label: const Text(
              'Add Account',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        if (state.activeAccounts.isEmpty && state.archivedAccounts.isEmpty)
          SurfaceCard(
            borderRadius: AppSpacing.radiusLg,
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        financeColors.brandPurple.withValues(alpha: 0.18),
                        financeColors.brandCoral.withValues(alpha: 0.14),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Icon(
                    Icons.account_balance_wallet_outlined,
                    size: 30,
                    color: financeColors.brandPurple,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'No accounts yet',
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Add a bank, savings, investment, or credit card to start tracking.',
                  style: textTheme.bodyMedium?.copyWith(
                    color: financeColors.onSurfaceVariant,
                  ),
                  textAlign: TextAlign.center,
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
              primaryCurrencyCode: primaryCurrency,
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
              primaryCurrencyCode: primaryCurrency,
              selectedAccountId: state.selectedAccount?.id,
              onAccountTap: onSelectAccount,
            ),
          if (state.archivedAccounts.where(_matchesSearch).isNotEmpty) ...[
            const SizedBox(height: AppSpacing.lg),
            AccountGroupSection(
              title: 'Archived',
              groupTotal: Money.zero(currencyCode: primaryCurrency),
              accounts: state.archivedAccounts.where(_matchesSearch).toList(),
              primaryCurrencyCode: primaryCurrency,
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
  const _AccountsSecondaryDetailPane({required this.selectedAccount});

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

class _MonthCashflowMemo {
  const _MonthCashflowMemo({
    required this.transactions,
    required this.primaryCurrencyCode,
    required this.day,
    required this.cashflow,
  });

  final List<TransactionEntity> transactions;
  final String? primaryCurrencyCode;
  final DateTime day;
  final Money cashflow;
}
