import 'package:flutter/material.dart';
import 'package:ispend/core/theme/app_theme.dart';

/// Elevation & Surface tier defined in `DESIGN.md`:
/// - [level1]: Standard financial data container (`#FFFFFF`, 1px `#E2E8F0` border, soft ambient shadow).
/// - [tonalLow]: Nested metric container (`#EFF4FF`, subtle border).
/// - [aiLayer]: AI Agent insight container (24px radius, subtle AI accent border & ambient glow).
enum SurfaceCardTier {
  level1,
  tonalLow,
  aiLayer,
}

class SurfaceCard extends StatelessWidget {
  const SurfaceCard({
    required this.child,
    this.tier = SurfaceCardTier.level1,
    this.padding = const EdgeInsets.all(AppSpacing.md),
    this.borderRadius,
    this.onTap,
    super.key,
  });

  final Widget child;
  final SurfaceCardTier tier;
  final EdgeInsetsGeometry padding;
  final double? borderRadius;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final financeColors = Theme.of(context).extension<FinanceColors>()!;

    final effectiveRadius = borderRadius ??
        switch (tier) {
          SurfaceCardTier.level1 => AppSpacing.radiusLg,
          SurfaceCardTier.tonalLow => 12.0,
          SurfaceCardTier.aiLayer => AppSpacing.radiusXl,
        };

    final backgroundColor = switch (tier) {
      SurfaceCardTier.level1 => financeColors.surfaceContainerLowest,
      SurfaceCardTier.tonalLow => financeColors.surfaceContainerLow,
      SurfaceCardTier.aiLayer => financeColors.surfaceContainerLowest,
    };

    final borderColor = switch (tier) {
      SurfaceCardTier.level1 => financeColors.outlineVariant,
      SurfaceCardTier.tonalLow =>
        financeColors.outlineVariant.withValues(alpha: 0.6),
      SurfaceCardTier.aiLayer =>
        financeColors.aiAccent.withValues(alpha: 0.25),
    };

    final shadows = switch (tier) {
      SurfaceCardTier.level1 || SurfaceCardTier.aiLayer => [
          const BoxShadow(
            color: Color.fromRGBO(15, 23, 42, 0.05),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      SurfaceCardTier.tonalLow => const <BoxShadow>[],
    };

    final content = Padding(
      padding: padding,
      child: child,
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(effectiveRadius),
        border: Border.all(color: borderColor),
        boxShadow: shadows,
      ),
      child: onTap != null
          ? Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(effectiveRadius),
                onTap: onTap,
                child: content,
              ),
            )
          : content,
    );
  }
}
