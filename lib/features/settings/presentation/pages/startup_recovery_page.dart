import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:ispend/core/theme/app_theme.dart';
import 'package:ispend/core/widgets/form_bottom_sheet.dart';

/// Shown when Hive / DI bootstrap fails so the user is never stuck on a blank crash.
class StartupRecoveryPage extends StatefulWidget {
  const StartupRecoveryPage({
    required this.errorMessage,
    required this.onRetry,
    required this.onWipeLocalData,
    required this.onRestoreBackup,
    super.key,
  });

  final String errorMessage;
  final Future<void> Function() onRetry;
  final Future<void> Function() onWipeLocalData;
  final Future<String?> Function(File file, String passphrase) onRestoreBackup;

  @override
  State<StartupRecoveryPage> createState() => _StartupRecoveryPageState();
}

class _StartupRecoveryPageState extends State<StartupRecoveryPage> {
  bool _busy = false;
  String? _status;

  Future<void> _run(Future<void> Function() action, {String? working}) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _status = working;
    });
    try {
      await action();
    } catch (e) {
      if (mounted) {
        setState(() => _status = e.toString());
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _confirmWipe() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Wipe local data?'),
        content: const Text(
          'This permanently deletes accounts, transactions, budgets, and settings '
          'on this device. You can restore from a backup afterward if you have one.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            key: const Key('startup_wipe_confirm_button'),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Wipe'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    await _run(widget.onWipeLocalData, working: 'Wiping local data…');
  }

  Future<void> _restoreFlow() async {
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
          'Continue only if you intend to overwrite local data.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            key: const Key('startup_restore_confirm_button'),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Continue'),
          ),
        ],
      ),
    );
    if (replaceOk != true || !mounted) return;

    final passphrase = await showFormBottomSheet<String>(
      context: context,
      builder: (ctx) => const _RecoveryPassphraseSheet(),
    );
    if (passphrase == null || !mounted) return;

    setState(() {
      _busy = true;
      _status = 'Restoring backup…';
    });
    try {
      final error = await widget.onRestoreBackup(File(path), passphrase);
      if (!mounted) return;
      if (error != null) {
        setState(() {
          _busy = false;
          _status = error;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _status = e.toString();
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final financeColors = Theme.of(context).extension<FinanceColors>()!;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(),
              Icon(
                Icons.cloud_off_outlined,
                size: 48,
                color: financeColors.onSurface,
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                'Could not open your data',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: financeColors.onSurface,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'ACORO could not load the local database. Retry, restore a backup, '
                'or wipe local data to start fresh.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  height: 1.4,
                  color: financeColors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Container(
                padding: const EdgeInsets.all(AppSpacing.sm),
                decoration: BoxDecoration(
                  color: financeColors.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                ),
                child: Text(
                  widget.errorMessage,
                  style: TextStyle(
                    fontSize: 12,
                    color: financeColors.onSurfaceVariant,
                  ),
                ),
              ),
              if (_status != null) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(
                  _status!,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    color: financeColors.expense,
                  ),
                ),
              ],
              const Spacer(),
              if (_busy)
                const Center(child: CircularProgressIndicator())
              else ...[
                FilledButton(
                  key: const Key('startup_retry_button'),
                  onPressed: () => _run(
                    widget.onRetry,
                    working: 'Retrying…',
                  ),
                  child: const Text('Retry'),
                ),
                const SizedBox(height: AppSpacing.sm),
                OutlinedButton(
                  key: const Key('startup_restore_button'),
                  onPressed: _restoreFlow,
                  child: const Text('Restore backup'),
                ),
                const SizedBox(height: AppSpacing.sm),
                TextButton(
                  key: const Key('startup_wipe_button'),
                  onPressed: _confirmWipe,
                  child: Text(
                    'Wipe local data',
                    style: TextStyle(color: financeColors.expense),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _RecoveryPassphraseSheet extends StatefulWidget {
  const _RecoveryPassphraseSheet();

  @override
  State<_RecoveryPassphraseSheet> createState() =>
      _RecoveryPassphraseSheetState();
}

class _RecoveryPassphraseSheetState extends State<_RecoveryPassphraseSheet> {
  final _controller = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final financeColors = Theme.of(context).extension<FinanceColors>()!;

    return FormBottomSheetScaffold(
      title: 'Enter Passphrase',
      body: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Enter the passphrase used when this backup was created. '
              'We cannot recover a lost passphrase.',
            ),
            const SizedBox(height: 12),
            TextFormField(
              key: const Key('startup_restore_passphrase_field'),
              controller: _controller,
              obscureText: true,
              autofocus: true,
              decoration: const InputDecoration(labelText: 'Passphrase'),
              validator: (value) {
                if ((value ?? '').isEmpty) return 'Required';
                return null;
              },
            ),
          ],
        ),
      ),
      actions: [
        OutlinedButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: financeColors.brandCoral,
            foregroundColor: Colors.white,
          ),
          onPressed: () {
            if (!(_formKey.currentState?.validate() ?? false)) return;
            Navigator.of(context).pop(_controller.text);
          },
          child: const Text('Restore'),
        ),
      ],
    );
  }
}
