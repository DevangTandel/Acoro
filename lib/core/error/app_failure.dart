import 'package:freezed_annotation/freezed_annotation.dart';

part 'app_failure.freezed.dart';

@freezed
sealed class AppFailure with _$AppFailure {
  const factory AppFailure.database({
    required String message,
    Object? error,
  }) = DatabaseFailure;

  const factory AppFailure.validation({
    required String message,
    String? field,
  }) = ValidationFailure;

  const factory AppFailure.notFound({
    required String message,
  }) = NotFoundFailure;

  const factory AppFailure.unexpected({
    required String message,
    Object? error,
  }) = UnexpectedFailure;
}
