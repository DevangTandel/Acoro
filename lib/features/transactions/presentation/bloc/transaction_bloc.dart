import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:ispend/features/transactions/domain/entities/transaction_entity.dart';
import 'package:ispend/features/transactions/domain/repositories/transaction_repository.dart';
import 'package:ispend/features/transactions/domain/services/recurring_local_reminder_service.dart';
import 'package:ispend/features/transactions/domain/services/recurring_transaction_materializer.dart';
import 'package:ispend/features/transactions/presentation/bloc/transaction_event.dart';
import 'package:ispend/features/transactions/presentation/bloc/transaction_state.dart';
import 'package:uuid/uuid.dart';

@injectable
class TransactionBloc extends Bloc<TransactionEvent, TransactionState> {
  TransactionBloc(
    this._repository,
    this._recurringMaterializer,
    this._recurringReminders,
  ) : super(const TransactionState()) {
    on<TransactionStarted>(_onStarted);
    on<TransactionSelected>(_onSelected);
    on<TransactionFilterChanged>(_onFilterChanged);
    on<TransactionSearchQueryChanged>(_onSearchQueryChanged);
    on<TransactionTypeFilterChanged>(_onTypeFilterChanged);
    on<TransactionAccountFilterChanged>(_onAccountFilterChanged);
    on<TransactionCategoryFilterChanged>(_onCategoryFilterChanged);
    on<TransactionCreated>(_onCreated);
    on<TransactionUpdated>(_onUpdated);
    on<TransactionDeleted>(_onDeleted);
  }

  final TransactionRepository _repository;
  final RecurringTransactionMaterializer _recurringMaterializer;
  final RecurringLocalReminderService _recurringReminders;
  static const Uuid _uuid = Uuid();

  Future<void> _onStarted(
    TransactionStarted event,
    Emitter<TransactionState> emit,
  ) async {
    emit(state.copyWith(status: TransactionStatus.loading, errorMessage: null));

    await emit.forEach<List<TransactionEntity>>(
      _repository.watchTransactions(),
      onData: (transactions) => state.copyWith(
        status: TransactionStatus.loaded,
        allTransactions: transactions,
        errorMessage: null,
      ),
      onError: (error, _) => state.copyWith(
        status: TransactionStatus.failure,
        errorMessage: error.toString(),
      ),
    );
  }

  void _onSelected(
    TransactionSelected event,
    Emitter<TransactionState> emit,
  ) {
    emit(state.copyWith(selectedTransactionId: event.transactionId));
  }

  void _onFilterChanged(
    TransactionFilterChanged event,
    Emitter<TransactionState> emit,
  ) {
    emit(state.copyWith(filter: event.filter));
  }

  void _onSearchQueryChanged(
    TransactionSearchQueryChanged event,
    Emitter<TransactionState> emit,
  ) {
    emit(
      state.copyWith(
        filter: state.filter.copyWith(searchQuery: event.query),
      ),
    );
  }

  void _onTypeFilterChanged(
    TransactionTypeFilterChanged event,
    Emitter<TransactionState> emit,
  ) {
    emit(
      state.copyWith(
        filter: state.filter.copyWith(type: event.type),
      ),
    );
  }

  void _onAccountFilterChanged(
    TransactionAccountFilterChanged event,
    Emitter<TransactionState> emit,
  ) {
    emit(
      state.copyWith(
        filter: state.filter.copyWith(accountId: event.accountId),
      ),
    );
  }

  void _onCategoryFilterChanged(
    TransactionCategoryFilterChanged event,
    Emitter<TransactionState> emit,
  ) {
    emit(
      state.copyWith(
        filter: state.filter.copyWith(categoryId: event.categoryId),
      ),
    );
  }

  Future<void> _onCreated(
    TransactionCreated event,
    Emitter<TransactionState> emit,
  ) async {
    final tx = TransactionEntity(
      id: 'tx_${_uuid.v4()}',
      title: event.title,
      type: event.type,
      amount: event.amount,
      accountId: event.accountId,
      destinationAccountId:
          event.type.isTransfer ? event.destinationAccountId : null,
      categoryId: event.type.isTransfer ? null : event.categoryId,
      note: event.note,
      tags: event.tags,
      receiptPath: event.receiptPath,
      isRecurring: event.isRecurring,
      recurrenceFrequency:
          event.isRecurring ? event.recurrenceFrequency : null,
      occurredAt: event.occurredAt,
      createdAt: DateTime.now().toUtc(),
    );

    final result = await _repository.createTransaction(tx);
    await result.fold(
      onSuccess: (created) async {
        if (created.isRecurring) {
          await _recurringMaterializer.materializeDue();
          await _recurringReminders.rescheduleAll();
        }
        emit(
          state.copyWith(
            selectedTransactionId: created.id,
            errorMessage: null,
          ),
        );
      },
      onFailure: (failure) async => emit(
        state.copyWith(
          status: TransactionStatus.failure,
          errorMessage: failure.message,
        ),
      ),
    );
  }

  Future<void> _onUpdated(
    TransactionUpdated event,
    Emitter<TransactionState> emit,
  ) async {
    final result = await _repository.updateTransaction(event.transaction);
    await result.fold(
      onSuccess: (_) async {
        if (event.transaction.isRecurring ||
            event.transaction.recurringOfId != null) {
          await _recurringMaterializer.materializeDue();
          await _recurringReminders.rescheduleAll();
        }
        emit(state.copyWith(errorMessage: null));
      },
      onFailure: (failure) async => emit(
        state.copyWith(
          status: TransactionStatus.failure,
          errorMessage: failure.message,
        ),
      ),
    );
  }

  Future<void> _onDeleted(
    TransactionDeleted event,
    Emitter<TransactionState> emit,
  ) async {
    final result = await _repository.deleteTransaction(event.transactionId);
    result.fold(
      onSuccess: (_) => emit(state.copyWith(errorMessage: null)),
      onFailure: (failure) => emit(
        state.copyWith(
          status: TransactionStatus.failure,
          errorMessage: failure.message,
        ),
      ),
    );
  }
}
