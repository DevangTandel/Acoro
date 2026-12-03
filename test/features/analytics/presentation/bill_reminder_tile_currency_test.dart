import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ispend/core/domain/money.dart';
import 'package:ispend/core/theme/app_theme.dart';
import 'package:ispend/features/analytics/domain/services/dashboard_metrics_calculator.dart';
import 'package:ispend/features/analytics/presentation/widgets/dashboard_middle_cards.dart';
import 'package:ispend/features/settings/domain/repositories/settings_repository.dart';
import 'package:ispend/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:mocktail/mocktail.dart';

class _MockSettingsRepository extends Mock implements SettingsRepository {}

class _Settings extends SettingsCubit {
  _Settings(super.repository);

  void setCurrency(String code) {
    emit(
      state.copyWith(
        settings: state.settings.copyWith(primaryCurrencyCode: code),
      ),
    );
  }
}

void main() {
  final bill = PlannedBillItem(
    title: 'Rent',
    amount: Money.fromDecimalString('10.00'),
    dueLabel: 'Due tomorrow',
    iconKey: 'home',
  );

  testWidgets('bill tile ignores SettingsCubit and keeps the given currency', (
    tester,
  ) async {
    final settings = _Settings(_MockSettingsRepository())..setCurrency('EUR');
    addTearDown(settings.close);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: BlocProvider<SettingsCubit>.value(
          value: settings,
          child: Scaffold(body: BillReminderTile(item: bill)),
        ),
      ),
    );

    expect(find.text(r'$10.00'), findsOneWidget);

    settings.setCurrency('GBP');
    await tester.pump();

    expect(find.text(r'$10.00'), findsOneWidget);
    expect(find.text(bill.amount.format(currencyCode: 'EUR')), findsNothing);
  });

  testWidgets('bill tile formats the currency passed by its parent', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: BillReminderTile(item: bill, primaryCurrencyCode: 'EUR'),
        ),
      ),
    );

    expect(find.text(bill.amount.format(currencyCode: 'EUR')), findsOneWidget);
  });
}
