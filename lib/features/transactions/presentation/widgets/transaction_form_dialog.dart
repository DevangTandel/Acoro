import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:ispend/core/domain/money.dart';
import 'package:ispend/features/accounts/domain/entities/account.dart';
import 'package:ispend/features/categories/domain/entities/category.dart';
import 'package:ispend/features/transactions/domain/entities/transaction_entity.dart';
import 'package:ispend/features/transactions/presentation/bloc/transaction_bloc.dart';
import 'package:ispend/features/transactions/presentation/bloc/transaction_event.dart';

class TransactionFormDialog extends StatefulWidget {
  const TransactionFormDialog({
    required this.accounts,
    required this.categories,
    this.existingTransaction,
    this.initialType,
    this.initialAccountId,
    super.key,
  });

  final List<Account> accounts;
  final List<Category> categories;
  final TransactionEntity? existingTransaction;
  final TransactionType? initialType;
  final String? initialAccountId;

  @override
  State<TransactionFormDialog> createState() => _TransactionFormDialogState();
}

class _TransactionFormDialogState extends State<TransactionFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _amountController;
  late final TextEditingController _noteController;

  late TransactionType _selectedType;
  String? _selectedAccountId;
  String? _selectedDestinationAccountId;
  String? _selectedCategoryId;
  late DateTime _occurredAt;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingTransaction;
    _titleController = TextEditingController(text: existing?.title ?? '');
    _amountController = TextEditingController(
      text: existing != null
          ? existing.amount.majorAmount.toStringAsFixed(2)
          : '',
    );
    _noteController = TextEditingController(text: existing?.note ?? '');

    _selectedType =
        existing?.type ?? widget.initialType ?? TransactionType.expense;
    _selectedAccountId = existing?.accountId ??
        widget.initialAccountId ??
        (widget.accounts.isNotEmpty ? widget.accounts.first.id : null);
    final fallbackDest = widget.accounts
        .where((a) => a.id != _selectedAccountId)
        .firstOrNull;
    _selectedDestinationAccountId =
        existing?.destinationAccountId ?? fallbackDest?.id;

    final matchingCats = _categoriesForType(_selectedType);
    _selectedCategoryId = existing?.categoryId ??
        (matchingCats.isNotEmpty ? matchingCats.first.id : null);
    _occurredAt = existing?.occurredAt ?? DateTime.now().toUtc();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  List<Category> _categoriesForType(TransactionType type) {
    if (type.isTransfer) return const [];
    return widget.categories
        .where(
          (c) => type.isExpense ? c.type.isExpense : c.type.isIncome,
        )
        .toList();
  }

  void _onTypeChanged(TransactionType type) {
    setState(() {
      _selectedType = type;
      final cats = _categoriesForType(type);
      if (cats.isNotEmpty &&
          !cats.any((c) => c.id == _selectedCategoryId)) {
        _selectedCategoryId = cats.first.id;
      }
    });
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_selectedAccountId == null) return;

    final selectedAccount = widget.accounts
        .where((a) => a.id == _selectedAccountId)
        .firstOrNull;
    final accountCurrency = selectedAccount?.balance.currencyCode ?? 'USD';

    final amount = Money.fromDecimalString(
      _amountController.text,
      currencyCode: accountCurrency,
    );
    final bloc = context.read<TransactionBloc>();
    final note =
        _noteController.text.trim().isEmpty ? null : _noteController.text.trim();

    if (widget.existingTransaction != null) {
      final updated = widget.existingTransaction!.copyWith(
        title: _titleController.text.trim(),
        type: _selectedType,
        amount: amount,
        accountId: _selectedAccountId!,
        destinationAccountId:
            _selectedType.isTransfer ? _selectedDestinationAccountId : null,
        categoryId: _selectedType.isTransfer ? null : _selectedCategoryId,
        note: note,
        occurredAt: _occurredAt,
      );
      bloc.add(TransactionEvent.updated(updated));
    } else {
      bloc.add(
        TransactionEvent.created(
          title: _titleController.text.trim(),
          type: _selectedType,
          amount: amount,
          accountId: _selectedAccountId!,
          destinationAccountId:
              _selectedType.isTransfer ? _selectedDestinationAccountId : null,
          categoryId: _selectedType.isTransfer ? null : _selectedCategoryId,
          note: note,
          occurredAt: _occurredAt,
        ),
      );
    }

    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.existingTransaction != null;
    final availableCategories = _categoriesForType(_selectedType);

    return AlertDialog(
      title: Text(isEditing ? 'Edit Transaction' : 'New Transaction'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SegmentedButton<TransactionType>(
                  showSelectedIcon: false,
                  segments: const [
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
                  selected: {_selectedType},
                  onSelectionChanged: (sel) => _onTypeChanged(sel.first),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  key: const Key('tx_title_field'),
                  controller: _titleController,
                  decoration: const InputDecoration(
                    labelText: 'Title / Payee',
                    hintText: 'e.g. Whole Foods, Monthly Rent',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please enter a title';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const Key('tx_amount_field'),
                  controller: _amountController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Amount',
                    prefixText: r'$ ',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Enter an amount';
                    }
                    try {
                      final parsed = Money.fromDecimalString(value);
                      if (!parsed.isPositive) {
                        return 'Amount must be > 0';
                      }
                      return null;
                    } catch (_) {
                      return 'Invalid decimal amount';
                    }
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  key: const Key('tx_source_account_dropdown'),
                  initialValue: _selectedAccountId,
                  decoration: InputDecoration(
                    labelText:
                        _selectedType.isTransfer ? 'From Account' : 'Account',
                    border: const OutlineInputBorder(),
                  ),
                  items: [
                    for (final acc in widget.accounts)
                      DropdownMenuItem(
                        value: acc.id,
                        child: Text('${acc.name} (${acc.balance.format()})'),
                      ),
                  ],
                  onChanged: (value) {
                    setState(() => _selectedAccountId = value);
                  },
                ),
                if (_selectedType.isTransfer) ...[
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    key: const Key('tx_dest_account_dropdown'),
                    initialValue: _selectedDestinationAccountId,
                    decoration: const InputDecoration(
                      labelText: 'To Account',
                      border: OutlineInputBorder(),
                    ),
                    items: [
                      for (final acc in widget.accounts)
                        DropdownMenuItem(
                          value: acc.id,
                          child: Text('${acc.name} (${acc.balance.format()})'),
                        ),
                    ],
                    validator: (value) {
                      if (value == null) return 'Select destination account';
                      if (value == _selectedAccountId) {
                        return 'Destination must differ from source account';
                      }
                      return null;
                    },
                    onChanged: (value) {
                      setState(() => _selectedDestinationAccountId = value);
                    },
                  ),
                ] else ...[
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    key: const Key('tx_category_dropdown'),
                    initialValue: _selectedCategoryId,
                    decoration: const InputDecoration(
                      labelText: 'Category',
                      border: OutlineInputBorder(),
                    ),
                    items: [
                      for (final cat in availableCategories)
                        DropdownMenuItem(
                          value: cat.id,
                          child: Text(cat.name),
                        ),
                    ],
                    validator: (value) =>
                        value == null ? 'Select a category' : null,
                    onChanged: (value) {
                      setState(() => _selectedCategoryId = value);
                    },
                  ),
                ],
                const SizedBox(height: 12),
                TextFormField(
                  key: const Key('tx_note_field'),
                  controller: _noteController,
                  decoration: const InputDecoration(
                    labelText: 'Notes (optional)',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: const Key('save_tx_button'),
          onPressed: _submit,
          child: Text(isEditing ? 'Save Changes' : 'Add Transaction'),
        ),
      ],
    );
  }
}
