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

/// Adaptive Navigation Shell matching the Plain White + Coral Orange '+' design:
/// - On Compact (Phones): Plain white bottom navigation bar with 4 tabs and a
///   prominent circular Coral Orange `+` button in the center.
/// - On Medium (Foldables / Small Tablets): Collapsed [NavigationRail] with Coral `+` leading button.
/// - On Expanded (Large Tablets / Desktop): Extended [NavigationRail] with Coral `+` leading button.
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
      icon: Icons.home_outlined,
      selectedIcon: Icons.home_rounded,
    ),
    AppDestination(
      label: 'Expenses',
      icon: Icons.credit_card_outlined,
      selectedIcon: Icons.credit_card_rounded,
    ),
    AppDestination(
      label: 'Accounts',
      icon: Icons.account_balance_wallet_outlined,
      selectedIcon: Icons.account_balance_wallet_rounded,
    ),
    AppDestination(
      label: 'Budgets',
      icon: Icons.calendar_today_outlined,
      selectedIcon: Icons.calendar_month_rounded,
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
      onDestinationSelected(2); // Navigate to Accounts tab to add an account first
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
        floatingActionButton: floatingActionButton,
        bottomNavigationBar: Container(
          key: const Key('adaptive_bottom_nav'),
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 16,
                offset: const Offset(0, -4),
              ),
            ],
          ),
          child: SafeArea(
            child: SizedBox(
              height: 70,
              child: Row(
                children: [
                  Expanded(
                    child: _BottomNavItem(
                      destination: destinations[0],
                      isSelected: currentIndex == 0,
                      activeColor: financeColors.brandCoral,
                      inactiveColor: financeColors.mutedText,
                      onTap: () => onDestinationSelected(0),
                    ),
                  ),
                  Expanded(
                    child: _BottomNavItem(
                      destination: destinations[1],
                      isSelected: currentIndex == 1,
                      activeColor: financeColors.brandCoral,
                      inactiveColor: financeColors.mutedText,
                      onTap: () => onDestinationSelected(1),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: GestureDetector(
                      key: const Key('quick_add_fab'),
                      onTap: () => _handleQuickAddTransaction(context),
                      child: Container(
                        width: 50,
                        height: 50,
                        decoration: BoxDecoration(
                          color: financeColors.brandCoral,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color:
                                  financeColors.brandCoral.withValues(alpha: 0.35),
                              blurRadius: 14,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.add,
                          color: Colors.white,
                          size: 26,
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: _BottomNavItem(
                      destination: destinations[2],
                      isSelected: currentIndex == 2,
                      activeColor: financeColors.brandCoral,
                      inactiveColor: financeColors.mutedText,
                      onTap: () => onDestinationSelected(2),
                    ),
                  ),
                  Expanded(
                    child: _BottomNavItem(
                      destination: destinations[3],
                      isSelected: currentIndex == 3,
                      activeColor: financeColors.brandCoral,
                      inactiveColor: financeColors.mutedText,
                      onTap: () => onDestinationSelected(3),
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
              backgroundColor: Colors.white,
              extended: isExtended,
              selectedIndex: currentIndex,
              onDestinationSelected: onDestinationSelected,
              selectedIconTheme: IconThemeData(color: financeColors.brandCoral),
              unselectedIconTheme: IconThemeData(color: financeColors.mutedText),
              selectedLabelTextStyle: TextStyle(
                color: financeColors.brandCoral,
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
                  backgroundColor: financeColors.brandCoral,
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

class _BottomNavItem extends StatelessWidget {
  const _BottomNavItem({
    required this.destination,
    required this.isSelected,
    required this.activeColor,
    required this.inactiveColor,
    required this.onTap,
  });

  final AppDestination destination;
  final bool isSelected;
  final Color activeColor;
  final Color inactiveColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isSelected ? destination.selectedIcon : destination.icon,
              color: isSelected ? activeColor : inactiveColor,
              size: 22,
            ),
            const SizedBox(height: 2),
            Text(
              destination.label,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: isSelected ? activeColor : inactiveColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
