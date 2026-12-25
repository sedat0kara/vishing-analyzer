import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:path_provider/path_provider.dart';
import 'package:phone_state/phone_state.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wav/wav.dart';
import 'package:provider/provider.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/settings_provider.dart';
import '../services/api_service.dart';
import '../services/websocket_service.dart';
import '../services/audio_service.dart';
import '../services/haptic_service.dart';
import '../services/history_service.dart';
import '../services/notification_service.dart';
import '../widgets/risk_indicator.dart';
import '../widgets/status_orb.dart';
import '../widgets/transcript_box.dart';
import '../l10n/app_localizations.dart';

class CallStreamPage extends StatefulWidget {
  const CallStreamPage({super.key});

  @override
  State<CallStreamPage> createState() => _CallStreamPageState();
}

class _CallStreamPageState extends State<CallStreamPage>
    with WidgetsBindingObserver {
  bool listening = false;
  bool isCrossSignalStandby = false;
  String? sessionId;
  String transcript = "";
  String riskLevel = "LOW";
  int riskScore = 0;
  String riskReason = "";

  bool _recordCalls = false;
  final List<double> _audioBuffer = [];

  final WebSocketService _wsService = WebSocketService();
  final ApiService _apiService = ApiService();
  late AudioService _audioService;
  StreamSubscription<PhoneState>? _phoneStateSubscription;
  StreamSubscription<dynamic>? _voipSubscription;
  StreamSubscription<VishingAnalysisResult>? _wsAnalysisSubscription;
  StreamSubscription<Map<String, dynamic>?>? _bgUpdateSubscription;
  final NotificationService _notificationService = NotificationService();

  // Elder Safety Variables
  final FlutterTts _flutterTts = FlutterTts();
  bool _hasTriggeredAlert = false;
  bool _isWarningOverlayShowing = false;
  bool _isEmergencyCooldown = false;
  AudioPlayer? _emergencyAudioPlayer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _setForegroundControlling(true);

    _notificationService.initialize();
    _wsAnalysisSubscription =
        _wsService.analysisStream.listen(_onAnalysisResult);

    // Arka plan servisinden gelen güncellemeleri de tek merkezden dinle
    _bgUpdateSubscription =
        FlutterBackgroundService().on('update').listen(_onBackgroundUpdate);

    _audioService = AudioService(
      onSentenceReady: _onSentenceReady,
      onCaptureError: (code, message) {
        debugPrint("CallStreamPage: capture status ($code): $message");
        if (code == "MIC_OCCUPIED" && mounted) {
          setState(() {
            isCrossSignalStandby = true;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                Localizations.localeOf(context).languageCode == 'en'
                    ? "Microphone is occupied by system. Cross-Signal protection is active."
                    : (message.isNotEmpty
                        ? message
                        : "Mikrofon sistem tarafından meşgul, Çapraz Sinyal koruması devrede"),
              ),
              backgroundColor: Colors.orangeAccent.shade700,
              behavior: SnackBarBehavior.floating,
              duration: const Duration(seconds: 5),
            ),
          );
        }
      },
      onCrossSignalAlert: _onCrossSignalAlert,
    );
    _requestPermissions();

    // Uygulama açıkken (foreground) VoIP araması gelirse Alert göster
    _voipSubscription = AudioService.voipCallEvents.listen((event) {
      if (event is String && mounted) {
        final parts = event.split(':');
        if (parts.length == 2) {
          final action = parts[0];
          final pkg = parts[1];
          if (action == 'START' && !listening) {
            _showVoipDialog(pkg);
          } else if (action == 'END' && listening) {
            _finalizeSession();
          }
        }
      }
    });
  }

  void _setForegroundControlling(bool active) {
    try {
      FlutterBackgroundService()
          .invoke('setForegroundControlling', {'active': active});
    } catch (_) {}
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _setForegroundControlling(true);
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      // Eğer ön planda aktif bir dinleme yoksa kontrolü arka plan servisine bırak
      if (!listening) {
        _setForegroundControlling(false);
      }
    }
  }

  void _onBackgroundUpdate(Map<String, dynamic>? event) {
    if (event == null || !mounted || listening) return;

    if (event['type'] == 'mic_occupied') {
      setState(() {
        isCrossSignalStandby = true;
      });
      return;
    }

    setState(() {
      if (event.containsKey('transcript')) {
        transcript = (event['transcript'] ?? '').toString();
      }
      if (event.containsKey('riskLevel')) {
        riskLevel = (event['riskLevel'] ?? 'LOW').toString();
      }
      if (event.containsKey('riskScore')) {
        riskScore = (event['riskScore'] is num)
            ? (event['riskScore'] as num).toInt()
            : 0;
      }
      if (event.containsKey('reason')) {
        riskReason = (event['reason'] ?? '').toString();
      }
    });
  }

  /// Çapraz Sinyal (Cross-Signal) %100 Risk Tetikleyicisi
  void _onCrossSignalAlert(CrossSignalEvent event) {
    if (!mounted) return;

    final alertLine = "[🚨 ÇAPRAZ SİNYAL] ${event.reason}";
    setState(() {
      riskScore = event.riskScore;
      riskLevel = "HIGH";
      riskReason = event.reason;
      transcript =
          transcript.isEmpty ? alertLine : "$transcript\n$alertLine";
    });

    _handleHighRiskEscalation(triggerSource: "cross_signal");
  }

  void _handleHighRiskEscalation({String triggerSource = "voice_ai"}) {
    _notificationService.showHighRiskAlert();
    HapticService.playHighRiskAlert();

    final settingsProvider =
        Provider.of<SettingsProvider>(context, listen: false);
    final isSimpleMode = settingsProvider.isSimpleModeEnabled;

    if (settingsProvider.autoNotifyTrustedContact &&
        settingsProvider.trustedContactPhone.isNotEmpty) {
      _dispatchEmergencyAlert(
        name: settingsProvider.trustedContactName,
        phone: settingsProvider.trustedContactPhone,
        triggerSource: triggerSource,
      );
    }

    if (isSimpleMode && !_hasTriggeredAlert) {
      _hasTriggeredAlert = true;

      final l10n = AppLocalizations.of(context)!;
      _speakWarning(
        l10n.alertVoiceWarning,
        Localizations.localeOf(context).languageCode,
      );

      _showFullScreenWarning(context);
    }
  }

  void _showVoipDialog(String appName) {
    final l10n = AppLocalizations.of(context)!;
    String displayName =
        Localizations.localeOf(context).languageCode == 'en'
            ? "Application"
            : "Uygulama";
    if (appName.contains("whatsapp")) displayName = "WhatsApp";
    if (appName.contains("telegram")) displayName = "Telegram";
    if (appName.contains("discord")) displayName = "Discord";

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: Theme.of(context).colorScheme.surface,
        title: Text(l10n.callStreamVoipDetected),
        content: Text(l10n.callStreamVoipContent(displayName)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l10n.settingsCancel),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _startListening();
            },
            child: Text(l10n.callStreamStart),
          ),
        ],
      ),
    );
  }

  Future<void> _requestPermissions() async {
    final hasPhonePermission = await Permission.phone.isGranted;

    await _checkAccessibility();

    if (hasPhonePermission) {
      _initPhoneStateListener();
    }
  }

  void _initPhoneStateListener() {
    _phoneStateSubscription = PhoneState.stream.listen((event) {
      if (event.status == PhoneStateStatus.CALL_INCOMING ||
          event.status == PhoneStateStatus.CALL_STARTED) {
        if (!listening) _startListening();
      } else if (event.status == PhoneStateStatus.CALL_ENDED) {
        if (listening) _finalizeSession();
      }
    });
  }

  Future<void> _checkAccessibility() async {
    final bool isEnabled = await _audioService.checkAccessibilityPermission();
    if (!isEnabled && mounted) {
      final l10n = AppLocalizations.of(context)!;
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          backgroundColor: Theme.of(context).colorScheme.surface,
          title: Text(l10n.onboardingPermRequired),
          content: Text(l10n.onboardingPermDesc),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(l10n.settingsCancel),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                _audioService.openAccessibilitySettings();
              },
              child: Text(l10n.onboardingBtnSettings),
            ),
          ],
        ),
      );
    }
  }

  // ───────── Dinleme Fonksiyonları ─────────

  void _onSentenceReady(Uint8List pcmBytes) {
    if (!listening || sessionId == null) return;

    if (_recordCalls) {
      final buffer = pcmBytes.buffer;
      final numSamples = pcmBytes.length ~/ 2;
      final samples =
          Int16List.view(buffer, pcmBytes.offsetInBytes, numSamples);
      for (int i = 0; i < samples.length; i++) {
        _audioBuffer.add(samples[i] / 32768.0);
      }
    }

    _wsService.sendAudioChunk(pcmBytes);
  }

  Future<void> _speakWarning(String text, String langCode) async {
    try {
      await _flutterTts.setLanguage(langCode);
      await _flutterTts.setVolume(1.0);
      await _flutterTts.setSpeechRate(0.45);
      await _flutterTts.speak(text);
    } catch (e) {
      debugPrint("TTS speak warning error: $e");
    }
  }

  /// [FAZ 4] Sahte _sendSimulatedSms kaldırıldı.
  /// Backend üzerinden gerçek Netgsm / Twilio SMS ve FCM Push Notification tetikler.
  Future<void> _dispatchEmergencyAlert({
    required String name,
    required String phone,
    required String triggerSource,
    bool force = false,
  }) async {
    final activeSid =
        sessionId ?? DateTime.now().millisecondsSinceEpoch.toString();

    final result = await _apiService.triggerEmergencyAlert(
      sessionId: activeSid,
      riskScore: riskScore > 0 ? riskScore : 100,
      reason: riskReason.isNotEmpty
          ? riskReason
          : "Yüksek riskli telefon dolandırıcılığı tespit edildi.",
      triggerSource: triggerSource,
      trustedName: name,
      trustedPhone: phone,
      force: force,
    );

    if (!mounted) return;
    if (result != null && result['status'] != 'deduplicated_client') {
      final l10n = AppLocalizations.of(context)!;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.sms_rounded, color: Colors.white),
              const SizedBox(width: 8),
              Expanded(child: Text(l10n.alertSmsSent(name))),
            ],
          ),
          backgroundColor: Colors.green,
          duration: const Duration(seconds: 5),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _triggerEmergencyAction(String phoneNumber) async {
    final settingsProvider =
        Provider.of<SettingsProvider>(context, listen: false);
    final trustedName = settingsProvider.trustedContactName;
    final trustedPhone = settingsProvider.trustedContactPhone;

    // 1) Çevrimdışı (Offline) Yerel Acil Durum Alarmı (assets/sounds/alarm.wav)
    try {
      _emergencyAudioPlayer ??= AudioPlayer();
      await _emergencyAudioPlayer!.setReleaseMode(ReleaseMode.loop);
      await _emergencyAudioPlayer!.play(AssetSource('sounds/alarm.wav'));
    } catch (e) {
      debugPrint("Emergency Alarm Sound Error (Fallback to TTS): $e");
      await _flutterTts.setPitch(1.5);
      await _flutterTts.setSpeechRate(0.6);
      await _flutterTts.speak("Tehlike! Lütfen aramayı derhal kapatın!");
    }

    // 2) Backend üzerinden gerçek Acil Durum SMS / FCM Push Bildirimi
    await _dispatchEmergencyAlert(
      name: trustedName,
      phone: trustedPhone,
      triggerSource: isCrossSignalStandby ? "cross_signal" : "voice_ai",
    );

    // 3) Telefon Arama Ekranını Aç
    if (phoneNumber.isNotEmpty) {
      final Uri launchUri = Uri(
        scheme: 'tel',
        path: phoneNumber,
      );
      if (await canLaunchUrl(launchUri)) {
        await launchUrl(launchUri);
      }
    }
  }

  void _showFullScreenWarning(BuildContext context) {
    if (_isWarningOverlayShowing) return;
    _isWarningOverlayShowing = true;
    final l10n = AppLocalizations.of(context)!;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        final settingsProvider =
            Provider.of<SettingsProvider>(context, listen: false);
        return StatefulBuilder(
          builder: (context, dialogState) {
            return PopScope(
              canPop: false,
              child: Dialog.fullscreen(
                backgroundColor: const Color(0xFFFF3B30),
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.all(32.0),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Animate(
                          effects: const [
                            FadeEffect(duration: Duration(milliseconds: 500)),
                            ScaleEffect(
                              begin: Offset(0.8, 0.8),
                              end: Offset(1.2, 1.2),
                              duration: Duration(milliseconds: 500),
                            ),
                          ],
                          onPlay: (controller) =>
                              controller.repeat(reverse: true),
                          child: const Icon(
                            Icons.warning_rounded,
                            size: 120,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 32),
                        Text(
                          l10n.alertFullscreenTitle,
                          style: const TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                            letterSpacing: 1.5,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 24),
                        Text(
                          l10n.alertFullscreenBody,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                            height: 1.5,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 48),
                        ElevatedButton.icon(
                          onPressed: _isEmergencyCooldown
                              ? null
                              : () async {
                                  dialogState(() {
                                    _isEmergencyCooldown = true;
                                  });
                                  await _triggerEmergencyAction(
                                    settingsProvider.trustedContactPhone,
                                  );
                                  Timer(const Duration(seconds: 10), () {
                                    if (mounted) {
                                      setState(() {
                                        _isEmergencyCooldown = false;
                                      });
                                      dialogState(() {
                                        _isEmergencyCooldown = false;
                                      });
                                    }
                                  });
                                },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: const Color(0xFFFF3B30),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 40,
                              vertical: 20,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            elevation: 8,
                          ),
                          icon: _isEmergencyCooldown
                              ? const SizedBox(
                                  width: 24,
                                  height: 24,
                                  child: CircularProgressIndicator(
                                    color: Color(0xFFFF3B30),
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.phone_in_talk_rounded, size: 28),
                          label: Text(
                            _isEmergencyCooldown
                                ? "Bekleyin..."
                                : "🔴 ACİL DURUMU ETKİNLEŞTİR",
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton.icon(
                          onPressed: () {
                            _isWarningOverlayShowing = false;
                            _flutterTts.stop();
                            if (_emergencyAudioPlayer != null) {
                              _emergencyAudioPlayer!.stop();
                            }
                            Navigator.pop(ctx);
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor:
                                Colors.white.withValues(alpha: 0.2),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 30,
                              vertical: 15,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          icon: const Icon(Icons.close_rounded, size: 24),
                          label: Text(
                            l10n.alertFullscreenClose,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _onAnalysisResult(VishingAnalysisResult result) {
    if (!mounted || !listening) return;

    final settingsProvider =
        Provider.of<SettingsProvider>(context, listen: false);
    final isSimpleMode = settingsProvider.isSimpleModeEnabled;

    final newRisk = result.riskLevel;
    String finalRisk = newRisk;

    if (isSimpleMode && (newRisk == "MEDIUM" || newRisk == "HIGH")) {
      finalRisk = "HIGH";
    }

    // Çapraz sinyal ile zaten HIGH (100) yakalanmışsa düşürme
    if (riskScore == 100 && riskLevel == "HIGH") {
      finalRisk = "HIGH";
    }

    setState(() {
      final full = result.fullTranscriptSoFar;
      final seg = result.segmentTranscript;

      if (full.isNotEmpty) {
        transcript = full;
      } else if (seg.isNotEmpty) {
        transcript = ("$transcript $seg").trim();
      }

      if (riskScore < 100) {
        riskScore = result.riskScore;
        riskReason = result.reason;
      }
      riskLevel = finalRisk;
    });

    if (finalRisk.toUpperCase() == "HIGH") {
      _handleHighRiskEscalation();
    }
  }

  void _startListening() async {
    if (listening) return;
    _setForegroundControlling(true);

    final prefs = await SharedPreferences.getInstance();
    final int selectedAudioSource = prefs.getInt('audio_source') ?? 0;
    _recordCalls = prefs.getBool('record_calls') ?? false;
    _audioBuffer.clear();

    sessionId = DateTime.now().millisecondsSinceEpoch.toString();
    _wsService.connect(sessionId!);

    await _audioService.forceSpeakerMode();
    _notificationService.showSpeakerModeReminder();

    _audioService.start(audioSource: selectedAudioSource);

    HapticService.playStartTick();
    _notificationService.showAnalysisStartedNotification();

    setState(() {
      listening = true;
      isCrossSignalStandby = false;
      transcript = "";
      riskLevel = "LOW";
      riskScore = 0;
      riskReason = "";
      _hasTriggeredAlert = false;
    });
  }

  Future<void> _finalizeSession() async {
    if (!listening || sessionId == null) return;

    final sid = sessionId!;
    final previousRiskLevel = riskLevel;
    final previousRiskScore = riskScore;
    final previousReason = riskReason;
    final previousTranscript = transcript;

    await _audioService.stop();
    await _audioService.restoreAudioState();
    await _notificationService.cancelAnalysisNotification();
    await _emergencyAudioPlayer?.stop();

    setState(() {
      listening = false;
      isCrossSignalStandby = false;
    });

    final data = await _wsService.finalizeAndDisconnect(sid);

    if (!mounted) {
      sessionId = null;
      return;
    }

    if (data != null) {
      setState(() {
        if (data.fullTranscriptSoFar.isNotEmpty) {
          transcript = data.fullTranscriptSoFar;
        }
        if (previousRiskLevel == "HIGH" && previousRiskScore == 100) {
          riskLevel = "HIGH";
          riskScore = 100;
          riskReason = previousReason;
        } else {
          riskLevel = data.riskLevel;
          riskScore = data.riskScore;
          riskReason = data.reason;
        }
      });
    } else {
      setState(() {
        transcript = previousTranscript;
      });
    }

    final l10n = AppLocalizations.of(context)!;
    String desc = l10n.historySafeCall;
    if (riskLevel == "HIGH") {
      desc = riskReason.isNotEmpty ? riskReason : l10n.historyVishingCall;
    } else if (riskLevel == "MEDIUM") {
      desc = riskReason.isNotEmpty ? riskReason : l10n.historySuspiciousCall;
    }

    String? audioPath;
    if (_recordCalls && _audioBuffer.isNotEmpty) {
      try {
        final docsDir = await getApplicationDocumentsDirectory();
        final fileName = 'vishing_rec_$sid.wav';
        audioPath = '${docsDir.path}/$fileName';

        final channels = [Float64List.fromList(_audioBuffer)];
        final wavFile = Wav(channels, 16000);
        await wavFile.writeFile(audioPath);
      } catch (e) {
        debugPrint("VishingAnalyzer: Ses kaydetme hatası: $e");
      }
    }

    await HistoryService().saveCallLog(
      name: l10n.historyManualTest,
      risk: riskLevel,
      desc: desc,
      audioPath: audioPath,
    );

    sessionId = null;
  }

  void _debugToggleListening() {
    if (listening) {
      _finalizeSession();
    } else {
      _startListening();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _setForegroundControlling(false);
    _phoneStateSubscription?.cancel();
    _voipSubscription?.cancel();
    _wsAnalysisSubscription?.cancel();
    _bgUpdateSubscription?.cancel();
    _wsService.dispose();
    _audioService.dispose();
    _flutterTts.stop();
    _emergencyAudioPlayer?.stop();
    _emergencyAudioPlayer?.dispose();
    super.dispose();
  }

  // ───────── UI ─────────

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final settingsProvider = context.watch<SettingsProvider>();
    final isSimpleMode = settingsProvider.isSimpleModeEnabled;
    final double scale = isSimpleMode ? 1.3 : 1.0;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          l10n.callStreamTitle,
          style: TextStyle(fontSize: 20 * scale),
        ),
        centerTitle: false,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Column(
            children: [
              // Üst Bölüm: Risk Kalkanı
              RiskIndicator(riskLevel: riskLevel),

              if (isCrossSignalStandby) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: Colors.orangeAccent.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: Colors.orangeAccent.withValues(alpha: 0.6),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.shield_rounded,
                        color: Colors.orangeAccent,
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          "Mikrofon sistem tarafından meşgul — Çapraz Sinyal (Banka & OTP) Kalkanı aktif",
                          style: TextStyle(
                            fontSize: 12 * scale,
                            fontWeight: FontWeight.w600,
                            color: Colors.orangeAccent,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 24),

              // Orta Bölüm: Canlı Transkript (Esnek alan)
              Expanded(
                child: TranscriptBox(
                  transcript: transcript,
                  isListening: listening,
                ),
              ),

              const SizedBox(height: 24),

              // Alt Bölüm: Sistem Dinleme Durumu (Radar)
              GestureDetector(
                onLongPress: _debugToggleListening,
                child: StatusOrb(isListening: listening),
              ),

              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}
