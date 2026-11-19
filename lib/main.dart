import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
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
import 'package:ispend/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:ispend/features/settings/presentation/widgets/biometric_gate.dart';
import 'package:ispend/features/transactions/presentation/bloc/transaction_bloc.dart';
import 'package:ispend/features/transactions/presentation/bloc/transaction_event.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await configureDependencies();
  await getIt<HiveDatabaseService>().init();
  runApp(
    MultiBlocProvider(
      providers: [
        BlocProvider<AccountBloc>(
          create: (_) => getIt<AccountBloc>()..add(const AccountEvent.started()),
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

class ISpendApp extends StatefulWidget {
  const ISpendApp({
    this.routerConfig,
    this.skipBiometricGate = false,
    this.skipLaunchSplash = false,
    super.key,
  });

  final GoRouter? routerConfig;
  final bool skipBiometricGate;

  /// Tests skip the branded Flutter splash overlay for speed/stability.
  final bool skipLaunchSplash;

  @override
  State<ISpendApp> createState() => _ISpendAppState();
}

class _ISpendAppState extends State<ISpendApp> {
  late final GoRouter _router = widget.routerConfig ?? createAppRouter();
  late bool _showLaunchSplash = !widget.skipLaunchSplash;

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'ACORO',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.light,
      routerConfig: _router,
      builder: (context, child) {
        Widget content = child ?? const SizedBox.shrink();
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
  }
}
