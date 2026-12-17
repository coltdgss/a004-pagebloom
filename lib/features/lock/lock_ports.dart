// © 2026 G-SS CO.,LTD
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';
import 'package:local_auth_android/local_auth_android.dart';

/// System biometrics (BiometricPrompt). No custom biometrics (SCR-01 W8).
abstract interface class BiometricPort {
  /// True when the device has biometrics enrolled and usable.
  Future<bool> available();

  /// Shows the system prompt; true when the user is verified.
  Future<bool> authenticate({required String reason, required String cancel});
}

class LocalAuthBiometrics implements BiometricPort {
  LocalAuthBiometrics([LocalAuthentication? auth])
    : _auth = auth ?? LocalAuthentication();
  final LocalAuthentication _auth;

  @override
  Future<bool> available() async {
    try {
      return (await _auth.getAvailableBiometrics()).isNotEmpty;
    } on PlatformException {
      return false;
    }
  }

  @override
  Future<bool> authenticate({
    required String reason,
    required String cancel,
  }) async {
    try {
      return await _auth.authenticate(
        localizedReason: reason,
        biometricOnly: true,
        authMessages: [
          AndroidAuthMessages(signInTitle: reason, cancelButton: cancel),
        ],
      );
    } on Object {
      return false; // changed biometrics, system lockout or cancel → PIN
    }
  }
}

/// FLAG_SECURE (P-020): hides the app from the recent-apps preview and blocks
/// screenshots while Lock is on.
abstract interface class SecureScreenPort {
  Future<void> setSecure(bool on);
}

class MethodChannelSecureScreen implements SecureScreenPort {
  const MethodChannelSecureScreen();
  static const channel = MethodChannel('com.gsslabs.pagebloom/secure');

  @override
  Future<void> setSecure(bool on) async {
    try {
      await channel.invokeMethod<void>('setSecure', on);
    } on MissingPluginException {
      // Not on Android (tests, desktop).
    }
  }
}
