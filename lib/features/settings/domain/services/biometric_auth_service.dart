import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';
import 'package:local_auth/local_auth.dart';

abstract interface class BiometricAuthService {
  Future<bool> isDeviceSupported();

  Future<bool> authenticate({String reason = 'Unlock iSpend'});
}

@LazySingleton(as: BiometricAuthService)
class LocalBiometricAuthService implements BiometricAuthService {
  LocalBiometricAuthService() : _localAuth = LocalAuthentication();

  final LocalAuthentication _localAuth;

  @override
  Future<bool> isDeviceSupported() async {
    try {
      return await _localAuth.isDeviceSupported();
    } catch (error, stack) {
      debugPrint('Biometric support check failed: $error\n$stack');
      return false;
    }
  }

  @override
  Future<bool> authenticate({String reason = 'Unlock iSpend'}) async {
    try {
      final supported = await isDeviceSupported();
      if (!supported) return false;
      return await _localAuth.authenticate(
        localizedReason: reason,
        options: const AuthenticationOptions(
          biometricOnly: false,
          stickyAuth: true,
        ),
      );
    } catch (error, stack) {
      debugPrint('Biometric authenticate failed: $error\n$stack');
      return false;
    }
  }
}
