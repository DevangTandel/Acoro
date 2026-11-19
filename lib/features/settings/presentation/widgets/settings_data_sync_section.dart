import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:ispend/core/theme/app_theme.dart';
import 'package:ispend/core/widgets/surface_card.dart';
import 'package:ispend/features/settings/domain/entities/app_settings.dart';
import 'package:ispend/features/settings/presentation/widgets/settings_section_label.dart';

class SettingsDataSyncSection extends StatelessWidget {
  const SettingsDataSyncSection({
    required this.settings,
    required this.onBackupNow,
    required this.onLocalRestore,
    required this.onExportCsv,
    required this.onExportPdf,
    super.key,
  });

  final AppSettings settings;
  final VoidCallback onBackupNow;
  final VoidCallback onLocalRestore;
  final VoidCallback onExportCsv;
  final VoidCallback onExportPdf;

  String get _lastBackupLabel {
    final at = settings.lastBackupAt;
    if (at == null) return 'Never backed up';
    final diff = DateTime.now().toUtc().difference(at.toUtc());
    if (diff.inMinutes < 1) return 'Last backup: just now';
    if (diff.inHours < 1) return 'Last backup: ${diff.inMinutes} min ago';
    if (diff.inHours < 48) return 'Last backup: ${diff.inHours} hours ago';
    return 'Last backup: ${DateFormat.yMMMd().format(at.toLocal())}';
  }

  @override
  Widget build(BuildContext context) {
    final financeColors = Theme.of(context).extension<FinanceColors>()!;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SettingsSectionLabel('Data & Backup'),
        SurfaceCard(
          padding: EdgeInsets.zero,
          child: Material(
            color: Colors.transparent,
            child: Column(
              children: [
                ListTile(
                  leading: Icon(
                    Icons.folder_outlined,
                    color: financeColors.brandPurple,
                  ),
                  title: Text(
                    'Local Backup',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: financeColors.onSurface,
                    ),
                  ),
                  subtitle: Text(
                    _lastBackupLabel,
                    key: const Key('settings_last_synced_label'),
                  ),
                  trailing: FilledButton(
                    key: const Key('settings_sync_now_button'),
                    style: FilledButton.styleFrom(
                      backgroundColor: financeColors.brandCoral,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      minimumSize: const Size(0, 36),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(
                          AppSpacing.radiusFull,
                        ),
                      ),
                    ),
                    onPressed: onBackupNow,
                    child: const Text('Backup Now'),
                  ),
                ),
                Divider(height: 1, color: financeColors.outlineVariant),
                ListTile(
                  leading: Icon(
                    Icons.history,
                    color: financeColors.brandPurple,
                  ),
                  title: Text(
                    'Local Restore',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: financeColors.onSurface,
                    ),
                  ),
                  subtitle: const Text(
                    'Replaces all current data — keep your passphrase safe',
                  ),
                  trailing: IconButton(
                    key: const Key('settings_local_restore_button'),
                    onPressed: onLocalRestore,
                    icon: const Icon(Icons.upload_file_outlined),
                  ),
                ),
                Divider(height: 1, color: financeColors.outlineVariant),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Export Data',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: financeColors.onSurface,
                          ),
                        ),
                      ),
                      OutlinedButton.icon(
                        key: const Key('export_csv_button'),
                        onPressed: onExportCsv,
                        icon: const Icon(Icons.description_outlined, size: 16),
                        label: const Text('CSV'),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton.icon(
                        key: const Key('export_pdf_button'),
                        onPressed: onExportPdf,
                        icon: const Icon(Icons.picture_as_pdf_outlined, size: 16),
                        label: const Text('PDF'),
                      ),
                    ],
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
