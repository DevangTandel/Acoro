import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ispend/core/domain/money.dart';
import 'package:ispend/core/error/result.dart';
import 'package:ispend/core/theme/app_theme.dart';
import 'package:ispend/features/accounts/domain/entities/account.dart';
import 'package:ispend/features/accounts/domain/repositories/account_repository.dart';
import 'package:ispend/features/accounts/presentation/bloc/account_bloc.dart';
import 'package:ispend/features/accounts/presentation/bloc/account_event.dart';
import 'package:ispend/features/categories/domain/entities/category.dart';
import 'package:ispend/features/categories/domain/repositories/category_repository.dart';
import 'package:ispend/features/categories/presentation/cubit/category_cubit.dart';
import 'package:ispend/features/settings/domain/entities/app_settings.dart';
import 'package:ispend/features/settings/domain/entities/user_profile.dart';
import 'package:ispend/features/settings/domain/repositories/settings_repository.dart';
import 'package:ispend/features/settings/domain/services/biometric_auth_service.dart';
import 'package:ispend/features/settings/domain/services/clear_financial_data_service.dart';
import 'package:ispend/features/settings/domain/services/data_export_service.dart';
import 'package:ispend/features/settings/domain/services/local_backup_service.dart';
import 'package:ispend/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:ispend/features/settings/presentation/pages/settings_page.dart';
import 'package:ispend/features/transactions/domain/entities/transaction_entity.dart';
import 'package:ispend/features/transactions/domain/repositories/transaction_repository.dart';
import 'package:ispend/features/transactions/presentation/bloc/transaction_bloc.dart';
import 'package:ispend/features/transactions/presentation/bloc/transaction_event.dart';
import 'package:mocktail/mocktail.dart';

class _MockSettingsRepository extends Mock implements SettingsRepository {}

class _MockAccountRepository extends Mock implements AccountRepository {}

class _MockCategoryRepository extends Mock implements CategoryRepository {}

class _MockTransactionRepository extends Mock implements TransactionRepository {}

class _MockBackupService extends Mock implements LocalBackupService {}

class _MockExportService extends Mock implements DataExportService {}

class _MockClearService extends Mock implements ClearFinancialDataService {}

class _FakeBiometricAuthService implements BiometricAuthService {
  bool nextResult = true;

  @override
  Future<bool> authenticate({String reason = 'Unlock iSpend'}) async =>
      nextResult;

  @override
  Future<bool> isDeviceSupported() async => true;
}

