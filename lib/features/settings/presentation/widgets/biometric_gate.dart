import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:ispend/core/theme/app_theme.dart';
import 'package:ispend/features/settings/domain/services/biometric_auth_service.dart';
import 'package:ispend/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:ispend/features/settings/presentation/cubit/settings_state.dart';

/// Full-screen lock shown when biometric lock is enabled.
///
/// Re-locks when the app is backgrounded (`paused` / `hidden`) so returning
/// from the switcher requires Unlock again. Skips re-lock while an auth
/// prompt is in flight (system UI can briefly change lifecycle).
///
/// If the device later loses biometric / credential support while lock is on,
/// offers a one-time escape to disable lock so the user is never bricked.
class BiometricGate extends StatefulWidget {
  const BiometricGate({
    required this.child,
    required this.authService,
    this.skipInTests = false,
    super.key,
  });

  final Widget child;
  final BiometricAuthService authService;
  final bool skipInTests;

  @override
  State<BiometricGate> createState() => _BiometricGateState();
}

class _BiometricGateState extends State<BiometricGate>
    with WidgetsBindingObserver {
  bool _unlocked = false;
  bool _busy = false;
  bool _deviceSupported = true;

  bool get _lockEnabled =>
      context.read<SettingsCubit>().state.settings.biometricLockEnabled;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (widget.skipInTests) {
      _unlocked = true;
      return;
    }
    final enabled = _lockEnabled;
    _unlocked = !enabled;
    if (enabled) {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        await _refreshSupport();
        if (!mounted) return;
        await _tryUnlock(auto: true);
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _refreshSupport() async {
    final supported = await widget.authService.isDeviceSupported();
    if (!mounted) return;
    setState(() => _deviceSupported = supported);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (widget.skipInTests || !mounted) return;
    if (!_lockEnabled) return;

    switch (state) {
      case AppLifecycleState.paused:
      case AppLifecycleState.hidden:
        // Don't re-lock while the system auth sheet is up.
        if (_busy) return;
        if (_unlocked) {
          setState(() => _unlocked = false);
        }
      case AppLifecycleState.resumed:
        // Stay on lock screen until the user unlocks (or auto prompt).
        if (!_unlocked && !_busy) {
          _refreshSupport().then((_) {
            if (mounted && !_unlocked && !_busy) {
              _tryUnlock(auto: true);
            }
          });
        }
      case AppLifecycleState.inactive:
      case AppLifecycleState.detached:
        break;
    }
  }

  Future<void> _tryUnlock({bool auto = false}) async {
    if (widget.skipInTests) {
      setState(() => _unlocked = true);
      return;
    }
    if (!_lockEnabled) {
      setState(() => _unlocked = true);
      return;
    }
    if (_busy) return;
    setState(() => _busy = true);
    await _refreshSupport();
    final ok = await widget.authService.authenticate();
    if (!mounted) return;
    setState(() {
      _busy = false;
      _unlocked = ok;
    });
  }

  Future<void> _disableLockEscape() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Turn off app lock?'),
        content: const Text(
          'This device no longer supports biometric or screen-lock authentication. '
          'You can turn off ACORO lock so you are not locked out. '
          'Re-enable lock later from Settings when device security is available.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            key: const Key('biometric_disable_lock_confirm'),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Turn off lock'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    // Prefer device credential when still possible; otherwise force-disable.
    final authenticated = await widget.authService.authenticate(
      reason: 'Confirm to turn off ACORO lock',
    );
    if (!mounted) return;
    if (authenticated || !_deviceSupported) {
      await context.read<SettingsCubit>().setBiometricLock(false);
      if (!mounted) return;
      setState(() => _unlocked = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<SettingsCubit, SettingsState>(
      listenWhen: (prev, next) =>
          prev.settings.biometricLockEnabled !=
          next.settings.biometricLockEnabled,
      listener: (context, state) {
        if (!state.settings.biometricLockEnabled) {
          setState(() => _unlocked = true);
        } else {
          setState(() => _unlocked = false);
          _tryUnlock(auto: true);
        }
      },
      child: _unlocked
          ? widget.child
          : _LockScreen(
              onUnlock: _tryUnlock,
              showDisableEscape: !_deviceSupported,
              onDisableLock: _disableLockEscape,
            ),
    );
  }
}

class _LockScreen extends StatelessWidget {
  const _LockScreen({
    required this.onUnlock,
    required this.showDisableEscape,
    required this.onDisableLock,
  });

  final VoidCallback onUnlock;
  final bool showDisableEscape;
  final VoidCallback onDisableLock;

  @override
  Widget build(BuildContext context) {
    final financeColors = Theme.of(context).extension<FinanceColors>()!;
    return Material(
      color: financeColors.surface,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.lock_outline, size: 48, color: financeColors.onSurface),
              const SizedBox(height: 16),
              Text(
                'ACORO is locked',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: financeColors.onSurface,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                showDisableEscape
                    ? 'Device lock is unavailable on this device'
                    : 'Authenticate to continue',
                textAlign: TextAlign.center,
                style: TextStyle(color: financeColors.onSurfaceVariant),
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                key: const Key('biometric_unlock_button'),
                onPressed: onUnlock,
                icon: const Icon(Icons.fingerprint),
                label: const Text('Unlock'),
              ),
              if (showDisableEscape) ...[
                const SizedBox(height: 12),
                TextButton(
                  key: const Key('biometric_disable_lock_button'),
                  onPressed: onDisableLock,
                  child: const Text('Turn off lock'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
