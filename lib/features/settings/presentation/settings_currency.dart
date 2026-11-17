import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:ispend/core/domain/currency_option.dart';
import 'package:ispend/features/settings/presentation/cubit/settings_cubit.dart';

/// Reads the Settings primary currency from the nearest [SettingsCubit].
extension SettingsCurrencyContext on BuildContext {
  /// Watches Settings so UI rebuilds when the primary currency changes.
  String watchPrimaryCurrencyCode() {
    return watch<SettingsCubit?>()?.state.settings.primaryCurrencyCode ??
        CurrencyOption.fallbackCode;
  }

  /// One-shot read (e.g. form submit / callbacks). Prefer [watchPrimaryCurrencyCode]
  /// inside [StatelessWidget.build] / [State.build].
  String readPrimaryCurrencyCode() {
    return read<SettingsCubit?>()?.state.settings.primaryCurrencyCode ??
        CurrencyOption.fallbackCode;
  }
}
