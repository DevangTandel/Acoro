// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format width=80

// **************************************************************************
// InjectableConfigGenerator
// **************************************************************************

// ignore_for_file: type=lint
// coverage:ignore-file

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'package:get_it/get_it.dart' as _i174;
import 'package:injectable/injectable.dart' as _i526;
import 'package:ispend/core/database/hive_database_service.dart' as _i905;
import 'package:ispend/core/database/hive_encryption_key_store.dart' as _i98;
import 'package:ispend/features/accounts/data/repositories/hive_account_repository.dart'
    as _i235;
import 'package:ispend/features/accounts/domain/repositories/account_repository.dart'
    as _i363;
import 'package:ispend/features/accounts/presentation/bloc/account_bloc.dart'
    as _i91;
import 'package:ispend/features/budgets/data/repositories/hive_budget_repository.dart'
    as _i324;
import 'package:ispend/features/budgets/domain/repositories/budget_repository.dart'
    as _i503;
import 'package:ispend/features/budgets/presentation/cubit/budget_cubit.dart'
    as _i946;
import 'package:ispend/features/categories/data/repositories/hive_category_repository.dart'
    as _i213;
import 'package:ispend/features/categories/domain/repositories/category_repository.dart'
    as _i310;
import 'package:ispend/features/categories/presentation/cubit/category_cubit.dart'
    as _i394;
import 'package:ispend/features/settings/data/repositories/hive_settings_repository.dart'
    as _i240;
import 'package:ispend/features/settings/domain/repositories/settings_repository.dart'
    as _i366;
import 'package:ispend/features/settings/domain/services/biometric_auth_service.dart'
    as _i898;
import 'package:ispend/features/settings/domain/services/clear_financial_data_service.dart'
    as _i142;
import 'package:ispend/features/settings/domain/services/data_export_service.dart'
    as _i779;
import 'package:ispend/features/settings/domain/services/local_backup_service.dart'
    as _i1044;
import 'package:ispend/features/settings/presentation/cubit/settings_cubit.dart'
    as _i319;
import 'package:ispend/features/transactions/data/repositories/hive_transaction_repository.dart'
    as _i584;
import 'package:ispend/features/transactions/domain/repositories/transaction_repository.dart'
    as _i139;
import 'package:ispend/features/transactions/domain/services/recurring_local_reminder_service.dart'
    as _i417;
import 'package:ispend/features/transactions/domain/services/recurring_transaction_materializer.dart'
    as _i538;
import 'package:ispend/features/transactions/presentation/bloc/transaction_bloc.dart'
    as _i548;

extension GetItInjectableX on _i174.GetIt {
  // initializes the registration of main-scope dependencies inside of GetIt
  _i174.GetIt init({
    String? environment,
    _i526.EnvironmentFilter? environmentFilter,
  }) {
    final gh = _i526.GetItHelper(this, environment, environmentFilter);
    gh.lazySingleton<_i898.BiometricAuthService>(
      () => _i898.LocalBiometricAuthService(),
    );
    gh.lazySingleton<_i98.HiveEncryptionKeyStore>(
      () => _i98.SecureHiveEncryptionKeyStore(),
    );
    gh.lazySingleton<_i779.DataExportService>(
      () => _i779.DefaultDataExportService(),
    );
    gh.lazySingleton<_i905.HiveDatabaseService>(
      () => _i905.HiveDatabaseService(gh<_i98.HiveEncryptionKeyStore>()),
    );
    gh.lazySingleton<_i503.BudgetRepository>(
      () => _i324.HiveBudgetRepository(gh<_i905.HiveDatabaseService>()),
    );
    gh.lazySingleton<_i366.SettingsRepository>(
      () => _i240.HiveSettingsRepository(gh<_i905.HiveDatabaseService>()),
    );
    gh.factory<_i319.SettingsCubit>(
      () => _i319.SettingsCubit(gh<_i366.SettingsRepository>()),
    );
    gh.lazySingleton<_i363.AccountRepository>(
      () => _i235.HiveAccountRepository(gh<_i905.HiveDatabaseService>()),
    );
    gh.lazySingleton<_i139.TransactionRepository>(
      () => _i584.HiveTransactionRepository(gh<_i905.HiveDatabaseService>()),
    );
    gh.lazySingleton<_i310.CategoryRepository>(
      () => _i213.HiveCategoryRepository(gh<_i905.HiveDatabaseService>()),
    );
    gh.lazySingleton<_i1044.LocalBackupService>(
      () => _i1044.HiveLocalBackupService(
        gh<_i905.HiveDatabaseService>(),
        gh<_i366.SettingsRepository>(),
      ),
    );
    gh.lazySingleton<_i142.ClearFinancialDataService>(
      () => _i142.HiveClearFinancialDataService(
        gh<_i905.HiveDatabaseService>(),
        gh<_i310.CategoryRepository>(),
        gh<_i366.SettingsRepository>(),
      ),
    );
    gh.lazySingleton<_i417.RecurringLocalReminderService>(
      () => _i417.RecurringLocalReminderService(
        gh<_i139.TransactionRepository>(),
      ),
    );
    gh.lazySingleton<_i538.RecurringTransactionMaterializer>(
      () => _i538.RecurringTransactionMaterializer(
        gh<_i139.TransactionRepository>(),
      ),
    );
    gh.factory<_i946.BudgetCubit>(
      () => _i946.BudgetCubit(gh<_i503.BudgetRepository>()),
    );
    gh.factory<_i91.AccountBloc>(
      () => _i91.AccountBloc(gh<_i363.AccountRepository>()),
    );
    gh.factory<_i394.CategoryCubit>(
      () => _i394.CategoryCubit(gh<_i310.CategoryRepository>()),
    );
    gh.factory<_i548.TransactionBloc>(
      () => _i548.TransactionBloc(
        gh<_i139.TransactionRepository>(),
        gh<_i538.RecurringTransactionMaterializer>(),
        gh<_i417.RecurringLocalReminderService>(),
      ),
    );
    return this;
  }
}
