import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:ispend/core/responsive/adaptive_layout.dart';
import 'package:ispend/core/responsive/adaptive_window_info.dart';
import 'package:ispend/core/theme/app_theme.dart';
import 'package:ispend/core/widgets/finance_icon_registry.dart';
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
      appBar: AppBar(
        title: const Text('Accounts & Categories'),
        actions: [
          if (!windowInfo.showTwoPanes)
            IconButton(
              key: const Key('open_categories_sheet_button'),
              icon: const Icon(Icons.category_outlined),
              tooltip: 'Manage Categories',
              onPressed: () => _openCategoriesSheet(context),
            ),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FilledButton.icon(
              key: const Key('add_account_button'),
              onPressed: () => _openAccountForm(context),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Add Account'),
            ),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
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
        Card(
          color: colorScheme.primaryContainer.withValues(alpha: 0.45),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Total Net Worth', style: textTheme.labelLarge),
                const SizedBox(height: 4),
                Text(
                  state.totalNetWorth.format(),
                  key: const Key('net_worth_amount_text'),
                  style: textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _MetricTile(
                        label: 'Assets',
                        value: state.totalAssets.format(),
                        color: financeColors.income,
                      ),
                    ),
                    Expanded(
                      child: _MetricTile(
                        label: 'Liabilities',
                        value: state.totalLiabilities.format(),
                        color: financeColors.expense,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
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
                            style: textTheme.bodyMedium,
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
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final account = state.accounts[index];
                    final isSelected =
                        state.selectedAccount?.id == account.id;
                    final utilization = account.creditUtilizationRatio;

                    return Card(
                      color: isSelected
                          ? colorScheme.secondaryContainer.withValues(alpha: 0.4)
                          : null,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () => onSelectAccount(account),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  CircleAvatar(
                                    radius: 18,
                                    backgroundColor: Color(account.colorValue)
                                        .withValues(alpha: 0.15),
                                    child: Icon(
                                      FinanceIconRegistry.fromKey(
                                        account.iconKey,
                                      ),
                                      size: 18,
                                      color: Color(account.colorValue),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          account.name,
                                          style: textTheme.titleMedium,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        Text(
                                          account.type.label,
                                          style: textTheme.bodySmall,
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
                                      style: textTheme.titleMedium?.copyWith(
                                        fontWeight: FontWeight.bold,
                                        color: account.balance.isNegative
                                            ? financeColors.expense
                                            : null,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              if (utilization != null &&
                                  account.availableCredit != null) ...[
                                const SizedBox(height: 12),
                                LinearProgressIndicator(
                                  value: utilization.clamp(0.0, 1.0),
                                  color: utilization > 0.8
                                      ? financeColors.expense
                                      : financeColors.warning,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Available Credit: ${account.availableCredit!.format()} '
                                  '(${(utilization * 100).toStringAsFixed(0)}% used)',
                                  style: textTheme.bodySmall,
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
                          style: textTheme.titleLarge,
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

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: textTheme.bodySmall),
        Text(
          value,
          style: textTheme.titleMedium?.copyWith(
            color: color,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
