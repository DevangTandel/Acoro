import 'package:flutter/material.dart';
import 'package:ispend/core/theme/app_theme.dart';

/// Elevation & Surface tier for the ACORO fresh theme:
/// - [level1]: White card, soft shadow, medium radius (lists / analytics)
/// - [tonalLow]: Nested soft-gray metric container
/// - [aiLayer]: Accent-tinted insight container (legacy; prefer plain tonal)
/// Heroes (glass balance, bank tiles) pass [borderRadius] = [AppSpacing.radiusXl].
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
          SurfaceCardTier.level1 => AppSpacing.radiusMd,
          SurfaceCardTier.tonalLow => AppSpacing.radiusSm,
          SurfaceCardTier.aiLayer => AppSpacing.radiusMd,
        };

    final backgroundColor = switch (tier) {
      SurfaceCardTier.level1 => financeColors.surfaceContainerLowest,
      SurfaceCardTier.tonalLow => financeColors.surfaceContainerLow,
      SurfaceCardTier.aiLayer => financeColors.aiContainer,
    };

    final borderColor = switch (tier) {
      SurfaceCardTier.level1 => Colors.transparent,
      SurfaceCardTier.tonalLow =>
        financeColors.outlineVariant.withValues(alpha: 0.5),
      SurfaceCardTier.aiLayer =>
        financeColors.aiAccent.withValues(alpha: 0.2),
    };

    final shadows = switch (tier) {
      SurfaceCardTier.level1 => AppShadows.card,
      SurfaceCardTier.aiLayer => AppShadows.cardSoft,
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
