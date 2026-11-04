import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:ispend/core/domain/money.dart';
import 'package:ispend/core/router/app_router.dart';
import 'package:ispend/core/theme/app_theme.dart';
import 'package:ispend/core/widgets/finance_icon_registry.dart';
import 'package:ispend/core/widgets/surface_card.dart';
import 'package:ispend/features/accounts/domain/entities/account.dart';
import 'package:ispend/features/categories/domain/entities/category.dart';
import 'package:ispend/features/transactions/domain/entities/transaction_entity.dart';
import 'package:ispend/features/transactions/domain/services/transaction_ai_insight.dart';
import 'package:ispend/features/transactions/presentation/bloc/transaction_bloc.dart';
import 'package:ispend/features/transactions/presentation/bloc/transaction_event.dart';

Future<void> showTransactionForm(
  BuildContext context, {
  required List<Account> accounts,
  required List<Category> categories,
  TransactionEntity? existingTransaction,
  TransactionType? initialType,
  String? initialAccountId,
  List<TransactionEntity> allTransactions = const [],
}) {
  if (accounts.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Please create an account first before adding transactions.',
        ),
      ),
    );
    return Future.value();
  }

  final txBloc = context.read<TransactionBloc>();
  return Navigator.of(context).push<void>(
    MaterialPageRoute(
      fullscreenDialog: existingTransaction == null,
      builder: (_) => BlocProvider.value(
        value: txBloc,
        child: TransactionFormScreen(
          accounts: accounts,
          categories: categories,
          existingTransaction: existingTransaction,
          initialType: initialType,
          initialAccountId: initialAccountId,
          allTransactions: allTransactions,
        ),
      ),
    ),
  );
}

/// Full-screen Add / Edit Transaction form matching the product mockups.
class TransactionFormScreen extends StatefulWidget {
  const TransactionFormScreen({
    required this.accounts,
    required this.categories,
    this.existingTransaction,
    this.initialType,
    this.initialAccountId,
    this.allTransactions = const [],
    super.key,
  });

  final List<Account> accounts;
  final List<Category> categories;
  final TransactionEntity? existingTransaction;
  final TransactionType? initialType;
  final String? initialAccountId;
  final List<TransactionEntity> allTransactions;

  @override
  State<TransactionFormScreen> createState() => _TransactionFormScreenState();
}

/// Kept for older import sites / tests that still reference the dialog name.
typedef TransactionFormDialog = TransactionFormScreen;

