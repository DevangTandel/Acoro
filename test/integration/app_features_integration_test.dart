import 'dart:async';
import 'dart:io';
import 'dart:ui' show DisplayFeature, DisplayFeatureState, DisplayFeatureType;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ispend/core/di/injection.dart';
import 'package:ispend/core/domain/money.dart';
import 'package:ispend/core/error/app_failure.dart';
import 'package:ispend/core/error/result.dart';
import 'package:ispend/core/router/app_router.dart';
import 'package:ispend/core/theme/app_theme.dart';
import 'package:ispend/features/accounts/domain/entities/account.dart';
import 'package:ispend/features/accounts/domain/repositories/account_repository.dart';
import 'package:ispend/features/accounts/presentation/bloc/account_bloc.dart';
import 'package:ispend/features/accounts/presentation/bloc/account_event.dart';
import 'package:ispend/features/accounts/presentation/pages/account_detail_page.dart';
import 'package:ispend/features/accounts/presentation/widgets/account_list_components.dart';
import 'package:ispend/features/budgets/domain/entities/budget_entity.dart';
import 'package:ispend/features/budgets/domain/repositories/budget_repository.dart';
import 'package:ispend/features/budgets/presentation/cubit/budget_cubit.dart';
import 'package:ispend/features/categories/domain/entities/category.dart';
import 'package:ispend/features/categories/domain/repositories/category_repository.dart';
import 'package:ispend/features/categories/presentation/cubit/category_cubit.dart';
import 'package:ispend/features/settings/domain/entities/app_settings.dart';
import 'package:ispend/features/settings/domain/repositories/settings_repository.dart';
import 'package:ispend/features/settings/domain/services/biometric_auth_service.dart';
import 'package:ispend/features/settings/domain/services/clear_financial_data_service.dart';
import 'package:ispend/features/settings/domain/services/data_export_service.dart';
import 'package:ispend/features/settings/domain/services/local_backup_service.dart';
import 'package:ispend/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:ispend/features/settings/presentation/pages/settings_page.dart';
import 'package:ispend/features/transactions/domain/entities/transaction_entity.dart';
import 'package:ispend/features/transactions/domain/repositories/transaction_repository.dart';
import 'package:ispend/features/transactions/domain/services/recurring_local_reminder_service.dart';
import 'package:ispend/features/transactions/domain/services/recurring_transaction_materializer.dart';
import 'package:ispend/features/transactions/presentation/bloc/transaction_bloc.dart';
import 'package:ispend/features/transactions/presentation/bloc/transaction_event.dart';
import 'package:ispend/main.dart';
import 'package:share_plus/share_plus.dart';

/// Shared mutable store so repository fakes emit UI updates after CRUD.
class _AppDataStore {
  _AppDataStore({
    required List<Account> accounts,
    required List<Category> categories,
    required List<TransactionEntity> transactions,
    required List<BudgetEntity> budgets,
  }) : accounts = List<Account>.from(accounts),
       categories = List<Category>.from(categories),
       transactions = List<TransactionEntity>.from(transactions),
       budgets = List<BudgetEntity>.from(budgets);

  final List<Account> accounts;
  final List<Category> categories;
  final List<TransactionEntity> transactions;
  final List<BudgetEntity> budgets;

  final _accountsController = StreamController<List<Account>>.broadcast();
  final _categoriesController = StreamController<List<Category>>.broadcast();
  final _transactionsController =
      StreamController<List<TransactionEntity>>.broadcast();
  final _budgetsController = StreamController<List<BudgetEntity>>.broadcast();

  void emitAccounts() =>
      _accountsController.add(List<Account>.unmodifiable(accounts));
  void emitCategories() =>
      _categoriesController.add(List<Category>.unmodifiable(categories));
  void emitTransactions() => _transactionsController.add(
    List<TransactionEntity>.unmodifiable(transactions),
  );
  void emitBudgets() =>
      _budgetsController.add(List<BudgetEntity>.unmodifiable(budgets));

  Future<void> dispose() async {
    await _accountsController.close();
    await _categoriesController.close();
    await _transactionsController.close();
    await _budgetsController.close();
  }
}

class _FakeAccountRepository implements AccountRepository {
  _FakeAccountRepository(this._store);

  final _AppDataStore _store;

  @override
  Stream<List<Account>> watchAccounts({bool includeArchived = false}) async* {
    yield _filtered(includeArchived);
    yield* _store._accountsController.stream.map(
      (_) => _filtered(includeArchived),
    );
  }

  List<Account> _filtered(bool includeArchived) {
    final list = includeArchived
        ? _store.accounts
        : _store.accounts.where((a) => !a.isArchived).toList();
    return List<Account>.unmodifiable(list);
  }

  @override
  Future<Result<List<Account>>> getAccounts({
    bool includeArchived = false,
  }) async => Result.success(_filtered(includeArchived));

  @override
  Future<Result<Account>> getAccountById(String accountId) async {
    final match = _store.accounts.where((a) => a.id == accountId).firstOrNull;
    if (match == null) {
      return const Result.failure(
        AppFailure.notFound(message: 'Account not found'),
      );
    }
    return Result.success(match);
  }

  @override
  Future<Result<Account>> saveAccount(Account account) async {
    final index = _store.accounts.indexWhere((a) => a.id == account.id);
    if (index >= 0) {
      _store.accounts[index] = account;
    } else {
      _store.accounts.add(account);
    }
    _store.emitAccounts();
    return Result.success(account);
  }

