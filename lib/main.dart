import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:hive_ce_flutter/hive_flutter.dart';
import 'package:ispend/core/database/hive_database_service.dart';
import 'package:ispend/core/di/injection.dart';
import 'package:ispend/core/router/app_router.dart';
import 'package:ispend/core/theme/app_theme.dart';
import 'package:ispend/core/widgets/app_launch_splash.dart';
import 'package:ispend/features/accounts/presentation/bloc/account_bloc.dart';
import 'package:ispend/features/accounts/presentation/bloc/account_event.dart';
import 'package:ispend/features/budgets/presentation/cubit/budget_cubit.dart';
import 'package:ispend/features/categories/presentation/cubit/category_cubit.dart';
import 'package:ispend/features/settings/domain/services/biometric_auth_service.dart';
import 'package:ispend/features/settings/domain/services/local_backup_service.dart';
import 'package:ispend/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:ispend/features/settings/presentation/cubit/settings_state.dart';
import 'package:ispend/features/settings/presentation/pages/startup_recovery_page.dart';
import 'package:ispend/features/settings/presentation/widgets/biometric_gate.dart';
import 'package:ispend/features/settings/presentation/widgets/first_run_gate.dart';
import 'package:ispend/features/transactions/domain/services/ledger_write_journal.dart';
import 'package:ispend/features/transactions/domain/services/recurring_local_reminder_service.dart';
import 'package:ispend/features/transactions/domain/services/recurring_transaction_materializer.dart';
import 'package:ispend/features/transactions/presentation/bloc/transaction_bloc.dart';
import 'package:ispend/features/transactions/presentation/bloc/transaction_event.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await _bootstrap();
}

Future<void> _bootstrap() async {
  try {
    await configureDependencies();
    final db = getIt<HiveDatabaseService>();
    await db.init();
    await LedgerWriteJournal(db).recoverPendingOps();
    _runMainApp();
  } catch (error, stack) {
    debugPrint('Startup failed: $error\n$stack');
    _runRecoveryApp(error);
  }
}

void _runMainApp() {
  runApp(
    MultiBlocProvider(
      providers: [
        BlocProvider<AccountBloc>(
          create: (_) =>
              getIt<AccountBloc>()..add(const AccountEvent.started()),
        ),
        BlocProvider<CategoryCubit>(
          create: (_) => getIt<CategoryCubit>()..initialize(),
        ),
        BlocProvider<TransactionBloc>(
          create: (_) =>
              getIt<TransactionBloc>()..add(const TransactionEvent.started()),
        ),
        BlocProvider<BudgetCubit>(
          create: (_) => getIt<BudgetCubit>()..initialize(),
        ),
        BlocProvider<SettingsCubit>(
          create: (_) => getIt<SettingsCubit>()..initialize(),
        ),
      ],
      child: const ISpendApp(),
    ),
  );
}

void _runRecoveryApp(Object error) {
  runApp(
    MaterialApp(
      title: 'ACORO',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: StartupRecoveryPage(
        errorMessage: error.toString(),
        onRetry: () async {
          await _retryBootstrap();
        },
        onWipeLocalData: () async {
          await _wipeThenBootstrap();
        },
        onRestoreBackup: (file, passphrase) async {
          return _restoreThenBootstrap(file, passphrase);
        },
      ),
    ),
  );
}

Future<void> _ensureDependencies() async {
  try {
    await configureDependencies();
  } catch (_) {
    // Already configured from the first attempt.
  }
}

Future<void> _ensureHivePath() async {
  try {
    await Hive.initFlutter();
  } catch (_) {
    // Already initialized.
  }
}

Future<void> _retryBootstrap() async {
  await _ensureDependencies();
  await getIt<HiveDatabaseService>().init();
  _runMainApp();
}

