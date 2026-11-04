import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:ispend/core/theme/app_theme.dart';
import 'package:ispend/features/settings/domain/services/biometric_auth_service.dart';
import 'package:ispend/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:ispend/features/settings/presentation/cubit/settings_state.dart';

/// Full-screen lock shown when biometric lock is enabled.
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

class _BiometricGateState extends State<BiometricGate> {
  bool _unlocked = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    if (widget.skipInTests) {
      _unlocked = true;
      return;
    }
    final enabled =
        context.read<SettingsCubit>().state.settings.biometricLockEnabled;
    _unlocked = !enabled;
    if (enabled) {
      WidgetsBinding.instance
          .addPostFrameCallback((_) => _tryUnlock(auto: true));
    }
  }

  Future<void> _tryUnlock({bool auto = false}) async {
    if (widget.skipInTests) {
      setState(() => _unlocked = true);
      return;
    }
    final enabled =
        context.read<SettingsCubit>().state.settings.biometricLockEnabled;
    if (!enabled) {
      setState(() => _unlocked = true);
      return;
    }
    if (_busy) return;
    setState(() => _busy = true);
    final ok = await widget.authService.authenticate();
    if (!mounted) return;
    setState(() {
      _busy = false;
      _unlocked = ok;
    });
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
      child: _unlocked ? widget.child : _LockScreen(onUnlock: _tryUnlock),
    );
  }
}

class _LockScreen extends StatelessWidget {
  const _LockScreen({required this.onUnlock});

  final VoidCallback onUnlock;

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
                'iSpend is locked',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: financeColors.onSurface,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Authenticate to continue',
                style: TextStyle(color: financeColors.onSurfaceVariant),
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                key: const Key('biometric_unlock_button'),
                onPressed: onUnlock,
                icon: const Icon(Icons.fingerprint),
                label: const Text('Unlock'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
