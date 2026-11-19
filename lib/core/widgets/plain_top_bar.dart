import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:ispend/core/router/app_router.dart';
import 'package:ispend/core/theme/app_theme.dart';

/// Shared top bar for main tabs + pushed screens.
///
/// Titles are **left-aligned** (with leading avatar/back) for consistency across
/// Home / Transactions / Accounts / Budgets / Settings / Trends.
/// Analysis is Home-only — keep [showTrendButton] false elsewhere.
class PlainTopBar extends StatelessWidget implements PreferredSizeWidget {
  const PlainTopBar({
    required this.title,
    this.actions,
    this.showBackButton = false,
    this.onBackPressed,
    this.showTrendButton = false,
    this.onTrendPressed,
    this.centerTitle = true,
    super.key,
  });

  final String title;
  final List<Widget>? actions;
  final bool showBackButton;
  final VoidCallback? onBackPressed;
  final bool showTrendButton;
  final VoidCallback? onTrendPressed;

  /// Prefer `false` on main tabs. Secondary full-screens may center.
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
            padding: const EdgeInsets.only(right: 8),
            child: TextButton(
              key: const Key('top_bar_trend_button'),
              onPressed: () => _handleTrendTap(context),
              style: TextButton.styleFrom(
                foregroundColor: financeColors.brandPurple,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                minimumSize: const Size(0, 36),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text(
                'Analysis',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
              ),
            ),
          ),
      ],
    );
  }
}
