import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/constants.dart';

/// Çapraz Sinyal (Cross-Signal) veya Mikrofon durumu olayı.
class CrossSignalEvent {
  final String type; // 'mic_occupied' | 'cross_signal_alert'
  final int riskScore;
  final String riskLevel;
  final String reason;
  final String message;
  final String source;

  const CrossSignalEvent({
    required this.type,
    this.riskScore = 0,
    this.riskLevel = 'LOW',
    this.reason = '',
    this.message = '',
    this.source = '',
  });

  bool get isMicOccupied => type == 'mic_occupied';
  bool get isCrossSignalAlert => type == 'cross_signal_alert';

  factory CrossSignalEvent.fromJson(Map<String, dynamic> map) {
    return CrossSignalEvent(
      type: (map['type'] ?? '').toString(),
      riskScore: (map['risk_score'] is num)
          ? (map['risk_score'] as num).toInt()
          : int.tryParse('${map['risk_score']}') ?? 100,
      riskLevel: (map['risk_level'] ?? 'HIGH').toString().toUpperCase(),
      reason: (map['reason'] ?? '').toString(),
      message: (map['message'] ?? '').toString(),
      source: (map['source'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'type': type,
        'risk_score': riskScore,
        'risk_level': riskLevel,
        'reason': reason,
        'message': message,
        'source': source,
      };
}

/// Native EventChannel'ları tek bir merkezden dinleyip tüm abonelere
/// Broadcast Stream olarak dağıtan Single Source of Truth yöneticisi.
/// Böylece birden fazla AudioService örneği oluşturulsa bile Kotlin'deki
/// sink'ler asla ezilmez ve çakışma yaşanmaz.
class _NativeAudioBroadcastHub {
  static final _NativeAudioBroadcastHub instance = _NativeAudioBroadcastHub._();
  _NativeAudioBroadcastHub._();

  static const EventChannel _audioChannel = EventChannel('call_audio_stream');
  static const EventChannel _voipEventChannel = EventChannel('voip_call_events');
  static const EventChannel _crossSignalChannel =
      EventChannel('cross_signal_events');

  StreamSubscription<dynamic>? _nativeAudioSub;
  StreamSubscription<dynamic>? _nativeCrossSignalSub;
  Stream<dynamic>? _voipBroadcastStream;

  final StreamController<Uint8List> rawPcmController =
      StreamController<Uint8List>.broadcast();
  final StreamController<CrossSignalEvent> crossSignalController =
      StreamController<CrossSignalEvent>.broadcast();

  int _activeSubscribers = 0;

  Stream<dynamic> get voipStream {
    _voipBroadcastStream ??=
        _voipEventChannel.receiveBroadcastStream().asBroadcastStream();
    return _voipBroadcastStream!;
  }

  void ensureCrossSignalListening() {
    if (_nativeCrossSignalSub != null) return;
    _nativeCrossSignalSub =
        _crossSignalChannel.receiveBroadcastStream().listen(
      _handlePotentialJsonEvent,
      onError: (Object e) {
        debugPrint('[AudioHub] CrossSignal channel uyarısı: $e');
      },
    );
  }

  void attachAudioSubscriber({int audioSource = 0}) {
    _activeSubscribers++;
    ensureCrossSignalListening();

    if (_nativeAudioSub != null) return;

    _nativeAudioSub = _audioChannel.receiveBroadcastStream(audioSource).listen(
      (dynamic event) {
        if (event is String) {
          _handlePotentialJsonEvent(event);
        } else if (event is Map) {
          _handlePotentialJsonEvent(jsonEncode(event));
        } else if (event is Uint8List) {
          rawPcmController.add(event);
        } else if (event is List) {
          rawPcmController.add(Uint8List.fromList(List<int>.from(event)));
        }
      },
      onError: (Object e) {
        debugPrint('[AudioHub] Native ses kanalı uyarısı (Graceful): $e');
        if (e is PlatformException) {
          crossSignalController.add(
            CrossSignalEvent(
              type: 'mic_occupied',
              message: e.message ??
                  'Mikrofon sistem tarafından meşgul, Çapraz Sinyal koruması devrede',
            ),
          );
        }
      },
    );
  }

  void detachAudioSubscriber() {
    if (_activeSubscribers > 0) {
      _activeSubscribers--;
    }
    if (_activeSubscribers == 0) {
      _nativeAudioSub?.cancel();
      _nativeAudioSub = null;
    }
  }

  void _handlePotentialJsonEvent(dynamic raw) {
    if (raw is! String || raw.isEmpty) return;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        final evt = CrossSignalEvent.fromJson(decoded);
        if (evt.type.isNotEmpty) {
          crossSignalController.add(evt);
        }
      }
    } catch (e) {
      debugPrint('[AudioHub] Event JSON parse uyarısı: $e');
    }
  }
}

/// Ses akışını dinleyen, VAD (Voice Activity Detection) ile tamamlanmış
/// cümleleri üreten ve Çapraz Sinyal (Cross-Signal) / MIC_OCCUPIED olaylarını
/// yöneten servis.
class AudioService {
  static const MethodChannel _methodChannel =
      MethodChannel('accessibility_methods');

