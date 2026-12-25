import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../core/constants.dart';

class _ChunkRequest {
  final String sessionId;
  final Uint8List pcmBytes;
  final Completer<Map<String, dynamic>?> completer;
  _ChunkRequest(this.sessionId, this.pcmBytes, this.completer);
}

/// Backend API çağrılarını yöneten servis
class ApiService {
  static final Set<String> _dispatchedEmergencySessions = <String>{};

  http.Client _chunkClient = http.Client();
  final List<_ChunkRequest> _queue = [];
  bool _isProcessing = false;
  DateTime? _activeRequestStartTime;

  // Telemetry metrics
  int _cancellationCount = 0;
  int _retryCount = 0;

  // Isolate üzerinden JSON Parse etmek için
  static Map<String, dynamic> _parseJson(String text) {
    return json.decode(text) as Map<String, dynamic>;
  }

  Future<String> _getBackendUrl() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString('backend_base_url') ?? backendBaseUrl;
    } catch (_) {
      return backendBaseUrl;
    }
  }

  /// Ses chunk'ını backend'e gönderir ve analiz sonucunu döndürür
  Future<Map<String, dynamic>?> analyzeChunk({
    required String sessionId,
    required Uint8List pcmBytes,
  }) async {
    final completer = Completer<Map<String, dynamic>?>();
    _queue.add(_ChunkRequest(sessionId, pcmBytes, completer));

    // Smart Cancellation: Sadece aktif istek çok uzun süredir bekliyorsa iptal et
    // Böylece ardışık hızlı cümleler parçalanmaz.
    if (_queue.length > 2 && _isProcessing && _activeRequestStartTime != null) {
      final activeAge = DateTime.now().difference(_activeRequestStartTime!).inMilliseconds;
      if (activeAge > 1500) {
        _cancellationCount++;
        debugPrint("[Telemetry] Queue pressure high. Cancelling active STT. Total cancellations: $_cancellationCount");
        _chunkClient.close();
        _chunkClient = http.Client();
        _isProcessing = false;
        
        while (_queue.length > 1) {
          final req = _queue.removeAt(0);
          if (!req.completer.isCompleted) req.completer.complete(null);
        }
      }
    }

    _processQueue();
    return completer.future;
  }

  void _processQueue() async {
    if (_isProcessing || _queue.isEmpty) return;
    _isProcessing = true;
    _activeRequestStartTime = DateTime.now();

    final requestItem = _queue.removeAt(0);
    final stopwatch = Stopwatch()..start();
    
    int maxRetries = 3;
    int currentTry = 0;
    bool success = false;
    final baseUrl = await _getBackendUrl();

    while (currentTry < maxRetries && !success) {
      if (requestItem.completer.isCompleted) break;

      final request = http.MultipartRequest(
        "POST",
        Uri.parse("$baseUrl/api/v1/analyze_chunk"),
      );
      if (appApiKey.isNotEmpty) {
        request.headers['x-api-key'] = appApiKey;
      }
      request.fields['session_id'] = requestItem.sessionId;
      request.files.add(
        http.MultipartFile.fromBytes(
          'file',
          requestItem.pcmBytes,
          filename: 'chunk.pcm',
        ),
      );

      try {
        final streamedResponse = await _chunkClient.send(request).timeout(const Duration(seconds: 10));
        final response = await http.Response.fromStream(streamedResponse);

        if (response.statusCode == 200) {
          success = true;
          if (!requestItem.completer.isCompleted) {
            // Isolate parsing for heavy JSON
            final data = await compute(_parseJson, response.body);
            requestItem.completer.complete(data);
            
            stopwatch.stop();
            debugPrint("[Telemetry] STT Latency: ${stopwatch.elapsedMilliseconds}ms | Queue: ${_queue.length}");
          }
        } else if (response.statusCode == 429) {
          // Exponential Backoff
          currentTry++;
          _retryCount++;
          debugPrint("[Telemetry] 429 Rate Limit Hit. Attempt $currentTry. Total retries: $_retryCount");
          if (currentTry < maxRetries) {
            final delay = 500 * (1 << currentTry); // 1s, 2s...
            await Future.delayed(Duration(milliseconds: delay));
          }
        } else {
          success = true; // Diğer hatalarda tekrar etme, iptal et
          if (!requestItem.completer.isCompleted) requestItem.completer.complete(null);
        }
      } on TimeoutException {
        currentTry++;
        debugPrint("[Telemetry] Timeout on chunk. Attempt $currentTry.");
        if (currentTry >= maxRetries && !requestItem.completer.isCompleted) {
          requestItem.completer.complete(null);
        }
      } catch (e) {
        success = true;
        debugPrint("analyzeChunk error: $e");
        if (!requestItem.completer.isCompleted) requestItem.completer.complete(null);
      }
    }

    _isProcessing = false;
    _activeRequestStartTime = null;
    _processQueue();
  }

  /// Oturumu sonlandırır ve son analiz sonucunu döndürür
  Future<Map<String, dynamic>?> finalizeSession(String sessionId) async {
    final baseUrl = await _getBackendUrl();
    final uri = Uri.parse(
      "$baseUrl/api/v1/finalize_session?session_id=$sessionId",
    );

    try {
      // [S3] Timeout: 15 saniye (finalize daha uzun sürebilir)
      final resp = await http
          .post(
            uri,
            headers: {
              if (appApiKey.isNotEmpty) 'x-api-key': appApiKey,
            },
          )
          .timeout(const Duration(seconds: 15));

      if (resp.statusCode == 200) {
        return json.decode(resp.body) as Map<String, dynamic>;
      }
    } on TimeoutException {
      debugPrint("finalizeSession: İstek zaman aşımına uğradı (15s)");
    } catch (e) {
      debugPrint("finalizeSession error: $e");
    }
    return null;
  }

  /// [U2] Backend sağlık kontrolü
  Future<bool> healthCheck() async {
    try {
      final baseUrl = await _getBackendUrl();
      final resp = await http
          .get(
            Uri.parse("$baseUrl/health"),
            headers: {
              if (appApiKey.isNotEmpty) 'x-api-key': appApiKey,
            },
          )
          .timeout(const Duration(seconds: 3));
      return resp.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  /// [FAZ 4] HIGH risk veya Çapraz Sinyal durumunda Backend üzerinden gerçek SMS
  /// (Netgsm / Twilio) ve FCM Push Notification tetikler.
  /// İstemci ve sunucu (Redis) tarafında oturum başına deduplication korumalıdır.
  Future<Map<String, dynamic>?> triggerEmergencyAlert({
    required String sessionId,
    required int riskScore,
    required String reason,
    required String triggerSource, // 'voice_ai' | 'cross_signal'
    String? trustedName,
    String? trustedPhone,
    String? caregiverFcmToken,
    bool force = false,
  }) async {
    if (!force && _dispatchedEmergencySessions.contains(sessionId)) {
      debugPrint(
        "[ApiService] Oturum ($sessionId) için acil durum bildirimi zaten gönderildi (Client Dedup).",
      );
      return {
        "status": "deduplicated_client",
        "session_id": sessionId,
        "dispatched": false,
      };
    }

    _dispatchedEmergencySessions.add(sessionId);

    try {
      final baseUrl = await _getBackendUrl();
      final uri = Uri.parse("$baseUrl/api/v1/alerts/emergency");

      final payload = <String, dynamic>{
        "session_id": sessionId,
        "trusted_name": trustedName ?? "",
        "trusted_phone": trustedPhone,
        "caregiver_fcm_token": caregiverFcmToken,
        "risk_score": riskScore,
        "reason": reason.isNotEmpty
            ? reason
            : "Yüksek riskli telefon dolandırıcılığı tespit edildi.",
        "trigger_source":
            triggerSource == "cross_signal" ? "cross_signal" : "voice_ai",
      };

      final resp = await http
          .post(
            uri,
            headers: {
              'Content-Type': 'application/json',
              if (appApiKey.isNotEmpty) 'x-api-key': appApiKey,
            },
            body: jsonEncode(payload),
          )
          .timeout(const Duration(seconds: 10));

      if (resp.statusCode == 200) {
        final decoded = jsonDecode(resp.body) as Map<String, dynamic>;
        debugPrint("[ApiService] Acil durum bildirimi sonucu: $decoded");
        return decoded;
      } else {
        debugPrint(
          "[ApiService] Acil durum bildirimi HTTP hatası (${resp.statusCode}): ${resp.body}",
        );
      }
    } catch (e) {
      debugPrint("[ApiService] triggerEmergencyAlert hatası: $e");
    }
    return null;
  }
}
