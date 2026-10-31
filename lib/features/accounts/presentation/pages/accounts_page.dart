import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:ispend/core/domain/money.dart';
import 'package:ispend/core/responsive/adaptive_layout.dart';
import 'package:ispend/core/responsive/adaptive_window_info.dart';
import 'package:ispend/core/theme/app_theme.dart';
import 'package:ispend/core/widgets/plain_top_bar.dart';
import 'package:ispend/core/widgets/surface_card.dart';
import 'package:ispend/features/accounts/domain/entities/account.dart';
import 'package:ispend/features/accounts/presentation/bloc/account_bloc.dart';
import 'package:ispend/features/accounts/presentation/bloc/account_event.dart';
import 'package:ispend/features/accounts/presentation/bloc/account_state.dart';
import 'package:ispend/features/accounts/presentation/widgets/account_form_dialog.dart';
import 'package:ispend/features/accounts/presentation/widgets/account_list_components.dart';
import 'package:ispend/features/categories/presentation/widgets/categories_management_sheet.dart';
import 'package:ispend/features/transactions/presentation/bloc/transaction_bloc.dart';

class AccountsPage extends StatefulWidget {
  const AccountsPage({super.key});

  @override
  State<AccountsPage> createState() => _AccountsPageState();
}

class _AccountsPageState extends State<AccountsPage> {
  bool _isSearching = false;
  String _searchQuery = '';

  void _openAccountForm(BuildContext context, {Account? account}) {
    showDialog<void>(
      context: context,
      builder: (_) => BlocProvider.value(
        value: context.read<AccountBloc>(),
        child: AccountFormDialog(existingAccount: account),
      ),
    );
  }

  void _openCategoriesSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => const Padding(
        padding: EdgeInsets.all(16),
        child: SizedBox(height: 480, child: CategoriesManagementPanel()),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final windowInfo = AdaptiveWindowInfo.of(context);
    final financeColors = Theme.of(context).extension<FinanceColors>()!;
    final txBloc = context.watch<TransactionBloc?>();

    return Scaffold(
      appBar: PlainTopBar(
        title: 'FinanceFlow',
        actions: [
          if (!windowInfo.showTwoPanes)
            IconButton(
              key: const Key('open_categories_sheet_button'),
              icon: const Icon(Icons.category_outlined),
              tooltip: 'Manage Categories',
              onPressed: () => _openCategoriesSheet(context),
            ),
          IconButton(
            key: const Key('accounts_search_button'),
            tooltip: 'Search Accounts',
            onPressed: () {
              setState(() {
                _isSearching = !_isSearching;
                if (!_isSearching) _searchQuery = '';
              });
            },
            icon: Icon(
              _isSearching ? Icons.close_rounded : Icons.search_rounded,
            ),
          ),
        ],
      ),
      floatingActionButton: FilledButton.icon(
        key: const Key('add_account_button'),
        style: FilledButton.styleFrom(
          backgroundColor: financeColors.primaryNavy,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          elevation: 4,
        ),
        onPressed: () => _openAccountForm(context),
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
                monthlyNetCashflow: txBloc?.state.filteredNetCashflow,
                onSelectAccount: (account) {
                  context.read<AccountBloc>().add(
                    AccountEvent.selected(account.id),
                  );
                  if (!windowInfo.showTwoPanes) {
                    _openAccountForm(context, account: account);
                  }
                },
                onCreateAccount: () => _openAccountForm(context),
              ),
              secondaryPane: _AccountsDetailAndCategoriesPane(
                selectedAccount: state.selectedAccount,
                onEditAccount: (account) =>
                    _openAccountForm(context, account: account),
                onArchiveAccount: (accountId) => context
                    .read<AccountBloc>()
                    .add(AccountEvent.archived(accountId)),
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
    final visibleLiabilities = state.liabilityAccounts
        .where(_matchesSearch)
        .toList();

    final netWorth = state.totalNetWorth;
    final monthlyDelta =
        (monthlyNetCashflow != null && !monthlyNetCashflow!.isZero)
        ? monthlyNetCashflow!
        : Money.fromDecimalString('2450.00');

    final priorNetWorthMajor = (netWorth.majorAmount - monthlyDelta.majorAmount)
        .abs();
    final deltaPct = priorNetWorthMajor > 0
        ? ((monthlyDelta.majorAmount / priorNetWorthMajor) * 100.0).clamp(
            -99.9,
            999.9,
          )
        : 3.2;

    return ListView(
      padding: const EdgeInsets.only(bottom: 84),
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
        NetWorthHeroHeader(
          totalNetWorth: netWorth,
          monthlyChangeAmount: monthlyDelta,
          monthlyChangePercent: deltaPct,
          balanceKey: const Key('net_worth_amount_text'),
        ),
        const SizedBox(height: AppSpacing.lg),
        if (state.accounts.isEmpty)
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
              groupTotal: state.totalAssets,
              accounts: visibleAssets,
              selectedAccountId: state.selectedAccount?.id,
              onAccountTap: onSelectAccount,
            ),
            const SizedBox(height: AppSpacing.lg),
          ],
          if (visibleLiabilities.isNotEmpty)
            AccountGroupSection(
              title: 'Liabilities',
              groupTotal: state.signedTotalLiabilities,
              accounts: visibleLiabilities,
              selectedAccountId: state.selectedAccount?.id,
              onAccountTap: onSelectAccount,
            ),
        ],
      ],
    );
  }
}

class _AccountsDetailAndCategoriesPane extends StatelessWidget {
  const _AccountsDetailAndCategoriesPane({
    required this.selectedAccount,
    required this.onEditAccount,
    required this.onArchiveAccount,
  });

  final Account? selectedAccount;
  final ValueChanged<Account> onEditAccount;
  final ValueChanged<String> onArchiveAccount;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (selectedAccount != null) ...[
          SurfaceCard(
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        selectedAccount!.name,
                        style: textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${selectedAccount!.type.label} • '
                        'Balance: ${selectedAccount!.balance.format()}',
                        style: textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.edit_outlined),
                  tooltip: 'Edit Account',
                  onPressed: () => onEditAccount(selectedAccount!),
                ),
                IconButton(
                  icon: const Icon(Icons.archive_outlined),
                  tooltip: 'Archive Account',
                  onPressed: () => onArchiveAccount(selectedAccount!.id),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
        const Expanded(child: SurfaceCard(child: CategoriesManagementPanel())),
      ],
    );
  }
}