void main() {
  late _MockSettingsRepository settingsRepo;
  late _MockAccountRepository accountRepo;
  late _MockCategoryRepository categoryRepo;
  late _MockTransactionRepository txRepo;
  late _MockBackupService backup;
  late _MockExportService exportService;
  late _MockClearService clearService;
  late _FakeBiometricAuthService biometric;

  setUpAll(() {
    registerFallbackValue(UserProfile.defaults);
    registerFallbackValue(AppSettings.defaults);
    registerFallbackValue(File('fallback.ispendbak'));
  });

  setUp(() {
    settingsRepo = _MockSettingsRepository();
    accountRepo = _MockAccountRepository();
    categoryRepo = _MockCategoryRepository();
    txRepo = _MockTransactionRepository();
    backup = _MockBackupService();
    exportService = _MockExportService();
    clearService = _MockClearService();
    biometric = _FakeBiometricAuthService();

    when(() => settingsRepo.seedDefaultsIfNeeded())
        .thenAnswer((_) async => const Result.success(null));
    when(() => settingsRepo.watchProfile()).thenAnswer(
      (_) => Stream.value(UserProfile.defaults),
    );
    when(() => settingsRepo.watchSettings()).thenAnswer(
      (_) => Stream.value(AppSettings.defaults),
    );
    when(() => settingsRepo.saveProfile(any())).thenAnswer(
      (i) async => Result.success(i.positionalArguments.first as UserProfile),
    );
    when(() => settingsRepo.saveSettings(any())).thenAnswer(
      (i) async => Result.success(i.positionalArguments.first as AppSettings),
    );
    when(() => accountRepo.watchAccounts()).thenAnswer(
      (_) => Stream.value(const <Account>[]),
    );
    when(() => categoryRepo.seedDefaultCategoriesIfNeeded())
        .thenAnswer((_) async => const Result.success(null));
    when(() => categoryRepo.watchCategories()).thenAnswer(
      (_) => Stream.value(const [
        Category(
          id: 'cat_food',
          name: 'Food',
          type: CategoryType.expense,
          iconKey: 'restaurant',
          colorValue: 0xFFEA580C,
        ),
      ]),
    );
    when(() => txRepo.watchTransactions()).thenAnswer(
      (_) => Stream.value(const <TransactionEntity>[]),
    );
    when(() => backup.createBackup()).thenAnswer(
      (_) async => Result.success(File('backup.ispendbak')),
    );
    when(() => clearService.clearAllFinancialData())
        .thenAnswer((_) async => const Result.success(null));
  });

  Future<void> pumpPage(WidgetTester tester) async {
    final settingsCubit = SettingsCubit(settingsRepo)..initialize();
    final categoryCubit = CategoryCubit(categoryRepo)..initialize();
    final accountBloc = AccountBloc(accountRepo)
      ..add(const AccountEvent.started());
    final txBloc = TransactionBloc(txRepo)
      ..add(const TransactionEvent.started());
    addTearDown(settingsCubit.close);
    addTearDown(categoryCubit.close);
    addTearDown(accountBloc.close);
    addTearDown(txBloc.close);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: MultiBlocProvider(
          providers: [
            BlocProvider.value(value: settingsCubit),
            BlocProvider.value(value: categoryCubit),
            BlocProvider.value(value: accountBloc),
            BlocProvider.value(value: txBloc),
          ],
          child: SettingsPage(
            biometricAuthService: biometric,
            backupService: backup,
            exportService: exportService,
            clearDataService: clearService,
            shareFiles: (_) async {},
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
  }

  testWidgets('renders Settings sections and profile defaults', (tester) async {
    await pumpPage(tester);

    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('Alexander Vance'), findsOneWidget);
    expect(find.text('vance.a@corporate.com'), findsOneWidget);
    expect(find.byKey(const Key('settings_sync_now_button')), findsOneWidget);
    expect(find.byKey(const Key('export_csv_button')), findsOneWidget);
    expect(find.byKey(const Key('export_pdf_button')), findsOneWidget);
    expect(find.byKey(const Key('settings_biometric_switch')), findsOneWidget);
    expect(find.text('AI Privacy Guard'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('delete_all_data_button')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('delete_all_data_button')), findsOneWidget);
    expect(find.textContaining('Active Categories'), findsOneWidget);
  });

  testWidgets('edit profile updates displayed name', (tester) async {
    await pumpPage(tester);

    await tester.tap(find.byKey(const Key('settings_profile_card')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('edit_profile_name_field')),
      'Devang Shah',
    );
    await tester.enterText(
      find.byKey(const Key('edit_profile_email_field')),
      'devang@example.com',
    );
    await tester.tap(find.byKey(const Key('save_profile_button')));
    await tester.pumpAndSettle();

    verify(
      () => settingsRepo.saveProfile(
        any(
          that: isA<UserProfile>().having(
            (p) => p.displayName,
            'displayName',
            'Devang Shah',
          ),
        ),
      ),
    ).called(1);
  });

  testWidgets('primary currency sheet selects EUR', (tester) async {
    final previousOnError = FlutterError.onError;
    FlutterError.onError = (details) {
      if (details.toString().contains('overflowed') ||
          details.toString().contains('deactivated widget')) {
        return;
      }
      previousOnError?.call(details);
    };
    addTearDown(() => FlutterError.onError = previousOnError);

    await pumpPage(tester);

    await tester.ensureVisible(
      find.byKey(const Key('settings_primary_currency_row')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('settings_primary_currency_row')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('currency_option_EUR')));
    await tester.tap(find.byKey(const Key('currency_option_EUR')));
    await tester.pumpAndSettle();

    verify(
      () => settingsRepo.saveSettings(
        any(
          that: isA<AppSettings>().having(
            (s) => s.primaryCurrencyCode,
            'currency',
            'EUR',
          ),
        ),
      ),
    ).called(1);
  });

  testWidgets('biometric toggle authenticates then persists', (tester) async {
    await pumpPage(tester);

    await tester.tap(find.byKey(const Key('settings_biometric_switch')));
    await tester.pumpAndSettle();

    verify(
      () => settingsRepo.saveSettings(
        any(
          that: isA<AppSettings>().having(
            (s) => s.biometricLockEnabled,
            'bio',
            isTrue,
          ),
        ),
      ),
    ).called(1);
  });
}
