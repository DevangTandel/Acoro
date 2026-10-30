import 'dart:ui' show DisplayFeature, DisplayFeatureState, DisplayFeatureType;

import 'package:flutter/widgets.dart';

/// Material 3 Window Size Classes for responsive layouts across
/// mobile, foldables, and tablets.
enum WindowSizeClass {
  /// Width < 600dp: Phones in portrait
  compact,

  /// Width 600dp .. 839dp: Unfolded portrait foldables, small tablets, large phones in landscape
  medium,

  /// Width >= 840dp: Landscape tablets, unfolded landscape foldables, desktop
  expanded;

  bool get isCompact => this == WindowSizeClass.compact;
  bool get isMedium => this == WindowSizeClass.medium;
  bool get isExpanded => this == WindowSizeClass.expanded;
  bool get isMediumOrExpanded =>
      this == WindowSizeClass.medium || this == WindowSizeClass.expanded;

  static WindowSizeClass fromWidth(double width) {
    if (width < 600) {
      return WindowSizeClass.compact;
    } else if (width < 840) {
      return WindowSizeClass.medium;
    } else {
      return WindowSizeClass.expanded;
    }
  }
}

/// Physical posture of foldable devices derived from [DisplayFeature]s.
enum FoldablePosture {
  /// Standard non-folding display or folded outer screen
  normal,

  /// Unfolded flat with a physical hinge/fold separating two areas
  flatDualPane,

  /// Half-opened (tabletop / tent mode)
  halfOpened,
}

/// Immutable snapshot of current viewport size class and foldable hinge info.
@immutable
class AdaptiveWindowInfo {
  const AdaptiveWindowInfo({
    required this.size,
    required this.windowSizeClass,
    required this.posture,
    this.hingeBounds,
    this.isVerticalHinge = false,
  });

  factory AdaptiveWindowInfo.of(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final size = mediaQuery.size;
    final displayFeatures = mediaQuery.displayFeatures;

    DisplayFeature? activeFoldOrHinge;
    for (final feature in displayFeatures) {
      if (feature.type == DisplayFeatureType.hinge ||
          feature.type == DisplayFeatureType.fold) {
        activeFoldOrHinge = feature;
        break;
      }
    }

    if (activeFoldOrHinge == null) {
      return AdaptiveWindowInfo(
        size: size,
        windowSizeClass: WindowSizeClass.fromWidth(size.width),
        posture: FoldablePosture.normal,
      );
    }

    final bounds = activeFoldOrHinge.bounds;
    final isVertical = bounds.height >= bounds.width;
    final isHalfOpened =
        activeFoldOrHinge.state == DisplayFeatureState.postureHalfOpened;

    // If a vertical hinge splits the screen even when width is slightly under 600dp,
    // treat it as at least medium so dual-pane layouts avoid rendering over the hinge.
    final baseClass = WindowSizeClass.fromWidth(size.width);
    final effectiveClass =
        (isVertical && baseClass == WindowSizeClass.compact && size.width >= 520)
            ? WindowSizeClass.medium
            : baseClass;

    return AdaptiveWindowInfo(
      size: size,
      windowSizeClass: effectiveClass,
      posture: isHalfOpened
          ? FoldablePosture.halfOpened
          : FoldablePosture.flatDualPane,
      hingeBounds: bounds,
      isVerticalHinge: isVertical,
    );
  }

  final Size size;
  final WindowSizeClass windowSizeClass;
  final FoldablePosture posture;
  final Rect? hingeBounds;
  final bool isVerticalHinge;

  bool get hasVerticalHinge => hingeBounds != null && isVerticalHinge;
  bool get showTwoPanes =>
      windowSizeClass.isMediumOrExpanded || hasVerticalHinge;
}
