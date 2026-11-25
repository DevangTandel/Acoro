import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:ispend/core/domain/money.dart';
import 'package:ispend/core/theme/app_theme.dart';
import 'package:ispend/core/widgets/finance_icon_registry.dart';
import 'package:ispend/core/widgets/form_bottom_sheet.dart';
import 'package:ispend/core/widgets/surface_card.dart';
import 'package:ispend/features/accounts/domain/entities/account.dart';
import 'package:ispend/features/accounts/domain/services/account_balance_adjustment.dart';
import 'package:ispend/features/accounts/presentation/bloc/account_bloc.dart';
import 'package:ispend/features/accounts/presentation/bloc/account_event.dart';
import 'package:ispend/features/transactions/domain/entities/transaction_entity.dart';
import 'package:ispend/features/transactions/presentation/bloc/transaction_bloc.dart';
import 'package:ispend/features/transactions/presentation/bloc/transaction_event.dart';
import 'package:uuid/uuid.dart';

/// Full-screen `Edit Account` experience matching the reference screenshot:
/// - Top bar: `✕` close button on left, `ACORO` title, `Save` action on right.
/// - Header: `Edit Account` + `Update details or manage your account settings.`
/// - Card 1: `Account Name`, `Account Type`, and read-only `Current Balance`
///   (ledger-owned; changes via transactions only).
/// - Card 2: `Account Settings` (`Notifications • Alerts for large transactions` switch).
/// - Card 3: `Danger Zone` (`Archive Account` soft-red button + `Delete Account` with confirmation).
class EditAccountScreen extends StatefulWidget {
  const EditAccountScreen({
    required this.account,
    this.isDialog = false,
    super.key,
  });

  final Account account;
  final bool isDialog;

  @override
  State<EditAccountScreen> createState() => _EditAccountScreenState();
}

