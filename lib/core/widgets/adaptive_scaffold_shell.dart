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

/// Adaptive Navigation Shell matching `DESIGN.md` & the ACORO reference:
/// - Compact: plain full-width bottom bar with in-bar coral center `+`.
/// - Medium: collapsed [NavigationRail] with coral `+` leading button.
/// - Expanded: extended [NavigationRail] with coral `+` leading button.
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

  /// Extra list padding below last item (bar itself is handled by Scaffold).
  static const double contentBottomInset = 24;

  static const double _barHeight = 68;
  static const double _fabSize = 48;

  static const List<AppDestination> destinations = [
    AppDestination(
      label: 'Home',
      icon: Icons.grid_view_outlined,
      selectedIcon: Icons.grid_view_rounded,
    ),
    AppDestination(
      label: 'Transactions',
      icon: Icons.receipt,
      selectedIcon: Icons.receipt,
    ),
    AppDestination(
      label: 'Accounts',
      icon: Icons.account_balance,
      selectedIcon: Icons.account_balance,
    ),
    AppDestination(
      label: 'Budgets',
      icon: Icons.wallet,
      selectedIcon: Icons.wallet,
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
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Add an account before logging a transaction'),
        ),
      );
      return;
    }

    showTransactionForm(
      context,
      accounts: accounts,
      categories: categoryCubit.state.categories,
      allTransactions: txBloc.state.allTransactions,
    );
  }

  Widget _buildCoralFab({
    required BuildContext context,
    required Key key,
    required String heroTag,
    double size = _fabSize,
    bool elevated = false,
  }) {
    final financeColors = Theme.of(context).extension<FinanceColors>()!;
    return Hero(
      tag: heroTag,
      child: Material(
        color: financeColors.brandCoral,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        elevation: elevated ? 2 : 0,
        shadowColor: const Color.fromRGBO(15, 23, 42, 0.2),
        child: InkWell(
          key: key,
          customBorder: const CircleBorder(),
          onTap: () => _handleQuickAddTransaction(context),
          child: SizedBox(
            width: size,
            height: size,
            child: Icon(
              Icons.add_rounded,
              color: Colors.white,
              size: size * 0.5,
            ),
          ),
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
        bottomNavigationBar: Material(
          key: const Key('adaptive_bottom_nav'),
          color: financeColors.surfaceContainerLowest,
          elevation: 0,
          child: DecoratedBox(
            decoration: BoxDecoration(
              border: Border(
                top: BorderSide(
                  color: financeColors.outlineVariant.withValues(alpha: 0.65),
                ),
              ),
            ),
            child: SafeArea(
              top: false,
              child: SizedBox(
                height: _barHeight,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Row(
                    children: [
                      for (var i = 0; i < 2; i++)
                        Expanded(
                          child: _BottomNavItem(
                            destination: destinations[i],
                            isSelected: currentIndex == i,
                            selectedColor: financeColors.brandPurple,
                            mutedColor: financeColors.onSurfaceVariant,
                            onTap: () => onDestinationSelected(i),
                          ),
                        ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        child:
                            floatingActionButton ??
                            _buildCoralFab(
                              context: context,
                              key: const Key('quick_add_fab'),
                              heroTag: 'compact_quick_add',
                            ),
                      ),
                      for (var i = 2; i < destinations.length; i++)
                        Expanded(
                          child: _BottomNavItem(
                            destination: destinations[i],
                            isSelected: currentIndex == i,
                            selectedColor: financeColors.brandPurple,
                            mutedColor: financeColors.onSurfaceVariant,
                            onTap: () => onDestinationSelected(i),
                          ),
                        ),
                    ],
                  ),
                ),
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
              selectedIconTheme: IconThemeData(
                color: financeColors.brandPurple,
              ),
              unselectedIconTheme: IconThemeData(
                color: financeColors.onSurfaceVariant,
              ),
              selectedLabelTextStyle: TextStyle(
                color: financeColors.brandPurple,
                fontWeight: FontWeight.w700,
              ),
              labelType: isExtended
                  ? NavigationRailLabelType.none
                  : NavigationRailLabelType.all,
              leading: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: _buildCoralFab(
                  context: context,
                  key: const Key('quick_add_rail_fab'),
                  heroTag: 'rail_quick_add',
                  size: 52,
                  elevated: true,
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
    required this.selectedColor,
    required this.mutedColor,
    required this.onTap,
  });

  final AppDestination destination;
  final bool isSelected;
  final Color selectedColor;
  final Color mutedColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = isSelected ? selectedColor : mutedColor;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
      splashColor: Colors.transparent,
      highlightColor: Colors.transparent,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            isSelected ? destination.selectedIcon : destination.icon,
            color: color,
            size: 26,
          ),
          const SizedBox(height: 3),
          Text(
            destination.label,
            overflow: TextOverflow.ellipsis,
            maxLines: 1,
            style: TextStyle(
              fontSize: 11,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
