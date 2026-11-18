import 'package:flutter/material.dart';
import 'package:ispend/core/theme/app_theme.dart';
import 'package:ispend/core/widgets/surface_card.dart';
import 'package:ispend/features/settings/presentation/widgets/settings_section_label.dart';

class SettingsSecuritySection extends StatelessWidget {
  const SettingsSecuritySection({
    required this.biometricEnabled,
    required this.onBiometricChanged,
    super.key,
  });

  final bool biometricEnabled;
  final ValueChanged<bool> onBiometricChanged;

  @override
  Widget build(BuildContext context) {
    final financeColors = Theme.of(context).extension<FinanceColors>()!;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SettingsSectionLabel('Security'),
        SurfaceCard(
          padding: EdgeInsets.zero,
          child: Material(
            color: Colors.transparent,
            child: Column(
              children: [
                SwitchListTile(
                  key: const Key('settings_biometric_switch'),
                  secondary: Icon(
                    Icons.fingerprint,
                    color: financeColors.brandPurple,
                  ),
                  title: Text(
                    'Biometric Lock',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: financeColors.onSurface,
                    ),
                  ),
                  subtitle: const Text('Use Face ID or Touch ID to open'),
                  value: biometricEnabled,
                  activeThumbColor: Colors.white,
                  activeTrackColor: financeColors.brandPurple,
                  onChanged: onBiometricChanged,
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                  child: SurfaceCard(
                    tier: SurfaceCardTier.tonalLow,
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.lock_outline_rounded,
                          size: 18,
                          color: financeColors.onSurfaceVariant,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'App Lock',
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: financeColors.onSurface,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Face ID / fingerprint gates opening the app. Local data is encrypted on this device.',
                                style: TextStyle(
                                  fontSize: 12,
                                  height: 1.35,
                                  color: financeColors.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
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
