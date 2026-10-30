import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:ispend/core/responsive/adaptive_layout.dart';
import 'package:ispend/core/responsive/adaptive_window_info.dart';
import 'package:ispend/core/theme/app_theme.dart';
import 'package:ispend/core/widgets/finance_icon_registry.dart';
import 'package:ispend/features/accounts/domain/entities/account.dart';
import 'package:ispend/features/accounts/presentation/bloc/account_bloc.dart';
import 'package:ispend/features/accounts/presentation/bloc/account_state.dart';
import 'package:ispend/features/categories/domain/entities/category.dart';
import 'package:ispend/features/categories/presentation/cubit/category_cubit.dart';
import 'package:ispend/features/categories/presentation/cubit/category_state.dart';
import 'package:ispend/features/transactions/domain/entities/transaction_entity.dart';
import 'package:ispend/features/transactions/presentation/bloc/transaction_bloc.dart';
import 'package:ispend/features/transactions/presentation/bloc/transaction_event.dart';
import 'package:ispend/features/transactions/presentation/bloc/transaction_state.dart';
import 'package:ispend/features/transactions/presentation/widgets/transaction_form_dialog.dart';

class TransactionsPage extends StatelessWidget {
  const TransactionsPage({super.key});

  void _openTransactionForm(
    BuildContext context, {
    required List<Account> accounts,
    required List<Category> categories,
    TransactionEntity? existing,
  }) {
    if (accounts.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please create an account first before adding transactions.'),
        ),
      );
      return;
    }

    showDialog<void>(
      context: context,
      builder: (_) => BlocProvider.value(
        value: context.read<TransactionBloc>(),
        child: TransactionFormDialog(
          accounts: accounts,
          categories: categories,
          existingTransaction: existing,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final windowInfo = AdaptiveWindowInfo.of(context);
    final accountState = context.watch<AccountBloc>().state;
    final categoryState = context.watch<CategoryCubit>().state;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Transactions'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FilledButton.icon(
              key: const Key('add_transaction_button'),
              onPressed: () => _openTransactionForm(
                context,
                accounts: accountState.accounts,
                categories: categoryState.categories,
              ),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Add Transaction'),
            ),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: BlocBuilder<TransactionBloc, TransactionState>(
          builder: (context, txState) {
            return AdaptiveSplitView(
              primaryPane: _TransactionsMasterPane(
                txState: txState,
                accountState: accountState,
                categoryState: categoryState,
                onSelectTransaction: (tx) {
                  context
                      .read<TransactionBloc>()
                      .add(TransactionEvent.selected(tx.id));
                  if (!windowInfo.showTwoPanes) {
                    _openTransactionForm(
                      context,
                      accounts: accountState.accounts,
                      categories: categoryState.categories,
                      existing: tx,
                    );
                  }
                },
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
                onDelete: (txId) => context
                    .read<TransactionBloc>()
                    .add(TransactionEvent.deleted(txId)),
              ),
            );
          },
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
    required this.onSelectTransaction,
  });

  final TransactionState txState;
  final AccountState accountState;
  final CategoryState categoryState;
  final ValueChanged<TransactionEntity> onSelectTransaction;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final financeColors = Theme.of(context).extension<FinanceColors>()!;
    final transactions = txState.filteredTransactions;

    final accountsById = {
      for (final a in accountState.accounts) a.id: a,
    };
    final categoriesById = {
      for (final c in categoryState.categories) c.id: c,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  key: const Key('tx_search_field'),
                  decoration: const InputDecoration(
                    hintText: 'Search payee or notes...',
                    prefixIcon: Icon(Icons.search, size: 20),
                    isDense: true,
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (query) => context
                      .read<TransactionBloc>()
                      .add(TransactionEvent.searchQueryChanged(query)),
                ),
                const SizedBox(height: 8),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: SegmentedButton<TransactionType?>(
                    showSelectedIcon: false,
                    segments: const [
                      ButtonSegment(value: null, label: Text('All')),
                      ButtonSegment(
                        value: TransactionType.expense,
                        label: Text('Expense'),
                      ),
                      ButtonSegment(
                        value: TransactionType.income,
                        label: Text('Income'),
                      ),
                      ButtonSegment(
                        value: TransactionType.transfer,
                        label: Text('Transfer'),
                      ),
                    ],
                    selected: {txState.filter.type},
                    onSelectionChanged: (sel) => context
                        .read<TransactionBloc>()
                        .add(TransactionEvent.typeFilterChanged(sel.first)),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: transactions.isEmpty
              ? Card(
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        'No transactions match the current filter.',
                        style: textTheme.bodyMedium,
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                )
              : ListView.separated(
                  itemCount: transactions.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final tx = transactions[index];
                    final isSelected =
                        txState.selectedTransaction?.id == tx.id;
                    final category =
                        tx.categoryId != null ? categoriesById[tx.categoryId] : null;
                    final sourceAcc = accountsById[tx.accountId];
                    final destAcc = tx.destinationAccountId != null
                        ? accountsById[tx.destinationAccountId]
                        : null;

                    final amountColor = switch (tx.type) {
                      TransactionType.expense => financeColors.expense,
                      TransactionType.income => financeColors.income,
                      TransactionType.transfer => financeColors.transfer,
                    };

                    final amountPrefix = switch (tx.type) {
                      TransactionType.expense => '-',
                      TransactionType.income => '+',
                      TransactionType.transfer => '⇄ ',
                    };

                    final subtitleText = tx.type.isTransfer
                        ? '${sourceAcc?.name ?? 'Account'} → ${destAcc?.name ?? 'Account'}'
                        : '${category?.name ?? 'Uncategorized'} • ${sourceAcc?.name ?? 'Account'}';

                    return Card(
                      color: isSelected
                          ? colorScheme.secondaryContainer.withValues(alpha: 0.4)
                          : null,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () => onSelectTransaction(tx),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Row(
                            children: [
                              CircleAvatar(
                                radius: 18,
                                backgroundColor: amountColor.withValues(alpha: 0.15),
                                child: Icon(
                                  tx.type.isTransfer
                                      ? Icons.swap_horiz
                                      : FinanceIconRegistry.fromKey(
                                          category?.iconKey ?? 'category',
                                        ),
                                  size: 18,
                                  color: amountColor,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      tx.title,
                                      style: textTheme.titleSmall,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    Text(
                                      subtitleText,
                                      style: textTheme.bodySmall,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  '$amountPrefix${tx.amount.format()}',
                                  overflow: TextOverflow.ellipsis,
                                  style: textTheme.titleSmall?.copyWith(
                                    color: amountColor,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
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
    final category =
        tx.categoryId != null ? categoriesById[tx.categoryId] : null;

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
                Text(
                  tx.title,
                  style: textTheme.headlineSmall,
                ),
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
              tx.amount.format(),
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
          SizedBox(
            width: 110,
            child: Text(label, style: textTheme.bodySmall),
          ),
          Expanded(
            child: Text(value, style: textTheme.bodyMedium),
          ),
        ],
      ),
    );
  }
}
