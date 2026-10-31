import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:ispend/core/domain/money.dart';
import 'package:ispend/features/accounts/domain/entities/account.dart';
import 'package:ispend/features/accounts/presentation/bloc/account_bloc.dart';
import 'package:ispend/features/accounts/presentation/bloc/account_event.dart';

class AccountFormDialog extends StatefulWidget {
  const AccountFormDialog({
    this.existingAccount,
    super.key,
  });

  final Account? existingAccount;

  @override
  State<AccountFormDialog> createState() => _AccountFormDialogState();
}

class _AccountFormDialogState extends State<AccountFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _balanceController;
  late final TextEditingController _creditLimitController;
  late AccountType _selectedType;
  late bool _includeInNetWorth;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingAccount;
    _nameController = TextEditingController(text: existing?.name ?? '');
    _balanceController = TextEditingController(
      text: existing != null
          ? existing.balance.majorAmount.toStringAsFixed(2)
          : '0.00',
    );
    _creditLimitController = TextEditingController(
      text: existing?.creditLimit != null
          ? existing!.creditLimit!.majorAmount.toStringAsFixed(2)
          : '',
    );
    _selectedType = existing?.type ?? AccountType.bankAccount;
    _includeInNetWorth = existing?.includeInNetWorth ?? true;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _balanceController.dispose();
    _creditLimitController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final balance = Money.fromDecimalString(_balanceController.text);
    Money? creditLimit;
    if (_selectedType.isCreditCard &&
        _creditLimitController.text.trim().isNotEmpty) {
      creditLimit = Money.fromDecimalString(_creditLimitController.text);
    }

    final bloc = context.read<AccountBloc>();
    if (widget.existingAccount != null) {
      final updated = widget.existingAccount!.copyWith(
        name: _nameController.text.trim(),
        type: _selectedType,
        balance: balance,
        creditLimit: _selectedType.isCreditCard ? creditLimit : null,
        includeInNetWorth: _includeInNetWorth,
      );
      bloc.add(AccountEvent.updated(updated));
    } else {
      bloc.add(
        AccountEvent.created(
          name: _nameController.text.trim(),
          type: _selectedType,
          initialBalance: balance,
          creditLimit: creditLimit,
          iconKey: _iconForType(_selectedType),
          includeInNetWorth: _includeInNetWorth,
        ),
      );
    }

    Navigator.of(context).pop();
  }

  String _iconForType(AccountType type) => switch (type) {
        AccountType.cash => 'payments',
        AccountType.bankAccount => 'account_balance',
        AccountType.savings => 'savings',
        AccountType.investment => 'trending_up',
        AccountType.wallet => 'account_balance_wallet',
        AccountType.creditCard => 'credit_card',
        AccountType.loan => 'directions_car',
        AccountType.investmentOrWallet => 'trending_up',
      };

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.existingAccount != null;

    return AlertDialog(
      title: Text(isEditing ? 'Edit Account' : 'New Account'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  key: const Key('account_name_field'),
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'Account Name',
                    hintText: 'e.g. Chase Checking, Main Wallet',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please enter an account name';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<AccountType>(
                  key: const Key('account_type_dropdown'),
                  initialValue: _selectedType,
                  decoration: const InputDecoration(
                    labelText: 'Account Type',
                    border: OutlineInputBorder(),
                  ),
                  items: [
                    for (final type in AccountType.values)
                      DropdownMenuItem(
                        value: type,
                        child: Text(type.label),
                      ),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _selectedType = value);
                    }
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  key: const Key('account_balance_field'),
                  controller: _balanceController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                    signed: true,
                  ),
                  decoration: InputDecoration(
                    labelText: _selectedType.isCreditCard
                        ? 'Current Balance (negative for owed)'
                        : 'Current Balance',
                    prefixText: r'$ ',
                    border: const OutlineInputBorder(),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Enter a valid amount';
                    }
                    try {
                      Money.fromDecimalString(value);
                      return null;
                    } catch (_) {
                      return 'Invalid decimal amount (e.g. 125.50)';
                    }
                  },
                ),
                if (_selectedType.isCreditCard) ...[
                  const SizedBox(height: 16),
                  TextFormField(
                    key: const Key('account_credit_limit_field'),
                    controller: _creditLimitController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Credit Limit (optional)',
                      prefixText: r'$ ',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) return null;
                      try {
                        final parsed = Money.fromDecimalString(value);
                        if (parsed.isNegative) {
                          return 'Credit limit cannot be negative';
                        }
                        return null;
                      } catch (_) {
                        return 'Invalid decimal amount';
                      }
                    },
                  ),
                ],
                const SizedBox(height: 12),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Include in Net Worth'),
                  value: _includeInNetWorth,
                  onChanged: (value) {
                    setState(() => _includeInNetWorth = value);
                  },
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
          key: const Key('save_account_button'),
          onPressed: _submit,
          child: Text(isEditing ? 'Save Changes' : 'Create Account'),
        ),
      ],
    );
  }
}
