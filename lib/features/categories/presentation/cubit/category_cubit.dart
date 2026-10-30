import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:ispend/features/categories/domain/entities/category.dart';
import 'package:ispend/features/categories/domain/repositories/category_repository.dart';
import 'package:ispend/features/categories/presentation/cubit/category_state.dart';
import 'package:uuid/uuid.dart';

@injectable
class CategoryCubit extends Cubit<CategoryState> {
  CategoryCubit(this._repository) : super(const CategoryState());

  final CategoryRepository _repository;
  StreamSubscription<List<Category>>? _subscription;
  static const Uuid _uuid = Uuid();

  Future<void> initialize() async {
    emit(state.copyWith(status: CategoryStatus.loading, errorMessage: null));

    final seedResult = await _repository.seedDefaultCategoriesIfNeeded();
    if (seedResult.isFailure) {
      emit(
        state.copyWith(
          status: CategoryStatus.failure,
          errorMessage: seedResult.failureOrNull?.message,
        ),
      );
      return;
    }

    await _subscription?.cancel();
    _subscription = _repository.watchCategories().listen(
      (categories) {
        emit(
          state.copyWith(
            status: CategoryStatus.loaded,
            categories: categories,
            errorMessage: null,
          ),
        );
      },
      onError: (Object error) {
        emit(
          state.copyWith(
            status: CategoryStatus.failure,
            errorMessage: error.toString(),
          ),
        );
      },
    );
  }

  void setFilter(CategoryType? type) {
    emit(state.copyWith(filterType: type));
  }

  Future<bool> createCategory({
    required String name,
    required CategoryType type,
    String iconKey = 'category',
    int colorValue = 0xFF0F766E,
  }) async {
    final category = Category(
      id: 'cat_${_uuid.v4()}',
      name: name,
      type: type,
      iconKey: iconKey,
      colorValue: colorValue,
    );
    final result = await _repository.saveCategory(category);
    return result.fold(
      onSuccess: (_) => true,
      onFailure: (failure) {
        emit(
          state.copyWith(
            status: CategoryStatus.failure,
            errorMessage: failure.message,
          ),
        );
        return false;
      },
    );
  }

  Future<bool> archiveCategory(String categoryId) async {
    final result = await _repository.archiveCategory(categoryId);
    return result.fold(
      onSuccess: (_) => true,
      onFailure: (failure) {
        emit(
          state.copyWith(
            status: CategoryStatus.failure,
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
