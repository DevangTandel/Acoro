import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:ispend/core/domain/currency_option.dart';
import 'package:ispend/core/domain/money.dart';
import 'package:ispend/core/responsive/adaptive_window_info.dart';
import 'package:ispend/core/theme/app_theme.dart';
import 'package:ispend/core/widgets/form_bottom_sheet.dart';
import 'package:ispend/core/widgets/surface_card.dart';
import 'package:ispend/features/accounts/domain/entities/account.dart';
import 'package:ispend/features/accounts/presentation/bloc/account_bloc.dart';
import 'package:ispend/features/accounts/presentation/bloc/account_event.dart';
import 'package:ispend/features/accounts/presentation/widgets/edit_account_screen.dart';
import 'package:ispend/features/settings/presentation/cubit/settings_cubit.dart';

/// Adaptive launcher:
/// - When [existingAccount] != null: opens [EditAccountScreen] (full-screen on Mobile, sheet on Tablet/Foldable).
/// - When [existingAccount] == null: opens [AccountFormScreen] / [AccountFormDialog] (`Add New Account`).
Future<void> showAccountForm(BuildContext context, {Account? existingAccount}) {
  final accountBloc = context.read<AccountBloc>();
  final windowInfo = AdaptiveWindowInfo.of(context);

  if (existingAccount != null) {
    if (windowInfo.windowSizeClass.isCompact) {
      return Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => BlocProvider.value(
            value: accountBloc,
            child: EditAccountScreen(account: existingAccount),
          ),
        ),
      );
    }

    return showFormBottomSheet<void>(
      context: context,
      builder: (_) => BlocProvider.value(
        value: accountBloc,
        child: EditAccountScreen(account: existingAccount, isDialog: true),
      ),
    );
  }

  if (windowInfo.windowSizeClass.isCompact) {
    return Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => BlocProvider.value(
          value: accountBloc,
          child: const AccountFormScreen(),
        ),
      ),
    );
  }

  return showFormBottomSheet<void>(
    context: context,
    builder: (_) => BlocProvider.value(
      value: accountBloc,
      child: const AccountFormDialog(),
    ),
  );
}

/// Full-screen wrapper used on Mobile with the `← ACORO` back header.
class AccountFormScreen extends StatelessWidget {
  const AccountFormScreen({this.existingAccount, super.key});

  final Account? existingAccount;

  @override
  Widget build(BuildContext context) {
    final financeColors = Theme.of(context).extension<FinanceColors>()!;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          key: const Key('account_form_back_button'),
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        centerTitle: true,
        title: Text(
          existingAccount != null ? 'Edit Account' : 'Add Account',
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(height: 1, color: financeColors.outlineVariant),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: AccountFormCardContent(existingAccount: existingAccount),
          ),
        ),
      ),
    );
  }
}

/// Bottom-sheet / test wrapper for add-account form content.
class AccountFormDialog extends StatelessWidget {
  const AccountFormDialog({this.existingAccount, super.key});

  final Account? existingAccount;

  @override
  Widget build(BuildContext context) {
    final maxHeight = MediaQuery.sizeOf(context).height * 0.92;
    return Material(
      color: Colors.transparent,
      child: SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxHeight),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: AccountFormCardContent(existingAccount: existingAccount),
          ),
        ),
      ),
    );
  }
}

/// Core reusable `Add New Account` / `Edit Account` card matching the reference image:
/// - Circular soft-blue bank icon badge (`#DCE9FF`)
/// - Bold title + subtitle
/// - Fields: `Account Name`, `Account Type`, locked `Currency`,
///   editable `Initial Balance` (create) or read-only `Current Balance` (edit)
/// - Conditional `Credit Limit` field when `Credit Card` is selected
/// - Full-width primary action button
class AccountFormCardContent extends StatefulWidget {
  const AccountFormCardContent({this.existingAccount, super.key});

  final Account? existingAccount;

  @override
  State<AccountFormCardContent> createState() => _AccountFormCardContentState();
}

