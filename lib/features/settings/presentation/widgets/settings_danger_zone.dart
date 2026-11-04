import 'package:flutter/material.dart';
import 'package:ispend/core/theme/app_theme.dart';
import 'package:ispend/core/widgets/surface_card.dart';

class SettingsDangerZone extends StatelessWidget {
  const SettingsDangerZone({
    required this.onDeleteAll,
    super.key,
  });

  final VoidCallback onDeleteAll;

  @override
  Widget build(BuildContext context) {
    final financeColors = Theme.of(context).extension<FinanceColors>()!;

    return SurfaceCard(
      padding: EdgeInsets.zero,
      child: Container(
        decoration: BoxDecoration(
          color: financeColors.expenseContainer.withValues(alpha: 0.55),
          borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
          border: Border.all(
            color: financeColors.expense.withValues(alpha: 0.35),
          ),
        ),
        child: Material(
          color: Colors.transparent,
          child: ListTile(
            key: const Key('delete_all_data_button'),
            onTap: onDeleteAll,
            leading: Icon(Icons.delete_outline, color: financeColors.expense),
            title: Text(
              'Delete All Financial Data',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                color: financeColors.expense,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
