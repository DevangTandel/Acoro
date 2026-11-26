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
import 'package:ispend/features/categories/domain/services/adjustment_categories.dart';
import 'package:ispend/features/transactions/domain/entities/transaction_entity.dart';
import 'package:ispend/features/transactions/presentation/bloc/transaction_bloc.dart';
import 'package:ispend/features/transactions/presentation/bloc/transaction_event.dart';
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
      (invocation) async =>
          Result.success(invocation.positionalArguments.first as Account),
    );
    when(
      () => mockAccountRepo.archiveAccount(any()),
    ).thenAnswer((_) async => const Result.success(null));
    when(
      () => mockAccountRepo.unarchiveAccount(any()),
    ).thenAnswer((_) async => const Result.success(null));
    when(
      () => mockAccountRepo.deleteAccount(any()),
    ).thenAnswer((_) async => const Result.success(null));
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
          verify(
                () => mockAccountRepo.saveAccount(captureAny()),
              ).captured.single
              as Account;
      expect(savedAccount.name, 'Primary Checking');
      expect(
        savedAccount.balance.minorUnits,
        existingChecking.balance.minorUnits,
      );
      expect(
        savedAccount.balance.currencyCode,
        existingChecking.balance.currencyCode,
      );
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

  group('Adjust balance', () {
    late _FakeTransactionBloc fakeTxBloc;

    setUp(() {
      fakeTxBloc = _FakeTransactionBloc();
    });

    Future<void> openAdjustAndSubmit(
      WidgetTester tester,
      String newBalance,
    ) async {
      final accountBloc = AccountBloc(mockAccountRepo);
      addTearDown(accountBloc.close);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: BlocProvider<AccountBloc>.value(
            value: accountBloc,
            // RepositoryProvider avoids stream wiring on the fake bloc while
            // still satisfying context.read<TransactionBloc?>().
            child: RepositoryProvider<TransactionBloc>.value(
              value: fakeTxBloc,
              child: EditAccountScreen(account: existingChecking),
            ),
          ),
        ),
      );

      final adjustButton = find.byKey(const Key('adjust_balance_button'));
      await tester.ensureVisible(adjustButton);
      await tester.pumpAndSettle();
      await tester.tap(adjustButton);
      await tester.pumpAndSettle();

      final confirm = find.byKey(const Key('confirm_adjust_balance_button'));
      // Unchanged balance: nothing to post, button disabled.
      expect(find.text('Balance is already correct'), findsOneWidget);
      expect(tester.widget<FilledButton>(confirm).onPressed, isNull);

      await tester.enterText(
        find.byKey(const Key('adjust_balance_amount_field')),
        newBalance,
      );
      await tester.pump();
      await tester.tap(confirm);
      await tester.pumpAndSettle();
    }

    testWidgets(
      'increase asks to add as income; confirming records an Adjustment income',
      (tester) async {
        await openAdjustAndSubmit(tester, '12500.00');

        expect(
          find.byKey(const Key('adjust_balance_confirm_dialog')),
          findsOneWidget,
        );
        expect(find.text('Add as income'), findsOneWidget);
        expect(find.text('Adjust balance only'), findsOneWidget);

        await tester.tap(find.byKey(const Key('adjust_confirm_record_button')));
        await tester.pumpAndSettle();

        final created = fakeTxBloc.events.single as TransactionCreated;
        expect(created.type, TransactionType.income);
        expect(created.amount.minorUnits, 5000);
        expect(created.categoryId, AdjustmentCategories.incomeId);
        verifyNever(() => mockAccountRepo.saveAccount(any()));
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'decrease asks to add as expense; confirming records an Adjustment expense',
      (tester) async {
        await openAdjustAndSubmit(tester, '12000.00');

        expect(find.text('Add as expense'), findsOneWidget);
        await tester.tap(find.byKey(const Key('adjust_confirm_record_button')));
        await tester.pumpAndSettle();

        final created = fakeTxBloc.events.single as TransactionCreated;
        expect(created.type, TransactionType.expense);
        expect(created.amount.minorUnits, 45000);
        expect(created.categoryId, AdjustmentCategories.expenseId);
      },
    );

    testWidgets(
      'Adjust balance only updates the balance without creating a transaction',
      (tester) async {
        await openAdjustAndSubmit(tester, '12000.00');

        await tester.tap(
          find.byKey(const Key('adjust_confirm_balance_only_button')),
        );
        await tester.pumpAndSettle();

        expect(fakeTxBloc.events, isEmpty);
        final saved =
            verify(
                  () => mockAccountRepo.saveAccount(captureAny()),
                ).captured.single
                as Account;
        expect(saved.id, 'acc_main');
        expect(saved.balance.minorUnits, 1200000);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('Cancel in the confirm dialog changes nothing', (tester) async {
      await openAdjustAndSubmit(tester, '12000.00');

      await tester.tap(find.byKey(const Key('adjust_confirm_cancel_button')));
      await tester.pumpAndSettle();

      expect(fakeTxBloc.events, isEmpty);
      verifyNever(() => mockAccountRepo.saveAccount(any()));
      expect(tester.takeException(), isNull);
    });
  });
}

class _FakeTransactionBloc extends Fake implements TransactionBloc {
  final List<TransactionEvent> events = [];

  @override
  void add(TransactionEvent event) => events.add(event);
}
