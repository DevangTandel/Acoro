import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:ispend/core/domain/local_calendar.dart';
import 'package:ispend/core/domain/money.dart';
import 'package:ispend/features/budgets/domain/entities/budget_entity.dart';
import 'package:ispend/features/budgets/domain/repositories/budget_repository.dart';
import 'package:ispend/features/budgets/domain/services/budget_month_copy.dart';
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

  /// How many budgets exist in the previous calendar month (for empty-state CTA).
  Future<int> countBudgetsInPreviousMonth() async {
    final (y, m) = BudgetMonthCopy.previousMonth(state.year, state.month);
    final result = await _repository.getBudgetsForMonth(year: y, month: m);
    return result.dataOrNull?.length ?? 0;
  }

  /// Copies the viewed month's budgets into the next month (skips existing).
  Future<int> copyCurrentMonthToNext({bool overwriteExisting = false}) async {
    final (toYear, toMonth) = BudgetMonthCopy.nextMonth(state.year, state.month);
    return copyBudgetsBetweenMonths(
      fromYear: state.year,
      fromMonth: state.month,
      toYear: toYear,
      toMonth: toMonth,
      overwriteExisting: overwriteExisting,
    );
  }

  /// Copies previous month's budgets into the viewed month (skips existing).
  Future<int> copyPreviousMonthIntoCurrent({
    bool overwriteExisting = false,
  }) async {
    final (fromYear, fromMonth) =
        BudgetMonthCopy.previousMonth(state.year, state.month);
    return copyBudgetsBetweenMonths(
      fromYear: fromYear,
      fromMonth: fromMonth,
      toYear: state.year,
      toMonth: state.month,
      overwriteExisting: overwriteExisting,
    );
  }

  Future<int> copyBudgetsBetweenMonths({
    required int fromYear,
    required int fromMonth,
    required int toYear,
    required int toMonth,
    bool overwriteExisting = false,
  }) async {
    final sourceResult =
        await _repository.getBudgetsForMonth(year: fromYear, month: fromMonth);
    final source = sourceResult.dataOrNull;
    if (source == null) {
      emit(
        state.copyWith(
          status: BudgetStatus.failure,
          errorMessage: sourceResult.failureOrNull?.message ??
              'Failed to load source budgets',
        ),
      );
      return 0;
    }
    if (source.isEmpty) return 0;

    final targetResult =
        await _repository.getBudgetsForMonth(year: toYear, month: toMonth);
    final existing = targetResult.dataOrNull ?? const <BudgetEntity>[];

    final planned = BudgetMonthCopy.planCopies(
      source: source,
      existingTarget: existing,
      toYear: toYear,
      toMonth: toMonth,
      overwriteExisting: overwriteExisting,
    );

    var saved = 0;
    for (final budget in planned) {
      final result = await _repository.saveBudget(budget);
      final ok = result.fold(onSuccess: (_) => true, onFailure: (_) => false);
      if (!ok) {
        emit(
          state.copyWith(
            status: BudgetStatus.failure,
            errorMessage: result.failureOrNull?.message ?? 'Failed to copy budget',
          ),
        );
        break;
      }
      saved++;
    }
    return saved;
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