  StreamSubscription<Uint8List>? _pcmSub;
  StreamSubscription<CrossSignalEvent>? _crossSignalSub;
  bool _isStarted = false;

  final List<int> _audioBuffer = [];
  bool _isSpeaking = false;
  int _silenceBytes = 0;

  double _dynamicThreshold = 0.05;
  bool _isCalibrating = false;
  int _calibrationSamples = 0;
  double _calibrationSum = 0.0;
  DateTime? _calibrationStartTime;

  int _silenceThreshold = silenceThresholdBytes;
  int _maxBufferLimit = maxBufferLimitBytes;

  /// Bir cümle tamamlandığında çağrılır
  final void Function(Uint8List completeSentence) onSentenceReady;

  /// Ses yakalama / MIC_OCCUPIED durumunda çağrılır
  final void Function(String errorCode, String errorMessage)? onCaptureError;

  /// Çapraz Sinyal (%100 HIGH risk) alarmı geldiğinde çağrılır
  final void Function(CrossSignalEvent event)? onCrossSignalAlert;

  AudioService({
    required this.onSentenceReady,
    this.onCaptureError,
    this.onCrossSignalAlert,
  }) {
    _NativeAudioBroadcastHub.instance.ensureCrossSignalListening();
  }

  /// Tüm dinleyiciler için merkezi Çapraz Sinyal (Cross-Signal) yayın akışı.
  static Stream<CrossSignalEvent> get crossSignalEvents {
    _NativeAudioBroadcastHub.instance.ensureCrossSignalListening();
    return _NativeAudioBroadcastHub.instance.crossSignalController.stream;
  }

  /// VoIP çağrısı tespiti merkezi broadcast stream'i.
  static Stream<dynamic> get voipCallEvents {
    return _NativeAudioBroadcastHub.instance.voipStream;
  }

  /// Erişilebilirlik izninin açık olup olmadığını kontrol eder
  Future<bool> checkAccessibilityPermission() async {
    try {
      final bool isEnabled =
          await _methodChannel.invokeMethod('checkAccessibilityPermission');
      return isEnabled;
    } on PlatformException catch (e) {
      debugPrint("Failed to check accessibility permission: '${e.message}'.");
      return false;
    }
  }

  /// Kullanıcıyı Android Erişilebilirlik ayarları sayfasına yönlendirir
  Future<void> openAccessibilitySettings() async {
    try {
      await _methodChannel.invokeMethod('openAccessibilitySettings');
    } on PlatformException catch (e) {
      debugPrint("Failed to open accessibility settings: '${e.message}'.");
    }
  }

  /// Çapraz Sinyal Bildirim Dinleyicisi (NotificationListenerService) iznini kontrol eder
  Future<bool> checkNotificationListenerPermission() async {
    try {
      final bool isEnabled = await _methodChannel
          .invokeMethod('checkNotificationListenerPermission');
      return isEnabled;
    } on PlatformException catch (e) {
      debugPrint("Failed to check notification permission: '${e.message}'.");
      return false;
    }
  }

  /// Kullanıcıyı Bildirim Erişimi ayarlarına yönlendirir
  Future<void> openNotificationListenerSettings() async {
    try {
      await _methodChannel.invokeMethod('openNotificationListenerSettings');
    } on PlatformException catch (e) {
      debugPrint("Failed to open notification settings: '${e.message}'.");
    }
  }

  /// Native katmana aktif çağrı oturumu durumunu bildirir (Cross-Signal tetiklemesi için)
  Future<void> setCallSessionActive(bool active) async {
    try {
      await _methodChannel
          .invokeMethod('setCallSessionActive', {'active': active});
    } catch (_) {}
  }

  /// Hoparlör modunu zorla
  Future<void> forceSpeakerMode() async {
    try {
      await _methodChannel.invokeMethod('forceSpeakerMode');
      debugPrint("VishingAnalyzer: Speaker mode forced.");
    } on PlatformException catch (e) {
      debugPrint("Failed to force speaker mode: '${e.message}'.");
    }
  }

  /// Ses durumunu eski haline getir
  Future<void> restoreAudioState() async {
    try {
      await _methodChannel.invokeMethod('restoreAudioState');
      debugPrint("VishingAnalyzer: Audio state restored.");
    } on PlatformException catch (e) {
      debugPrint("Failed to restore audio state: '${e.message}'.");
    }
  }

