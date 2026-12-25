import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../core/constants.dart';

/// WebSocket bağlantı durumları.
enum WsConnectionState {
  disconnected,
  connecting,
  connected,
  reconnecting,
}

/// Backend'den dönen canlı analiz sonucu modeli.
class VishingAnalysisResult {
  final String sessionId;
  final bool enoughAudio;
  final String segmentTranscript;
  final String fullTranscriptSoFar;
  final int riskScore;
  final String riskLevel;
  final String reason;
  final List<String> matchedPatterns;
  final String engine;
  final int latencyMs;

  const VishingAnalysisResult({
    required this.sessionId,
    required this.enoughAudio,
    required this.segmentTranscript,
    required this.fullTranscriptSoFar,
    required this.riskScore,
    required this.riskLevel,
    required this.reason,
    required this.matchedPatterns,
    required this.engine,
    required this.latencyMs,
  });

  factory VishingAnalysisResult.fromJson(Map<String, dynamic> json) {
    final rawPatterns = json['matched_patterns'];
    final patterns = rawPatterns is List
        ? rawPatterns.map((e) => e.toString()).toList()
        : <String>[];

    return VishingAnalysisResult(
      sessionId: (json['session_id'] ?? '').toString(),
      enoughAudio: json['enough_audio'] == true,
      segmentTranscript: (json['segment_transcript'] ?? '').toString(),
      fullTranscriptSoFar: (json['full_transcript_so_far'] ??
              json['full_transcript'] ??
              '')
          .toString(),
      riskScore: (json['risk_score'] is num)
          ? (json['risk_score'] as num).toInt()
          : int.tryParse('${json['risk_score']}') ?? 0,
      riskLevel: (json['risk_level'] ?? 'LOW').toString().toUpperCase(),
      reason: (json['reason'] ?? '').toString(),
      matchedPatterns: patterns,
      engine: (json['engine'] ?? 'hybrid').toString(),
      latencyMs: (json['latency_ms'] is num)
          ? (json['latency_ms'] as num).toInt()
          : int.tryParse('${json['latency_ms']}') ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
        'session_id': sessionId,
        'enough_audio': enoughAudio,
        'segment_transcript': segmentTranscript,
        'full_transcript_so_far': fullTranscriptSoFar,
        'risk_score': riskScore,
        'risk_level': riskLevel,
        'reason': reason,
        'matched_patterns': matchedPatterns,
        'engine': engine,
        'latency_ms': latencyMs,
      };
}

/// Binary PCM ses chunk'larını tek bir WebSocket kanalı üzerinden akıtan
/// ve Exponential Backoff ile yeniden bağlanan gerçek zamanlı analiz servisi.
class WebSocketService {
  static const int _maxPendingChunks = 5;
  static const int _baseBackoffMs = 500;
  static const int _maxBackoffMs = 15000;

  WebSocket? _socket;
  StreamSubscription<dynamic>? _streamSub;
  Timer? _reconnectTimer;

  String? _activeSessionId;
  bool _isManuallyClosed = false;
  int _reconnectAttempts = 0;
  WsConnectionState _connectionState = WsConnectionState.disconnected;

  /// Bağlantı geçici olarak koptuğunda son ses paketlerini kaybetmemek için küçük tampon.
  final List<Uint8List> _pendingChunks = [];

  final StreamController<VishingAnalysisResult> _analysisController =
      StreamController<VishingAnalysisResult>.broadcast();
  final StreamController<WsConnectionState> _stateController =
      StreamController<WsConnectionState>.broadcast();

  /// UI veya Provider katmanının dinleyebileceği canlı analiz akışı.
  Stream<VishingAnalysisResult> get analysisStream => _analysisController.stream;

  /// Bağlantı durumu değişiklik akışı.
  Stream<WsConnectionState> get connectionStateStream =>
      _stateController.stream;

  WsConnectionState get connectionState => _connectionState;

  /// Opsiyonel doğrudan callback'ler (Provider/StateNotifier tetiklemek için).
  void Function(VishingAnalysisResult result)? onAnalysisResult;
  void Function(WsConnectionState state)? onConnectionStateChanged;

  WebSocketService({
    this.onAnalysisResult,
    this.onConnectionStateChanged,
  });

