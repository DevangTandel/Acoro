import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ispend/core/domain/money.dart';
import 'package:ispend/core/error/result.dart';
import 'package:ispend/core/theme/app_theme.dart';
import 'package:ispend/features/accounts/domain/entities/account.dart';
import 'package:ispend/features/accounts/domain/repositories/account_repository.dart';
import 'package:ispend/features/accounts/presentation/bloc/account_bloc.dart';
import 'package:ispend/features/accounts/presentation/widgets/account_form_dialog.dart';
import 'package:mocktail/mocktail.dart';

class _MockAccountRepository extends Mock implements AccountRepository {}

void main() {
  late _MockAccountRepository mockAccountRepo;

  setUpAll(() {
    registerFallbackValue(
      Account(
        id: 'fallback',
        name: 'Fallback',
        type: AccountType.bankAccount,
        balance: Money.zero(),
        createdAt: DateTime.utc(2026, 1, 1),
      ),
    );
  });

  setUp(() {
    mockAccountRepo = _MockAccountRepository();
    when(() => mockAccountRepo.saveAccount(any())).thenAnswer(
      (invocation) async => Result.success(
        invocation.positionalArguments.first as Account,
      ),
    );
  });

  testWidgets(
    'AccountFormScreen locks currency to Settings primary and creates account',
    (tester) async {
      final accountBloc = AccountBloc(mockAccountRepo);
      addTearDown(accountBloc.close);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: BlocProvider<AccountBloc>.value(
            value: accountBloc,
            child: const AccountFormScreen(),
          ),
        ),
      );

      // Header assertions
      expect(find.text('Add New Account'), findsWidgets);
      expect(
        find.text('Connect your finances for a complete\noverview.'),
        findsOneWidget,
      );

      // 4 stacked field labels — currency locked (no dropdown)
      expect(find.text('Account Name'), findsOneWidget);
      expect(find.text('Account Type'), findsOneWidget);
      expect(find.text('Currency'), findsOneWidget);
      expect(find.text('Initial Balance'), findsOneWidget);
      expect(find.text('Select Account Type'), findsOneWidget);
      expect(find.text(r'USD ($)'), findsOneWidget);
      expect(find.byKey(const Key('account_currency_locked')), findsOneWidget);
      expect(find.byKey(const Key('account_currency_dropdown')), findsNothing);
      expect(find.text('Uses your Settings primary currency.'), findsOneWidget);

      // Fill Account Name
      await tester.enterText(
        find.byKey(const Key('account_name_field')),
        'Main Checking',
      );

      // Select Account Type -> Bank account
      await tester.tap(find.byKey(const Key('account_type_dropdown')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Bank account').last);
      await tester.pumpAndSettle();

      // Enter Initial Balance
      await tester.enterText(
        find.byKey(const Key('account_balance_field')),
        '1500.50',
      );

      // Scroll Create Account button into view and tap
      final saveButtonFinder = find.byKey(const Key('save_account_button'));
      await tester.ensureVisible(saveButtonFinder);
      await tester.pumpAndSettle();
      await tester.tap(saveButtonFinder);
      await tester.pumpAndSettle();

      final captured =
          verify(() => mockAccountRepo.saveAccount(captureAny())).captured.single
              as Account;
      expect(captured.name, 'Main Checking');
      expect(captured.type, AccountType.bankAccount);
      expect(captured.balance.currencyCode, 'USD');
      expect(captured.balance.minorUnits, 150050);
    },
  );

  testWidgets(
    'AccountFormDialog edit path shows read-only balance and preserves it on save',
    (tester) async {
      final existing = Account(
        id: 'acc_edit',
        name: 'Travel Wallet',
        type: AccountType.wallet,
        balance: Money.fromDecimalString('250.75'),
        createdAt: DateTime.utc(2026, 1, 1),
      );
      final accountBloc = AccountBloc(mockAccountRepo);
      addTearDown(accountBloc.close);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: BlocProvider<AccountBloc>.value(
            value: accountBloc,
            child: AccountFormDialog(existingAccount: existing),
          ),
        ),
      );

      expect(find.text('Current Balance'), findsOneWidget);
      expect(find.text(r'$250.75'), findsOneWidget);
      expect(
        find.text('Balances change through transactions only.'),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('account_balance_field')),
          matching: find.byType(TextFormField),
        ),
        findsNothing,
      );

      await tester.enterText(
        find.byKey(const Key('account_name_field')),
        'Holiday Wallet',
      );
      final saveButtonFinder = find.byKey(const Key('save_account_button'));
      await tester.ensureVisible(saveButtonFinder);
      await tester.pumpAndSettle();
      await tester.tap(saveButtonFinder);
      await tester.pumpAndSettle();

      final captured =
          verify(() => mockAccountRepo.saveAccount(captureAny())).captured.single
              as Account;
      expect(captured.name, 'Holiday Wallet');
      expect(captured.balance.minorUnits, existing.balance.minorUnits);
      expect(captured.balance.currencyCode, existing.balance.currencyCode);
    },
  );
}
