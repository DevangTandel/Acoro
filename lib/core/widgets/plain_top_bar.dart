import 'package:flutter/material.dart';
import 'package:ispend/core/theme/app_theme.dart';

/// Clean top header matching the reference design:
/// Left rounded-square avatar (or back action), centered bold title,
/// and right rounded-square notification bell with a coral badge dot + optional trailing actions.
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
  Size get preferredSize => const Size.fromHeight(64);

  @override
  Widget build(BuildContext context) {
    final financeColors = Theme.of(context).extension<FinanceColors>()!;

    return AppBar(
      toolbarHeight: 64,
      automaticallyImplyLeading: false,
      titleSpacing: 16,
      leadingWidth: 56,
      leading: Padding(
        padding: const EdgeInsets.only(left: 16, top: 10, bottom: 10),
        child: showBackButton
            ? InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: onBackPressed ?? () => Navigator.of(context).maybePop(),
                child: Container(
                  decoration: BoxDecoration(
                    color: financeColors.softSurface,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.chevron_left, size: 22),
                ),
              )
            : Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      financeColors.brandPurple.withValues(alpha: 0.85),
                      financeColors.brandPurple,
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.person,
                  color: Colors.white,
                  size: 22,
                ),
              ),
      ),
      title: Text(title),
      actions: [
        ...?actions,
        Padding(
          padding: const EdgeInsets.only(right: 16, top: 10, bottom: 10),
          child: Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: financeColors.softSurface,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                const Icon(Icons.notifications_none_rounded, size: 22),
                Positioned(
                  top: 10,
                  right: 10,
                  child: Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: financeColors.brandCoral,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
