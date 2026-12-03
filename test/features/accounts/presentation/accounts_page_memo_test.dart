import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ispend/core/domain/money.dart';
import 'package:ispend/core/theme/app_theme.dart';
import 'package:ispend/features/accounts/domain/entities/account.dart';
import 'package:ispend/features/accounts/domain/repositories/account_repository.dart';
import 'package:ispend/features/accounts/presentation/bloc/account_bloc.dart';
import 'package:ispend/features/accounts/presentation/bloc/account_event.dart';
import 'package:ispend/features/accounts/presentation/pages/accounts_page.dart';
import 'package:ispend/features/accounts/presentation/widgets/account_list_components.dart';
import 'package:ispend/features/settings/domain/repositories/settings_repository.dart';
import 'package:ispend/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:ispend/features/transactions/domain/entities/transaction_entity.dart';
import 'package:ispend/features/transactions/domain/repositories/transaction_repository.dart';
import 'package:ispend/features/transactions/domain/services/recurring_local_reminder_service.dart';
import 'package:ispend/features/transactions/domain/services/recurring_transaction_materializer.dart';
import 'package:ispend/features/transactions/presentation/bloc/transaction_bloc.dart';
import 'package:ispend/features/transactions/presentation/bloc/transaction_event.dart';
import 'package:mocktail/mocktail.dart';

class _MockAccountRepository extends Mock implements AccountRepository {}

class _MockTransactionRepository extends Mock
    implements TransactionRepository {}

class _MockSettingsRepository extends Mock implements SettingsRepository {}

class _Accounts extends AccountBloc {
  _Accounts(super.repository);

  void setAccounts(List<Account> accounts) {
    emit(state.copyWith(accounts: accounts));
  }
}

class _Transactions extends TransactionBloc {
  _Transactions(TransactionRepository repository)
    : super(
        repository,
        RecurringTransactionMaterializer(repository),
        RecurringLocalReminderService(repository),
      );

  void setTransactions(List<TransactionEntity> transactions) {
    emit(state.copyWith(allTransactions: transactions));
  }
}

class _Settings extends SettingsCubit {
  _Settings(super.repository);

  void setDark(bool enabled) {
    emit(
      state.copyWith(
        settings: state.settings.copyWith(darkModeEnabled: enabled),
      ),
    );
  }
}

void main() {
  final account = Account(
    id: 'acc_checking',
    name: 'Checking',
    type: AccountType.bankAccount,
    balance: Money.fromDecimalString('45280.00'),
    createdAt: DateTime.utc(2026, 1, 1),
  );
  final pay = TransactionEntity(
    id: 'tx_pay',
    title: 'Pay',
    type: TransactionType.income,
    amount: Money.fromDecimalString('100.00'),
    accountId: account.id,
    occurredAt: DateTime.now().toUtc(),
    createdAt: DateTime.now().toUtc(),
  );

  testWidgets('Accounts reuses this month net until the ledger changes', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final accounts = _Accounts(_MockAccountRepository())
      ..setAccounts([account]);
    final transactions = _Transactions(_MockTransactionRepository())
      ..setTransactions([pay]);
    final settings = _Settings(_MockSettingsRepository());
    addTearDown(accounts.close);
    addTearDown(transactions.close);
    addTearDown(settings.close);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: MultiBlocProvider(
          providers: [
            BlocProvider<AccountBloc>.value(value: accounts),
            BlocProvider<TransactionBloc>.value(value: transactions),
            BlocProvider<SettingsCubit>.value(value: settings),
          ],
          child: const AccountsPage(),
        ),
      ),
    );

    Money monthNet() => tester
        .widget<NetWorthHeroHeader>(find.byType(NetWorthHeroHeader))
        .monthlyChangeAmount!;

    NetWorthHeroHeader hero() =>
        tester.widget<NetWorthHeroHeader>(find.byType(NetWorthHeroHeader));

    expect(find.text('Accounts'), findsOneWidget);
    expect(monthNet().minorUnits, 10000);
    final initialNet = monthNet();
    final initialHero = hero();

    settings.setDark(true);
    await tester.pump();

    expect(hero(), same(initialHero));
    expect(monthNet(), same(initialNet));

    await tester.tap(find.byKey(const Key('accounts_search_button')));
    await tester.pump();

    expect(hero(), isNot(same(initialHero)));
    expect(monthNet(), same(initialNet));

    transactions.add(const TransactionEvent.selected('tx_pay'));
    await tester.pump();
    await tester.pump();

    expect(transactions.state.selectedTransactionId, 'tx_pay');
    expect(monthNet(), same(initialNet));

    accounts.add(AccountEvent.selected(account.id));
    await tester.pump();
    await tester.pump();

    expect(monthNet(), same(initialNet));

    transactions.setTransactions([
      pay,
      TransactionEntity(
        id: 'tx_food',
        title: 'Food',
        type: TransactionType.expense,
        amount: Money.fromDecimalString('40.00'),
        accountId: account.id,
        occurredAt: DateTime.now().toUtc(),
        createdAt: DateTime.now().toUtc(),
      ),
    ]);
    await tester.pump();

    expect(monthNet(), isNot(same(initialNet)));
    expect(monthNet().minorUnits, 6000);
  });
}
