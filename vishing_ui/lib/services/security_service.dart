import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:crypto/crypto.dart';
import 'dart:convert';

class SecurityService {
  static const _storage = FlutterSecureStorage();
  static const _pinKey = "secure_app_pin";

  /// Hashes the given PIN using SHA-256 and saves it safely in Keystore/Keychain
  static Future<void> savePin(String pin) async {
    final hash = sha256.convert(utf8.encode(pin)).toString();
    await _storage.write(key: _pinKey, value: hash);
  }

  /// Verifies the entered PIN against the stored SHA-256 hash
  static Future<bool> verifyPin(String pin) async {
    final storedHash = await _storage.read(key: _pinKey);
    if (storedHash == null) return false;

    final hash = sha256.convert(utf8.encode(pin)).toString();
    return storedHash == hash;
  }

  /// Checks if a PIN currently exists without verifying its content
  static Future<bool> hasPin() async {
    final storedHash = await _storage.read(key: _pinKey);
    return storedHash != null;
  }

  /// Removes the PIN to disable App Lock
  static Future<void> deletePin() async {
    await _storage.delete(key: _pinKey);
    await _storage.delete(key: _failedAttemptsKey);
    await _storage.delete(key: _lockUntilKey);
  }

  // ── [Audit #13] Brute-Force Kalıcılığı ──

  static const _failedAttemptsKey = "bf_failed_attempts";
  static const _lockUntilKey = "bf_lock_until";

  /// Hatalı deneme sayısını ve kilitleme zamanını kalıcı kaydet
  static Future<void> saveLockoutState(int failedAttempts, DateTime? lockUntil) async {
    await _storage.write(key: _failedAttemptsKey, value: failedAttempts.toString());
    if (lockUntil != null) {
      await _storage.write(key: _lockUntilKey, value: lockUntil.toIso8601String());
    } else {
      await _storage.delete(key: _lockUntilKey);
    }
  }

  /// Kayıtlı kilitleme durumunu oku
  static Future<Map<String, dynamic>> loadLockoutState() async {
    final attemptsStr = await _storage.read(key: _failedAttemptsKey);
    final lockStr = await _storage.read(key: _lockUntilKey);

    return {
      "failedAttempts": int.tryParse(attemptsStr ?? "0") ?? 0,
      "lockUntil": lockStr != null ? DateTime.tryParse(lockStr) : null,
    };
  }

  /// Başarılı giriş sonrası kilitleme verisini sıfırla
  static Future<void> clearLockout() async {
    await _storage.delete(key: _failedAttemptsKey);
    await _storage.delete(key: _lockUntilKey);
  }
}
