import 'dart:async';
import 'dart:ui';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:path_provider/path_provider.dart';
import 'package:phone_state/phone_state.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wav/wav.dart';
import '../core/constants.dart';
import '../services/websocket_service.dart';
import '../services/api_service.dart';
import '../services/history_service.dart';
import '../services/audio_service.dart';
import '../services/haptic_service.dart';
import '../services/notification_service.dart';

Future<void> initializeBackgroundService() async {
  final service = FlutterBackgroundService();

  const AndroidNotificationChannel channel = AndroidNotificationChannel(
    'vishing_foreground',
    'Vishing Foreground Service',
    description: 'Arka planda kesintisiz ses ve çapraz sinyal analizi sağlar.',
    importance: Importance.low,
  );

  final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
      FlutterLocalNotificationsPlugin();

  await flutterLocalNotificationsPlugin
      .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>()
      ?.createNotificationChannel(channel);

  await service.configure(
    androidConfiguration: AndroidConfiguration(
      onStart: onStart,
      autoStart: true,
      isForegroundMode: true,
      notificationChannelId: 'vishing_foreground',
      initialNotificationTitle: 'Vishing Analyzer',
      initialNotificationContent: 'Arka Planda Hazır Bekliyor',
      foregroundServiceNotificationId: 888,
    ),
    iosConfiguration: IosConfiguration(
      autoStart: false,
      onForeground: onStart,
      onBackground: onIosBackground,
    ),
  );

  if (!await service.isRunning()) {
    await service.startService();
  }
}

@pragma('vm:entry-point')
Future<bool> onIosBackground(ServiceInstance service) async {
  WidgetsFlutterBinding.ensureInitialized();
  DartPluginRegistrant.ensureInitialized();
  return true;
}

