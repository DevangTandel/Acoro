import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:ispend/core/domain/currency_option.dart';
import 'package:ispend/core/router/app_router.dart';
import 'package:ispend/core/theme/app_theme.dart';
import 'package:ispend/features/accounts/presentation/bloc/account_bloc.dart';
import 'package:ispend/features/settings/domain/services/biometric_auth_service.dart';
import 'package:ispend/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:ispend/features/settings/presentation/cubit/settings_state.dart';
import 'package:ispend/features/settings/presentation/widgets/primary_currency_sheet.dart';

/// One-time checklist after install so money setup has a clear first path.
class FirstRunGate extends StatefulWidget {
  const FirstRunGate({
    required this.child,
    required this.authService,
    this.skipInTests = false,
    super.key,
  });

  final Widget child;
  final BiometricAuthService authService;
  final bool skipInTests;

  @override
  State<FirstRunGate> createState() => _FirstRunGateState();
}

class _FirstRunGateState extends State<FirstRunGate> {
  bool _sheetShown = false;

  @override
  void initState() {
    super.initState();
    if (widget.skipInTests) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _maybeShow(context.read<SettingsCubit>().state);
    });
  }

  void _maybeShow(SettingsState state) {
    if (state.status != SettingsStatus.loaded) return;
    if (state.settings.hasCompletedFirstRun) return;
    if (_sheetShown) return;
    _sheetShown = true;
    _showChecklist(context);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.skipInTests) return widget.child;

    return BlocListener<SettingsCubit, SettingsState>(
      listenWhen: (prev, next) =>
          prev.settings.hasCompletedFirstRun !=
              next.settings.hasCompletedFirstRun ||
          prev.status != next.status,
      listener: (context, state) => _maybeShow(state),
      child: widget.child,
    );
  }

  Future<void> _showChecklist(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      isDismissible: false,
      enableDrag: false,
      builder: (_) => BlocProvider.value(
        value: context.read<SettingsCubit>(),
        child: BlocProvider.value(
          value: context.read<AccountBloc>(),
          child: _FirstRunChecklistSheet(
            authService: widget.authService,
          ),
        ),
      ),
    );
  }
}

class _FirstRunChecklistSheet extends StatefulWidget {
  const _FirstRunChecklistSheet({required this.authService});

  final BiometricAuthService authService;

  @override
  State<_FirstRunChecklistSheet> createState() =>
      _FirstRunChecklistSheetState();
}

class _FirstRunChecklistSheetState extends State<_FirstRunChecklistSheet> {
  bool _currencyTouched = false;
  bool _lockOffered = false;
  bool _backupReminded = false;

  @override
  Widget build(BuildContext context) {
    final financeColors = Theme.of(context).extension<FinanceColors>()!;
    final settings = context.watch<SettingsCubit>().state.settings;
    final accountCount = context.watch<AccountBloc>().state.accounts.length;
    final currencyLabel = CurrencyOption.byCode(
          settings.primaryCurrencyCode,
        )?.displayLabel ??
        settings.primaryCurrencyCode;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        MediaQuery.viewInsetsOf(context).bottom + AppSpacing.lg,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Get started',
            key: const Key('first_run_title'),
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: financeColors.onSurface,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'A quick setup so balances and budgets make sense from day one.',
            style: TextStyle(
              fontSize: 13,
              height: 1.4,
              color: financeColors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          _ChecklistRow(
            done: _currencyTouched,
            title: 'Primary currency',
            subtitle: currencyLabel,
            actionLabel: 'Choose',
            onAction: () async {
              await showPrimaryCurrencySheet(
                context,
                selectedCode: settings.primaryCurrencyCode,
              );
              if (mounted) setState(() => _currencyTouched = true);
            },
          ),
          _ChecklistRow(
            done: accountCount > 0,
            title: 'Create first account',
            subtitle: accountCount > 0
                ? '$accountCount account${accountCount == 1 ? '' : 's'} ready'
                : 'Bank, cash, wallet, or card',
            actionLabel: 'Add',
            onAction: () {
              Navigator.of(context).pop();
              context.go(AppRoutes.accounts);
              // Mark complete so returning users are not blocked; they can
              // finish remaining optional steps from Settings anytime.
              context.read<SettingsCubit>().markFirstRunCompleted();
            },
          ),
          _ChecklistRow(
            done: _lockOffered || settings.biometricLockEnabled,
            title: 'App lock (optional)',
            subtitle: settings.biometricLockEnabled
                ? 'Enabled'
                : 'Use biometrics or device PIN',
            actionLabel: settings.biometricLockEnabled ? 'Done' : 'Enable',
            onAction: settings.biometricLockEnabled
                ? null
                : () async {
                    final messenger = ScaffoldMessenger.of(context);
                    final settingsCubit = context.read<SettingsCubit>();
                    final supported =
                        await widget.authService.isDeviceSupported();
                    if (!supported) {
                      if (mounted) {
                        setState(() => _lockOffered = true);
                        messenger.showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Device lock is unavailable on this device',
                            ),
                          ),
                        );
                      }
                      return;
                    }
                    final ok = await widget.authService.authenticate(
                      reason: 'Enable biometric lock for ACORO',
                    );
                    if (ok && mounted) {
                      await settingsCubit.setBiometricLock(true);
                    }
                    if (mounted) setState(() => _lockOffered = true);
                  },
          ),
          _ChecklistRow(
            done: _backupReminded || settings.lastBackupAt != null,
            title: 'Backup reminder (optional)',
            subtitle: 'Create a passphrase-protected backup in Settings',
            actionLabel: 'Got it',
            onAction: () => setState(() => _backupReminded = true),
          ),
          const SizedBox(height: AppSpacing.md),
          FilledButton(
            key: const Key('first_run_continue_button'),
            onPressed: () async {
              await context.read<SettingsCubit>().markFirstRunCompleted();
              if (context.mounted) Navigator.of(context).pop();
            },
            child: const Text('Continue'),
          ),
        ],
      ),
    );
  }
}

class _ChecklistRow extends StatelessWidget {
  const _ChecklistRow({
    required this.done,
    required this.title,
    required this.subtitle,
    required this.actionLabel,
    required this.onAction,
  });

  final bool done;
  final String title;
  final String subtitle;
  final String actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final financeColors = Theme.of(context).extension<FinanceColors>()!;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: SurfaceLikeRow(
        child: Row(
          children: [
            Icon(
              done ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
              color: done ? financeColors.income : financeColors.onSurfaceVariant,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: financeColors.onSurface,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 12,
                      color: financeColors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            if (onAction != null)
              TextButton(
                onPressed: onAction,
                child: Text(actionLabel),
              ),
          ],
        ),
      ),
    );
  }
}

class SurfaceLikeRow extends StatelessWidget {
  const SurfaceLikeRow({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final financeColors = Theme.of(context).extension<FinanceColors>()!;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: financeColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
      ),
      child: child,
    );
  }
}
