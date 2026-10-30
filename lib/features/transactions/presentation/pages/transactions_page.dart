import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:ispend/core/responsive/adaptive_layout.dart';
import 'package:ispend/core/responsive/adaptive_window_info.dart';
import 'package:ispend/core/theme/app_theme.dart';
import 'package:ispend/core/widgets/finance_icon_registry.dart';
import 'package:ispend/core/widgets/horizontal_week_calendar_strip.dart';
import 'package:ispend/core/widgets/plain_top_bar.dart';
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

class TransactionsPage extends StatefulWidget {
  const TransactionsPage({super.key});

  @override
  State<TransactionsPage> createState() => _TransactionsPageState();
}

class _TransactionsPageState extends State<TransactionsPage> {
  DateTime _selectedCalendarDate = DateTime.now();

  void _openTransactionForm(
    BuildContext context, {
    required List<Account> accounts,
    required List<Category> categories,
    TransactionEntity? existing,
  }) {
    if (accounts.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Please create an account first before adding transactions.',
          ),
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
      appBar: PlainTopBar(
        title: 'Expenses',
        actions: [
          IconButton(
            key: const Key('add_transaction_button'),
            tooltip: 'Add Transaction',
            onPressed: () => _openTransactionForm(
              context,
              accounts: accountState.accounts,
              categories: categoryState.categories,
            ),
            icon: const Icon(Icons.add_circle_outline_rounded),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        child: BlocBuilder<TransactionBloc, TransactionState>(
          builder: (context, txState) {
            return AdaptiveSplitView(
              primaryPane: _TransactionsMasterPane(
                txState: txState,
                accountState: accountState,
                categoryState: categoryState,
                selectedDate: _selectedCalendarDate,
                onDateSelected: (date) {
                  setState(() => _selectedCalendarDate = date);
                },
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
    required this.selectedDate,
    required this.onDateSelected,
    required this.onSelectTransaction,
  });

  final TransactionState txState;
  final AccountState accountState;
  final CategoryState categoryState;
  final DateTime selectedDate;
  final ValueChanged<DateTime> onDateSelected;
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

    return ListView(
      children: [
        HorizontalWeekCalendarStrip(
          selectedDate: selectedDate,
          onDateSelected: onDateSelected,
          onPreviousMonth: () => onDateSelected(
            DateTime(selectedDate.year, selectedDate.month - 1, 1),
          ),
          onNextMonth: () => onDateSelected(
            DateTime(selectedDate.year, selectedDate.month + 1, 1),
          ),
        ),
        const SizedBox(height: 16),
        // Dual Purple & Coral Summary Cards matching Screen 2
        Row(
          children: [
            Expanded(
              child: _ColoredSummaryBankCard(
                title: 'Total Salary',
                amount: txState.filteredTotalIncome.format(),
                color: financeColors.brandPurple,
                accountLabel: accountState.selectedAccount?.name ?? 'Bank Account',
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _ColoredSummaryBankCard(
                title: 'Total Expense',
                amount: txState.filteredTotalExpense.format(),
                color: financeColors.brandCoral,
                accountLabel: accountState.selectedAccount?.name ?? 'Bank Account',
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: financeColors.softSurface,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                key: const Key('tx_search_field'),
                decoration: InputDecoration(
                  hintText: 'Search payee or notes...',
                  prefixIcon: Icon(
                    Icons.search,
                    size: 20,
                    color: financeColors.mutedText,
                  ),
                  filled: true,
                  fillColor: Colors.white,
                  isDense: true,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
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
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Expenses',
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              '${transactions.length} items',
              style: TextStyle(
                color: financeColors.mutedText,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (transactions.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'No transactions match the current filter.',
                style: textTheme.bodyMedium?.copyWith(
                  color: financeColors.mutedText,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          )
        else
          for (final tx in transactions) ...[
            Builder(
              builder: (context) {
                final isSelected = txState.selectedTransaction?.id == tx.id;
                final category = tx.categoryId != null
                    ? categoriesById[tx.categoryId]
                    : null;
                final sourceAcc = accountsById[tx.accountId];
                final destAcc = tx.destinationAccountId != null
                    ? accountsById[tx.destinationAccountId]
                    : null;

                final amountColor = switch (tx.type) {
                  TransactionType.expense => financeColors.brandCoral,
                  TransactionType.income => financeColors.income,
                  TransactionType.transfer => financeColors.brandPurple,
                };

                final subtitleText = tx.type.isTransfer
                    ? '${sourceAcc?.name ?? 'Account'} → ${destAcc?.name ?? 'Account'}'
                    : '${category?.name ?? 'Uncategorized'} • ${sourceAcc?.name ?? 'Account'}';

                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Card(
                    color: isSelected
                        ? colorScheme.primary.withValues(alpha: 0.08)
                        : financeColors.softSurface,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: () => onSelectTransaction(tx),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          children: [
                            Container(
                              width: 42,
                              height: 42,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                tx.type.isTransfer
                                    ? Icons.swap_horiz
                                    : FinanceIconRegistry.fromKey(
                                        category?.iconKey ?? 'category',
                                      ),
                                size: 20,
                                color: amountColor,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    tx.title,
                                    style: textTheme.titleSmall?.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  Text(
                                    subtitleText,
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
                                tx.amount.format(),
                                overflow: TextOverflow.ellipsis,
                                style: textTheme.titleSmall?.copyWith(
                                  color: financeColors.income,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
      ],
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
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.25),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  title,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              const Icon(
                Icons.more_vert,
                color: Colors.white70,
                size: 16,
              ),
            ],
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
          const SizedBox(height: 18),
          Row(
            children: [
              const Icon(
                Icons.credit_card_rounded,
                color: Colors.white,
                size: 18,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      accountLabel,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const Text(
                      '**** **** 1965',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
            ],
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
