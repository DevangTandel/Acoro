import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ispend/core/domain/money.dart';
import 'package:ispend/core/error/result.dart';
import 'package:ispend/features/transactions/domain/entities/transaction_entity.dart';
import 'package:ispend/features/transactions/domain/repositories/transaction_repository.dart';
import 'package:ispend/features/transactions/domain/services/recurring_local_reminder_service.dart';
import 'package:ispend/features/transactions/domain/services/recurring_transaction_materializer.dart';
import 'package:ispend/features/transactions/presentation/bloc/transaction_bloc.dart';
import 'package:ispend/features/transactions/presentation/bloc/transaction_event.dart';
import 'package:ispend/features/transactions/presentation/bloc/transaction_state.dart';
import 'package:mocktail/mocktail.dart';

class _MockTransactionRepository extends Mock
    implements TransactionRepository {}

void main() {
  late _MockTransactionRepository mockRepository;

  final sampleTransactions = [
    TransactionEntity(
      id: 'tx_1',
      title: 'Monthly Salary',
      type: TransactionType.income,
      amount: Money.fromDecimalString('4000.00'),
      accountId: 'acc_1',
      categoryId: 'cat_salary',
      occurredAt: DateTime.utc(2026, 10, 1),
      createdAt: DateTime.utc(2026, 10, 1),
    ),
    TransactionEntity(
      id: 'tx_2',
      title: 'Trader Joes Groceries',
      type: TransactionType.expense,
      amount: Money.fromDecimalString('125.00'),
      accountId: 'acc_1',
      categoryId: 'cat_food_dining',
      note: 'Weekly produce',
      occurredAt: DateTime.utc(2026, 10, 5),
      createdAt: DateTime.utc(2026, 10, 5),
    ),
  ];

  setUp(() {
    mockRepository = _MockTransactionRepository();
  });

  blocTest<TransactionBloc, TransactionState>(
    'loads transactions, calculates cashflow totals, and filters by search query and type',
    build: () {
      when(
        () => mockRepository.watchTransactions(),
      ).thenAnswer((_) => Stream.value(sampleTransactions));
      when(
        () => mockRepository.getTransactions(),
      ).thenAnswer((_) async => Result.success(sampleTransactions));
      return TransactionBloc(
        mockRepository,
        RecurringTransactionMaterializer(mockRepository),
        RecurringLocalReminderService(mockRepository),
      );
    },
    act: (bloc) async {
      bloc.add(const TransactionEvent.started());
      await Future<void>.delayed(Duration.zero);
      bloc.add(const TransactionEvent.searchQueryChanged('trader'));
    },
    verify: (bloc) {
      expect(bloc.state.allTransactions.length, 2);
      final visible = bloc.state.filteredTransactions;
      expect(visible.length, 1);
      expect(visible.first.title, 'Trader Joes Groceries');
      expect(identical(visible, bloc.state.filteredTransactions), isTrue);
      expect(bloc.state.filteredTotalExpense.minorUnits, 12500);
      expect(bloc.state.filteredTotalIncome.minorUnits, 0);
    },
  );
}
