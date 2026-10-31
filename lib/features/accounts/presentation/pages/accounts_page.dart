import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:ispend/core/responsive/adaptive_layout.dart';
import 'package:ispend/core/responsive/adaptive_window_info.dart';
import 'package:ispend/core/theme/app_theme.dart';
import 'package:ispend/core/widgets/finance_icon_registry.dart';
import 'package:ispend/core/widgets/hero_bank_balance_card.dart';
import 'package:ispend/core/widgets/plain_top_bar.dart';
import 'package:ispend/features/accounts/domain/entities/account.dart';
import 'package:ispend/features/accounts/presentation/bloc/account_bloc.dart';
import 'package:ispend/features/accounts/presentation/bloc/account_event.dart';
import 'package:ispend/features/accounts/presentation/bloc/account_state.dart';
import 'package:ispend/features/accounts/presentation/widgets/account_form_dialog.dart';
import 'package:ispend/features/categories/presentation/widgets/categories_management_sheet.dart';

class AccountsPage extends StatelessWidget {
  const AccountsPage({super.key});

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
        child: SizedBox(
          height: 480,
          child: CategoriesManagementPanel(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final windowInfo = AdaptiveWindowInfo.of(context);

    return Scaffold(
      appBar: PlainTopBar(
        title: 'Accounts',
        actions: [
          if (!windowInfo.showTwoPanes)
            IconButton(
              key: const Key('open_categories_sheet_button'),
              icon: const Icon(Icons.category_outlined),
              tooltip: 'Manage Categories',
              onPressed: () => _openCategoriesSheet(context),
            ),
          IconButton(
            key: const Key('add_account_button'),
            tooltip: 'Add Account',
            onPressed: () => _openAccountForm(context),
            icon: const Icon(Icons.add_circle_outline_rounded),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        child: BlocBuilder<AccountBloc, AccountState>(
          builder: (context, state) {
            return AdaptiveSplitView(
              primaryPane: _AccountsMasterPane(
                state: state,
                onSelectAccount: (account) {
                  context
                      .read<AccountBloc>()
                      .add(AccountEvent.selected(account.id));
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
    required this.onSelectAccount,
    required this.onCreateAccount,
  });

  final AccountState state;
  final ValueChanged<Account> onSelectAccount;
  final VoidCallback onCreateAccount;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final financeColors = Theme.of(context).extension<FinanceColors>()!;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        HeroBankBalanceCard(
          formattedBalance: state.totalNetWorth.format(),
          balanceKey: const Key('net_worth_amount_text'),
          label: 'Total Net Worth',
        ),
        const SizedBox(height: 16),
        Expanded(
          child: state.accounts.isEmpty
              ? Card(
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.account_balance_wallet_outlined,
                            size: 48,
                            color: colorScheme.primary,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'No accounts yet',
                            style: textTheme.titleMedium,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Add your Cash wallet, Bank Account, or Credit Card to start tracking.',
                            style: textTheme.bodyMedium?.copyWith(
                              color: financeColors.mutedText,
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
                    ),
                  ),
                )
              : ListView.separated(
                  itemCount: state.accounts.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final account = state.accounts[index];
                    final isSelected =
                        state.selectedAccount?.id == account.id;
                    final utilization = account.creditUtilizationRatio;

                    return Card(
                      color: isSelected
                          ? colorScheme.primary.withValues(alpha: 0.08)
                          : financeColors.softSurface,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(20),
                        onTap: () => onSelectAccount(account),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: 42,
                                    height: 42,
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Icon(
                                      FinanceIconRegistry.fromKey(
                                        account.iconKey,
                                      ),
                                      size: 20,
                                      color: financeColors.brandPurple,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          account.name,
                                          style: textTheme.titleSmall?.copyWith(
                                            fontWeight: FontWeight.w700,
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        Text(
                                          account.type.label,
                                          style: textTheme.bodySmall?.copyWith(
                                            color: financeColors.mutedText,
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Flexible(
                                    child: Text(
                                      account.balance.format(),
                                      overflow: TextOverflow.ellipsis,
                                      style: textTheme.titleSmall?.copyWith(
                                        fontWeight: FontWeight.w800,
                                        color: account.balance.isNegative
                                            ? financeColors.brandCoral
                                            : financeColors.income,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              if (utilization != null &&
                                  account.availableCredit != null) ...[
                                const SizedBox(height: 12),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(6),
                                  child: LinearProgressIndicator(
                                    value: utilization.clamp(0.0, 1.0),
                                    minHeight: 8,
                                    backgroundColor: Colors.white,
                                    color: utilization > 0.8
                                        ? financeColors.brandCoral
                                        : financeColors.brandPurple,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'Available Credit: ${account.availableCredit!.format()} '
                                  '(${(utilization * 100).toStringAsFixed(0)}% used)',
                                  style: textTheme.bodySmall?.copyWith(
                                    color: financeColors.mutedText,
                                  ),
                                ),
                              ],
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
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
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
          ),
          const SizedBox(height: 12),
        ],
        const Expanded(
          child: Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: CategoriesManagementPanel(),
            ),
          ),
        ),
      ],
    );
  }
}