  @override
  Future<Result<Account>> updateAccountBalance({
    required String accountId,
    required Money newBalance,
  }) async {
    final index = _store.accounts.indexWhere((a) => a.id == accountId);
    if (index < 0) {
      return const Result.failure(
        AppFailure.notFound(message: 'Account not found'),
      );
    }
    final updated = _store.accounts[index].copyWith(balance: newBalance);
    _store.accounts[index] = updated;
    _store.emitAccounts();
    return Result.success(updated);
  }

  @override
  Future<Result<void>> archiveAccount(String accountId) async {
    final index = _store.accounts.indexWhere((a) => a.id == accountId);
    if (index < 0) {
      return const Result.failure(
        AppFailure.notFound(message: 'Account not found'),
      );
    }
    _store.accounts[index] = _store.accounts[index].copyWith(isArchived: true);
    _store.emitAccounts();
    return const Result.success(null);
  }

  @override
  Future<Result<void>> unarchiveAccount(String accountId) async {
    final index = _store.accounts.indexWhere((a) => a.id == accountId);
    if (index < 0) {
      return const Result.failure(
        AppFailure.notFound(message: 'Account not found'),
      );
    }
    _store.accounts[index] = _store.accounts[index].copyWith(isArchived: false);
    _store.emitAccounts();
    return const Result.success(null);
  }

  @override
  Future<Result<void>> deleteAccount(String accountId) async {
    _store.accounts.removeWhere((a) => a.id == accountId);
    _store.transactions.removeWhere((t) => t.accountId == accountId);
    _store.emitAccounts();
    _store.emitTransactions();
    return const Result.success(null);
  }
}

class _FakeCategoryRepository implements CategoryRepository {
  _FakeCategoryRepository(this._store);

  final _AppDataStore _store;

  @override
  Stream<List<Category>> watchCategories({
    bool includeArchived = false,
  }) async* {
    yield List<Category>.unmodifiable(_store.categories);
    yield* _store._categoriesController.stream;
  }

  @override
  Future<Result<List<Category>>> getCategories({
    bool includeArchived = false,
  }) async => Result.success(List<Category>.unmodifiable(_store.categories));

  @override
  Future<Result<void>> seedDefaultCategoriesIfNeeded() async =>
      const Result.success(null);

  @override
  Future<Result<Category>> saveCategory(Category category) async {
    final index = _store.categories.indexWhere((c) => c.id == category.id);
    if (index >= 0) {
      _store.categories[index] = category;
    } else {
      _store.categories.add(category);
    }
    _store.emitCategories();
    return Result.success(category);
  }

  @override
  Future<Result<void>> archiveCategory(String categoryId) async {
    _store.categories.removeWhere((c) => c.id == categoryId);
    _store.emitCategories();
    return const Result.success(null);
  }
}

class _FakeTransactionRepository implements TransactionRepository {
  _FakeTransactionRepository(this._store);

  final _AppDataStore _store;

  void _applyImpact(TransactionEntity tx, {required bool reverse}) {
    final sign = reverse ? -1 : 1;
    final index = _store.accounts.indexWhere((a) => a.id == tx.accountId);
    if (index < 0) return;

    var balance = _store.accounts[index].balance;
    if (tx.type.isIncome) {
      balance = Money(
        minorUnits: balance.minorUnits + (sign * tx.amount.minorUnits),
        currencyCode: balance.currencyCode,
      );
    } else if (tx.type.isExpense) {
      balance = Money(
        minorUnits: balance.minorUnits - (sign * tx.amount.minorUnits),
        currencyCode: balance.currencyCode,
      );
    } else if (tx.type.isTransfer) {
      balance = Money(
        minorUnits: balance.minorUnits - (sign * tx.amount.minorUnits),
        currencyCode: balance.currencyCode,
      );
      final destId = tx.destinationAccountId;
      if (destId != null) {
        final destIndex = _store.accounts.indexWhere((a) => a.id == destId);
        if (destIndex >= 0) {
          final dest = _store.accounts[destIndex].balance;
          _store.accounts[destIndex] = _store.accounts[destIndex].copyWith(
            balance: Money(
              minorUnits: dest.minorUnits + (sign * tx.amount.minorUnits),
              currencyCode: dest.currencyCode,
            ),
          );
        }
      }
    }
    _store.accounts[index] = _store.accounts[index].copyWith(balance: balance);
    _store.emitAccounts();
  }

  @override
  Stream<List<TransactionEntity>> watchTransactions() async* {
    yield List<TransactionEntity>.unmodifiable(_store.transactions);
    yield* _store._transactionsController.stream;
  }

  @override
  Future<Result<List<TransactionEntity>>> getTransactions() async =>
      Result.success(List<TransactionEntity>.unmodifiable(_store.transactions));

  @override
  Future<Result<TransactionEntity>> createTransaction(
    TransactionEntity transaction,
  ) async {
    _store.transactions.insert(0, transaction);
    _applyImpact(transaction, reverse: false);
    _store.emitTransactions();
    return Result.success(transaction);
  }

  @override
  Future<Result<TransactionEntity>> updateTransaction(
    TransactionEntity updatedTransaction,
  ) async {
    final index = _store.transactions.indexWhere(
      (t) => t.id == updatedTransaction.id,
    );
    if (index < 0) {
      return const Result.failure(
        AppFailure.notFound(message: 'Transaction not found'),
      );
    }
    _applyImpact(_store.transactions[index], reverse: true);
    _store.transactions[index] = updatedTransaction;
    _applyImpact(updatedTransaction, reverse: false);
    _store.emitTransactions();
    return Result.success(updatedTransaction);
  }