  /// Ses ve Çapraz Sinyal akışını dinlemeye başlar
  void start({int audioSource = 0}) async {
    if (_isStarted) return;
    _isStarted = true;

    try {
      final prefs = await SharedPreferences.getInstance();
      _silenceThreshold =
          prefs.getInt('vad_silence_threshold') ?? silenceThresholdBytes;
      _maxBufferLimit =
          prefs.getInt('vad_max_buffer_limit') ?? maxBufferLimitBytes;
      _dynamicThreshold =
          prefs.getDouble('vad_energy_threshold') ?? energyThreshold;
    } catch (e) {
      _silenceThreshold = silenceThresholdBytes;
      _maxBufferLimit = maxBufferLimitBytes;
      _dynamicThreshold = energyThreshold;
    }

    _audioBuffer.clear();
    _isSpeaking = false;
    _silenceBytes = 0;

    _isCalibrating = true;
    _calibrationSamples = 0;
    _calibrationSum = 0.0;
    _calibrationStartTime = DateTime.now();

    await setCallSessionActive(true);

    _crossSignalSub?.cancel();
    _crossSignalSub =
        _NativeAudioBroadcastHub.instance.crossSignalController.stream.listen(
      (CrossSignalEvent event) {
        if (event.isMicOccupied) {
          onCaptureError?.call(
            'MIC_OCCUPIED',
            event.message.isNotEmpty
                ? event.message
                : 'Mikrofon sistem tarafından meşgul, Çapraz Sinyal koruması devrede',
          );
        } else if (event.isCrossSignalAlert) {
          onCrossSignalAlert?.call(event);
        }
      },
    );

    _pcmSub?.cancel();
    _pcmSub = _NativeAudioBroadcastHub.instance.rawPcmController.stream
        .listen(_onPcmBytes);

    _NativeAudioBroadcastHub.instance
        .attachAudioSubscriber(audioSource: audioSource);

    debugPrint(
      "VishingAnalyzer (AudioService): Started | source=$audioSource | silence=$_silenceThreshold | maxBuffer=$_maxBufferLimit",
    );
  }

  /// Ses akışını durdurur ve kaynakları temizler
  Future<void> stop() async {
    if (!_isStarted) return;
    _isStarted = false;

    await _pcmSub?.cancel();
    _pcmSub = null;
    await _crossSignalSub?.cancel();
    _crossSignalSub = null;

    _NativeAudioBroadcastHub.instance.detachAudioSubscriber();
    await setCallSessionActive(false);

    _audioBuffer.clear();
    _isSpeaking = false;
    _silenceBytes = 0;
  }

  void dispose() {
    if (_isStarted) {
      _isStarted = false;
      _NativeAudioBroadcastHub.instance.detachAudioSubscriber();
    }
    _pcmSub?.cancel();
    _pcmSub = null;
    _crossSignalSub?.cancel();
    _crossSignalSub = null;
  }

  // ───────── Dahili VAD Mantığı ─────────

  void _onPcmBytes(Uint8List chunkBytes) {
    if (chunkBytes.isEmpty) return;

    final energy = _rmsEnergy(chunkBytes);

    if (_isCalibrating && _calibrationStartTime != null) {
      final elapsed =
          DateTime.now().difference(_calibrationStartTime!).inMilliseconds;
      if (elapsed < 1500) {
        _calibrationSum += energy;
        _calibrationSamples++;
        return;
      } else {
        _isCalibrating = false;
        if (_calibrationSamples > 0) {
          final avgNoise = _calibrationSum / _calibrationSamples;
          _dynamicThreshold = (avgNoise * 1.5).clamp(0.01, 0.15);
          debugPrint(
            "VishingAnalyzer (VAD): Calibration done. Threshold: $_dynamicThreshold",
          );
        }
      }
    }

    if (energy > _dynamicThreshold) {
      _isSpeaking = true;
      _silenceBytes = 0;
      _audioBuffer.addAll(chunkBytes);
    } else {
      if (_isSpeaking) {
        _audioBuffer.addAll(chunkBytes);
        _silenceBytes += chunkBytes.length;

        if (_silenceBytes >= _silenceThreshold) {
          _flushBuffer();
          _isSpeaking = false;
          _silenceBytes = 0;
        }
      }
    }

    if (_audioBuffer.length >= _maxBufferLimit) {
      _flushBuffer();
      _isSpeaking = false;
      _silenceBytes = 0;
    }
  }

  void _flushBuffer() {
    if (_audioBuffer.isEmpty) return;
    final bytes = Uint8List.fromList(_audioBuffer);
    _audioBuffer.clear();
    onSentenceReady(bytes);
  }

  double _rmsEnergy(Uint8List pcmBytes) {
    if (pcmBytes.length < 200) return 0.0;
    final byteData = ByteData.sublistView(pcmBytes);
    final sampleCount = pcmBytes.length ~/ 2;
    double toplam = 0.0;
    for (int i = 0; i < sampleCount; i++) {
      final s = byteData.getInt16(i * 2, Endian.little);
      final f = s / 32768.0;
      toplam += f * f;
    }
    return math.sqrt(toplam / sampleCount);
  }
}
