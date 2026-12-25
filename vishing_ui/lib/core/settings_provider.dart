import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/history_service.dart';

class SettingsProvider extends ChangeNotifier {
  bool _isSimpleModeEnabled = false;
  String _trustedContactName = "";
  String _trustedContactPhone = "";
  bool _autoNotifyTrustedContact = false;
  bool _showSuspiciousWarning = true;
  int _recordingRetentionDays = 30; // Default 30 days

  // Storage Stats Fields
  int _totalRecordingsCount = 0;
  double _totalDiskUsageMB = 0.0;
  String _lastCleanupTime = "";

  bool get isSimpleModeEnabled => _isSimpleModeEnabled;
  String get trustedContactName => _trustedContactName;
  String get trustedContactPhone => _trustedContactPhone;
  bool get autoNotifyTrustedContact => _autoNotifyTrustedContact;
  bool get showSuspiciousWarning => _showSuspiciousWarning;
  int get recordingRetentionDays => _recordingRetentionDays;

  // Storage Stats Getters
  int get totalRecordingsCount => _totalRecordingsCount;
  double get totalDiskUsageMB => _totalDiskUsageMB;
  String get lastCleanupTime => _lastCleanupTime;

  SettingsProvider() {
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    _isSimpleModeEnabled = prefs.getBool('is_simple_mode') ?? false;
    _trustedContactName = prefs.getString('trusted_contact_name') ?? "";
    _trustedContactPhone = prefs.getString('trusted_contact_phone') ?? "";
    _autoNotifyTrustedContact = prefs.getBool('auto_notify_trusted_contact') ?? false;
    _showSuspiciousWarning = prefs.getBool('show_suspicious_warning') ?? true;
    _recordingRetentionDays = prefs.getInt('recording_retention_days') ?? 30;
    
    await loadStorageStats();
    await runAutoCleanup();
    notifyListeners();
  }

  Future<void> loadStorageStats() async {
    try {
      final stats = await HistoryService().getStorageStats();
      _totalRecordingsCount = stats['count'] as int;
      final bytes = stats['bytes'] as int;
      _totalDiskUsageMB = bytes / (1024 * 1024);
      _lastCleanupTime = stats['lastCleanup'] as String;
      notifyListeners();
    } catch (e) {
      debugPrint("SettingsProvider: Error loading storage stats: $e");
    }
  }

  Future<void> runAutoCleanup() async {
    if (_recordingRetentionDays > 0) {
      try {
        await HistoryService().cleanupOldRecordings(_recordingRetentionDays);
        await loadStorageStats();
      } catch (e) {
        debugPrint("SettingsProvider: Error running auto cleanup: $e");
      }
    }
  }

  Future<void> setSimpleModeEnabled(bool value) async {
    _isSimpleModeEnabled = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('is_simple_mode', value);
    notifyListeners();
  }

  Future<void> setTrustedContact(String name, String phone) async {
    _trustedContactName = name;
    _trustedContactPhone = phone;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('trusted_contact_name', name);
    await prefs.setString('trusted_contact_phone', phone);
    notifyListeners();
  }

  Future<void> setAutoNotifyTrustedContact(bool value) async {
    _autoNotifyTrustedContact = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('auto_notify_trusted_contact', value);
    notifyListeners();
  }

  Future<void> setShowSuspiciousWarning(bool value) async {
    _showSuspiciousWarning = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('show_suspicious_warning', value);
    notifyListeners();
  }

  Future<void> setRecordingRetentionDays(int value) async {
    _recordingRetentionDays = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('recording_retention_days', value);
    notifyListeners();
    await runAutoCleanup();
  }
}