  @override
  Future<Result<void>> deleteTransaction(String transactionId) async {
    final index = _store.transactions.indexWhere((t) => t.id == transactionId);
    if (index < 0) {
      return const Result.failure(
        AppFailure.notFound(message: 'Transaction not found'),
      );
    }
    _applyImpact(_store.transactions[index], reverse: true);
    _store.transactions.removeAt(index);
    _store.emitTransactions();
    return const Result.success(null);
  }
}

class _FakeSettingsRepository implements SettingsRepository {
  AppSettings settings = AppSettings.defaults;
  final _settingsController = StreamController<AppSettings>.broadcast();

  void dispose() {
    _settingsController.close();
  }

  @override
  Stream<AppSettings> watchSettings() async* {
    yield settings;
    yield* _settingsController.stream;
  }

  @override
  Future<Result<AppSettings>> getSettings() async => Result.success(settings);

  @override
  Future<Result<AppSettings>> saveSettings(AppSettings next) async {
    settings = next;
    _settingsController.add(settings);
    return Result.success(settings);
  }

  @override
  Future<Result<void>> seedDefaultsIfNeeded() async =>
      const Result.success(null);
}

class _FakeBiometricAuthService implements BiometricAuthService {
  @override
  Future<bool> authenticate({String reason = 'Unlock ACORO'}) async => true;

  @override
  Future<bool> isDeviceSupported() async => true;
}

class _FakeBackupService implements LocalBackupService {
  DateTime? lastSynced;

  @override
  Future<Result<File>> createBackup({
    required String passphrase,
    Directory? overrideDirectory,
  }) async {
    lastSynced = DateTime.now().toUtc();
    final dir = overrideDirectory ?? Directory.systemTemp;
    final file = File('${dir.path}/fake_backup.ispendbak')
      ..writeAsStringSync('fake');
    return Result.success(file);
  }

  @override
  Future<Result<void>> restoreBackup(
    File file, {
    String? passphrase,
    Directory? overrideDirectory,
  }) async => const Result.success(null);
}

class _FakeClearDataService implements ClearFinancialDataService {
  _FakeClearDataService(this._store, this._settingsRepo);

  final _AppDataStore _store;
  final _FakeSettingsRepository _settingsRepo;

  @override
  Future<Result<void>> clearAllFinancialData({
    Directory? documentsDirectory,
  }) async {
    _store.accounts.clear();
    _store.transactions.clear();
    _store.budgets.clear();
    _store.categories
      ..clear()
      ..addAll(const [
        Category(
          id: 'cat_food',
          name: 'Food',
          type: CategoryType.expense,
          iconKey: 'restaurant',
          colorValue: 0xFFEA580C,
        ),
      ]);
    _store.emitAccounts();
    _store.emitTransactions();
    _store.emitBudgets();
    _store.emitCategories();
    await _settingsRepo.saveSettings(AppSettings.defaults);
    return const Result.success(null);
  }
}

class _FakeBudgetRepository implements BudgetRepository {
  _FakeBudgetRepository(this._store);

  final _AppDataStore _store;

  @override
  Stream<List<BudgetEntity>> watchBudgetsForMonth({
    required int year,
    required int month,
  }) async* {
    List<BudgetEntity> filtered() => _store.budgets
        .where((b) => b.year == year && b.month == month)
        .toList();

    yield List<BudgetEntity>.unmodifiable(filtered());
    yield* _store._budgetsController.stream.map((_) => filtered());
  }

  @override
  Future<Result<List<BudgetEntity>>> getBudgetsForMonth({
    required int year,
    required int month,
  }) async => Result.success(
    _store.budgets.where((b) => b.year == year && b.month == month).toList(),
  );

  @override
  Future<Result<BudgetEntity>> saveBudget(BudgetEntity budget) async {
    final index = _store.budgets.indexWhere((b) => b.id == budget.id);
    if (index >= 0) {
      _store.budgets[index] = budget;
    } else {
      _store.budgets.add(budget);
    }
    _store.emitBudgets();
    return Result.success(budget);
  }

  @override
  Future<Result<void>> deleteBudget(String budgetId) async {
    _store.budgets.removeWhere((b) => b.id == budgetId);
    _store.emitBudgets();
    return const Result.success(null);
  }
}