@pragma('vm:entry-point')
void onStart(ServiceInstance service) async {
  DartPluginRegistrant.ensureInitialized();
  WidgetsFlutterBinding.ensureInitialized();

  await AppEnv.load(fileName: ".env");

  final WebSocketService wsService = WebSocketService();
  final ApiService apiService = ApiService();
  final NotificationService notificationService = NotificationService();
  await notificationService.initialize();

  AudioService? audioService;
  bool isListening = false;
  bool isForegroundControlling = false;
  String? currentSessionId;
  bool hasAlertedHighRisk = false;
  String latestTranscript = "";
  String latestRiskLevel = "LOW";
  int latestRiskScore = 0;
  String latestReason = "";

  bool recordCalls = false;
  List<double> audioBuffer = [];

  Future<void> triggerHighRiskProtection({
    required int score,
    required String reason,
    required String transcriptText,
    required String triggerSource,
  }) async {
    latestRiskLevel = "HIGH";
    latestRiskScore = score;
    latestReason = reason;

    if (!hasAlertedHighRisk) {
      hasAlertedHighRisk = true;
      await notificationService.showHighRiskAlert();
      await HapticService.playHighRiskAlert();

      final prefs = await SharedPreferences.getInstance();
      final autoNotify = prefs.getBool('auto_notify_trusted_contact') ?? false;
      final name = prefs.getString('trusted_contact_name') ?? "";
      final phone = prefs.getString('trusted_contact_phone') ?? "";
      final fcmToken = prefs.getString('caregiver_fcm_token');

      if (autoNotify && (phone.isNotEmpty || (fcmToken != null && fcmToken.isNotEmpty))) {
        await apiService.triggerEmergencyAlert(
          sessionId: currentSessionId ?? DateTime.now().millisecondsSinceEpoch.toString(),
          riskScore: score,
          reason: reason,
          triggerSource: triggerSource,
          trustedName: name,
          trustedPhone: phone,
          caregiverFcmToken: fcmToken,
        );
      }
    }

    service.invoke('update', {
      "transcript": transcriptText,
      "riskLevel": "HIGH",
      "riskScore": score,
      "reason": reason,
      "isListening": isListening,
    });
  }

  wsService.analysisStream.listen((VishingAnalysisResult data) async {
    if (!isListening || currentSessionId == null) return;

    final prefs = await SharedPreferences.getInstance();
    final isSimpleMode = prefs.getBool('is_simple_mode') ?? false;

    String riskLevel = data.riskLevel;
    if (isSimpleMode && (riskLevel == "MEDIUM" || riskLevel == "HIGH")) {
      riskLevel = "HIGH";
    }

    final full = data.fullTranscriptSoFar;
    final seg = data.segmentTranscript;
    final String transcript = full.isNotEmpty ? full : seg;
    latestTranscript = transcript;
    latestRiskLevel = riskLevel;
    latestRiskScore = data.riskScore;
    latestReason = data.reason;

    if (riskLevel.toUpperCase() == "HIGH") {
      await triggerHighRiskProtection(
        score: data.riskScore,
        reason: data.reason,
        transcriptText: transcript,
        triggerSource: "voice_ai",
      );
      return;
    }

    service.invoke('update', {
      "transcript": transcript,
      "riskLevel": riskLevel,
      "riskScore": data.riskScore,
      "reason": data.reason,
      "isListening": isListening,
    });
  });

  void handleSentence(Uint8List pcmBytes) {
    if (!isListening || currentSessionId == null) return;

    if (recordCalls) {
      final buffer = pcmBytes.buffer;
      final numSamples = pcmBytes.length ~/ 2;
      final samples = Int16List.view(buffer, pcmBytes.offsetInBytes, numSamples);
      for (int i = 0; i < samples.length; i++) {
        audioBuffer.add(samples[i] / 32768.0);
      }
    }

    wsService.sendAudioChunk(pcmBytes);
  }

  void startCallAnalysis() async {
    if (isListening || isForegroundControlling) return;
    
    final prefs = await SharedPreferences.getInstance();
    recordCalls = prefs.getBool('record_calls') ?? false;
    final int selectedAudioSource = prefs.getInt('audio_source') ?? 0;
    audioBuffer.clear();

    currentSessionId = DateTime.now().millisecondsSinceEpoch.toString();
    latestTranscript = "";
    latestRiskLevel = "LOW";
    latestRiskScore = 0;
    latestReason = "";

    wsService.connect(currentSessionId!);
    
    audioService = AudioService(
      onSentenceReady: handleSentence,
      onCaptureError: (code, message) async {
        debugPrint("VishingAnalyzerBg: Audio capture info ($code): $message");
        if (code == "MIC_OCCUPIED") {
          await notificationService.showMicOccupiedWarning();
          service.invoke('update', {
            "type": "mic_occupied",
            "message": message,
            "isListening": true,
          });
        }
      },
      onCrossSignalAlert: (CrossSignalEvent event) async {
        debugPrint("VishingAnalyzerBg: 🚨 Cross-Signal Alert: ${event.reason}");
        final alertLine = "[🚨 ÇAPRAZ SİNYAL] ${event.reason}";
        latestTranscript = latestTranscript.isEmpty
            ? alertLine
            : "$latestTranscript\n$alertLine";

        await triggerHighRiskProtection(
          score: event.riskScore,
          reason: event.reason,
          transcriptText: latestTranscript,
          triggerSource: "cross_signal",
        );
      },
    );
    
    audioService?.forceSpeakerMode();
    notificationService.showSpeakerModeReminder();
    audioService?.start(audioSource: selectedAudioSource);

    HapticService.playStartTick();
    notificationService.showAnalysisStartedNotification();

    isListening = true;
    hasAlertedHighRisk = false;

    service.invoke('update', {
      "transcript": "",
      "riskLevel": "LOW",
      "riskScore": 0,
      "reason": "",
      "isListening": true,
    });
  }

  Future<void> endCallAnalysis() async {
    if (!isListening || currentSessionId == null) return;

    final sid = currentSessionId!;
    await audioService?.stop();
    await audioService?.restoreAudioState();
    await notificationService.cancelAnalysisNotification();
    
    isListening = false;

    service.invoke('update', {
      "isListening": false,
    });

    final data = await wsService.finalizeAndDisconnect(sid);
    
    // Çapraz sinyal ile zaten HIGH yakalandıysa o skoru koru
    final finalRisk = (latestRiskLevel == "HIGH")
        ? "HIGH"
        : (data?.riskLevel ?? latestRiskLevel);
    final finalScore = (latestRiskScore == 100)
        ? 100
        : (data?.riskScore ?? latestRiskScore);
    final finalReason = latestReason.isNotEmpty
        ? latestReason
        : (data?.reason ?? "");
    final finalTranscript = (data != null && data.fullTranscriptSoFar.isNotEmpty)
        ? data.fullTranscriptSoFar
        : latestTranscript;

    currentSessionId = null;
    audioService?.dispose();
    audioService = null;

    String? audioPath;
    if (recordCalls && audioBuffer.isNotEmpty) {
      try {
        final docsDir = await getApplicationDocumentsDirectory();
        final fileName = 'vishing_rec_$sid.wav';
        audioPath = '${docsDir.path}/$fileName';
        
        final channels = [Float64List.fromList(audioBuffer)];
        final wavFile = Wav(channels, 16000);
        await wavFile.writeFile(audioPath);
      } catch (e) {
        debugPrint("VishingAnalyzer: Ses kaydetme hatası: $e");
      }
    }
    
    final prefs = await SharedPreferences.getInstance();
    final lang = prefs.getString('language_code') ?? 'tr';
    String name = lang == 'en' ? "Background Call" : "Arka Plan Çağrısı";
    String desc = lang == 'en' ? "Automatic call analyzed." : "Otomatik arama analiz edildi.";
    
    if (finalRisk == "HIGH") {
      desc = lang == 'en'
          ? "High-risk vishing (phishing) attempt."
          : "Yüksek riskli vishing (oltalama) girişimi.";
    } else if (finalRisk == "MEDIUM") {
      desc = lang == 'en'
          ? "Suspicious financial words detected."
          : "Şüpheli finansal kelimeler tespit edildi.";
    }

    await HistoryService().saveCallLog(
      name: name,
      risk: finalRisk,
      desc: finalReason.isNotEmpty ? finalReason : desc,
      audioPath: audioPath,
    );

    service.invoke('update', {
      "transcript": finalTranscript,
      "riskLevel": finalRisk,
      "riskScore": finalScore,
      "reason": finalReason,
      "audioPath": audioPath,
      "isListening": false,
    });
  }

  // Ön plan (CallStreamPage) aktif olduğunda çift oturum çakışmasını engeller
  service.on('setForegroundControlling').listen((event) {
    if (event != null && event.containsKey('active')) {
      isForegroundControlling = event['active'] == true;
    }
  });

  service.on('startListening').listen((event) {
    startCallAnalysis();
  });

  service.on('stopListening').listen((event) {
    endCallAnalysis();
  });

  if (service is AndroidServiceInstance) {
    service.on('setAsForeground').listen((event) {
      service.setAsForegroundService();
    });

    service.on('setAsBackground').listen((event) {
      service.setAsBackgroundService();
    });
  }

  service.on('stopService').listen((event) {
    wsService.dispose();
    service.stopSelf();
  });

  AudioService.voipCallEvents.listen((event) async {
    if (isForegroundControlling) return;
    if (event is String) {
      final parts = event.split(':');
      if (parts.length == 2) {
        final action = parts[0];
        final prefs = await SharedPreferences.getInstance();
        final isProtectionActive = prefs.getBool('is_protection_active') ?? true;

        if (action == 'START') {
          if (isProtectionActive && !isListening) {
            startCallAnalysis();
          }
        } else if (action == 'END') {
          if (isListening) {
            await endCallAnalysis();
          }
        }
      }
    }
  });

  if (Platform.isAndroid) {
    PhoneState.stream.listen((event) async {
      if (isForegroundControlling) return;
      if (event.status == PhoneStateStatus.CALL_ENDED) {
        await endCallAnalysis();
      } else if (event.status == PhoneStateStatus.CALL_INCOMING ||
          event.status == PhoneStateStatus.CALL_STARTED) {
        final prefs = await SharedPreferences.getInstance();
        final isProtectionActive = prefs.getBool('is_protection_active') ?? true;
        if (!isProtectionActive) return;

        final mode = prefs.getString('analysis_mode') ?? 'all';
        bool shouldAnalyze = false;

        switch (mode) {
          case 'all':
            shouldAnalyze = true;
            break;
          case 'incoming':
            if (event.status == PhoneStateStatus.CALL_INCOMING) {
              shouldAnalyze = true;
            }
            break;
          case 'outgoing':
            if (event.status == PhoneStateStatus.CALL_STARTED) {
              shouldAnalyze = true;
            }
            break;
          case 'unknown':
            shouldAnalyze = true;
            break;
        }

        if (shouldAnalyze) {
          startCallAnalysis();
        }
      }
    });
  }
}
