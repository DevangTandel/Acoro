import 'package:flutter/material.dart';
import 'package:ispend/core/responsive/adaptive_window_info.dart';

/// Builder widget that selects the appropriate layout for Compact (Phone),
/// Medium (Foldable / Portrait Tablet), and Expanded (Landscape Tablet).
class AdaptiveLayout extends StatelessWidget {
  const AdaptiveLayout({
    required this.compact,
    this.medium,
    this.expanded,
    super.key,
  });

  final WidgetBuilder compact;
  final WidgetBuilder? medium;
  final WidgetBuilder? expanded;

  @override
  Widget build(BuildContext context) {
    final info = AdaptiveWindowInfo.of(context);
    return switch (info.windowSizeClass) {
      WindowSizeClass.compact => compact(context),
      WindowSizeClass.medium => (medium ?? compact)(context),
      WindowSizeClass.expanded => (expanded ?? medium ?? compact)(context),
    };
  }
}

/// Hinge-aware 2-pane Master-Detail layout.
/// - On Compact screens: displays [primaryPane] only.
/// - On Foldables with a vertical hinge: aligns left and right panes around the physical hinge bounds.
/// - On Tablets/Medium screens without a hinge: splits width proportionally ([primaryFlex] : [secondaryFlex]).
class AdaptiveSplitView extends StatelessWidget {
  const AdaptiveSplitView({
    required this.primaryPane,
    required this.secondaryPane,
    this.primaryFlex = 5,
    this.secondaryFlex = 7,
    this.spacing = 16.0,
    super.key,
  });

  final Widget primaryPane;
  final Widget secondaryPane;
  final int primaryFlex;
  final int secondaryFlex;
  final double spacing;

  @override
  Widget build(BuildContext context) {
    final info = AdaptiveWindowInfo.of(context);

    if (!info.showTwoPanes) {
      return primaryPane;
    }

    // If a physical vertical hinge exists inside our coordinate space, split cleanly around it.
    if (info.hasVerticalHinge && info.hingeBounds != null) {
      return LayoutBuilder(
        builder: (context, constraints) {
          final box = context.findRenderObject() as RenderBox?;
          final topLeft = box?.localToGlobal(Offset.zero) ?? Offset.zero;
          final localHingeLeft = info.hingeBounds!.left - topLeft.dx;
          final hingeWidth = info.hingeBounds!.width;

          if (localHingeLeft > 180 &&
              localHingeLeft + hingeWidth < constraints.maxWidth - 180) {
            final rightWidth =
                constraints.maxWidth - localHingeLeft - hingeWidth;
            return Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: localHingeLeft,
                  child: primaryPane,
                ),
                SizedBox(width: hingeWidth > 0 ? hingeWidth : spacing),
                SizedBox(
                  width: rightWidth,
                  child: secondaryPane,
                ),
              ],
            );
          }

          return _buildProportionalRow();
        },
      );
    }

    return _buildProportionalRow();
  }

  Widget _buildProportionalRow() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          flex: primaryFlex,
          child: primaryPane,
        ),
        SizedBox(width: spacing),
        Expanded(
          flex: secondaryFlex,
          child: secondaryPane,
        ),
      ],
    );
  }
}
