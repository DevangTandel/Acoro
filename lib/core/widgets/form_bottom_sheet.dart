import 'package:flutter/material.dart';
import 'package:ispend/core/theme/app_theme.dart';

/// Shared modal bottom sheet for form entry (add/edit), with keyboard inset.
Future<T?> showFormBottomSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool isDismissible = true,
  bool enableDrag = true,
}) {
  return showModalBottomSheet<T>(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    showDragHandle: true,
    isDismissible: isDismissible,
    enableDrag: enableDrag,
    builder: (ctx) {
      final bottomInset = MediaQuery.viewInsetsOf(ctx).bottom;
      return Padding(
        padding: EdgeInsets.only(bottom: bottomInset),
        child: builder(ctx),
      );
    },
  );
}

/// Standard chrome for form sheets: title, scrollable body, sticky-feeling actions.
class FormBottomSheetScaffold extends StatelessWidget {
  const FormBottomSheetScaffold({
    required this.title,
    required this.body,
    required this.actions,
    this.maxHeightFraction = 0.92,
    super.key,
  });

  final String title;
  final Widget body;
  final List<Widget> actions;
  final double maxHeightFraction;

  @override
  Widget build(BuildContext context) {
    final financeColors = Theme.of(context).extension<FinanceColors>()!;
    final maxHeight = MediaQuery.sizeOf(context).height * maxHeightFraction;
    final hasTitle = title.trim().isNotEmpty;

    return Material(
      color: Colors.transparent,
      child: SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxHeight),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (hasTitle)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                    child: Text(
                      title,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: financeColors.onSurface,
                        letterSpacing: -0.2,
                      ),
                    ),
                  ),
                Padding(
                  padding: EdgeInsets.fromLTRB(20, hasTitle ? 4 : 0, 20, 8),
                  child: body,
                ),
                if (actions.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                    child: Row(
                      children: [
                        for (var i = 0; i < actions.length; i++) ...[
                          if (i > 0) const SizedBox(width: 10),
                          Expanded(child: actions[i]),
                        ],
                      ],
                    ),
                  ),
                if (actions.isEmpty) const SizedBox(height: 8),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
