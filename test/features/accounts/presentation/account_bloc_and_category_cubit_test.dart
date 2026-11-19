import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ispend/core/domain/money.dart';
import 'package:ispend/core/error/result.dart';
import 'package:ispend/features/accounts/domain/entities/account.dart';
import 'package:ispend/features/accounts/domain/repositories/account_repository.dart';
import 'package:ispend/features/accounts/presentation/bloc/account_bloc.dart';
import 'package:ispend/features/accounts/presentation/bloc/account_event.dart';
import 'package:ispend/features/accounts/presentation/bloc/account_state.dart';
import 'package:ispend/features/categories/domain/entities/category.dart';
import 'package:ispend/features/categories/domain/repositories/category_repository.dart';
import 'package:ispend/features/categories/presentation/cubit/category_cubit.dart';
import 'package:ispend/features/categories/presentation/cubit/category_state.dart';
import 'package:mocktail/mocktail.dart';

class _MockAccountRepository extends Mock implements AccountRepository {}

class _MockCategoryRepository extends Mock implements CategoryRepository {}

void main() {
  late _MockAccountRepository mockAccountRepository;
  late _MockCategoryRepository mockCategoryRepository;

  final sampleChecking = Account(
    id: 'acc_1',
    name: 'Chase Checking',
    type: AccountType.bankAccount,
    balance: Money.fromDecimalString('3500.00'),
    createdAt: DateTime.utc(2026, 10, 1),
  );

  final sampleCreditCard = Account(
    id: 'acc_2',
    name: 'Sapphire Visa',
    type: AccountType.creditCard,
    balance: Money.fromDecimalString('-500.00'),
    creditLimit: Money.fromDecimalString('5000.00'),
    createdAt: DateTime.utc(2026, 10, 2),
  );

  setUpAll(() {
    registerFallbackValue(sampleChecking);
    registerFallbackValue(
      const Category(
        id: 'fallback',
        name: 'Fallback',
        type: CategoryType.expense,
        iconKey: 'category',
        colorValue: 0xFF000000,
      ),
    );
  });

  setUp(() {
    mockAccountRepository = _MockAccountRepository();
    mockCategoryRepository = _MockCategoryRepository();
  });

  group('AccountBloc', () {
    blocTest<AccountBloc, AccountState>(
      'emits loading then loaded with accounts and calculates Net Worth, Assets, Liabilities',
      build: () {
        when(
          () => mockAccountRepository.watchAccounts(
            includeArchived: any(named: 'includeArchived'),
          ),
        ).thenAnswer(
          (_) => Stream.value([sampleChecking, sampleCreditCard]),
        );
        when(() => mockAccountRepository.watchAccounts()).thenAnswer(
          (_) => Stream.value([sampleChecking, sampleCreditCard]),
        );
        return AccountBloc(mockAccountRepository);
      },
      act: (bloc) => bloc.add(const AccountEvent.started()),
      expect: () => [
        const AccountState(status: AccountStatus.loading),
        AccountState(
          status: AccountStatus.loaded,
          accounts: [sampleChecking, sampleCreditCard],
        ),
      ],
      verify: (bloc) {
        expect(bloc.state.assetAccounts.length, 1);
        expect(bloc.state.liabilityAccounts.length, 1);
        expect(bloc.state.totalAssets.minorUnits, 350000); // $3,500.00
        expect(bloc.state.totalLiabilities.minorUnits, 50000); // $500.00
        expect(bloc.state.signedTotalLiabilities.minorUnits, -50000); // -$500.00
        expect(bloc.state.totalNetWorth.minorUnits, 300000); // $3,000.00
      },
    );

    test('totalNetWorthIn excludes accounts in other currencies', () {
      final inrWallet = Account(
        id: 'acc_inr',
        name: 'INR Wallet',
        type: AccountType.wallet,
        balance: Money.fromDecimalString('9999.00', currencyCode: 'INR'),
        createdAt: DateTime.utc(2026, 10, 3),
      );
      final state = AccountState(
        status: AccountStatus.loaded,
        accounts: [sampleChecking, sampleCreditCard, inrWallet],
      );

      expect(state.hasAccountsOutsideCurrency('USD'), isTrue);
      expect(state.totalNetWorthIn('USD').minorUnits, 300000);
      expect(state.totalNetWorthIn('INR').minorUnits, 999900);
      expect(state.totalAssetsIn('USD').minorUnits, 350000);
      expect(state.totalAssetsIn('INR').minorUnits, 999900);
    });

    blocTest<AccountBloc, AccountState>(
      'saves newly created account and sets it as selectedAccountId',
      build: () {
        when(() => mockAccountRepository.saveAccount(any())).thenAnswer(
          (invocation) async => Result.success(
            invocation.positionalArguments.first as Account,
          ),
        );
        return AccountBloc(mockAccountRepository);
      },
      act: (bloc) => bloc.add(
        AccountEvent.created(
          name: 'Daily Cash',
          type: AccountType.cash,
          initialBalance: Money.fromDecimalString('120.00'),
        ),
      ),
      verify: (bloc) {
        expect(bloc.state.selectedAccountId, startsWith('acc_'));
        verify(() => mockAccountRepository.saveAccount(any())).called(1);
      },
    );
  });

  group('CategoryCubit', () {
    const sampleCategories = [
      Category(
        id: 'cat_1',
        name: 'Groceries',
        type: CategoryType.expense,
        iconKey: 'restaurant',
        colorValue: 0xFFEA580C,
      ),
      Category(
        id: 'cat_2',
        name: 'Paycheck',
        type: CategoryType.income,
        iconKey: 'payments',
        colorValue: 0xFF16A34A,
      ),
    ];

    blocTest<CategoryCubit, CategoryState>(
      'seeds defaults, loads categories, and filters by CategoryType',
      build: () {
        when(() => mockCategoryRepository.seedDefaultCategoriesIfNeeded())
            .thenAnswer((_) async => const Result.success(null));
        when(() => mockCategoryRepository.watchCategories()).thenAnswer(
          (_) => Stream.value(sampleCategories),
        );
        return CategoryCubit(mockCategoryRepository);
      },
      act: (cubit) async {
        await cubit.initialize();
        await Future<void>.delayed(Duration.zero);
        cubit.setFilter(CategoryType.income);
      },
      expect: () => [
        const CategoryState(status: CategoryStatus.loading),
        const CategoryState(
          status: CategoryStatus.loaded,
          categories: sampleCategories,
        ),
        const CategoryState(
          status: CategoryStatus.loaded,
          categories: sampleCategories,
          filterType: CategoryType.income,
        ),
      ],
      verify: (cubit) {
        expect(cubit.state.visibleCategories.length, 1);
        expect(cubit.state.visibleCategories.first.name, 'Paycheck');
      },
    );
  });
}
