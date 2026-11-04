import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:ispend/core/di/injection.dart';
import 'package:ispend/core/theme/app_theme.dart';
import 'package:ispend/core/widgets/plain_top_bar.dart';
import 'package:ispend/features/accounts/presentation/bloc/account_bloc.dart';
import 'package:ispend/features/categories/presentation/cubit/category_cubit.dart';
import 'package:ispend/features/categories/presentation/widgets/categories_management_sheet.dart';
import 'package:ispend/features/settings/domain/services/biometric_auth_service.dart';
import 'package:ispend/features/settings/domain/services/clear_financial_data_service.dart';
import 'package:ispend/features/settings/domain/services/data_export_service.dart';
import 'package:ispend/features/settings/domain/services/local_backup_service.dart';
import 'package:ispend/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:ispend/features/settings/presentation/cubit/settings_state.dart';
import 'package:ispend/features/settings/presentation/widgets/edit_profile_sheet.dart';
import 'package:ispend/features/settings/presentation/widgets/primary_currency_sheet.dart';
import 'package:ispend/features/settings/presentation/widgets/settings_danger_zone.dart';
import 'package:ispend/features/settings/presentation/widgets/settings_data_sync_section.dart';
import 'package:ispend/features/settings/presentation/widgets/settings_preferences_section.dart';
import 'package:ispend/features/settings/presentation/widgets/settings_profile_card.dart';
import 'package:ispend/features/settings/presentation/widgets/settings_section_label.dart';
import 'package:ispend/features/settings/presentation/widgets/settings_security_section.dart';
import 'package:ispend/features/transactions/presentation/bloc/transaction_bloc.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:share_plus/share_plus.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({
    this.backupService,
    this.exportService,
    this.clearDataService,
    this.biometricAuthService,
    this.shareFiles,
    super.key,
  });

  final LocalBackupService? backupService;
  final DataExportService? exportService;
  final ClearFinancialDataService? clearDataService;
  final BiometricAuthService? biometricAuthService;
  final Future<void> Function(List<XFile> files)? shareFiles;

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  String _versionLabel = 'Version …';

  LocalBackupService get _backup =>
      widget.backupService ?? getIt<LocalBackupService>();
  DataExportService get _export =>
      widget.exportService ?? getIt<DataExportService>();
  ClearFinancialDataService get _clearData =>
      widget.clearDataService ?? getIt<ClearFinancialDataService>();
  BiometricAuthService get _biometric =>
      widget.biometricAuthService ?? getIt<BiometricAuthService>();

  @override
  void initState() {
    super.initState();
    _loadVersion();
  }

  Future<void> _loadVersion() async {
    try {
      final info = await PackageInfo.fromPlatform();
      if (!mounted) return;
      setState(() {
        _versionLabel = 'Version ${info.version} (Stable Build)';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _versionLabel = 'Version 1.0.0 (Stable Build)');
    }
  }

  Future<void> _share(List<XFile> files) async {
    if (widget.shareFiles != null) {
      await widget.shareFiles!(files);
      return;
    }
    try {
      final box = context.findRenderObject() as RenderBox?;
      final origin = box != null
          ? box.localToGlobal(Offset.zero) & box.size
          : null;
      await SharePlus.instance.share(
        ShareParams(files: files, sharePositionOrigin: origin),
      );
    } catch (error) {
      if (mounted) {
        _snack('Share failed: $error');
      }
    }
  }

  void _snack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _syncNow() async {
    final settingsCubit = context.read<SettingsCubit>();
    final result = await _backup.createBackup();
    if (!mounted) return;
    await result.fold(
      onSuccess: (file) async {
        await settingsCubit.markBackupCompleted(DateTime.now().toUtc());
        await _share([XFile(file.path)]);
        if (mounted) _snack('Backup created');
      },
      onFailure: (f) async {
        if (mounted) _snack(f.message);
      },
    );
  }

  Future<void> _localRestore() async {
    final picked = await FilePicker.platform.pickFiles(
      type: FileType.any,
      allowMultiple: false,
    );
    final path = picked?.files.single.path;
    if (path == null) return;
    final result = await _backup.restoreBackup(File(path));
    result.fold(
      onSuccess: (_) => _snack('Restore complete'),
      onFailure: (f) => _snack(f.message),
    );
  }

  Future<void> _exportCsv() async {
    final accounts = context.read<AccountBloc>().state.accounts;
    final categories = context.read<CategoryCubit>().state.categories;
    final txs = context.read<TransactionBloc>().state.allTransactions;
    final result = await _export.exportCsvFile(
      transactions: txs,
      accounts: accounts,
      categories: categories,
    );
    await result.fold(
      onSuccess: (file) async {
        await _share([XFile(file.path)]);
        if (mounted) _snack('CSV ready to share');
      },
      onFailure: (f) async {
        if (mounted) _snack(f.message);
      },
    );
  }

  Future<void> _exportPdf() async {
    final accounts = context.read<AccountBloc>().state.accounts;
    final categories = context.read<CategoryCubit>().state.categories;
    final txs = context.read<TransactionBloc>().state.allTransactions;
    final result = await _export.exportPdfFile(
      transactions: txs,
      accounts: accounts,
      categories: categories,
    );
    await result.fold(
      onSuccess: (file) async {
        await _share([XFile(file.path)]);
        if (mounted) _snack('PDF ready to share');
      },
      onFailure: (f) async {
        if (mounted) _snack(f.message);
      },
    );
  }

  Future<void> _onBiometricChanged(bool enabled) async {
    if (enabled) {
      final ok = await _biometric.authenticate(
        reason: 'Enable biometric lock for iSpend',
      );
      if (!ok) {
        _snack('Biometric authentication failed');
        return;
      }
    }
    await context.read<SettingsCubit>().setBiometricLock(enabled);
  }

  Future<void> _deleteAll() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete All Financial Data?'),
        content: const Text(
          'This permanently removes accounts, transactions, budgets, and resets settings. Default categories will be restored.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            key: const Key('confirm_delete_all_data_button'),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFBA1A1A),
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final result = await _clearData.clearAllFinancialData();
    result.fold(
      onSuccess: (_) {
        context.read<SettingsCubit>().initialize();
        context.read<CategoryCubit>().initialize();
        _snack('All financial data deleted');
      },
      onFailure: (f) => _snack(f.message),
    );
  }

  @override
  Widget build(BuildContext context) {
    final financeColors = Theme.of(context).extension<FinanceColors>()!;
    final categoryCount = context
        .watch<CategoryCubit>()
        .state
        .categories
        .length;

    return Scaffold(
      backgroundColor: financeColors.surface,
      appBar: const PlainTopBar(
        title: 'Settings',
        showBackButton: true,
        showTrendButton: false,
      ),
      body: BlocBuilder<SettingsCubit, SettingsState>(
        builder: (context, state) {
          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.sm,
              AppSpacing.md,
              40,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SettingsSectionLabel('Account'),
                SettingsProfileCard(
                  profile: state.profile,
                  onTap: () =>
                      showEditProfileSheet(context, profile: state.profile),
                ),
                const SizedBox(height: AppSpacing.lg),
                SettingsDataSyncSection(
                  settings: state.settings,
                  onSyncNow: _syncNow,
                  onLocalRestore: _localRestore,
                  onExportCsv: _exportCsv,
                  onExportPdf: _exportPdf,
                ),
                const SizedBox(height: AppSpacing.lg),
                SettingsSecuritySection(
                  biometricEnabled: state.settings.biometricLockEnabled,
                  onBiometricChanged: _onBiometricChanged,
                ),
                const SizedBox(height: AppSpacing.lg),
                SettingsPreferencesSection(
                  primaryCurrencyCode: state.settings.primaryCurrencyCode,
                  activeCategoriesCount: categoryCount,
                  onPrimaryCurrencyTap: () => showPrimaryCurrencySheet(
                    context,
                    selectedCode: state.settings.primaryCurrencyCode,
                  ),
                  onManageCategoriesTap: () =>
                      showCategoriesManagementSheet(context),
                ),
                const SizedBox(height: AppSpacing.lg),
                SettingsDangerZone(onDeleteAll: _deleteAll),
                const SizedBox(height: AppSpacing.lg),
                Center(
                  child: Text(
                    _versionLabel,
                    key: const Key('settings_version_label'),
                    style: TextStyle(
                      fontSize: 12,
                      color: financeColors.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