class _TransactionFormScreenState extends State<TransactionFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _amountController;
  late final TextEditingController _noteController;

  late TransactionType _selectedType;
  String? _selectedAccountId;
  String? _selectedDestinationAccountId;
  String? _selectedCategoryId;
  late DateTime _occurredAt;
  late List<String> _tags;
  String? _receiptPath;
  late bool _isRecurring;
  RecurrenceFrequency _recurrenceFrequency = RecurrenceFrequency.monthly;

  bool get _isEditing => widget.existingTransaction != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingTransaction;
    _amountController = TextEditingController(
      text: existing != null
          ? existing.amount.majorAmount.toStringAsFixed(2)
          : '0.00',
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
    _occurredAt = existing?.occurredAt.toLocal() ?? DateTime.now();
    _tags = List<String>.from(existing?.tags ?? const []);
    _receiptPath = existing?.receiptPath;
    _isRecurring = existing?.isRecurring ?? false;
    _recurrenceFrequency =
        existing?.recurrenceFrequency ?? RecurrenceFrequency.monthly;
  }

  @override
  void dispose() {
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

  Account? get _selectedAccount =>
      widget.accounts.where((a) => a.id == _selectedAccountId).firstOrNull;

  Category? get _selectedCategory =>
      widget.categories.where((c) => c.id == _selectedCategoryId).firstOrNull;

  void _onTypeChanged(TransactionType type) {
    setState(() {
      _selectedType = type;
      final cats = _categoriesForType(type);
      if (cats.isNotEmpty && !cats.any((c) => c.id == _selectedCategoryId)) {
        _selectedCategoryId = cats.first.id;
      }
    });
  }

  String _deriveTitle() {
    final note = _noteController.text.trim();
    if (note.isNotEmpty) return note;
    final catName = _selectedCategory?.name.trim();
    if (catName != null && catName.isNotEmpty) return catName;
    final existing = widget.existingTransaction?.title.trim();
    if (existing != null && existing.isNotEmpty) return existing;
    return 'Transaction';
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _occurredAt,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked == null) return;
    setState(() {
      _occurredAt = DateTime(
        picked.year,
        picked.month,
        picked.day,
        _occurredAt.hour,
        _occurredAt.minute,
      );
    });
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_occurredAt),
    );
    if (picked == null) return;
    setState(() {
      _occurredAt = DateTime(
        _occurredAt.year,
        _occurredAt.month,
        _occurredAt.day,
        picked.hour,
        picked.minute,
      );
    });
  }

  Future<void> _pickReceipt() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.any,
      allowMultiple: false,
    );
    final path = result?.files.single.path;
    if (path == null) return;
    setState(() => _receiptPath = path);
  }

  Future<void> _addTag() async {
    final controller = TextEditingController();
    final tag = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Tag'),
        content: TextField(
          key: const Key('tx_tag_input_field'),
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'e.g. coffee, travel',
            border: OutlineInputBorder(),
          ),
          onSubmitted: (value) => Navigator.of(ctx).pop(value.trim()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(controller.text.trim()),
            child: const Text('Add'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (tag == null || tag.isEmpty) return;
    if (_tags.contains(tag)) return;
    setState(() => _tags = [..._tags, tag]);
  }

  Future<void> _pickAccount({required bool destination}) async {
    final selected = await showModalBottomSheet<String>(
      context: context,
      useSafeArea: true,
      builder: (ctx) => ListView(
        shrinkWrap: true,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
            child: Text(
              destination ? 'To Account' : 'Account',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
          ),
          for (final acc in widget.accounts)
            ListTile(
              key: Key(
                destination
                    ? 'tx_dest_account_option_${acc.id}'
                    : 'tx_account_option_${acc.id}',
              ),
              leading: CircleAvatar(
                backgroundColor: Color(acc.colorValue).withValues(alpha: 0.15),
                child: Icon(
                  FinanceIconRegistry.fromKey(acc.iconKey),
                  color: Color(acc.colorValue),
                ),
              ),
              title: Text(acc.name),
              subtitle: Text(acc.balance.format()),
              trailing: (!destination && acc.id == _selectedAccountId) ||
                      (destination && acc.id == _selectedDestinationAccountId)
                  ? const Icon(Icons.check_rounded)
                  : null,
              onTap: () => Navigator.of(ctx).pop(acc.id),
            ),
          const SizedBox(height: 12),
        ],
      ),
    );
    if (selected == null) return;
    setState(() {
      if (destination) {
        _selectedDestinationAccountId = selected;
      } else {
        _selectedAccountId = selected;
      }
    });
  }

  Future<void> _pickCategory() async {
    final cats = _categoriesForType(_selectedType);
    final selected = await showModalBottomSheet<String>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (ctx) {
        final maxHeight = MediaQuery.sizeOf(ctx).height * 0.6;
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Category',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
              ),
            ),
            ConstrainedBox(
              constraints: BoxConstraints(maxHeight: maxHeight),
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: cats.length,
                itemBuilder: (context, index) {
                  final cat = cats[index];
                  return ListTile(
                    key: Key('tx_category_option_${cat.id}'),
                    leading: CircleAvatar(
                      backgroundColor:
                          Color(cat.colorValue).withValues(alpha: 0.15),
                      child: Icon(
                        FinanceIconRegistry.fromKey(cat.iconKey),
                        color: Color(cat.colorValue),
                      ),
                    ),
                    title: Text(cat.name),
                    trailing: cat.id == _selectedCategoryId
                        ? const Icon(Icons.check_rounded)
                        : null,
                    onTap: () => Navigator.of(ctx).pop(cat.id),
                  );
                },
              ),
            ),
            const SizedBox(height: 12),
          ],
        );
      },
    );
    if (selected == null) return;
    setState(() => _selectedCategoryId = selected);
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_selectedAccountId == null) return;
    if (!_selectedType.isTransfer && _selectedCategoryId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Select a category')),
      );
      return;
    }
    if (_selectedType.isTransfer) {
      if (_selectedDestinationAccountId == null ||
          _selectedDestinationAccountId == _selectedAccountId) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Destination must differ from source account'),
          ),
        );
        return;
      }
    }

    final accountCurrency =
        _selectedAccount?.balance.currencyCode ?? 'USD';
    final amount = Money.fromDecimalString(
      _amountController.text,
      currencyCode: accountCurrency,
    );
    final note = _noteController.text.trim().isEmpty
        ? null
        : _noteController.text.trim();
    final title = _deriveTitle();
    final occurredAtUtc = _occurredAt.toUtc();
    final bloc = context.read<TransactionBloc>();

    if (_isEditing) {
      final updated = widget.existingTransaction!.copyWith(
        title: title,
        type: _selectedType,
        amount: amount,
        accountId: _selectedAccountId!,
        destinationAccountId:
            _selectedType.isTransfer ? _selectedDestinationAccountId : null,
        categoryId: _selectedType.isTransfer ? null : _selectedCategoryId,
        note: note,
        tags: _tags,
        receiptPath: _receiptPath,
        isRecurring: _isRecurring,
        recurrenceFrequency: _isRecurring ? _recurrenceFrequency : null,
        occurredAt: occurredAtUtc,
      );
      bloc.add(TransactionEvent.updated(updated));
    } else {
      bloc.add(
        TransactionEvent.created(
          title: title,
          type: _selectedType,
          amount: amount,
          accountId: _selectedAccountId!,
          destinationAccountId:
              _selectedType.isTransfer ? _selectedDestinationAccountId : null,
          categoryId: _selectedType.isTransfer ? null : _selectedCategoryId,
          note: note,
          tags: _tags,
          receiptPath: _receiptPath,
          isRecurring: _isRecurring,
          recurrenceFrequency: _isRecurring ? _recurrenceFrequency : null,
          occurredAt: occurredAtUtc,
        ),
      );
    }
    Navigator.of(context).pop();
  }

  Future<void> _confirmDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Transaction?'),
        content: const Text('This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            key: const Key('confirm_delete_tx_button'),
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
    if (confirmed != true || !mounted) return;
    context.read<TransactionBloc>().add(
          TransactionEvent.deleted(widget.existingTransaction!.id),
        );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final financeColors = Theme.of(context).extension<FinanceColors>()!;
    final currencySymbol = NumberFormat.simpleCurrency(
      name: _selectedAccount?.balance.currencyCode ?? 'USD',
    ).currencySymbol;

    String? insight;
    if (_isEditing) {
      try {
        final liveAmount = Money.fromDecimalString(
          _amountController.text.trim().isEmpty
              ? '0'
              : _amountController.text,
          currencyCode: _selectedAccount?.balance.currencyCode ?? 'USD',
        );
        insight = TransactionAiInsight.forTransaction(
          transaction: widget.existingTransaction!.copyWith(
            title: _deriveTitle(),
            type: _selectedType,
            amount: liveAmount,
            categoryId: _selectedType.isTransfer ? null : _selectedCategoryId,
          ),
          allTransactions: widget.allTransactions.isNotEmpty
              ? widget.allTransactions
              : context.read<TransactionBloc>().state.allTransactions,
          categoriesById: {
            for (final c in widget.categories) c.id: c,
          },
        );
      } catch (_) {
        insight = null;
      }
    }

    return Scaffold(
      backgroundColor: financeColors.surface,
      appBar: AppBar(
        backgroundColor: financeColors.surface,
        leading: IconButton(
          key: const Key('tx_form_close_button'),
          icon: Icon(_isEditing ? Icons.arrow_back : Icons.close),
          onPressed: () => Navigator.of(context).pop(),
        ),
        centerTitle: true,
        title: Text(_isEditing ? 'Edit Transaction' : 'Add Transaction'),
        actions: [
          if (!_isEditing) ...[
            IconButton(
              key: const Key('tx_form_history_button'),
              tooltip: 'Transaction history',
              onPressed: () {
                Navigator.of(context).pop();
                context.go(AppRoutes.transactions);
              },
              icon: const Icon(Icons.history_rounded),
            ),
            Padding(
              padding: const EdgeInsets.only(right: AppSpacing.sm),
              child: InkWell(
                key: const Key('tx_form_profile_button'),
                borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
                onTap: () => context.push(AppRoutes.settings),
                child: CircleAvatar(
                  radius: 16,
                  backgroundColor: financeColors.onSurface,
                  child: const Icon(
                    Icons.settings,
                    color: Colors.white,
                    size: 16,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
      body: Form(
        key: _formKey,
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.sm,
                  AppSpacing.md,
                  AppSpacing.md,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _TypeSegment(
                      selected: _selectedType,
                      onChanged: _onTypeChanged,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Text(
                      'AMOUNT',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.1,
                        color: financeColors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          currencySymbol,
                          style: TextStyle(
                            fontSize: 40,
                            fontWeight: FontWeight.w800,
                            color: financeColors.onSurface,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: TextFormField(
                            key: const Key('tx_amount_field'),
                            controller: _amountController,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            style: TextStyle(
                              fontSize: 40,
                              fontWeight: FontWeight.w800,
                              color: financeColors.onSurface,
                            ),
                            decoration: const InputDecoration(
                              border: InputBorder.none,
                              isDense: true,
                              contentPadding: EdgeInsets.zero,
                            ),
                            inputFormatters: [
                              FilteringTextInputFormatter.allow(
                                RegExp(r'[0-9.]'),
                              ),
                            ],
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
                                return 'Invalid amount';
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    _SelectorCard(
                      key: const Key('tx_source_account_card'),
                      label: _selectedType.isTransfer ? 'From Account' : null,
                      icon: FinanceIconRegistry.fromKey(
                        _selectedAccount?.iconKey ?? 'account_balance',
                      ),
                      iconColor: _selectedAccount != null
                          ? Color(_selectedAccount!.colorValue)
                          : financeColors.primaryNavy,
                      title: _selectedAccount?.name ?? 'Select Account',
                      subtitle: 'Tap to change...',
                      onTap: () => _pickAccount(destination: false),
                    ),
                    if (_selectedType.isTransfer) ...[
                      const SizedBox(height: AppSpacing.sm),
                      _SelectorCard(
                        key: const Key('tx_dest_account_card'),
                        label: 'To Account',
                        icon: Icons.swap_horiz_rounded,
                        iconColor: financeColors.transfer,
                        title: widget.accounts
                                .where(
                                  (a) => a.id == _selectedDestinationAccountId,
                                )
                                .firstOrNull
                                ?.name ??
                            'Select destination',
                        subtitle: 'Tap to change...',
                        onTap: () => _pickAccount(destination: true),
                      ),
                    ] else ...[
                      const SizedBox(height: AppSpacing.sm),
                      _SelectorCard(
                        key: const Key('tx_category_card'),
                        label: 'Category',
                        icon: FinanceIconRegistry.fromKey(
                          _selectedCategory?.iconKey ?? 'category',
                        ),
                        iconColor: _selectedCategory != null
                            ? Color(_selectedCategory!.colorValue)
                            : financeColors.primaryNavy,
                        title: _selectedCategory?.name ?? 'Select Category',
                        subtitle: 'Tap to choose...',
                        onTap: _pickCategory,
                      ),
                    ],
                    const SizedBox(height: AppSpacing.md),
                    Row(
                      children: [
                        Expanded(
                          child: _DateTimeField(
                            key: const Key('tx_date_field'),
                            icon: Icons.calendar_today_outlined,
                            value: DateFormat('dd/MM/yyyy').format(_occurredAt),
                            onTap: _pickDate,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: _DateTimeField(
                            key: const Key('tx_time_field'),
                            icon: Icons.schedule_outlined,
                            value: DateFormat('hh:mm a').format(_occurredAt),
                            onTap: _pickTime,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    _NotesField(controller: _noteController),
                    const SizedBox(height: AppSpacing.md),
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.sm,
                      children: [
                        _ActionChipButton(
                          key: const Key('tx_add_receipt_button'),
                          icon: Icons.attach_file_rounded,
                          label: _receiptPath == null
                              ? 'Add Receipt'
                              : _receiptPath!.split(RegExp(r'[/\\]')).last,
                          onTap: _pickReceipt,
                          onClear: _receiptPath == null
                              ? null
                              : () => setState(() => _receiptPath = null),
                        ),
                        _ActionChipButton(
                          key: const Key('tx_add_tag_button'),
                          icon: Icons.sell_outlined,
                          label: 'Add Tag',
                          onTap: _addTag,
                        ),
                        for (final tag in _tags)
                          InputChip(
                            key: Key('tx_tag_chip_$tag'),
                            label: Text(tag),
                            onDeleted: () {
                              setState(() {
                                _tags = _tags.where((t) => t != tag).toList();
                              });
                            },
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    _RecurringCard(
                      enabled: _isRecurring,
                      frequency: _recurrenceFrequency,
                      onEnabledChanged: (value) {
                        setState(() => _isRecurring = value);
                      },
                      onFrequencyChanged: (value) {
                        setState(() => _recurrenceFrequency = value);
                      },
                    ),
                    if (insight != null) ...[
                      const SizedBox(height: AppSpacing.lg),
                      SurfaceCard(
                        tier: SurfaceCardTier.aiLayer,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'AI Insight',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                color: financeColors.aiAccent,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Text(
                              insight,
                              style: TextStyle(
                                fontSize: 14,
                                height: 1.4,
                                color: financeColors.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.xl),
                  ],
                ),
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.sm,
                  AppSpacing.md,
                  AppSpacing.md,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    FilledButton(
                      key: const Key('save_tx_button'),
                      style: FilledButton.styleFrom(
                        backgroundColor: financeColors.primaryNavy,
                        foregroundColor: Colors.white,
                        minimumSize: const Size.fromHeight(52),
                        shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(AppSpacing.radiusLg),
                        ),
                      ),
                      onPressed: _submit,
                      child: Text(
                        _isEditing ? 'Update Transaction' : 'Save Transaction',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
                        ),
                      ),
                    ),
                    if (_isEditing) ...[
                      const SizedBox(height: AppSpacing.sm),
                      TextButton(
                        key: const Key('delete_tx_button'),
                        onPressed: _confirmDelete,
                        child: Text(
                          'Delete Transaction',
                          style: TextStyle(
                            color: financeColors.expense,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TypeSegment extends StatelessWidget {
  const _TypeSegment({
    required this.selected,
    required this.onChanged,
  });

  final TransactionType selected;
  final ValueChanged<TransactionType> onChanged;

  @override
  Widget build(BuildContext context) {
    final financeColors = Theme.of(context).extension<FinanceColors>()!;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: financeColors.surfaceContainer,
        borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
      ),
      child: Row(
        children: [
          for (final type in TransactionType.values)
            Expanded(
              child: GestureDetector(
                key: Key('tx_type_${type.name}'),
                onTap: () => onChanged(type),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    color: selected == type
                        ? financeColors.surfaceContainerLowest
                        : Colors.transparent,
                    borderRadius:
                        BorderRadius.circular(AppSpacing.radiusFull),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    type.label,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                      color: selected == type
                          ? financeColors.onSurface
                          : financeColors.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _SelectorCard extends StatelessWidget {
  const _SelectorCard({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.label,
    super.key,
  });

  final String? label;
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final financeColors = Theme.of(context).extension<FinanceColors>()!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (label != null) ...[
          Text(
            label!,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: financeColors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
        ],
        SurfaceCard(
          onTap: onTap,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: 12,
          ),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: iconColor.withValues(alpha: 0.12),
                child: Icon(icon, color: iconColor),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: financeColors.onSurface,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 12,
                        color: financeColors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: financeColors.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _DateTimeField extends StatelessWidget {
  const _DateTimeField({
    required this.icon,
    required this.value,
    required this.onTap,
    super.key,
  });

  final IconData icon;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final financeColors = Theme.of(context).extension<FinanceColors>()!;
    return Material(
      color: financeColors.surfaceContainerLow,
      borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: 14,
          ),
          child: Row(
            children: [
              Icon(icon, size: 18, color: financeColors.onSurfaceVariant),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  value,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: financeColors.onSurface,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NotesField extends StatelessWidget {
  const _NotesField({required this.controller});

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    final financeColors = Theme.of(context).extension<FinanceColors>()!;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: financeColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 0, 0),
            child: Icon(
              Icons.description_outlined,
              size: 20,
              color: financeColors.onSurfaceVariant,
            ),
          ),
          Expanded(
            child: TextFormField(
              key: const Key('tx_note_field'),
              controller: controller,
              maxLines: 3,
              minLines: 2,
              decoration: InputDecoration(
                hintText: 'What was this for?',
                hintStyle: TextStyle(color: financeColors.onSurfaceVariant),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.all(14),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionChipButton extends StatelessWidget {
  const _ActionChipButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.onClear,
    super.key,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final financeColors = Theme.of(context).extension<FinanceColors>()!;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
            border: Border.all(color: financeColors.outlineVariant),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 16, color: financeColors.onSurface),
              const SizedBox(width: 6),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 140),
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: financeColors.onSurface,
                  ),
                ),
              ),
              if (onClear != null) ...[
                const SizedBox(width: 4),
                GestureDetector(
                  onTap: onClear,
                  child: Icon(
                    Icons.close,
                    size: 14,
                    color: financeColors.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _RecurringCard extends StatelessWidget {
  const _RecurringCard({
    required this.enabled,
    required this.frequency,
    required this.onEnabledChanged,
    required this.onFrequencyChanged,
  });

  final bool enabled;
  final RecurrenceFrequency frequency;
  final ValueChanged<bool> onEnabledChanged;
  final ValueChanged<RecurrenceFrequency> onFrequencyChanged;

  @override
  Widget build(BuildContext context) {
    final financeColors = Theme.of(context).extension<FinanceColors>()!;
    return SurfaceCard(
      child: Column(
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor:
                    financeColors.surfaceContainer.withValues(alpha: 0.9),
                child: Icon(
                  Icons.autorenew_rounded,
                  color: financeColors.onSurface,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Recurring',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: financeColors.onSurface,
                      ),
                    ),
                    Text(
                      'Repeat transaction',
                      style: TextStyle(
                        fontSize: 12,
                        color: financeColors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Switch.adaptive(
                key: const Key('tx_recurring_switch'),
                value: enabled,
                onChanged: onEnabledChanged,
              ),
            ],
          ),
          if (enabled) ...[
            const SizedBox(height: AppSpacing.md),
            SegmentedButton<RecurrenceFrequency>(
              segments: [
                for (final f in RecurrenceFrequency.values)
                  ButtonSegment(value: f, label: Text(f.label)),
              ],
              selected: {frequency},
              onSelectionChanged: (sel) => onFrequencyChanged(sel.first),
            ),
          ],
        ],
      ),
    );
  }
}
