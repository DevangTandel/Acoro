import 'package:flutter/material.dart';
import 'package:ispend/core/responsive/adaptive_window_info.dart';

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

/// Adaptive Navigation Shell that switches between:
/// - Bottom [NavigationBar] on Compact (Phones)
/// - Collapsed [NavigationRail] on Medium (Unfolded Foldables / Small Tablets)
/// - Extended [NavigationRail] on Expanded (Large Tablets / Desktop)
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
      label: 'Dashboard',
      icon: Icons.space_dashboard_outlined,
      selectedIcon: Icons.space_dashboard,
    ),
    AppDestination(
      label: 'Transactions',
      icon: Icons.receipt_long_outlined,
      selectedIcon: Icons.receipt_long,
    ),
    AppDestination(
      label: 'Accounts',
      icon: Icons.account_balance_wallet_outlined,
      selectedIcon: Icons.account_balance_wallet,
    ),
    AppDestination(
      label: 'Budgets',
      icon: Icons.pie_chart_outline,
      selectedIcon: Icons.pie_chart,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final windowInfo = AdaptiveWindowInfo.of(context);
    final sizeClass = windowInfo.windowSizeClass;

    if (sizeClass.isCompact) {
      return Scaffold(
        body: body,
        floatingActionButton: floatingActionButton,
        bottomNavigationBar: NavigationBar(
          key: const Key('adaptive_bottom_nav'),
          selectedIndex: currentIndex,
          onDestinationSelected: onDestinationSelected,
          destinations: [
            for (final dest in destinations)
              NavigationDestination(
                icon: Icon(dest.icon),
                selectedIcon: Icon(dest.selectedIcon),
                label: dest.label,
              ),
          ],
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
              extended: isExtended,
              selectedIndex: currentIndex,
              onDestinationSelected: onDestinationSelected,
              labelType: isExtended
                  ? NavigationRailLabelType.none
                  : NavigationRailLabelType.all,
              leading: floatingActionButton != null
                  ? Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: floatingActionButton,
                    )
                  : null,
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
