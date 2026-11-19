import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:ispend/core/domain/local_calendar.dart';
import 'package:ispend/core/domain/money.dart';
import 'package:ispend/features/budgets/domain/entities/budget_entity.dart';
import 'package:ispend/features/budgets/domain/repositories/budget_repository.dart';
import 'package:ispend/features/budgets/presentation/cubit/budget_state.dart';

@injectable
class BudgetCubit extends Cubit<BudgetState> {
  BudgetCubit(this._repository)
      : super(
          BudgetState(
            year: LocalCalendar.currentYearMonth().$1,
            month: LocalCalendar.currentYearMonth().$2,
          ),
        );

  final BudgetRepository _repository;
  StreamSubscription<List<BudgetEntity>>? _subscription;

  Future<void> initialize({int? year, int? month}) async {
    final targetYear = year ?? state.year;
    final targetMonth = month ?? state.month;

    emit(
      state.copyWith(
        status: BudgetStatus.loading,
        year: targetYear,
        month: targetMonth,
        errorMessage: null,
      ),
    );

    await _subscription?.cancel();
    _subscription = _repository
        .watchBudgetsForMonth(year: targetYear, month: targetMonth)
        .listen(
      (budgets) {
        emit(
          state.copyWith(
            status: BudgetStatus.loaded,
            budgets: budgets,
            errorMessage: null,
          ),
        );
      },
      onError: (Object error) {
        emit(
          state.copyWith(
            status: BudgetStatus.failure,
            errorMessage: error.toString(),
          ),
        );
      },
    );
  }

  Future<void> changeMonth({required int year, required int month}) async {
    await initialize(year: year, month: month);
  }

  Future<bool> upsertBudget({
    required String categoryId,
    required Money limitAmount,
  }) async {
    final budget = BudgetEntity.createId(
      year: state.year,
      month: state.month,
      categoryId: categoryId,
      limitAmount: limitAmount,
    );

    final result = await _repository.saveBudget(budget);
    return result.fold(
      onSuccess: (_) => true,
      onFailure: (failure) {
        emit(
          state.copyWith(
            status: BudgetStatus.failure,
            errorMessage: failure.message,
          ),
        );
        return false;
      },
    );
  }

  Future<bool> deleteBudget(String budgetId) async {
    final result = await _repository.deleteBudget(budgetId);
    return result.fold(
      onSuccess: (_) => true,
      onFailure: (failure) {
        emit(
          state.copyWith(
            status: BudgetStatus.failure,
            errorMessage: failure.message,
          ),
        );
        return false;
      },
    );
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
