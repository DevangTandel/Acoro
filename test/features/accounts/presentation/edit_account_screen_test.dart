import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ispend/core/domain/money.dart';
import 'package:ispend/core/error/result.dart';
import 'package:ispend/core/theme/app_theme.dart';
import 'package:ispend/features/accounts/domain/entities/account.dart';
import 'package:ispend/features/accounts/domain/repositories/account_repository.dart';
import 'package:ispend/features/accounts/presentation/bloc/account_bloc.dart';
import 'package:ispend/features/accounts/presentation/widgets/edit_account_screen.dart';
import 'package:mocktail/mocktail.dart';

class _MockAccountRepository extends Mock implements AccountRepository {}

void main() {
  late _MockAccountRepository mockAccountRepo;

  final existingChecking = Account(
    id: 'acc_main',
    name: 'Main Checking',
    type: AccountType.bankAccount,
    balance: Money.fromDecimalString('12450.00'),
    createdAt: DateTime.utc(2026, 1, 1),
  );

  setUpAll(() {
    registerFallbackValue(existingChecking);
  });

  setUp(() {
    mockAccountRepo = _MockAccountRepository();
    when(() => mockAccountRepo.saveAccount(any())).thenAnswer(
      (invocation) async => Result.success(
        invocation.positionalArguments.first as Account,
      ),
    );
    when(() => mockAccountRepo.archiveAccount(any())).thenAnswer(
      (_) async => const Result.success(null),
    );
    when(() => mockAccountRepo.unarchiveAccount(any())).thenAnswer(
      (_) async => const Result.success(null),
    );
    when(() => mockAccountRepo.deleteAccount(any())).thenAnswer(
      (_) async => const Result.success(null),
    );
  });

  testWidgets(
    'EditAccountScreen renders Core Details and Danger Zone, updates details, and supports Archive & Delete',
    (tester) async {
      final accountBloc = AccountBloc(mockAccountRepo);
      addTearDown(accountBloc.close);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: BlocProvider<AccountBloc>.value(
            value: accountBloc,
            child: EditAccountScreen(account: existingChecking),
          ),
        ),
      );

      // Top bar & header assertions
      expect(find.text('Save'), findsOneWidget);
      expect(find.text('Edit Account'), findsWidgets);
      expect(
        find.text('Update details or manage your account\nsettings.'),
        findsOneWidget,
      );

      // Card 1: Core Details
      expect(find.text('Account Name'), findsOneWidget);
      expect(find.text('Main Checking'), findsOneWidget);
      expect(find.text('Checking'), findsOneWidget);
      expect(find.text('Available Balance'), findsOneWidget);
      expect(find.text(r'$12,450.00'), findsOneWidget);
      expect(
        find.text('Use Adjust balance to post a ledger correction.'),
        findsOneWidget,
      );
      // Balance is read-only (Container, not TextFormField)
      expect(
        find.descendant(
          of: find.byKey(const Key('edit_account_balance_field')),
          matching: find.byType(TextFormField),
        ),
        findsNothing,
      );

      // Large-tx alerts card deferred for v1
      expect(find.text('Account Settings'), findsNothing);
      expect(find.text('Notifications'), findsNothing);
      expect(find.text('Alerts for large transactions'), findsNothing);

      // Card 3: Danger Zone
      expect(find.text('Danger Zone'), findsOneWidget);
      expect(
        find.text('Hide from main views, keep historical data.'),
        findsOneWidget,
      );
      expect(
        find.text('Permanently remove this account and all data.'),
        findsOneWidget,
      );

      // Update name, then tap Save (large-tx alerts UI deferred for v1)
      await tester.enterText(
        find.byKey(const Key('edit_account_name_field')),
        'Primary Checking',
      );
      expect(
        find.byKey(const Key('edit_account_notifications_switch')),
        findsNothing,
      );

      await tester.tap(find.byKey(const Key('edit_account_save_button')));
      await tester.pumpAndSettle();

      final savedAccount =
          verify(() => mockAccountRepo.saveAccount(captureAny())).captured.single
              as Account;
      expect(savedAccount.name, 'Primary Checking');
      expect(savedAccount.balance.minorUnits, existingChecking.balance.minorUnits);
      expect(savedAccount.balance.currencyCode, existingChecking.balance.currencyCode);
    },
  );

  testWidgets(
    'EditAccountScreen Danger Zone Delete Account prompts confirmation and dispatches deleteAccount',
    (tester) async {
      final accountBloc = AccountBloc(mockAccountRepo);
      addTearDown(accountBloc.close);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: BlocProvider<AccountBloc>.value(
            value: accountBloc,
            child: EditAccountScreen(account: existingChecking),
          ),
        ),
      );

      final deleteButton = find.byKey(const Key('delete_account_button'));
      await tester.ensureVisible(deleteButton);
      await tester.pumpAndSettle();
      await tester.tap(deleteButton);
      await tester.pumpAndSettle();

      // Confirmation dialog appears
      expect(find.text('Delete Account?'), findsOneWidget);
      await tester.tap(find.byKey(const Key('confirm_delete_account_button')));
      await tester.pumpAndSettle();

      verify(() => mockAccountRepo.deleteAccount('acc_main')).called(1);
    },
  );
}