class _AccountFormCardContentState extends State<AccountFormCardContent> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _balanceController;
  late final TextEditingController _creditLimitController;

  AccountType? _selectedType;
  late String _selectedCurrency;
  bool _resolvedDefaultCurrency = false;

  static const List<AccountType> _selectableTypes = [
    AccountType.bankAccount,
    AccountType.savings,
    AccountType.investment,
    AccountType.wallet,
    AccountType.cash,
    AccountType.creditCard,
    AccountType.loan,
  ];

  @override
  void initState() {
    super.initState();
    final existing = widget.existingAccount;
    _nameController = TextEditingController(text: existing?.name ?? '');
    _balanceController = TextEditingController(
      text: existing != null ? existing.balance.toDecimalString() : '',
    );
    _creditLimitController = TextEditingController(
      text: existing?.creditLimit != null
          ? existing!.creditLimit!.toDecimalString()
          : '',
    );
    _selectedType = existing?.type;
    _selectedCurrency =
        existing?.balance.currencyCode ?? CurrencyOption.fallbackCode;
    _resolvedDefaultCurrency = existing != null;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_resolvedDefaultCurrency) return;
    _resolvedDefaultCurrency = true;
    _selectedCurrency =
        context.read<SettingsCubit?>()?.state.settings.primaryCurrencyCode ??
        CurrencyOption.fallbackCode;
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

    final effectiveType = _selectedType ?? AccountType.bankAccount;

    Money? creditLimit;
    if (effectiveType.isCreditCard &&
        _creditLimitController.text.trim().isNotEmpty) {
      creditLimit = Money.fromDecimalString(
        _creditLimitController.text.trim(),
        currencyCode: _selectedCurrency,
      );
    }

    final bloc = context.read<AccountBloc>();
    if (widget.existingAccount != null) {
      // Balance is ledger-owned — edits go through transactions only.
      final updated = widget.existingAccount!.copyWith(
        name: _nameController.text.trim(),
        type: effectiveType,
        balance: widget.existingAccount!.balance,
        creditLimit: effectiveType.isCreditCard ? creditLimit : null,
        iconKey: _iconForType(effectiveType),
      );
      bloc.add(AccountEvent.updated(updated));
    } else {
      final rawBalanceText = _balanceController.text.trim().isEmpty
          ? '0.00'
          : _balanceController.text.trim();
      final balance = Money.fromDecimalString(
        rawBalanceText,
        currencyCode: _selectedCurrency,
      );
      bloc.add(
        AccountEvent.created(
          name: _nameController.text.trim(),
          type: effectiveType,
          initialBalance: balance,
          creditLimit: creditLimit,
          iconKey: _iconForType(effectiveType),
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

  InputDecoration _inputDecoration({
    required FinanceColors financeColors,
    String? hintText,
    String? prefixText,
  }) {
    return InputDecoration(
      hintText: hintText,
      prefixText: prefixText,
      hintStyle: TextStyle(
        color: financeColors.onSurfaceVariant.withValues(alpha: 0.65),
        fontSize: 14,
      ),
      filled: true,
      fillColor: financeColors.surfaceContainerLowest,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: financeColors.outlineVariant),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: financeColors.onSurface, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: financeColors.expense),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: financeColors.expense, width: 1.5),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.existingAccount != null;
    final financeColors = Theme.of(context).extension<FinanceColors>()!;

    return SurfaceCard(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 26),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Circular soft-blue bank icon badge
            Center(
              child: Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: financeColors.surfaceContainerHigh,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.account_balance_rounded,
                  size: 26,
                  color: financeColors.onSurface,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Add an account to start tracking.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                height: 1.4,
                color: financeColors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 24),

            // 1. Account Name
            _FieldLabel(label: 'Account Name', color: financeColors.onSurface),
            const SizedBox(height: 6),
            TextFormField(
              key: const Key('account_name_field'),
              controller: _nameController,
              decoration: _inputDecoration(
                financeColors: financeColors,
                hintText: 'e.g. Main Checking',
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Please enter an account name';
                }
                return null;
              },
            ),
            const SizedBox(height: 18),

            // 2. Account Type
            _FieldLabel(label: 'Account Type', color: financeColors.onSurface),
            const SizedBox(height: 6),
            DropdownButtonFormField<AccountType>(
              key: const Key('account_type_dropdown'),
              initialValue: _selectedType,
              hint: Text(
                'Select Account Type',
                style: TextStyle(fontSize: 14, color: financeColors.onSurface),
              ),
              decoration: _inputDecoration(financeColors: financeColors),
              items: [
                for (final type in _selectableTypes)
                  DropdownMenuItem(value: type, child: Text(type.label)),
              ],
              validator: (value) {
                if (value == null) {
                  return 'Please select an account type';
                }
                return null;
              },
              onChanged: (value) {
                setState(() => _selectedType = value);
              },
            ),
            const SizedBox(height: 18),

            // 3. Currency — locked to Settings primary (create) or account (edit)
            _FieldLabel(label: 'Currency', color: financeColors.onSurface),
            const SizedBox(height: 6),
            InputDecorator(
              key: const Key('account_currency_locked'),
              decoration: _inputDecoration(financeColors: financeColors),
              child: Text(
                CurrencyOption.byCode(_selectedCurrency)?.displayLabel ??
                    _selectedCurrency,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: financeColors.onSurface,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              isEditing
                  ? 'Currency is fixed for this account.'
                  : 'Uses your Settings primary currency.',
              style: TextStyle(
                fontSize: 12,
                color: financeColors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 18),

            // 4. Initial Balance (create) / read-only Current Balance (edit)
            _FieldLabel(
              label: isEditing ? 'Current Balance' : 'Initial Balance',
              color: financeColors.onSurface,
            ),
            const SizedBox(height: 6),
            if (isEditing) ...[
              Container(
                key: const Key('account_balance_field'),
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  color: financeColors.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: financeColors.outlineVariant),
                ),
                child: Text(
                  widget.existingAccount!.balance.format(
                    currencyCode: _selectedCurrency,
                  ),
                  textAlign: TextAlign.end,
                  style: AppTheme.dataMonoStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: financeColors.onSurface,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Balances change through transactions only.',
                style: TextStyle(
                  fontSize: 12,
                  color: financeColors.onSurfaceVariant,
                ),
              ),
            ] else
              TextFormField(
                key: const Key('account_balance_field'),
                controller: _balanceController,
                textAlign: TextAlign.end,
                style: AppTheme.dataMonoStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: financeColors.onSurface,
                ),
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                  signed: true,
                ),
                decoration: _inputDecoration(
                  financeColors: financeColors,
                  hintText: '0.00',
                  prefixText: '${CurrencyOption.symbolFor(_selectedCurrency)} ',
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return null; // Defaults to 0.00
                  }
                  try {
                    Money.fromDecimalString(
                      value,
                      currencyCode: _selectedCurrency,
                    );
                    return null;
                  } catch (e) {
                    final message = e.toString();
                    if (message.contains('too large') ||
                        message.contains('exceeds the limit')) {
                      return 'Amount is too large';
                    }
                    return 'Invalid decimal amount (e.g. 125.50)';
                  }
                },
              ),

            // Conditional Credit Limit for Credit Cards
            if (_selectedType != null && _selectedType!.isCreditCard) ...[
              const SizedBox(height: 18),
              _FieldLabel(
                label: 'Credit Limit (optional)',
                color: financeColors.onSurface,
              ),
              const SizedBox(height: 6),
              TextFormField(
                key: const Key('account_credit_limit_field'),
                controller: _creditLimitController,
                textAlign: TextAlign.end,
                style: AppTheme.dataMonoStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: financeColors.onSurface,
                ),
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: _inputDecoration(
                  financeColors: financeColors,
                  hintText: '0.00',
                  prefixText: '${CurrencyOption.symbolFor(_selectedCurrency)} ',
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) return null;
                  try {
                    final parsed = Money.fromDecimalString(
                      value,
                      currencyCode: _selectedCurrency,
                    );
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

            const SizedBox(height: 24),
            SizedBox(
              height: 48,
              child: FilledButton(
                key: const Key('save_account_button'),
                style: FilledButton.styleFrom(
                  backgroundColor: financeColors.brandCoral,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
                  ),
                ),
                onPressed: _submit,
                child: Text(
                  isEditing ? 'Save Changes' : 'Create Account',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: color),
    );
  }
}
