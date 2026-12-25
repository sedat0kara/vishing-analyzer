import 'package:local_auth/local_auth.dart';

class BiometricService {
  static final LocalAuthentication _auth = LocalAuthentication();

  /// Attempts to authenticate the user using biometrics (Face / Fingerprint)
  static Future<bool> authenticate() async {
    try {
      final bool canAuthenticateWithBiometrics = await _auth.canCheckBiometrics;
      final bool canAuthenticate = canAuthenticateWithBiometrics || await _auth.isDeviceSupported();

      if (!canAuthenticate) return false;

      return await _auth.authenticate(
        localizedReason: 'Cihaz sahibini doğrulamak için biyometrik verinizi kullanın',
        biometricOnly: true,
      );
    } catch (e) {
      return false;
    }
  }

  /// Checks if the device has biometric hardware AND enrolled fingerprints/faces
  static Future<bool> hasBiometrics() async {
    try {
      final bool canCheck = await _auth.canCheckBiometrics;
      if (!canCheck) return false;

      final List<BiometricType> availableBiometrics = await _auth.getAvailableBiometrics();
      return availableBiometrics.isNotEmpty;
    } catch (e) {
      return false;
    }
  }
}
