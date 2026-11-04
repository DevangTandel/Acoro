import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:ispend/core/domain/currency_option.dart';
import 'package:ispend/features/settings/presentation/cubit/settings_cubit.dart';

Future<void> showPrimaryCurrencySheet(
  BuildContext context, {
  required String selectedCode,
}) {
  return showModalBottomSheet<void>(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    builder: (_) => BlocProvider.value(
      value: context.read<SettingsCubit>(),
      child: _PrimaryCurrencySheet(selectedCode: selectedCode),
    ),
  );
}

class _PrimaryCurrencySheet extends StatelessWidget {
  const _PrimaryCurrencySheet({required this.selectedCode});

  final String selectedCode;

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
                onTap: () async {
                  await context.read<SettingsCubit>().setPrimaryCurrency(
                    opt.code,
                  );
                  if (context.mounted) Navigator.of(context).pop();
                },
              );
            },
          ),
        ),

        const SizedBox(height: 12),
      ],
    );
  }
}
