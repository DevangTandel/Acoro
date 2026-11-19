import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:ispend/core/domain/currency_option.dart';
import 'package:ispend/features/accounts/presentation/bloc/account_bloc.dart';
import 'package:ispend/features/budgets/presentation/cubit/budget_cubit.dart';
import 'package:ispend/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:ispend/features/transactions/presentation/bloc/transaction_bloc.dart';

Future<void> showPrimaryCurrencySheet(
  BuildContext context, {
  required String selectedCode,
}) {
  return showModalBottomSheet<void>(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    builder: (_) => MultiBlocProvider(
      providers: [
        BlocProvider.value(value: context.read<SettingsCubit>()),
        if (context.read<AccountBloc?>() != null)
          BlocProvider.value(value: context.read<AccountBloc>()),
        if (context.read<TransactionBloc?>() != null)
          BlocProvider.value(value: context.read<TransactionBloc>()),
        if (context.read<BudgetCubit?>() != null)
          BlocProvider.value(value: context.read<BudgetCubit>()),
      ],
      child: _PrimaryCurrencySheet(selectedCode: selectedCode),
    ),
  );
}

class _PrimaryCurrencySheet extends StatelessWidget {
  const _PrimaryCurrencySheet({required this.selectedCode});

  final String selectedCode;

  ({int accounts, int budgets, int transactions}) _mismatchCounts(
    BuildContext context,
    String newCode,
  ) {
    final accounts = context.read<AccountBloc?>()?.state.accounts ?? const [];
    final txs =
        context.read<TransactionBloc?>()?.state.allTransactions ?? const [];
    final budgets = context.read<BudgetCubit?>()?.state.budgets ?? const [];

    final accountCount =
        accounts.where((a) => a.balance.currencyCode != newCode).length;
    final budgetCount =
        budgets.where((b) => b.limitAmount.currencyCode != newCode).length;
    final txCount =
        txs.where((t) => t.amount.currencyCode != newCode).length;
    return (
      accounts: accountCount,
      budgets: budgetCount,
      transactions: txCount,
    );
  }

  Future<void> _onSelect(BuildContext context, String code) async {
    if (code == selectedCode) {
      Navigator.of(context).pop();
      return;
    }

    final counts = _mismatchCounts(context, code);
    final hasImpact =
        counts.accounts > 0 || counts.budgets > 0 || counts.transactions > 0;

    if (hasImpact) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Change primary currency?'),
          content: Text(
            'Totals will use $code only.\n\n'
            '${counts.accounts} account(s), ${counts.budgets} budget(s), and '
            '${counts.transactions} transaction(s) in other currencies will '
            'stay as-is and drop out of Home totals until converted.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              key: const Key('confirm_primary_currency_change'),
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Change'),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
    }

    if (!context.mounted) return;
    await context.read<SettingsCubit>().setPrimaryCurrency(code);
    if (context.mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    const options = CurrencyOption.supported;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(20, 16, 20, 8),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Primary Currency',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
          ),
        ),
        Expanded(
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: options.length,
            itemBuilder: (context, index) {
              final opt = options[index];
              return ListTile(
                key: Key('currency_option_${opt.code}'),
                title: Text(opt.displayLabel),
                trailing: opt.code == selectedCode
                    ? const Icon(Icons.check_rounded)
                    : null,
                onTap: () => _onSelect(context, opt.code),
              );
            },
          ),
        ),
        const SizedBox(height: 12),
      ],
    );
  }
}
