import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:ispend/features/accounts/domain/entities/account.dart';
import 'package:ispend/features/accounts/domain/repositories/account_repository.dart';
import 'package:ispend/features/accounts/presentation/bloc/account_event.dart';
import 'package:ispend/features/accounts/presentation/bloc/account_state.dart';
import 'package:uuid/uuid.dart';

@injectable
class AccountBloc extends Bloc<AccountEvent, AccountState> {
  AccountBloc(this._repository) : super(const AccountState()) {
    on<AccountStarted>(_onStarted);
    on<AccountSelected>(_onSelected);
    on<AccountCreated>(_onCreated);
    on<AccountUpdated>(_onUpdated);
    on<AccountArchived>(_onArchived);
    on<AccountUnarchived>(_onUnarchived);
    on<AccountDeleted>(_onDeleted);
  }

  final AccountRepository _repository;
  static const Uuid _uuid = Uuid();

  Future<void> _onStarted(
    AccountStarted event,
    Emitter<AccountState> emit,
  ) async {
    emit(state.copyWith(status: AccountStatus.loading, errorMessage: null));

    await emit.forEach<List<Account>>(
      _repository.watchAccounts(includeArchived: true),
      onData: (accounts) => state.copyWith(
        status: AccountStatus.loaded,
        accounts: accounts,
        errorMessage: null,
      ),
      onError: (error, _) => state.copyWith(
        status: AccountStatus.failure,
        errorMessage: error.toString(),
      ),
    );
  }

  void _onSelected(
    AccountSelected event,
    Emitter<AccountState> emit,
  ) {
    emit(state.copyWith(selectedAccountId: event.accountId));
  }

  Future<void> _onCreated(
    AccountCreated event,
    Emitter<AccountState> emit,
  ) async {
    final account = Account(
      id: 'acc_${_uuid.v4()}',
      name: event.name,
      type: event.type,
      balance: event.initialBalance,
      creditLimit: event.type.isCreditCard ? event.creditLimit : null,
      colorValue: event.colorValue,
      iconKey: event.iconKey,
      includeInNetWorth: event.includeInNetWorth,
      createdAt: DateTime.now().toUtc(),
    );

    final result = await _repository.saveAccount(account);
    result.fold(
      onSuccess: (saved) {
        emit(
          state.copyWith(
            selectedAccountId: saved.id,
            errorMessage: null,
          ),
        );
      },
      onFailure: (failure) {
        emit(
          state.copyWith(
            status: AccountStatus.failure,
            errorMessage: failure.message,
          ),
        );
      },
    );
  }

  Future<void> _onUpdated(
    AccountUpdated event,
    Emitter<AccountState> emit,
  ) async {
    final result = await _repository.saveAccount(event.account);
    result.fold(
      onSuccess: (_) => emit(state.copyWith(errorMessage: null)),
      onFailure: (failure) => emit(
        state.copyWith(
          status: AccountStatus.failure,
          errorMessage: failure.message,
        ),
      ),
    );
  }

  Future<void> _onArchived(
    AccountArchived event,
    Emitter<AccountState> emit,
  ) async {
    final result = await _repository.archiveAccount(event.accountId);
    result.fold(
      onSuccess: (_) => emit(state.copyWith(errorMessage: null)),
      onFailure: (failure) => emit(
        state.copyWith(
          status: AccountStatus.failure,
          errorMessage: failure.message,
        ),
      ),
    );
  }

  Future<void> _onUnarchived(
    AccountUnarchived event,
    Emitter<AccountState> emit,
  ) async {
    final result = await _repository.unarchiveAccount(event.accountId);
    result.fold(
      onSuccess: (_) => emit(state.copyWith(errorMessage: null)),
      onFailure: (failure) => emit(
        state.copyWith(
          status: AccountStatus.failure,
          errorMessage: failure.message,
        ),
      ),
    );
  }

  Future<void> _onDeleted(
    AccountDeleted event,
    Emitter<AccountState> emit,
  ) async {
    final result = await _repository.deleteAccount(event.accountId);
    result.fold(
      onSuccess: (_) {
        final clearSelection = state.selectedAccountId == event.accountId;
        emit(
          state.copyWith(
            selectedAccountId:
                clearSelection ? null : state.selectedAccountId,
            errorMessage: null,
          ),
        );
      },
      onFailure: (failure) => emit(
        state.copyWith(
          status: AccountStatus.failure,
          errorMessage: failure.message,
        ),
      ),
    );
  }
}
