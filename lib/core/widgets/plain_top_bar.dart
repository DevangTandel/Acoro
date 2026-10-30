import 'package:flutter/material.dart';
import 'package:ispend/core/theme/app_theme.dart';

/// Clean top header matching the `Expense Manager` reference design & `DESIGN.md`:
/// Circular profile avatar on the left (or back action), bold left-aligned title,
/// and notification bell on the right.
class PlainTopBar extends StatelessWidget implements PreferredSizeWidget {
  const PlainTopBar({
    required this.title,
    this.actions,
    this.showBackButton = false,
    this.onBackPressed,
    super.key,
  });

  final String title;
  final List<Widget>? actions;
  final bool showBackButton;
  final VoidCallback? onBackPressed;

  @override
  Size get preferredSize => const Size.fromHeight(60);

  @override
  Widget build(BuildContext context) {
    final financeColors = Theme.of(context).extension<FinanceColors>()!;

    return AppBar(
      toolbarHeight: 60,
      automaticallyImplyLeading: false,
      titleSpacing: 12,
      leadingWidth: 52,
      leading: Padding(
        padding: const EdgeInsets.only(left: 16, top: 12, bottom: 12),
        child: showBackButton
            ? InkWell(
                borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
                onTap: onBackPressed ?? () => Navigator.of(context).maybePop(),
                child: Container(
                  decoration: BoxDecoration(
                    color: financeColors.surfaceContainerLow,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.chevron_left, size: 22),
                ),
              )
            : CircleAvatar(
                backgroundColor: financeColors.onSurface,
                child: const Icon(
                  Icons.person_outline_rounded,
                  color: Colors.white,
                  size: 20,
                ),
              ),
      ),
      title: Text(title),
      actions: [
        ...?actions,
        Padding(
          padding: const EdgeInsets.only(right: 16),
          child: IconButton(
            tooltip: 'Notifications',
            onPressed: () {},
            icon: Icon(
              Icons.notifications_none_rounded,
              color: financeColors.onSurface,
              size: 22,
            ),
          ),
        ),
      ],
    );
  }
}
