import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';

class SecureAuthService {
  static final _storage = const FlutterSecureStorage();
  static final _auth = LocalAuthentication();

  /// Save login credentials (email + password)
  static Future<void> saveLoginCredentials(
    String identifier,
    String password,
  ) async {
    await _storage.write(key: 'identifier', value: identifier);
    await _storage.write(key: 'password', value: password);
  }

  /// Default on for enrolled devices; preserve an explicit opt-out.
  static Future<void> enableBiometricsByDefault({String? verifiedPin}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!await _auth.isDeviceSupported() ||
          !await _auth.canCheckBiometrics ||
          (await _auth.getAvailableBiometrics()).isEmpty)
        return;
      if (!prefs.containsKey('biometric_login_enabled'))
        await prefs.setBool('biometric_login_enabled', true);
      if (verifiedPin != null &&
          RegExp(r'^\d{4}$').hasMatch(verifiedPin) &&
          (prefs.getBool('biometric_tx_enabled') ?? true)) {
        await saveTransactionPin(verifiedPin);
        await prefs.setBool('biometric_tx_enabled', true);
      }
    } catch (_) {
      /* Unsupported devices retain password/PIN authorization. */
    }
  }

  /// Retrieve login credentials (only after biometric check)
  static Future<Map<String, String>?> getLoginCredentials() async {
    final isAuthenticated = await _authenticateUser("Authenticate to login");
    if (!isAuthenticated) return null;

    final identifier = await _storage.read(key: 'identifier');
    final password = await _storage.read(key: 'password');
    if (identifier == null || password == null) return null;

    return {"identifier": identifier, "password": password};
  }

  static Future<Map<String, String>?> getStoredLoginCredentials() async {
    final identifier = await _storage.read(key: 'identifier');
    final password = await _storage.read(key: 'password');
    if (identifier == null || password == null) return null;

    return {"identifier": identifier, "password": password};
  }

  /// Save transaction PIN
  static Future<void> saveTransactionPin(String pin) async {
    await _storage.write(key: 'transaction_pin', value: pin);
  }

  /// Keep an opted-in transaction biometric current after a verified PIN change.
  static Future<void> updateTransactionPinIfEnabled(String pin) async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool('biometric_tx_enabled') ?? false) {
      await saveTransactionPin(pin);
    }
  }

  /// Retrieve transaction PIN (after biometric check)
  static Future<String?> getTransactionPin() async {
    return await _storage.read(key: 'transaction_pin');
  }

  /// Clear only account-bound biometric data when changing accounts.
  static Future<void> clearBiometricData() async {
    await _storage.delete(key: 'identifier');
    await _storage.delete(key: 'password');
    await _storage.delete(key: 'transaction_pin');
  }

  /// Biometric authentication
  static Future<bool> _authenticateUser(String reason) async {
    try {
      final canCheck = await _auth.canCheckBiometrics;
      if (!canCheck) return false;

      return await _auth.authenticate(
        localizedReason: reason,
        options: const AuthenticationOptions(
          biometricOnly: true,
          stickyAuth: true,
          useErrorDialogs: true,
        ),
      );
    } catch (e) {
      print("Biometric error: $e");
      return false;
    }
  }
}
