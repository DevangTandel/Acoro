import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:ispend/core/responsive/adaptive_window_info.dart';
import 'package:ispend/core/theme/app_theme.dart';
import 'package:ispend/features/accounts/presentation/bloc/account_bloc.dart';
import 'package:ispend/features/categories/presentation/cubit/category_cubit.dart';
import 'package:ispend/features/transactions/presentation/bloc/transaction_bloc.dart';
import 'package:ispend/features/transactions/presentation/widgets/transaction_form_dialog.dart';

/// Navigation destination metadata for the Adaptive Navigation Shell.
class AppDestination {
  const AppDestination({
    required this.label,
    required this.icon,
    required this.selectedIcon,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

/// Adaptive Navigation Shell matching `DESIGN.md` & the `Expense Manager` reference:
/// - On Compact (Phones): Floating rounded pill dock at the bottom with circular
///   active pill indicator + floating black `+` FAB above the dock.
/// - On Medium (Foldables / Small Tablets): Collapsed [NavigationRail] with black `+` leading button.
/// - On Expanded (Large Tablets / Desktop): Extended [NavigationRail] with black `+` leading button.
class AdaptiveScaffoldShell extends StatelessWidget {
  const AdaptiveScaffoldShell({
    required this.currentIndex,
    required this.onDestinationSelected,
    required this.body,
    this.floatingActionButton,
    super.key,
  });

  final int currentIndex;
  final ValueChanged<int> onDestinationSelected;
  final Widget body;
  final Widget? floatingActionButton;

  static const List<AppDestination> destinations = [
    AppDestination(
      label: 'Home',
      icon: Icons.grid_view_outlined,
      selectedIcon: Icons.grid_view_rounded,
    ),
    AppDestination(
      label: 'Expenses',
      icon: Icons.receipt_long_outlined,
      selectedIcon: Icons.receipt_long_rounded,
    ),
    AppDestination(
      label: 'Accounts',
      icon: Icons.account_balance_wallet_outlined,
      selectedIcon: Icons.account_balance_wallet_rounded,
    ),
    AppDestination(
      label: 'Budgets',
      icon: Icons.trending_up_outlined,
      selectedIcon: Icons.trending_up_rounded,
    ),
  ];

  void _handleQuickAddTransaction(BuildContext context) {
    final accountBloc = context.read<AccountBloc?>();
    final categoryCubit = context.read<CategoryCubit?>();
    final txBloc = context.read<TransactionBloc?>();

    if (accountBloc == null || categoryCubit == null || txBloc == null) {
      return;
    }

    final accounts = accountBloc.state.accounts;
    if (accounts.isEmpty) {
      onDestinationSelected(2);
      return;
    }

    showDialog<void>(
      context: context,
      builder: (_) => BlocProvider.value(
        value: txBloc,
        child: TransactionFormDialog(
          accounts: accounts,
          categories: categoryCubit.state.categories,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final windowInfo = AdaptiveWindowInfo.of(context);
    final sizeClass = windowInfo.windowSizeClass;
    final financeColors = Theme.of(context).extension<FinanceColors>()!;

    if (sizeClass.isCompact) {
      return Scaffold(
        body: body,
        floatingActionButton:
            floatingActionButton ??
            FloatingActionButton(
              key: const Key('quick_add_fab'),
              heroTag: 'compact_quick_add',
              backgroundColor: financeColors.primaryNavy,
              foregroundColor: Colors.white,
              onPressed: () => _handleQuickAddTransaction(context),
              child: const Icon(Icons.add, size: 26),
            ),
        floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: Container(
              key: const Key('adaptive_bottom_nav'),
              height: 64,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              decoration: BoxDecoration(
                color: financeColors.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
                border: Border.all(color: financeColors.outlineVariant),
                boxShadow: const [
                  BoxShadow(
                    color: Color.fromRGBO(15, 23, 42, 0.06),
                    blurRadius: 16,
                    offset: Offset(0, 6),
                  ),
                ],
              ),
              child: Row(
                children: [
                  for (var i = 0; i < destinations.length; i++)
                    Expanded(
                      child: _FloatingDockNavItem(
                        destination: destinations[i],
                        isSelected: currentIndex == i,
                        onSurface: financeColors.onSurface,
                        mutedColor: financeColors.onSurfaceVariant,
                        selectedPillColor: financeColors.surfaceContainerLow,
                        onTap: () => onDestinationSelected(i),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final isExtended = sizeClass.isExpanded;

    return Scaffold(
      body: SafeArea(
        child: Row(
          children: [
            NavigationRail(
              key: Key(
                isExtended
                    ? 'adaptive_nav_rail_extended'
                    : 'adaptive_nav_rail_medium',
              ),
              backgroundColor: financeColors.surfaceContainerLowest,
              extended: isExtended,
              selectedIndex: currentIndex,
              onDestinationSelected: onDestinationSelected,
              selectedIconTheme: IconThemeData(color: financeColors.onSurface),
              unselectedIconTheme: IconThemeData(
                color: financeColors.onSurfaceVariant,
              ),
              selectedLabelTextStyle: TextStyle(
                color: financeColors.onSurface,
                fontWeight: FontWeight.w700,
              ),
              labelType: isExtended
                  ? NavigationRailLabelType.none
                  : NavigationRailLabelType.all,
              leading: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: FloatingActionButton(
                  key: const Key('quick_add_rail_fab'),
                  heroTag: 'rail_quick_add',
                  backgroundColor: financeColors.primaryNavy,
                  foregroundColor: Colors.white,
                  elevation: 2,
                  onPressed: () => _handleQuickAddTransaction(context),
                  child: const Icon(Icons.add),
                ),
              ),
              destinations: [
                for (final dest in destinations)
                  NavigationRailDestination(
                    icon: Icon(dest.icon),
                    selectedIcon: Icon(dest.selectedIcon),
                    label: Text(dest.label),
                  ),
              ],
            ),
            const VerticalDivider(thickness: 1, width: 1),
            Expanded(child: body),
          ],
        ),
      ),
    );
  }
}

class _FloatingDockNavItem extends StatelessWidget {
  const _FloatingDockNavItem({
    required this.destination,
    required this.isSelected,
    required this.onSurface,
    required this.mutedColor,
    required this.selectedPillColor,
    required this.onTap,
  });

  final AppDestination destination;
  final bool isSelected;
  final Color onSurface;
  final Color mutedColor;
  final Color selectedPillColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: isSelected ? selectedPillColor : Colors.transparent,
          borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
        ),
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isSelected ? destination.selectedIcon : destination.icon,
              color: isSelected ? onSurface : mutedColor,
              size: 20,
            ),
            const SizedBox(height: 2),
            Text(
              destination.label,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10,
                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w500,
                color: isSelected ? onSurface : mutedColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
