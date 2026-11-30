import 'dart:ui' show DisplayFeature, DisplayFeatureState, DisplayFeatureType;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ispend/core/domain/money.dart';
import 'package:ispend/core/error/result.dart';
import 'package:ispend/core/router/app_router.dart';
import 'package:ispend/features/accounts/domain/entities/account.dart';
import 'package:ispend/features/accounts/domain/repositories/account_repository.dart';
import 'package:ispend/features/accounts/presentation/bloc/account_bloc.dart';
import 'package:ispend/features/accounts/presentation/bloc/account_event.dart';
import 'package:ispend/features/accounts/presentation/widgets/account_list_components.dart';
import 'package:ispend/features/budgets/domain/entities/budget_entity.dart';
import 'package:ispend/features/budgets/domain/repositories/budget_repository.dart';
import 'package:ispend/features/budgets/presentation/cubit/budget_cubit.dart';
import 'package:ispend/features/categories/domain/entities/category.dart';
import 'package:ispend/features/categories/domain/repositories/category_repository.dart';
import 'package:ispend/features/categories/presentation/cubit/category_cubit.dart';
import 'package:ispend/features/settings/domain/entities/app_settings.dart';
import 'package:ispend/features/settings/domain/repositories/settings_repository.dart';
import 'package:ispend/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:ispend/features/transactions/domain/entities/transaction_entity.dart';
import 'package:ispend/features/transactions/domain/repositories/transaction_repository.dart';
import 'package:ispend/features/transactions/domain/services/recurring_local_reminder_service.dart';
import 'package:ispend/features/transactions/domain/services/recurring_transaction_materializer.dart';
import 'package:ispend/features/transactions/presentation/bloc/transaction_bloc.dart';
import 'package:ispend/features/transactions/presentation/bloc/transaction_event.dart';
import 'package:ispend/main.dart';
import 'package:mocktail/mocktail.dart';

class _MockAccountRepository extends Mock implements AccountRepository {}

class _MockCategoryRepository extends Mock implements CategoryRepository {}

class _MockTransactionRepository extends Mock
    implements TransactionRepository {}

class _MockBudgetRepository extends Mock implements BudgetRepository {}

class _MockSettingsRepository extends Mock implements SettingsRepository {}

