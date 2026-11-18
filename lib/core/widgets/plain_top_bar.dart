import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:ispend/core/router/app_router.dart';
import 'package:ispend/core/theme/app_theme.dart';

/// Clean top header matching `DESIGN.md`:
/// Circular profile avatar on the left (opens Settings), bold title,
/// and a Trend Analysis button on the right.
class PlainTopBar extends StatelessWidget implements PreferredSizeWidget {
  const PlainTopBar({
    required this.title,
    this.actions,
    this.showBackButton = false,
    this.onBackPressed,
    this.showTrendButton = true,
    this.onTrendPressed,
    this.centerTitle = false,
    super.key,
  });

  final String title;
  final List<Widget>? actions;
  final bool showBackButton;
  final VoidCallback? onBackPressed;
  final bool showTrendButton;
  final VoidCallback? onTrendPressed;
  final bool centerTitle;

  @override
  Size get preferredSize => const Size.fromHeight(60);

  void _handleTrendTap(BuildContext context) {
    if (onTrendPressed != null) {
      onTrendPressed!();
      return;
    }
    final router = GoRouter.maybeOf(context);
    router?.push(AppRoutes.trends);
  }

  @override
  Widget build(BuildContext context) {
    final financeColors = Theme.of(context).extension<FinanceColors>()!;

    return AppBar(
      toolbarHeight: 60,
      automaticallyImplyLeading: false,
      centerTitle: centerTitle,
      titleSpacing: 12,
      leadingWidth: 56,
      leading: Padding(
        padding: const EdgeInsets.only(left: 16, top: 10, bottom: 10),
        child: showBackButton
            ? InkWell(
                key: const Key('top_bar_back_button'),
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
            : InkWell(
                key: const Key('top_bar_setting_button'),
                borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
                onTap: () {
                  final router = GoRouter.maybeOf(context);
                  router?.push(AppRoutes.settings);
                },
                child: CircleAvatar(
                  backgroundColor: financeColors.brandPurple.withValues(
                    alpha: 0.14,
                  ),
                  child: Icon(
                    Icons.person_rounded,
                    color: financeColors.brandPurple,
                    size: 22,
                  ),
                ),
              ),
      ),
      title: Text(
        title,
        style: TextStyle(
          color: financeColors.onSurface,
          fontSize: 18,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.2,
        ),
      ),
      actions: [
        ...?actions,
        if (showTrendButton)
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: IconButton(
              key: const Key('top_bar_trend_button'),
              tooltip: 'Trends & Analytics',
              style: IconButton.styleFrom(
                backgroundColor: financeColors.surfaceContainerLow,
                foregroundColor: financeColors.onSurface,
              ),
              onPressed: () => _handleTrendTap(context),
              icon: Icon(
                Icons.trending_up_rounded,
                color: financeColors.onSurface,
                size: 20,
              ),
            ),
          ),
      ],
    );
  }
}