void main() {
  late _AppDataStore store;
  late _FakeAccountRepository accountRepo;
  late _FakeCategoryRepository categoryRepo;
  late _FakeTransactionRepository transactionRepo;
  late _FakeBudgetRepository budgetRepo;
  late _FakeSettingsRepository settingsRepo;
  late _FakeBackupService backupService;
  late _FakeClearDataService clearDataService;
  late _FakeBiometricAuthService biometricService;

  final now = DateTime.now().toUtc();
  final today = DateTime.utc(now.year, now.month, now.day, 12);

  List<Account> seedAccounts() => [
    Account(
      id: 'acc_checking',
      name: 'Checking',
      type: AccountType.bankAccount,
      balance: Money.fromDecimalString('2400.00'),
      createdAt: today.subtract(const Duration(days: 30)),
    ),
    Account(
      id: 'acc_savings',
      name: 'Fund',
      type: AccountType.savings,
      balance: Money.fromDecimalString('5000.00'),
      createdAt: today.subtract(const Duration(days: 20)),
    ),
    Account(
      id: 'acc_visa',
      name: 'Visa',
      type: AccountType.creditCard,
      balance: Money.fromDecimalString('-400.00'),
      creditLimit: Money.fromDecimalString('2000.00'),
      createdAt: today.subtract(const Duration(days: 10)),
    ),
  ];

  List<Category> seedCategories() => const [
    Category(
      id: 'cat_food',
      name: 'Food',
      type: CategoryType.expense,
      iconKey: 'restaurant',
      colorValue: 0xFFEA580C,
    ),
    Category(
      id: 'cat_salary',
      name: 'Salary',
      type: CategoryType.income,
      iconKey: 'payments',
      colorValue: 0xFF006C49,
    ),
    Category(
      id: 'cat_transport',
      name: 'Transport',
      type: CategoryType.expense,
      iconKey: 'directions_car',
      colorValue: 0xFF1D4ED8,
    ),
  ];

  List<TransactionEntity> seedTransactions() => [
    TransactionEntity(
      id: 'tx_coffee',
      title: 'Espresso',
      type: TransactionType.expense,
      amount: Money.fromDecimalString('4.50'),
      accountId: 'acc_checking',
      categoryId: 'cat_food',
      occurredAt: today,
      createdAt: today,
    ),
    TransactionEntity(
      id: 'tx_paycheck',
      title: 'Paycheck',
      type: TransactionType.income,
      amount: Money.fromDecimalString('50.00'),
      accountId: 'acc_checking',
      categoryId: 'cat_salary',
      occurredAt: today.subtract(const Duration(days: 2)),
      createdAt: today.subtract(const Duration(days: 2)),
    ),
  ];

  List<BudgetEntity> seedBudgets() => [
    BudgetEntity.createId(
      year: now.year,
      month: now.month,
      categoryId: 'cat_food',
      limitAmount: Money.fromDecimalString('200.00'),
    ),
  ];

  setUp(() {
    store = _AppDataStore(
      accounts: seedAccounts(),
      categories: seedCategories(),
      transactions: seedTransactions(),
      budgets: seedBudgets(),
    );
    accountRepo = _FakeAccountRepository(store);
    categoryRepo = _FakeCategoryRepository(store);
    transactionRepo = _FakeTransactionRepository(store);
    budgetRepo = _FakeBudgetRepository(store);
    settingsRepo = _FakeSettingsRepository();
    backupService = _FakeBackupService();
    clearDataService = _FakeClearDataService(store, settingsRepo);
    biometricService = _FakeBiometricAuthService();

    // Dialog/dropdown layouts can overflow in tight test viewports; ignore those.
    final previousOnError = FlutterError.onError;
    FlutterError.onError = (details) {
      final text = '${details.exceptionAsString()}\n${details.toString()}';
      if (text.contains('overflowed')) {
        return;
      }
      previousOnError?.call(details);
    };
    addTearDown(() => FlutterError.onError = previousOnError);
  });

  void ignoreLayoutOverflows() {
    final previousOnError = FlutterError.onError;
    FlutterError.onError = (details) {
      final text = '${details.exceptionAsString()}\n${details.toString()}';
      if (text.contains('overflowed') || text.contains('deactivated widget')) {
        return;
      }
      previousOnError?.call(details);
    };
    addTearDown(() => FlutterError.onError = previousOnError);
  }

  /// [find.text] also matches [EditableText]; this matches only [Text] widgets.
  Finder plainText(String value) => find.byWidgetPredicate(
    (widget) => widget is Text && widget.data == value,
    description: 'Text("$value")',
  );

  /// "Assets" / "Liabilities" also appear as chips in the net-worth hero;
  /// scope to the account list sections.
  Finder groupTitle(String title) => find.descendant(
    of: find.byType(AccountGroupSection),
    matching: plainText(title),
  );

  /// Nav labels also appear as section titles (e.g. "Transactions"); scope to shell.
  Finder navLabel(String label) {
    final bottom = find.byKey(const Key('adaptive_bottom_nav'));
    if (bottom.evaluate().isNotEmpty) {
      return find.descendant(of: bottom, matching: find.text(label));
    }
    final mediumRail = find.byKey(const Key('adaptive_nav_rail_medium'));
    if (mediumRail.evaluate().isNotEmpty) {
      return find.descendant(of: mediumRail, matching: find.text(label));
    }
    final extendedRail = find.byKey(const Key('adaptive_nav_rail_extended'));
    if (extendedRail.evaluate().isNotEmpty) {
      return find.descendant(of: extendedRail, matching: find.text(label));
    }
    return find.text(label);
  }

  Future<void> scrollUntilFound(
    WidgetTester tester,
    Finder finder, {
    double delta = 300,
  }) async {
    for (var i = 0; i < 12 && finder.evaluate().isEmpty; i++) {
      await tester.drag(find.byType(Scrollable).first, Offset(0, -delta));
      await tester.pumpAndSettle();
    }
    expect(finder, findsWidgets);
  }

  tearDown(() async {
    await store.dispose();
    settingsRepo.dispose();
  });

  Widget buildApp({String initialLocation = AppRoutes.dashboard}) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<AccountBloc>(
          create: (_) =>
              AccountBloc(accountRepo)..add(const AccountEvent.started()),
        ),
        BlocProvider<CategoryCubit>(
          create: (_) => CategoryCubit(categoryRepo)..initialize(),
        ),
        BlocProvider<TransactionBloc>(
          create: (_) => TransactionBloc(
            transactionRepo,
            RecurringTransactionMaterializer(transactionRepo),
            RecurringLocalReminderService(transactionRepo),
          )..add(const TransactionEvent.started()),
        ),
        BlocProvider<BudgetCubit>(
          create: (_) =>
              BudgetCubit(budgetRepo)
                ..initialize(year: now.year, month: now.month),
        ),
        BlocProvider<SettingsCubit>(
          create: (_) => SettingsCubit(settingsRepo)..initialize(),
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

  Widget buildSettingsHarness() {
    return MultiBlocProvider(
      providers: [
        BlocProvider<AccountBloc>(
          create: (_) =>
              AccountBloc(accountRepo)..add(const AccountEvent.started()),
        ),
        BlocProvider<CategoryCubit>(
          create: (_) => CategoryCubit(categoryRepo)..initialize(),
        ),
        BlocProvider<TransactionBloc>(
          create: (_) => TransactionBloc(
            transactionRepo,
            RecurringTransactionMaterializer(transactionRepo),
            RecurringLocalReminderService(transactionRepo),
          )..add(const TransactionEvent.started()),
        ),
        BlocProvider<BudgetCubit>(
          create: (_) =>
              BudgetCubit(budgetRepo)
                ..initialize(year: now.year, month: now.month),
        ),
        BlocProvider<SettingsCubit>(
          create: (_) => SettingsCubit(settingsRepo)..initialize(),
        ),
      ],
      child: MaterialApp(
        theme: AppTheme.lightTheme,
        home: SettingsPage(
          backupService: backupService,
          exportService: DefaultDataExportService(),
          clearDataService: clearDataService,
          biometricAuthService: biometricService,
          shareFiles: (List<XFile> files) async {},
        ),
      ),
    );
  }

  Future<void> setPhone(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  }

  Future<void> setTablet(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1024, 768);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  }

  Future<void> setFoldable(WidgetTester tester) async {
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
  }

  group('Integration: Dashboard', () {
    testWidgets('shows balance, cashflow, budgets, and recent transactions', (
      tester,
    ) async {
      await setPhone(tester);
      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('adaptive_bottom_nav')), findsOneWidget);
      expect(find.byKey(const Key('dashboard_net_worth_text')), findsOneWidget);
      expect(find.text('Total Balance'), findsOneWidget);
      expect(find.byKey(const Key('monthly_spend_chart_card')), findsOneWidget);

      // Upcoming bills sit right under the hero, above the charts.
      expect(find.byKey(const Key('dashboard_planning_bills')), findsOneWidget);
      expect(find.text('Upcoming'), findsOneWidget);

      await scrollUntilFound(tester, find.text('Budget Progress'));
      expect(find.text('Budget Progress'), findsOneWidget);

      await scrollUntilFound(tester, find.text('Espresso'));
      expect(find.text('Espresso'), findsWidgets);
      expect(find.text('Transactions'), findsWidgets);
      expect(find.text('Goals & Wealth'), findsNothing);
      expect(find.text('INSIGHTS'), findsNothing);
    });

    testWidgets(
      'Log payment opens a transfer prefilled with the balance owed',
      (tester) async {
        ignoreLayoutOverflows();
        await setPhone(tester);
        await tester.pumpWidget(buildApp());
        await tester.pumpAndSettle();

        await scrollUntilFound(tester, find.text('Log payment'));
        await tester.ensureVisible(find.text('Log payment'));
        await tester.tap(find.text('Log payment'));
        await tester.pumpAndSettle();

        expect(find.text('Add Transaction'), findsOneWidget);
        final amount = tester.widget<TextFormField>(
          find.byKey(const Key('tx_amount_field')),
        );
        expect(amount.controller!.text, '400.00');
        expect(find.text('Visa'), findsWidgets);
      },
    );

    testWidgets('returning to the app posts bills that came due while away', (
      tester,
    ) async {
      ignoreLayoutOverflows();
      await setPhone(tester);
      final template = TransactionEntity(
        id: 'tx_gym_tpl',
        title: 'Gym',
        type: TransactionType.expense,
        amount: Money.fromDecimalString('30.00'),
        accountId: 'acc_checking',
        categoryId: 'cat_food',
        isRecurring: true,
        recurrenceFrequency: RecurrenceFrequency.monthly,
        occurredAt: today.subtract(const Duration(days: 40)),
        createdAt: today.subtract(const Duration(days: 40)),
      );
      store.transactions.add(template);
      getIt.registerSingleton<RecurringTransactionMaterializer>(
        RecurringTransactionMaterializer(transactionRepo),
      );
      addTearDown(
        () async => getIt.unregister<RecurringTransactionMaterializer>(),
      );

      Iterable<TransactionEntity> posted() =>
          store.transactions.where((t) => t.recurringOfId == template.id);

      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();
      expect(posted(), isEmpty, reason: 'launch alone does not post in tests');

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();

      expect(posted(), isNotEmpty);
    });

    testWidgets('tapping a credit card row opens its account detail', (
      tester,
    ) async {
      ignoreLayoutOverflows();
      await setPhone(tester);
      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();

      await scrollUntilFound(tester, find.text('Visa Due'));
      await tester.ensureVisible(find.text('Visa Due'));
      await tester.tap(find.text('Visa Due'));
      await tester.pumpAndSettle();

      expect(find.byType(AccountDetailPage), findsOneWidget);
    });
  });

  group('Integration: Trends & Analytics', () {
    testWidgets(
      'opens from Trend button, switches Weekly/Monthly/Yearly, and shows analysis cards',
      (tester) async {
        await setPhone(tester);
        await tester.pumpWidget(buildApp());
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('top_bar_trend_button')));
        await tester.pumpAndSettle();

        expect(find.text('Spending over time'), findsOneWidget);
        expect(
          find.byKey(const Key('month_spend_status_card')),
          findsOneWidget,
        );
        expect(find.text('TOP SPENDING CATEGORIES'), findsOneWidget);

        await scrollUntilFound(tester, find.text('CASH FLOW ANALYSIS'));
        expect(find.text('CASH FLOW ANALYSIS'), findsOneWidget);
        await scrollUntilFound(tester, find.text('THIS MONTH VS LAST'));
        expect(find.text('THIS MONTH VS LAST'), findsOneWidget);

        await tester.tap(find.byKey(const Key('trend_period_monthly')));
        await tester.pumpAndSettle();
        expect(find.text('Monthly'), findsWidgets);

        await tester.tap(find.byKey(const Key('trend_period_yearly')));
        await tester.pumpAndSettle();
        expect(find.text('Yearly'), findsWidgets);

        await tester.tap(find.byKey(const Key('top_bar_back_button')));
        await tester.pumpAndSettle();
        expect(find.text('Total Balance'), findsOneWidget);
      },
    );
  });

  group('Integration: Accounts', () {
    testWidgets('lists assets/liabilities and filters with search', (
      tester,
    ) async {
      await setPhone(tester);
      await tester.pumpWidget(buildApp(initialLocation: AppRoutes.accounts));
      await tester.pumpAndSettle();

      expect(find.text('TOTAL NET WORTH'), findsOneWidget);
      expect(find.byKey(const Key('net_worth_amount_text')), findsOneWidget);
      expect(groupTitle('Assets'), findsOneWidget);
      expect(plainText('Checking'), findsOneWidget);
      expect(plainText('Fund'), findsOneWidget);
      expect(groupTitle('Liabilities'), findsOneWidget);
      expect(plainText('Visa'), findsOneWidget);

      await tester.tap(find.byKey(const Key('accounts_search_button')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('accounts_search_field')),
        'Visa',
      );
      await tester.pumpAndSettle();
      expect(plainText('Visa'), findsOneWidget);
      expect(plainText('Checking'), findsNothing);

      await tester.tap(find.byKey(const Key('accounts_search_button')));
      await tester.pumpAndSettle();
      expect(plainText('Checking'), findsOneWidget);
    });

    testWidgets('adds a new wallet account from Add Account form', (
      tester,
    ) async {
      ignoreLayoutOverflows();
      await setPhone(tester);
      await tester.pumpWidget(buildApp(initialLocation: AppRoutes.accounts));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('add_account_button')));
      await tester.pumpAndSettle();
      expect(find.text('Add Account'), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('account_name_field')),
        'Travel Wallet',
      );
      await tester.tap(find.byKey(const Key('account_type_dropdown')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Wallet').last);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('account_balance_field')),
        '250.00',
      );
      final createBtn = find.byKey(const Key('save_account_button'));
      await tester.ensureVisible(createBtn);
      await tester.tap(createBtn);
      await tester.pumpAndSettle();

      expect(store.accounts.any((a) => a.name == 'Travel Wallet'), isTrue);
      expect(plainText('Travel Wallet'), findsOneWidget);
    });

    testWidgets('account detail supports deposit and rename', (tester) async {
      ignoreLayoutOverflows();
      await setPhone(tester);
      await tester.pumpWidget(buildApp(initialLocation: AppRoutes.accounts));
      await tester.pumpAndSettle();

      await tester.tap(plainText('Checking'));
      await tester.pumpAndSettle();
      expect(find.text('Deposit Funds'), findsOneWidget);
      expect(find.text('This Month'), findsOneWidget);
      expect(find.text('Recent Activity'), findsOneWidget);
      expect(
        find.byKey(const Key('account_detail_current_balance_text')),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('account_detail_deposit_button')));
      await tester.pumpAndSettle();
      expect(find.text('Add Transaction'), findsOneWidget);
      await tester.enterText(
        find.byKey(const Key('tx_note_field')),
        'Cash Deposit',
      );
      await tester.enterText(
        find.byKey(const Key('tx_amount_field')),
        '100.00',
      );
      await tester.tap(find.byKey(const Key('save_tx_button')));
      await tester.pumpAndSettle();
      expect(store.transactions.any((t) => t.title == 'Cash Deposit'), isTrue);

      await tester.tap(find.byKey(const Key('account_detail_edit_button')));
      await tester.pumpAndSettle();
      expect(find.text('Danger Zone'), findsOneWidget);
      await tester.enterText(
        find.byKey(const Key('edit_account_name_field')),
        'Primary',
      );
      await tester.tap(find.byKey(const Key('edit_account_save_button')));
      await tester.pumpAndSettle();
      expect(store.accounts.any((a) => a.name == 'Primary'), isTrue);
    });

    testWidgets('deletes account from Danger Zone with confirmation', (
      tester,
    ) async {
      ignoreLayoutOverflows();
      await setPhone(tester);
      await tester.pumpWidget(buildApp(initialLocation: AppRoutes.accounts));
      await tester.pumpAndSettle();

      await tester.tap(plainText('Checking'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('account_detail_edit_button')));
      await tester.pumpAndSettle();

      final deleteBtn = find.byKey(const Key('delete_account_button'));
      await tester.ensureVisible(deleteBtn);
      await tester.tap(deleteBtn);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('confirm_delete_account_button')));
      await tester.pumpAndSettle();

      expect(store.accounts.any((a) => a.id == 'acc_checking'), isFalse);
      expect(
        store.transactions.any((t) => t.accountId == 'acc_checking'),
        isFalse,
      );
    });

    testWidgets('manage categories sheet can add a new expense category', (
      tester,
    ) async {
      await setPhone(tester);
      // Categories are managed from Settings (not the Accounts page).
      await tester.pumpWidget(buildApp(initialLocation: AppRoutes.settings));
      await tester.pumpAndSettle();

      final categoriesRow = find.byKey(
        const Key('settings_manage_categories_row'),
      );
      await tester.ensureVisible(categoriesRow);
      await tester.tap(categoriesRow);
      await tester.pumpAndSettle();

      expect(find.text('Food'), findsWidgets);
      await tester.tap(find.byKey(const Key('add_category_button')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('new_category_name_input')),
        'Subscriptions',
      );
      await tester.tap(find.text('Add'));
      await tester.pumpAndSettle();

      expect(store.categories.any((c) => c.name == 'Subscriptions'), isTrue);
      expect(find.text('Subscriptions'), findsOneWidget);
    });
  });

  group('Integration: Transactions', () {
    testWidgets(
      'create expense via FAB, search, and edit existing transaction on phone',
      (tester) async {
        ignoreLayoutOverflows();
        await setPhone(tester);
        await tester.pumpWidget(buildApp());
        await tester.pumpAndSettle();

        // Quick-add FAB on dashboard
        await tester.tap(find.byKey(const Key('quick_add_fab')));
        await tester.pumpAndSettle();
        expect(find.text('Add Transaction'), findsOneWidget);

        await tester.enterText(
          find.byKey(const Key('tx_note_field')),
          'Grocery Run',
        );
        await tester.enterText(
          find.byKey(const Key('tx_amount_field')),
          '42.75',
        );
        await tester.tap(find.byKey(const Key('save_tx_button')));
        await tester.pumpAndSettle();

        expect(store.transactions.any((t) => t.title == 'Grocery Run'), isTrue);

        // Transactions tab + search (IndexedStack keeps Dashboard mounted too)
        await tester.tap(navLabel('Transactions'));
        await tester.pumpAndSettle();
        expect(plainText('Grocery Run'), findsWidgets);
        expect(plainText('Espresso'), findsWidgets);

        await tester.enterText(
          find.byKey(const Key('tx_search_field')),
          'Espresso',
        );
        await tester.pumpAndSettle();
        expect(plainText('Espresso'), findsWidgets);
        expect(
          store.transactions.where((t) => t.title.contains('Grocery')).length,
          1,
        );

        // Clear search and edit Espresso from the transactions list
        await tester.enterText(find.byKey(const Key('tx_search_field')), '');
        await tester.pumpAndSettle();
        await tester.tap(plainText('Espresso').first);
        await tester.pumpAndSettle();
        expect(find.text('Edit Transaction'), findsOneWidget);

        await tester.enterText(find.byKey(const Key('tx_note_field')), 'Latte');
        await tester.tap(find.byKey(const Key('save_tx_button')));
        await tester.pumpAndSettle();

        expect(plainText('Latte'), findsWidgets);
        expect(store.transactions.any((t) => t.title == 'Latte'), isTrue);
      },
    );

    testWidgets(
      'create income and transfer via phone dialog, verify in store',
      (tester) async {
        ignoreLayoutOverflows();
        await setPhone(tester);
        await tester.pumpWidget(
          buildApp(initialLocation: AppRoutes.transactions),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('quick_add_fab')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('tx_type_income')));
        await tester.pumpAndSettle();
        await tester.enterText(find.byKey(const Key('tx_note_field')), 'Bonus');
        await tester.enterText(
          find.byKey(const Key('tx_amount_field')),
          '25.00',
        );
        await tester.tap(find.byKey(const Key('save_tx_button')));
        await tester.pumpAndSettle();
        expect(
          store.transactions.any((t) => t.title == 'Bonus' && t.type.isIncome),
          isTrue,
        );

        await tester.tap(find.byKey(const Key('quick_add_fab')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('tx_type_transfer')));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('tx_note_field')),
          'Move Cash',
        );
        await tester.enterText(
          find.byKey(const Key('tx_amount_field')),
          '10.00',
        );
        await tester.tap(find.byKey(const Key('save_tx_button')));
        await tester.pumpAndSettle();
        expect(
          store.transactions.any(
            (t) => t.title == 'Move Cash' && t.type.isTransfer,
          ),
          isTrue,
        );
      },
    );

    testWidgets('deletes selected transaction from tablet detail inspector', (
      tester,
    ) async {
      await setTablet(tester);
      await tester.pumpWidget(
        buildApp(initialLocation: AppRoutes.transactions),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('adaptive_nav_rail_extended')),
        findsOneWidget,
      );

      await tester.tap(plainText('Espresso').first);
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('delete_selected_tx_button')),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('delete_selected_tx_button')));
      await tester.pumpAndSettle();
      expect(store.transactions.any((t) => t.id == 'tx_coffee'), isFalse);
    });
  });

  group('Integration: Budgets', () {
    testWidgets('shows progress and can set a new category budget', (
      tester,
    ) async {
      await setPhone(tester);
      await tester.pumpWidget(buildApp(initialLocation: AppRoutes.budgets));
      await tester.pumpAndSettle();

      expect(find.text('Budgets'), findsWidgets);
      expect(find.text('Food'), findsWidgets);

      await tester.tap(find.byKey(const Key('set_budget_button')));
      await tester.pumpAndSettle();
      expect(find.text('Set Category Budget'), findsOneWidget);

      await tester.tap(find.byKey(const Key('budget_category_dropdown')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Transport').last);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('budget_limit_field')),
        '150.00',
      );
      await tester.tap(find.byKey(const Key('save_budget_button')));
      await tester.pumpAndSettle();

      expect(store.budgets.any((b) => b.categoryId == 'cat_transport'), isTrue);
      expect(find.text('Transport'), findsWidgets);
    });
  });

  group('Integration: Adaptive layouts', () {
    testWidgets('phone bottom dock navigates across all four tabs', (
      tester,
    ) async {
      await setPhone(tester);
      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('adaptive_bottom_nav')), findsOneWidget);

      await tester.tap(navLabel('Transactions'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('tx_search_field')), findsOneWidget);

      await tester.tap(navLabel('Accounts'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('add_account_button')), findsOneWidget);

      await tester.tap(navLabel('Budgets'));
      await tester.pumpAndSettle();
      expect(find.text('Budgets'), findsWidgets);

      await tester.tap(navLabel('Home'));
      await tester.pumpAndSettle();
      expect(find.text('Total Balance'), findsOneWidget);
    });

    testWidgets('foldable shows medium rail and two-pane dashboard sections', (
      tester,
    ) async {
      await setFoldable(tester);
      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('adaptive_nav_rail_medium')), findsOneWidget);
      expect(find.text('Budget Progress'), findsOneWidget);
      expect(find.byKey(const Key('dashboard_planning_bills')), findsOneWidget);
      expect(find.text('Transactions'), findsWidgets);
      expect(find.text('Goals & Wealth'), findsNothing);
      expect(find.text('INSIGHTS'), findsNothing);
    });

    testWidgets('tablet shows extended rail and budgets chart pane', (
      tester,
    ) async {
      await setTablet(tester);
      await tester.pumpWidget(buildApp(initialLocation: AppRoutes.budgets));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('adaptive_nav_rail_extended')),
        findsOneWidget,
      );
      expect(find.text('Budget Allocation vs. Spending'), findsOneWidget);
    });
  });

  group('Integration: Settings', () {
    testWidgets('Setting opens Settings with sections', (tester) async {
      await setPhone(tester);
      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('top_bar_setting_button')));
      await tester.pumpAndSettle();
      expect(find.text('Settings'), findsOneWidget);
      expect(find.text('Local Backup'), findsOneWidget);
      expect(find.byKey(const Key('settings_sync_now_button')), findsOneWidget);
      expect(find.byKey(const Key('export_csv_button')), findsOneWidget);
    });

    testWidgets('edit currency, backup, export, and delete-all', (
      tester,
    ) async {
      ignoreLayoutOverflows();
      await setPhone(tester);
      await tester.pumpWidget(buildSettingsHarness());
      await tester.pumpAndSettle();

      final currencyRow = find.byKey(
        const Key('settings_primary_currency_row'),
      );
      await tester.ensureVisible(currencyRow);
      await tester.pumpAndSettle();
      await tester.tap(currencyRow);
      await tester.pumpAndSettle();
      final eur = find.byKey(const Key('currency_option_EUR'));
      await tester.ensureVisible(eur);
      await tester.tap(eur);
      await tester.pumpAndSettle();
      // Existing USD accounts → impact warning must be confirmed.
      expect(find.text('Change primary currency?'), findsOneWidget);
      await tester.tap(
        find.byKey(const Key('confirm_primary_currency_change')),
      );
      await tester.pumpAndSettle();
      expect(settingsRepo.settings.primaryCurrencyCode, 'EUR');

      final categoriesRow = find.byKey(
        const Key('settings_manage_categories_row'),
      );
      await tester.ensureVisible(categoriesRow);
      await tester.tap(categoriesRow);
      await tester.pumpAndSettle();
      expect(find.text('Food'), findsWidgets);
      Navigator.of(tester.element(find.text('Food').first)).pop();
      await tester.pumpAndSettle();

      await tester.ensureVisible(
        find.byKey(const Key('settings_sync_now_button')),
      );
      await tester.tap(find.byKey(const Key('settings_sync_now_button')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('backup_passphrase_field')),
        'test-pass',
      );
      await tester.enterText(
        find.byKey(const Key('backup_passphrase_confirm_field')),
        'test-pass',
      );
      await tester.tap(
        find.byKey(const Key('backup_passphrase_confirm_button')),
      );
      await tester.pumpAndSettle();
      expect(backupService.lastSynced, isNotNull);

      await tester.ensureVisible(find.byKey(const Key('export_csv_button')));
      await tester.tap(find.byKey(const Key('export_csv_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('confirm_export_csv_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('export_pdf_button')));
      await tester.pumpAndSettle();

      await tester.ensureVisible(
        find.byKey(const Key('delete_all_data_button')),
      );
      await tester.tap(find.byKey(const Key('delete_all_data_button')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('delete_all_confirm_field')),
        'DELETE',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('confirm_delete_all_data_button')));
      await tester.pumpAndSettle();
      expect(store.accounts, isEmpty);
      expect(store.categories, isNotEmpty);
    });
  });
}
