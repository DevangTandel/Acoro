import 'package:go_router/go_router.dart';
import 'package:ispend/core/widgets/adaptive_scaffold_shell.dart';
import 'package:ispend/features/accounts/presentation/pages/accounts_page.dart';
import 'package:ispend/features/analytics/presentation/pages/dashboard_page.dart';
import 'package:ispend/features/analytics/presentation/pages/trends_analytics_page.dart';
import 'package:ispend/features/budgets/presentation/pages/budgets_page.dart';
import 'package:ispend/features/settings/presentation/pages/settings_page.dart';
import 'package:ispend/features/transactions/presentation/pages/transactions_page.dart';

abstract final class AppRoutes {
  static const String dashboard = '/dashboard';
  static const String transactions = '/transactions';
  static const String accounts = '/accounts';
  static const String budgets = '/budgets';
  static const String trends = '/trends';
  static const String settings = '/settings';
}

GoRouter createAppRouter({String initialLocation = AppRoutes.dashboard}) {
  return GoRouter(
    initialLocation: initialLocation,
    routes: [
      GoRoute(
        path: AppRoutes.trends,
        builder: (context, state) => const TrendsAnalyticsPage(),
      ),
      GoRoute(
        path: AppRoutes.settings,
        builder: (context, state) => const SettingsPage(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return AdaptiveScaffoldShell(
            currentIndex: navigationShell.currentIndex,
            onDestinationSelected: (index) {
              navigationShell.goBranch(
                index,
                initialLocation: index == navigationShell.currentIndex,
              );
            },
            body: navigationShell,
          );
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.dashboard,
                builder: (context, state) => const DashboardPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.transactions,
                builder: (context, state) => const TransactionsPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.accounts,
                builder: (context, state) => const AccountsPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.budgets,
                builder: (context, state) => const BudgetsPage(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
}
