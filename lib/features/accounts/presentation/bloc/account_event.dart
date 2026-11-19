import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:ispend/core/domain/money.dart';
import 'package:ispend/features/accounts/domain/entities/account.dart';

part 'account_event.freezed.dart';

@freezed
sealed class AccountEvent with _$AccountEvent {
  const factory AccountEvent.started() = AccountStarted;

  const factory AccountEvent.selected(String? accountId) = AccountSelected;

  const factory AccountEvent.created({
    required String name,
    required AccountType type,
    required Money initialBalance,
    Money? creditLimit,
    @Default(0xFF0F766E) int colorValue,
    @Default('account_balance_wallet') String iconKey,
    @Default(true) bool includeInNetWorth,
  }) = AccountCreated;

  const factory AccountEvent.updated(Account account) = AccountUpdated;

  const factory AccountEvent.archived(String accountId) = AccountArchived;

  const factory AccountEvent.unarchived(String accountId) = AccountUnarchived;

  const factory AccountEvent.deleted(String accountId) = AccountDeleted;
}