void main() {
  late _MockAccountRepository mockAccountRepo;
  late _MockCategoryRepository mockCategoryRepo;
  late _MockTransactionRepository mockTransactionRepo;
  late _MockBudgetRepository mockBudgetRepo;
  late _MockSettingsRepository mockSettingsRepo;

  final sampleAccounts = [
    Account(
      id: 'acc_checking',
      name: 'Main Checking',
      type: AccountType.bankAccount,
      balance: Money.fromDecimalString('2400.00'),
      createdAt: DateTime.utc(2026, 10, 1),
    ),
    Account(
      id: 'acc_visa',
      name: 'Rewards Visa',
      type: AccountType.creditCard,
      balance: Money.fromDecimalString('-400.00'),
      creditLimit: Money.fromDecimalString('2000.00'),
      createdAt: DateTime.utc(2026, 10, 2),
    ),
  ];

  const sampleCategories = [
    Category(
      id: 'cat_food',
      name: 'Food & Dining',
      type: CategoryType.expense,
      iconKey: 'restaurant',
      colorValue: 0xFFEA580C,
    ),
  ];

  setUpAll(() {
    registerFallbackValue(AppSettings.defaults);
  });

  setUp(() {
    mockAccountRepo = _MockAccountRepository();
    mockCategoryRepo = _MockCategoryRepository();
    mockTransactionRepo = _MockTransactionRepository();
    mockBudgetRepo = _MockBudgetRepository();
    mockSettingsRepo = _MockSettingsRepository();

    when(
      () => mockSettingsRepo.seedDefaultsIfNeeded(),
    ).thenAnswer((_) async => const Result.success(null));

    when(
      () => mockSettingsRepo.watchSettings(),
    ).thenAnswer((_) => Stream.value(AppSettings.defaults));

    when(() => mockSettingsRepo.saveSettings(any())).thenAnswer(
      (i) async => Result.success(i.positionalArguments.first as AppSettings),
    );

    when(
      () => mockAccountRepo.watchAccounts(
        includeArchived: any(named: 'includeArchived'),
      ),
    ).thenAnswer((_) => Stream.value(sampleAccounts));
    when(
      () => mockAccountRepo.watchAccounts(),
    ).thenAnswer((_) => Stream.value(sampleAccounts));
    when(
      () => mockCategoryRepo.seedDefaultCategoriesIfNeeded(),
    ).thenAnswer((_) async => const Result.success(null));
    when(
      () => mockCategoryRepo.watchCategories(),
    ).thenAnswer((_) => Stream.value(sampleCategories));
    when(() => mockTransactionRepo.watchTransactions()).thenAnswer(
      (_) => Stream.value([
        TransactionEntity(
          id: 'tx_coffee',
          title: 'Morning Espresso',
          type: TransactionType.expense,
          amount: Money.fromDecimalString('180.00'),
          accountId: 'acc_checking',
          categoryId: 'cat_food',
          occurredAt: DateTime.utc(2026, 10, 30),
          createdAt: DateTime.utc(2026, 10, 30),
        ),
      ]),
    );
    when(() => mockTransactionRepo.getTransactions()).thenAnswer(
      (_) async => Result.success([
        TransactionEntity(
          id: 'tx_coffee',
          title: 'Morning Espresso',
          type: TransactionType.expense,
          amount: Money.fromDecimalString('180.00'),
          accountId: 'acc_checking',
          categoryId: 'cat_food',
          occurredAt: DateTime.utc(2026, 10, 30),
          createdAt: DateTime.utc(2026, 10, 30),
        ),
      ]),
    );
    when(
      () => mockBudgetRepo.watchBudgetsForMonth(
        year: any(named: 'year'),
        month: any(named: 'month'),
      ),
    ).thenAnswer(
      (_) => Stream.value([
        BudgetEntity.createId(
          year: 2026,
          month: 10,
          categoryId: 'cat_food',
          limitAmount: Money.fromDecimalString('200.00'),
        ),
      ]),
    );
    when(
      () => mockBudgetRepo.getBudgetsForMonth(
        year: any(named: 'year'),
        month: any(named: 'month'),
      ),
    ).thenAnswer((_) async => const Result.success(<BudgetEntity>[]));
  });

  Widget buildTestableApp({String initialLocation = AppRoutes.dashboard}) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<AccountBloc>(
          create: (_) =>
              AccountBloc(mockAccountRepo)..add(const AccountEvent.started()),
        ),
        BlocProvider<CategoryCubit>(
          create: (_) => CategoryCubit(mockCategoryRepo)..initialize(),
        ),
        BlocProvider<TransactionBloc>(
          create: (_) => TransactionBloc(
            mockTransactionRepo,
            RecurringTransactionMaterializer(mockTransactionRepo),
            RecurringLocalReminderService(mockTransactionRepo),
          )..add(const TransactionEvent.started()),
        ),
        BlocProvider<BudgetCubit>(
          create: (_) =>
              BudgetCubit(mockBudgetRepo)..initialize(year: 2026, month: 10),
        ),
        BlocProvider<SettingsCubit>(
          create: (_) => SettingsCubit(mockSettingsRepo)..initialize(),
        ),
      ],
      child: ISpendApp(
        skipBiometricGate: true,
        skipFirstRunGate: true,
        skipLaunchSplash: true,
        routerConfig: createAppRouter(initialLocation: initialLocation),
      ),
    );
  }

  group(
    'Adaptive & Foldable Multi-Viewport Suite (Dashboard, Accounts, Transactions, Budgets)',
    () {
      testWidgets(
        'Compact (Phone 390x844): renders Dashboard, navigates to Accounts, Transactions, and Budgets cleanly',
        (tester) async {
          tester.view.physicalSize = const Size(390, 844);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(() {
            tester.view.resetPhysicalSize();
            tester.view.resetDevicePixelRatio();
          });

          await tester.pumpWidget(buildTestableApp());
          await tester.pumpAndSettle();

          expect(find.byKey(const Key('adaptive_bottom_nav')), findsOneWidget);
          expect(
            find.byKey(const Key('dashboard_net_worth_text')),
            findsOneWidget,
          );
          expect(find.text('Total Balance'), findsOneWidget);
          expect(find.byKey(const Key('monthly_spend_chart_card')), findsOneWidget);

          // Tap avatar → Settings
          await tester.tap(find.byKey(const Key('top_bar_setting_button')));
          await tester.pumpAndSettle();
          expect(find.text('Settings'), findsOneWidget);
          expect(find.text('Local Backup'), findsOneWidget);
          await tester.tap(find.byKey(const Key('top_bar_back_button')));
          await tester.pumpAndSettle();

          // Tap the Top Bar Trend Button to open Trends & Analytics screen
          await tester.tap(find.byKey(const Key('top_bar_trend_button')));
          await tester.pumpAndSettle();
          expect(find.text('Spending over time'), findsOneWidget);
          expect(find.byKey(const Key('month_spend_status_card')), findsOneWidget);
          expect(
            find.byKey(const Key('top_spending_categories_card')),
            findsOneWidget,
          );
          expect(
            find.textContaining('You have spent', findRichText: true),
            findsOneWidget,
          );
          await tester.scrollUntilVisible(
            find.text('CASH FLOW ANALYSIS'),
            200,
            scrollable: find.byType(Scrollable).first,
          );
          expect(find.text('CASH FLOW ANALYSIS'), findsOneWidget);
          await tester.scrollUntilVisible(
            find.text('THIS MONTH VS LAST'),
            200,
            scrollable: find.byType(Scrollable).first,
          );
          expect(find.text('THIS MONTH VS LAST'), findsOneWidget);

          // Pop back to Dashboard and navigate to Accounts tab to verify Assets & Liabilities sections
          await tester.tap(find.byKey(const Key('top_bar_back_button')));
          await tester.pumpAndSettle();

          await tester.tap(find.text('Accounts'));
          await tester.pumpAndSettle();
          expect(find.text('TOTAL NET WORTH'), findsOneWidget);
          // "Assets"/"Liabilities" also appear as hero chips; scope to the
          // account list sections.
          Finder groupTitle(String title) => find.descendant(
            of: find.byType(AccountGroupSection),
            matching: find.text(title),
          );
          expect(groupTitle('Assets'), findsOneWidget);
          expect(find.text('Main Checking'), findsOneWidget);
          expect(groupTitle('Liabilities'), findsOneWidget);
          expect(find.text('Rewards Visa'), findsOneWidget);
          expect(find.byKey(const Key('add_account_button')), findsOneWidget);

          // Tap Main Checking on Phone to push full-screen AccountDetailPage
          await tester.tap(find.text('Main Checking'));
          await tester.pumpAndSettle();
          expect(find.text('Deposit Funds'), findsOneWidget);
          expect(find.text('This Month'), findsOneWidget);
          expect(find.text('Recent Activity'), findsOneWidget);
          await tester.tap(find.byKey(const Key('account_detail_back_button')));
          await tester.pumpAndSettle();

          await tester.tap(find.text('Budgets'));
          await tester.pumpAndSettle();
          expect(find.text('Budgets'), findsWidgets);
          expect(find.text('Warning (80%+)'), findsOneWidget);
        },
      );

      testWidgets(
        'Foldable (673x841 with vertical hinge): renders medium NavigationRail and 2-pane Dashboard & Accounts',
        (tester) async {
          tester.view.physicalSize = const Size(673, 841);
          tester.view.devicePixelRatio = 1.0;
          tester.view.displayFeatures = const [
            DisplayFeature(
              bounds: Rect.fromLTWH(330, 0, 13, 841),
              type: DisplayFeatureType.hinge,
              state: DisplayFeatureState.postureFlat,
            ),
          ];
          addTearDown(() {
            tester.view.resetPhysicalSize();
            tester.view.resetDevicePixelRatio();
            tester.view.resetDisplayFeatures();
          });

          await tester.pumpWidget(
            buildTestableApp(initialLocation: AppRoutes.dashboard),
          );
          await tester.pumpAndSettle();

          expect(
            find.byKey(const Key('adaptive_nav_rail_medium')),
            findsOneWidget,
          );
          expect(find.text('Budget Progress'), findsOneWidget);
          expect(
            find.byKey(const Key('dashboard_planning_bills')),
            findsOneWidget,
          );
          expect(find.text('Transactions'), findsWidgets);
          expect(find.text('Goals & Wealth'), findsNothing);
        },
      );

      testWidgets(
        'Expanded (Tablet 1024x768): renders extended NavigationRail and dual-pane Budgets + BarChart',
        (tester) async {
          tester.view.physicalSize = const Size(1024, 768);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(() {
            tester.view.resetPhysicalSize();
            tester.view.resetDevicePixelRatio();
          });

          await tester.pumpWidget(
            buildTestableApp(initialLocation: AppRoutes.budgets),
          );
          await tester.pumpAndSettle();

          expect(
            find.byKey(const Key('adaptive_nav_rail_extended')),
            findsOneWidget,
          );
          expect(find.text('Budget Allocation vs. Spending'), findsOneWidget);
        },
      );
    },
  );
}