class _EditAccountScreenState extends State<EditAccountScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late AccountType _selectedType;
  late bool _largeTransactionAlerts;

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
    final acc = widget.account;
    _nameController = TextEditingController(text: acc.name);
    _selectedType = _selectableTypes.contains(acc.type)
        ? acc.type
        : AccountType.investment;
    _largeTransactionAlerts = acc.largeTransactionAlerts;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  String get _currencyCode => widget.account.balance.currencyCode;

  void _handleSave() {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    // Balance is ledger-owned — edits go through transactions only.
    final updated = widget.account.copyWith(
      name: _nameController.text.trim(),
      type: _selectedType,
      balance: widget.account.balance,
      iconKey: _iconForType(_selectedType),
      largeTransactionAlerts: _largeTransactionAlerts,
    );

    context.read<AccountBloc>().add(AccountEvent.updated(updated));
    Navigator.of(context).pop();
  }

  void _handleArchive() {
    context
        .read<AccountBloc>()
        .add(AccountEvent.archived(widget.account.id));
    Navigator.of(context).pop();
  }

  void _handleUnarchive() {
    context
        .read<AccountBloc>()
        .add(AccountEvent.unarchived(widget.account.id));
    Navigator.of(context).pop();
  }

  Future<void> _handleAdjustBalance() async {
    final controller = TextEditingController(
      text: widget.account.balance.majorAmount.toStringAsFixed(2),
    );
    final targetText = await showFormBottomSheet<String>(
      context: context,
      builder: (ctx) {
        final coral = Theme.of(ctx).extension<FinanceColors>()!.brandCoral;
        return FormBottomSheetScaffold(
          title: 'Adjust balance',
          body: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Posts an income/expense adjustment so the ledger matches '
                'your statement. Current: '
                '${widget.account.balance.format(currencyCode: _currencyCode)}',
              ),
              const SizedBox(height: 12),
              TextField(
                key: const Key('adjust_balance_amount_field'),
                controller: controller,
                autofocus: true,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                  signed: true,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(
                    RegExp(r'^-?\d*\.?\d{0,2}'),
                  ),
                ],
                decoration: InputDecoration(
                  labelText: 'New balance ($_currencyCode)',
                ),
              ),
            ],
          ),
          actions: [
            OutlinedButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              key: const Key('confirm_adjust_balance_button'),
              style: FilledButton.styleFrom(
                backgroundColor: coral,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.of(ctx).pop(controller.text.trim()),
              child: const Text('Adjust'),
            ),
          ],
        );
      },
    );
    controller.dispose();
    if (targetText == null || targetText.isEmpty || !mounted) return;

    try {
      final target = Money.fromDecimalString(
        targetText,
        currencyCode: _currencyCode,
      );
      final tx = AccountBalanceAdjustment.buildTransaction(
        account: widget.account,
        targetBalance: target,
        transactionId: 'tx_${const Uuid().v4()}',
      );
      if (tx == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Balance is already correct')),
        );
        return;
      }
      final txBloc = context.read<TransactionBloc?>();
      if (txBloc == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Transactions are unavailable')),
        );
        return;
      }
      txBloc.add(
        TransactionEvent.created(
          title: tx.title,
          type: tx.type,
          amount: tx.amount,
          accountId: tx.accountId,
          note: tx.note,
          tags: tx.tags,
          occurredAt: tx.occurredAt,
        ),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Adjusted to ${target.format(currencyCode: _currencyCode)}',
          ),
        ),
      );
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Invalid amount: $e')),
      );
    }
  }

  Future<void> _handleDeleteWithConfirmation() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Account?'),
        content: Text(
          'Permanently remove "${widget.account.name}" and all associated transactions? This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            key: const Key('confirm_delete_account_button'),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFBA1A1A),
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if ((confirmed ?? false) && mounted) {
      context
          .read<AccountBloc>()
          .add(AccountEvent.deleted(widget.account.id));
      Navigator.of(context).pop();
    }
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

  InputDecoration _tintedFieldDecoration({
    required FinanceColors financeColors,
    Widget? prefixIcon,
    String? prefixText,
  }) {
    return InputDecoration(
      prefixIcon: prefixIcon,
      prefixText: prefixText,
      prefixStyle: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w500,
        color: financeColors.onSurfaceVariant,
      ),
      filled: true,
      fillColor: financeColors.surfaceContainerLow,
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
    final financeColors = Theme.of(context).extension<FinanceColors>()!;

    final bodyContent = SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 8),
                Text(
                  'Edit Account',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: financeColors.onSurface,
                    letterSpacing: -0.4,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Update details or manage your account\nsettings.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    color: financeColors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 22),

                // Card 1: Core Account Details
                SurfaceCard(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _FieldLabel(
                        label: 'Account Name',
                        color: financeColors.onSurfaceVariant,
                      ),
                      const SizedBox(height: 6),
                      TextFormField(
                        key: const Key('edit_account_name_field'),
                        controller: _nameController,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: financeColors.onSurface,
                        ),
                        decoration: _tintedFieldDecoration(
                          financeColors: financeColors,
                          prefixIcon: Icon(
                            Icons.edit_outlined,
                            size: 18,
                            color: financeColors.onSurface,
                          ),
                        ),
                        validator: (val) {
                          if (val == null || val.trim().isEmpty) {
                            return 'Please enter an account name';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),

                      _FieldLabel(
                        label: 'Account Type',
                        color: financeColors.onSurfaceVariant,
                      ),
                      const SizedBox(height: 6),
                      DropdownButtonFormField<AccountType>(
                        key: const Key('edit_account_type_dropdown'),
                        initialValue: _selectedType,
                        decoration: _tintedFieldDecoration(
                          financeColors: financeColors,
                          prefixIcon: Icon(
                            FinanceIconRegistry.fromKey(
                              _iconForType(_selectedType),
                            ),
                            size: 18,
                            color: financeColors.onSurface,
                          ),
                        ),
                        items: [
                          for (final type in _selectableTypes)
                            DropdownMenuItem(
                              value: type,
                              child: Text(
                                type == AccountType.bankAccount
                                    ? 'Checking'
                                    : type.label,
                              ),
                            ),
                        ],
                        onChanged: (val) {
                          if (val != null) {
                            setState(() => _selectedType = val);
                          }
                        },
                      ),
                      const SizedBox(height: 16),

                      _FieldLabel(
                        label: 'Current Balance',
                        color: financeColors.onSurfaceVariant,
                      ),
                      const SizedBox(height: 6),
                      Container(
                        key: const Key('edit_account_balance_field'),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: financeColors.surfaceContainerLow,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: financeColors.outlineVariant,
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Available Balance',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                  color: financeColors.onSurfaceVariant,
                                ),
                              ),
                            ),
                            Text(
                              widget.account.balance.format(
                                currencyCode: _currencyCode,
                              ),
                              style: AppTheme.dataMonoStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: financeColors.onSurface,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Use Adjust balance to post a ledger correction.',
                        style: TextStyle(
                          fontSize: 12,
                          color: financeColors.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        key: const Key('adjust_balance_button'),
                        onPressed: _handleAdjustBalance,
                        icon: const Icon(Icons.tune_rounded, size: 18),
                        label: const Text('Adjust balance'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Large-transaction alerts UI deferred for v1 (field kept on entity).

                // Card 3: Danger Zone
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF8F7),
                    borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
                    border: Border.all(
                      color: financeColors.expense.withValues(alpha: 0.25),
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.warning_amber_rounded,
                              size: 20,
                              color: financeColors.expense,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Danger Zone',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                                color: financeColors.expense,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Text(
                          widget.account.isArchived
                              ? 'Restore Account'
                              : 'Archive Account',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: financeColors.onSurface,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          widget.account.isArchived
                              ? 'Bring this account back into Assets / Liabilities.'
                              : 'Hide from main views, keep historical data.',
                          style: TextStyle(
                            fontSize: 11,
                            color: financeColors.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          height: 44,
                          child: OutlinedButton.icon(
                            key: Key(
                              widget.account.isArchived
                                  ? 'unarchive_account_button'
                                  : 'archive_account_button',
                            ),
                            style: OutlinedButton.styleFrom(
                              backgroundColor: financeColors.expenseContainer,
                              foregroundColor: financeColors.onExpenseContainer,
                              side: BorderSide(
                                color: financeColors.expense
                                    .withValues(alpha: 0.35),
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            onPressed: widget.account.isArchived
                                ? _handleUnarchive
                                : _handleArchive,
                            icon: Icon(
                              widget.account.isArchived
                                  ? Icons.unarchive_outlined
                                  : Icons.archive_outlined,
                              size: 18,
                            ),
                            label: Text(
                              widget.account.isArchived
                                  ? 'Unarchive Account'
                                  : 'Archive Account',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),
                        Text(
                          'Delete Account',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: financeColors.onSurface,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Permanently remove this account and all data.',
                          style: TextStyle(
                            fontSize: 11,
                            color: financeColors.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Center(
                          child: TextButton.icon(
                            key: const Key('delete_account_button'),
                            style: TextButton.styleFrom(
                              foregroundColor: financeColors.expense,
                            ),
                            onPressed: _handleDeleteWithConfirmation,
                            icon: const Icon(
                              Icons.delete_outline_rounded,
                              size: 18,
                            ),
                            label: const Text(
                              'Delete Account',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );

    final topBar = AppBar(
      leading: IconButton(
        key: const Key('edit_account_close_button'),
        icon: const Icon(Icons.close_rounded),
        onPressed: () => Navigator.of(context).maybePop(),
      ),
      title: const Text('Edit Account'),
      centerTitle: true,
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 8),
          child: TextButton(
            key: const Key('edit_account_save_button'),
            onPressed: _handleSave,
            child: Text(
              'Save',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: financeColors.onSurface,
              ),
            ),
          ),
        ),
      ],
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1),
        child: Divider(height: 1, color: financeColors.outlineVariant),
      ),
    );

    if (widget.isDialog) {
      final maxHeight = MediaQuery.sizeOf(context).height * 0.92;
      return ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 0),
              child: Row(
                children: [
                  IconButton(
                    key: const Key('edit_account_close_button'),
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.of(context).maybePop(),
                  ),
                  const Expanded(
                    child: Text(
                      'Edit Account',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  TextButton(
                    key: const Key('edit_account_save_button'),
                    onPressed: _handleSave,
                    child: Text(
                      'Save',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: financeColors.onSurface,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Flexible(child: bodyContent),
          ],
        ),
      );
    }

    return Scaffold(
      appBar: topBar,
      body: bodyContent,
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel({
    required this.label,
    required this.color,
  });

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: color,
      ),
    );
  }
}