Future<void> _wipeThenBootstrap() async {
  await _ensureDependencies();
  await _ensureHivePath();
  await getIt<HiveDatabaseService>().wipeLocalData();
  final db = getIt<HiveDatabaseService>();
  await db.init();
  await LedgerWriteJournal(db).recoverPendingOps();
  await getIt<RecurringTransactionMaterializer>().materializeDue();
  _runMainApp();
}

Future<String?> _restoreThenBootstrap(File file, String passphrase) async {
  try {
    await _ensureDependencies();
    await _ensureHivePath();
    final db = getIt<HiveDatabaseService>();
    await db.wipeLocalData();
    await db.init();
    await LedgerWriteJournal(db).recoverPendingOps();
    final result = await getIt<LocalBackupService>().restoreBackup(
      file,
      passphrase: passphrase,
    );
    return await result.fold(
      onSuccess: (_) async {
        await getIt<RecurringTransactionMaterializer>().materializeDue();
        _runMainApp();
        return null;
      },
      onFailure: (f) async => f.message,
    );
  } catch (e) {
    return e.toString();
  }
}

class ISpendApp extends StatefulWidget {
  const ISpendApp({
    this.routerConfig,
    this.skipBiometricGate = false,
    this.skipFirstRunGate = false,
    this.skipLaunchSplash = false,
    super.key,
  });

  final GoRouter? routerConfig;
  final bool skipBiometricGate;
  final bool skipFirstRunGate;

  /// Tests skip the branded Flutter splash overlay for speed/stability.
  final bool skipLaunchSplash;

  @override
  State<ISpendApp> createState() => _ISpendAppState();
}

class _ISpendAppState extends State<ISpendApp> with WidgetsBindingObserver {
  late final GoRouter _router = widget.routerConfig ?? createAppRouter();
  late bool _showLaunchSplash = !widget.skipLaunchSplash;
  bool _materializingRecurring = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_materializeRecurring(rescheduleAlways: true));
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_materializeRecurring(rescheduleAlways: false));
    }
  }

  /// Posts due recurring copies, then refreshes reminders.
  ///
  /// Cold start runs this after the first frame and always reschedules.
  /// Resume reschedules only when new rows were written. The ledger watch
  /// updates Home once those rows exist, so the first frame can paint first.
  Future<void> _materializeRecurring({required bool rescheduleAlways}) async {
    if (_materializingRecurring) return;
    if (!getIt.isRegistered<RecurringTransactionMaterializer>()) return;
    _materializingRecurring = true;
    try {
      final created = await getIt<RecurringTransactionMaterializer>()
          .materializeDue();
      final shouldReschedule = rescheduleAlways || created > 0;
      if (shouldReschedule &&
          getIt.isRegistered<RecurringLocalReminderService>()) {
        await getIt<RecurringLocalReminderService>().rescheduleAll();
      }
    } catch (error, stack) {
      debugPrint('Recurring catch-up failed: $error\n$stack');
    } finally {
      _materializingRecurring = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SettingsCubit, SettingsState>(
      buildWhen: (prev, next) =>
          prev.settings.darkModeEnabled != next.settings.darkModeEnabled,
      builder: (context, settingsState) {
        return MaterialApp.router(
          title: 'ACORO',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: settingsState.settings.darkModeEnabled
              ? ThemeMode.dark
              : ThemeMode.light,
          routerConfig: _router,
          builder: (context, child) {
            Widget content = child ?? const SizedBox.shrink();
            if (!widget.skipFirstRunGate) {
              content = FirstRunGate(
                authService: getIt<BiometricAuthService>(),
                child: content,
              );
            }
            if (!widget.skipBiometricGate) {
              content = BiometricGate(
                authService: getIt<BiometricAuthService>(),
                child: content,
              );
            }

            if (!_showLaunchSplash) return content;

            return Stack(
              fit: StackFit.expand,
              children: [
                content,
                Positioned.fill(
                  child: AppLaunchSplash(
                    onFinished: () {
                      if (!mounted) return;
                      setState(() => _showLaunchSplash = false);
                    },
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