  static Map<String, dynamic> _parseJsonMap(String raw) {
    return json.decode(raw) as Map<String, dynamic>;
  }

  Future<String> _getBackendBaseUrl() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString('backend_base_url');
      if (saved != null && saved.trim().isNotEmpty) {
        return saved.trim();
      }
    } catch (_) {}
    return backendBaseUrl;
  }

  Future<String> _getWsBaseUrl() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString('backend_base_url');
      if (saved != null && saved.trim().isNotEmpty) {
        return saved.trim();
      }
    } catch (_) {}
    return wsBaseUrl.isNotEmpty ? wsBaseUrl : backendBaseUrl;
  }

  Map<String, String> _buildAuthHeaders() {
    final key = appApiKey;
    return {
      if (key.isNotEmpty) 'x-api-key': key,
    };
  }

  /// HTTP(S)/WS(S) adresini API-Key doğrulamalı güvenli WSS WebSocket URI'sine dönüştürür.
  Future<Uri> _buildWebSocketUri(String sessionId) async {
    final rawBase = await _getWsBaseUrl();
    final parsed = Uri.parse(rawBase);

    final String targetScheme;
    if (parsed.scheme == 'wss' || parsed.scheme == 'https') {
      targetScheme = 'wss';
    } else if (parsed.scheme == 'ws' || parsed.scheme == 'http') {
      targetScheme = 'ws';
    } else {
      targetScheme = 'wss';
    }

    final cleanPath = parsed.path.endsWith('/')
        ? parsed.path.substring(0, parsed.path.length - 1)
        : parsed.path;

    final queryParams = Map<String, String>.from(parsed.queryParameters);
    if (appApiKey.isNotEmpty) {
      queryParams['api_key'] = appApiKey;
    }

    return parsed.replace(
      scheme: targetScheme,
      path: '$cleanPath/ws/analyze/$sessionId',
      queryParameters: queryParams.isEmpty ? null : queryParams,
    );
  }

  void _updateState(WsConnectionState nextState) {
    _connectionState = nextState;
    if (!_stateController.isClosed) {
      _stateController.add(nextState);
    }
    onConnectionStateChanged?.call(nextState);
  }

  /// Belirtilen [sessionId] için WebSocket bağlantısını başlatır.
  Future<void> connect(String sessionId) async {
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    _activeSessionId = sessionId;
    _isManuallyClosed = false;

    await _openConnection(isReconnect: false);
  }

  Future<void> _openConnection({required bool isReconnect}) async {
    final sessionId = _activeSessionId;
    if (sessionId == null || _isManuallyClosed) return;

    _updateState(
      isReconnect
          ? WsConnectionState.reconnecting
          : WsConnectionState.connecting,
    );

    try {
      await _streamSub?.cancel();
      await _socket?.close();
    } catch (_) {}

    try {
      final uri = await _buildWebSocketUri(sessionId);
      debugPrint('[WebSocketService] Bağlanılıyor: $uri');

      final socket = await WebSocket.connect(
        uri.toString(),
        headers: _buildAuthHeaders(),
      ).timeout(const Duration(seconds: 10));

      if (_isManuallyClosed) {
        await socket.close();
        return;
      }

      _socket = socket;
      _reconnectAttempts = 0;
      _updateState(WsConnectionState.connected);
      debugPrint('[WebSocketService] Bağlantı kuruldu: session=$sessionId');

      _streamSub = socket.listen(
        _handleIncomingMessage,
        onError: (Object error) {
          debugPrint('[WebSocketService] Akış hatası: $error');
          _scheduleReconnect();
        },
        onDone: () {
          debugPrint('[WebSocketService] Sunucu bağlantıyı kapattı.');
          _scheduleReconnect();
        },
        cancelOnError: true,
      );

      _flushPendingChunks();
    } catch (e) {
      debugPrint('[WebSocketService] Bağlantı başarısız: $e');
      _scheduleReconnect();
    }
  }

  Future<void> _handleIncomingMessage(dynamic message) async {
    if (message is! String) return;

    try {
      final jsonMap = await compute(_parseJsonMap, message);
      final result = VishingAnalysisResult.fromJson(jsonMap);

      if (!_analysisController.isClosed) {
        _analysisController.add(result);
      }
      onAnalysisResult?.call(result);

      debugPrint(
        '[WebSocketService] Analiz geldi | risk=${result.riskLevel} (${result.riskScore}) | ${result.latencyMs}ms',
      );
    } catch (e) {
      debugPrint('[WebSocketService] JSON parse hatası: $e');
    }
  }

  /// Ses akışından gelen ham PCM baytlarını binary frame olarak sunucuya gönderir.
  void sendAudioChunk(Uint8List pcmBytes) {
    if (pcmBytes.isEmpty || _isManuallyClosed) return;

    if (_connectionState == WsConnectionState.connected && _socket != null) {
      try {
        _socket!.add(pcmBytes);
        return;
      } catch (e) {
        debugPrint('[WebSocketService] Binary gönderim hatası: $e');
        _scheduleReconnect();
      }
    }

    // Bağlantı henüz kuruluyorsa/yenileniyorsa son N chunk'ı tamponda tut
    if (_pendingChunks.length >= _maxPendingChunks) {
      _pendingChunks.removeAt(0);
    }
    _pendingChunks.add(pcmBytes);
  }

  void _flushPendingChunks() {
    if (_socket == null || _connectionState != WsConnectionState.connected) {
      return;
    }
    while (_pendingChunks.isNotEmpty) {
      final chunk = _pendingChunks.removeAt(0);
      try {
        _socket!.add(chunk);
      } catch (e) {
        debugPrint('[WebSocketService] Tampon boşaltma hatası: $e');
        break;
      }
    }
  }

  /// Bağlantı koptuğunda Exponential Backoff ile yeniden bağlanmayı planlar.
  void _scheduleReconnect() {
    if (_isManuallyClosed || _activeSessionId == null) {
      _updateState(WsConnectionState.disconnected);
      return;
    }

    if (_reconnectTimer?.isActive ?? false) return;

    _updateState(WsConnectionState.reconnecting);

    final exponentialMs =
        _baseBackoffMs * math.pow(2, math.min(_reconnectAttempts, 6)).toInt();
    final delayMs = math.min(exponentialMs, _maxBackoffMs);
    _reconnectAttempts++;

    debugPrint(
      '[WebSocketService] ${delayMs}ms sonra yeniden bağlanılacak (Deneme #$_reconnectAttempts)...',
    );

    _reconnectTimer = Timer(Duration(milliseconds: delayMs), () {
      _openConnection(isReconnect: true);
    });
  }

  /// Oturumu backend üzerinde sonlandırır ve WebSocket kanalını temizce kapatır.
  Future<VishingAnalysisResult?> finalizeAndDisconnect(String sessionId) async {
    await disconnect();

    try {
      final baseUrl = await _getBackendBaseUrl();
      final uri = Uri.parse(
        '$baseUrl/api/v1/finalize_session?session_id=$sessionId',
      );
      final resp = await http
          .post(uri, headers: _buildAuthHeaders())
          .timeout(const Duration(seconds: 15));
      if (resp.statusCode == 200) {
        final parsed = await compute(_parseJsonMap, resp.body);
        return VishingAnalysisResult.fromJson(parsed);
      }
    } catch (e) {
      debugPrint('[WebSocketService] finalizeAndDisconnect hatası: $e');
    }
    return null;
  }

  /// WebSocket bağlantısını kalıcı olarak kapatır (otomatik yeniden bağlanmayı durdurur).
  Future<void> disconnect() async {
    _isManuallyClosed = true;
    _activeSessionId = null;
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    _pendingChunks.clear();

    try {
      await _streamSub?.cancel();
      _streamSub = null;
      await _socket?.close();
      _socket = null;
    } catch (_) {}

    _updateState(WsConnectionState.disconnected);
  }

  /// Sunucu sağlık kontrolü.
  Future<bool> healthCheck() async {
    try {
      final baseUrl = await _getBackendBaseUrl();
      final resp = await http
          .get(Uri.parse('$baseUrl/health'), headers: _buildAuthHeaders())
          .timeout(const Duration(seconds: 3));
      return resp.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  void dispose() {
    disconnect();
    _analysisController.close();
    _stateController.close();
  }
}
