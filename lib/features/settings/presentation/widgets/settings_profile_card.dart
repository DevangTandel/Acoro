import 'package:flutter/material.dart';
import 'package:ispend/core/theme/app_theme.dart';
import 'package:ispend/core/widgets/surface_card.dart';
import 'package:ispend/features/settings/domain/entities/user_profile.dart';

class SettingsProfileCard extends StatelessWidget {
  const SettingsProfileCard({
    required this.profile,
    required this.onTap,
    super.key,
  });

  final UserProfile profile;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final financeColors = Theme.of(context).extension<FinanceColors>()!;

    return SurfaceCard(
      key: const Key('settings_profile_card'),
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          CircleAvatar(
            radius: 28,
            backgroundColor: financeColors.surfaceContainerLow,
            child: Icon(
              Icons.person_outline_rounded,
              size: 28,
              color: financeColors.onSurface,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  profile.displayName,
                  key: const Key('settings_profile_name'),
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: financeColors.onSurface,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  profile.email,
                  key: const Key('settings_profile_email'),
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    color: financeColors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          Icon(
            Icons.chevron_right_rounded,
            color: financeColors.onSurfaceVariant,
          ),
        ],
      ),
    );
  }
}
