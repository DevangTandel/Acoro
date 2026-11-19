import 'package:flutter/material.dart';
import 'package:ispend/core/domain/currency_option.dart';
import 'package:ispend/core/theme/app_theme.dart';
import 'package:ispend/core/widgets/surface_card.dart';
import 'package:ispend/features/settings/presentation/widgets/settings_section_label.dart';

class SettingsPreferencesSection extends StatelessWidget {
  const SettingsPreferencesSection({
    required this.primaryCurrencyCode,
    required this.activeCategoriesCount,
    required this.darkModeEnabled,
    required this.onPrimaryCurrencyTap,
    required this.onManageCategoriesTap,
    required this.onDarkModeChanged,
    super.key,
  });

  final String primaryCurrencyCode;
  final int activeCategoriesCount;
  final bool darkModeEnabled;
  final VoidCallback onPrimaryCurrencyTap;
  final VoidCallback onManageCategoriesTap;
  final ValueChanged<bool> onDarkModeChanged;

  @override
  Widget build(BuildContext context) {
    final financeColors = Theme.of(context).extension<FinanceColors>()!;
    final currencyLabel =
        CurrencyOption.byCode(primaryCurrencyCode)?.displayLabel ??
            primaryCurrencyCode;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SettingsSectionLabel('Preferences'),
        SurfaceCard(
          padding: EdgeInsets.zero,
          child: Material(
            color: Colors.transparent,
            child: Column(
              children: [
                ListTile(
                  key: const Key('settings_primary_currency_row'),
                  leading: Icon(
                    Icons.attach_money_rounded,
                    color: financeColors.brandPurple,
                  ),
                  title: Text(
                    'Primary Currency',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: financeColors.onSurface,
                    ),
                  ),
                  subtitle: Text(
                    'Currently set to $currencyLabel',
                    key: const Key('settings_primary_currency_subtitle'),
                  ),
                  trailing: Icon(
                    Icons.chevron_right_rounded,
                    color: financeColors.onSurfaceVariant,
                  ),
                  onTap: onPrimaryCurrencyTap,
                ),
                Divider(height: 1, color: financeColors.outlineVariant),
                SwitchListTile(
                  key: const Key('settings_dark_mode_switch'),
                  secondary: Icon(
                    Icons.dark_mode_outlined,
                    color: financeColors.brandPurple,
                  ),
                  title: Text(
                    'Dark mode',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: financeColors.onSurface,
                    ),
                  ),
                  subtitle: const Text('Use the dark ACORO theme'),
                  value: darkModeEnabled,
                  onChanged: onDarkModeChanged,
                ),
                Divider(height: 1, color: financeColors.outlineVariant),
                ListTile(
                  key: const Key('settings_manage_categories_row'),
                  leading: Icon(
                    Icons.category_outlined,
                    color: financeColors.brandPurple,
                  ),
                  title: Text(
                    'Manage Categories',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: financeColors.onSurface,
                    ),
                  ),
                  subtitle: Text('$activeCategoriesCount Active Categories'),
                  trailing: Icon(
                    Icons.chevron_right_rounded,
                    color: financeColors.onSurfaceVariant,
                  ),
                  onTap: onManageCategoriesTap,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
