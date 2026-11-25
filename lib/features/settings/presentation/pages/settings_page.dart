import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:ispend/core/di/injection.dart';
import 'package:ispend/core/theme/app_theme.dart';
import 'package:ispend/core/widgets/form_bottom_sheet.dart';
import 'package:ispend/core/widgets/plain_top_bar.dart';
import 'package:ispend/features/accounts/presentation/bloc/account_bloc.dart';
import 'package:ispend/features/accounts/presentation/bloc/account_event.dart';
import 'package:ispend/features/categories/presentation/cubit/category_cubit.dart';
import 'package:ispend/features/categories/presentation/widgets/categories_management_sheet.dart';
import 'package:ispend/features/settings/domain/services/biometric_auth_service.dart';
import 'package:ispend/features/settings/domain/services/clear_financial_data_service.dart';
import 'package:ispend/features/settings/domain/services/csv_transaction_import.dart';
import 'package:ispend/features/settings/domain/services/data_export_service.dart';
import 'package:ispend/features/settings/domain/services/local_backup_service.dart';
import 'package:ispend/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:ispend/features/settings/presentation/cubit/settings_state.dart';
import 'package:ispend/features/settings/presentation/widgets/primary_currency_sheet.dart';
import 'package:ispend/features/settings/presentation/widgets/settings_danger_zone.dart';
import 'package:ispend/features/settings/presentation/widgets/settings_data_sync_section.dart';
import 'package:ispend/features/settings/presentation/widgets/settings_preferences_section.dart';
import 'package:ispend/features/settings/presentation/widgets/settings_security_section.dart';
import 'package:ispend/features/transactions/presentation/bloc/transaction_bloc.dart';
import 'package:ispend/features/transactions/presentation/bloc/transaction_event.dart';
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
        _versionLabel = 'Version ${info.version}';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _versionLabel = 'Version 1.0.0');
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

  Future<String?> _promptBackupPassphrase({required bool confirm}) {
    return showFormBottomSheet<String>(
      context: context,
      builder: (ctx) => _BackupPassphraseSheet(confirm: confirm),
    );
  }

  Future<void> _backupNow() async {
    final passphrase = await _promptBackupPassphrase(confirm: true);
    if (passphrase == null || !mounted) return;

    final settingsCubit = context.read<SettingsCubit>();
    final result = await _backup.createBackup(passphrase: passphrase);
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
    if (path == null || !mounted) return;

    final replaceOk = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Restore backup?'),
        content: const Text(
          'This replaces all current data on this device with the backup. '
          'Accounts, transactions, budgets, and settings will be overwritten.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            key: const Key('settings_restore_confirm_button'),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Replace all data'),
          ),
        ],
      ),
    );
    if (replaceOk != true || !mounted) return;

    final passphrase = await _promptBackupPassphrase(confirm: false);
    if (passphrase == null || !mounted) return;

    final result = await _backup.restoreBackup(
      File(path),
      passphrase: passphrase,
    );
    if (!mounted) return;
    result.fold(
      onSuccess: (_) {
        context.read<SettingsCubit>().initialize();
        context.read<AccountBloc>().add(const AccountEvent.started());
        context.read<CategoryCubit>().initialize();
        context.read<TransactionBloc>().add(const TransactionEvent.started());
        _snack('Restore complete');
      },
      onFailure: (f) => _snack(f.message),
    );
  }

  Future<void> _exportCsv() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Export unencrypted CSV?'),
        content: const Text(
          'CSV exports are plain text — anyone with the file can read your '
          'transaction details. Prefer encrypted Backup for private copies.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            key: const Key('confirm_export_csv_button'),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Export CSV'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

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

  Future<void> _importCsv() async {
    final pick = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['csv'],
      withData: true,
    );
    if (pick == null || pick.files.isEmpty || !mounted) return;
    final file = pick.files.first;
    final bytes = file.bytes;
    final raw = bytes != null
        ? String.fromCharCodes(bytes)
        : (file.path == null ? null : await File(file.path!).readAsString());
    if (raw == null || !mounted) {
      _snack('Could not read CSV file');
      return;
    }

    final accounts = context.read<AccountBloc>().state.accounts;
    final categories = context.read<CategoryCubit>().state.categories;
    final plan = CsvTransactionImport.parse(
      csv: raw,
      accounts: accounts,
      categories: categories,
    );
    if (plan.okCount == 0) {
      _snack(
        plan.errorCount == 0
            ? 'CSV was empty'
            : 'Import failed — ${plan.errorCount} row error(s)',
      );
      return;
    }

    final proceed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Import CSV?'),
        content: Text(
          'Ready to import ${plan.okCount} transaction(s)'
          '${plan.errorCount > 0 ? ' (${plan.errorCount} row(s) skipped)' : ''}. '
          'Account and category names must already exist.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            key: const Key('confirm_import_csv_button'),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Import'),
          ),
        ],
      ),
    );
    if (proceed != true || !mounted) return;

    final txBloc = context.read<TransactionBloc>();
    for (final tx in plan.transactions) {
      txBloc.add(
        TransactionEvent.created(
          title: tx.title,
          type: tx.type,
          amount: tx.amount,
          accountId: tx.accountId,
          categoryId: tx.categoryId,
          note: tx.note,
          tags: tx.tags,
          occurredAt: tx.occurredAt,
        ),
      );
    }
    _snack('Imported ${plan.okCount} transaction(s)');
  }

  Future<void> _exportPdf() async {
    final accounts = context.read<AccountBloc>().state.accounts;
    final categories = context.read<CategoryCubit>().state.categories;
    final txs = context.read<TransactionBloc>().state.allTransactions;
    final currencyCode =
        context.read<SettingsCubit>().state.settings.primaryCurrencyCode;
    final result = await _export.exportPdfFile(
      transactions: txs,
      accounts: accounts,
      categories: categories,
      primaryCurrencyCode: currencyCode,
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
        reason: 'Enable biometric lock for ACORO',
      );
      if (!ok) {
        _snack('Biometric authentication failed');
        return;
      }
    }
    if (!mounted) return;
    await context.read<SettingsCubit>().setBiometricLock(enabled);
  }

  Future<void> _deleteAll() async {
    final confirmed = await showFormBottomSheet<bool>(
      context: context,
      builder: (ctx) => const _DeleteAllConfirmSheet(),
    );
    if (confirmed != true) return;
    final result = await _clearData.clearAllFinancialData();
    if (!mounted) return;
    result.fold(
      onSuccess: (_) {
        context.read<SettingsCubit>().initialize();
        context.read<CategoryCubit>().initialize();
        context.read<AccountBloc>().add(const AccountEvent.started());
        context.read<TransactionBloc>().add(const TransactionEvent.started());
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
                SettingsDataSyncSection(
                  settings: state.settings,
                  onBackupNow: _backupNow,
                  onLocalRestore: _localRestore,
                  onExportCsv: _exportCsv,
                  onExportPdf: _exportPdf,
                  onImportCsv: _importCsv,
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
                  darkModeEnabled: state.settings.darkModeEnabled,
                  onPrimaryCurrencyTap: () => showPrimaryCurrencySheet(
                    context,
                    selectedCode: state.settings.primaryCurrencyCode,
                  ),
                  onManageCategoriesTap: () =>
                      showCategoriesManagementSheet(context),
                  onDarkModeChanged: (enabled) {
                    context.read<SettingsCubit>().setDarkModeEnabled(enabled);
                  },
                ),
                const SizedBox(height: AppSpacing.lg),
                SettingsDangerZone(onDeleteAll: _deleteAll),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  'ACORO is a personal tracker, not financial advice.',
                  key: const Key('settings_not_financial_advice'),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.35,
                    color: financeColors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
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

class _DeleteAllConfirmSheet extends StatefulWidget {
  const _DeleteAllConfirmSheet();

  @override
  State<_DeleteAllConfirmSheet> createState() => _DeleteAllConfirmSheetState();
}

class _DeleteAllConfirmSheetState extends State<_DeleteAllConfirmSheet> {
  final _controller = TextEditingController();
  bool _matches = false;

  @override
  void initState() {
    super.initState();
    _controller.addListener(() {
      final next = _controller.text.trim() == 'DELETE';
      if (next != _matches) setState(() => _matches = next);
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FormBottomSheetScaffold(
      title: 'Delete All Financial Data?',
      body: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'This permanently removes accounts, transactions, budgets, '
            'local backup files, and resets settings. Default categories '
            'will be restored.\n\nType DELETE to confirm.',
          ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('delete_all_confirm_field'),
            controller: _controller,
            autofocus: true,
            decoration: const InputDecoration(
              labelText: 'Type DELETE',
            ),
            textCapitalization: TextCapitalization.characters,
          ),
        ],
      ),
      actions: [
        OutlinedButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: const Key('confirm_delete_all_data_button'),
          style: FilledButton.styleFrom(
            backgroundColor: const Color(0xFFBA1A1A),
            foregroundColor: Colors.white,
          ),
          onPressed: _matches ? () => Navigator.of(context).pop(true) : null,
          child: const Text('Delete'),
        ),
      ],
    );
  }
}

class _BackupPassphraseSheet extends StatefulWidget {
  const _BackupPassphraseSheet({required this.confirm});

  final bool confirm;

  @override
  State<_BackupPassphraseSheet> createState() => _BackupPassphraseSheetState();
}

class _BackupPassphraseSheetState extends State<_BackupPassphraseSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _passphraseController;
  late final TextEditingController _confirmController;

  @override
  void initState() {
    super.initState();
    _passphraseController = TextEditingController();
    _confirmController = TextEditingController();
  }

  @override
  void dispose() {
    _passphraseController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final financeColors = Theme.of(context).extension<FinanceColors>()!;

    return FormBottomSheetScaffold(
      title: widget.confirm ? 'Protect Backup' : 'Enter Passphrase',
      body: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.confirm
                  ? 'Choose a passphrase (8+ characters). Store it somewhere safe — '
                      'we cannot recover a lost passphrase.'
                  : 'Enter the passphrase used when this backup was created. '
                      'We cannot recover a lost passphrase.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 12),
            TextFormField(
              key: const Key('backup_passphrase_field'),
              controller: _passphraseController,
              obscureText: true,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'Passphrase',
              ),
              validator: (value) {
                final text = value?.trim() ?? '';
                if (text.length < 8) {
                  return 'At least 8 characters';
                }
                return null;
              },
            ),
            if (widget.confirm) ...[
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('backup_passphrase_confirm_field'),
                controller: _confirmController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Confirm passphrase',
                ),
                validator: (value) {
                  if ((value ?? '') != _passphraseController.text) {
                    return 'Passphrases do not match';
                  }
                  return null;
                },
              ),
            ],
          ],
        ),
      ),
      actions: [
        OutlinedButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: const Key('backup_passphrase_confirm_button'),
          style: FilledButton.styleFrom(
            backgroundColor: financeColors.brandCoral,
            foregroundColor: Colors.white,
          ),
          onPressed: () {
            if (!(_formKey.currentState?.validate() ?? false)) return;
            Navigator.of(context).pop(_passphraseController.text);
          },
          child: Text(widget.confirm ? 'Create Backup' : 'Restore'),
        ),
      ],
    );
  }
}
