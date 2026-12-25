import 'dart:convert';
import 'dart:io';
import 'package:shared_preferences/shared_preferences.dart';

class HistoryService {
  static final HistoryService _instance = HistoryService._internal();
  factory HistoryService() => _instance;
  HistoryService._internal();

  static const String _storageKey = 'vishing_call_history';

  // Aramayı kaydeder
  Future<void> saveCallLog({
    required String name,
    required String risk,
    required String desc,
    String? audioPath,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    List<String> rawLogs = prefs.getStringList(_storageKey) ?? [];

    final newLog = {
      "name": name,
      "risk": risk,
      "time": DateTime.now().toIso8601String(),
      "desc": desc,
      if (audioPath != null) "audioPath": audioPath,
    };

    // Yeni logu en başa ekle (son çağrı en üstte görünür)
    rawLogs.insert(0, jsonEncode(newLog));
    
    // Uygulama şişmesin diye maksimum 50 kaydı tut
    if (rawLogs.length > 50) {
      rawLogs = rawLogs.sublist(0, 50);
    }

    await prefs.setStringList(_storageKey, rawLogs);
  }

  // Bütün arama geçmişini döndürür
  Future<List<Map<String, dynamic>>> getCallLogs() async {
    final prefs = await SharedPreferences.getInstance();
    final rawLogs = prefs.getStringList(_storageKey) ?? [];
    
    return rawLogs.map((logStr) => jsonDecode(logStr) as Map<String, dynamic>).toList();
  }

  // Dashboard İstatistikleri için bugünkü sayıları hesaplar
  Future<Map<String, int>> getStats() async {
    final logs = await getCallLogs();
    final now = DateTime.now();
    
    // [Audit #7] Sadece bugünün loglarını filtrele
    final todayLogs = logs.where((log) {
      try {
        final date = DateTime.parse(log['time']);
        return date.year == now.year && date.month == now.month && date.day == now.day;
      } catch (_) {
        return false;
      }
    }).toList();
    
    int scannedCount = todayLogs.length;
    int riskCount = todayLogs.where((log) => log['risk'] == 'HIGH' || log['risk'] == 'MEDIUM').length;

    return {
      "scanned": scannedCount,
      "risk": riskCount,
    };
  }
  
  // Güvenlik puanı/özet metni döner
  Future<String> getSecuritySummary() async {
    final logs = await getCallLogs();
    final highRiskCount = logs.where((log) => log['risk'] == 'HIGH').length;
    
    if (logs.isEmpty) {
      return "Henüz bir arama taranmadı.";
    }

    if (highRiskCount > 0) {
      return "Son aramalarınızda $highRiskCount adet yüksek riskli tehdit engellendi.";
    } else {
      return "Cihazınız güvende, son analizler temiz.";
    }
  }

  // Geçmişi komple siler (Ayarlar sayfasında kullanılabilir)
  Future<void> clearHistory() async {
    final logs = await getCallLogs();
    for (var log in logs) {
      final String? path = log['audioPath'];
      if (path != null) {
        try {
          final file = File(path);
          if (await file.exists()) {
            await file.delete();
          }
        } catch (e) {
          print("Error deleting recording on clearHistory: $e");
        }
      }
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_storageKey);
    await prefs.setString('last_cleanup_time', DateTime.now().toIso8601String());
  }

  // Eski kayıtları siler
  Future<void> cleanupOldRecordings(int days) async {
    final prefs = await SharedPreferences.getInstance();
    List<String> rawLogs = prefs.getStringList(_storageKey) ?? [];
    List<String> updatedLogs = [];
    final now = DateTime.now();
    bool changed = false;

    for (var logStr in rawLogs) {
      try {
        final log = jsonDecode(logStr) as Map<String, dynamic>;
        final String? audioPath = log['audioPath'];
        final String? timeStr = log['time'];

        if (audioPath != null && timeStr != null) {
          final time = DateTime.parse(timeStr);
          final difference = now.difference(time).inDays;

          if (difference >= days) {
            final file = File(audioPath);
            if (await file.exists()) {
              await file.delete();
              print("VishingAnalyzer (Cleanup): Deleted old recording: $audioPath");
            }
            log.remove('audioPath');
            changed = true;
          }
        }
        updatedLogs.add(jsonEncode(log));
      } catch (e) {
        print("VishingAnalyzer (Cleanup) Error: $e");
        updatedLogs.add(logStr);
      }
    }

    if (changed) {
      await prefs.setStringList(_storageKey, updatedLogs);
    }

    await prefs.setString('last_cleanup_time', DateTime.now().toIso8601String());
  }

  // Depolama istatistiklerini hesaplar
  Future<Map<String, dynamic>> getStorageStats() async {
    final logs = await getCallLogs();
    int count = 0;
    int totalBytes = 0;

    for (var log in logs) {
      final String? path = log['audioPath'];
      if (path != null) {
        final file = File(path);
        if (await file.exists()) {
          count++;
          totalBytes += await file.length();
        }
      }
    }

    final prefs = await SharedPreferences.getInstance();
    final lastCleanupStr = prefs.getString('last_cleanup_time') ?? '';

    return {
      'count': count,
      'bytes': totalBytes,
      'lastCleanup': lastCleanupStr,
    };
  }
}
