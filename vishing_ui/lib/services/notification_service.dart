import 'dart:ui';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;

  final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();

  NotificationService._internal();

  Future<void> initialize() async {
    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    
    const DarwinInitializationSettings initializationSettingsIOS = DarwinInitializationSettings();

    const InitializationSettings initializationSettings = InitializationSettings(
      android: initializationSettingsAndroid,
      iOS: initializationSettingsIOS,
    );

    await _notificationsPlugin.initialize(
      settings: initializationSettings,
    );
  }

  Future<String> _getLang() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString('language_code') ?? 'tr';
    } catch (_) {
      return 'tr';
    }
  }

  /// Sessiz bildirim: Sistem analizi başladı.
  Future<void> showAnalysisStartedNotification() async {
    final lang = await _getLang();
    final isTr = lang == 'tr';

    final channelName = isTr ? 'Canlı Analiz Durumu' : 'Live Analysis Status';
    final channelDesc = isTr 
        ? 'Telefon görüşmesi sırasında analizin çalıştığını gösterir.'
        : 'Shows that analysis is running during phone call.';
    
    final title = isTr ? 'Vishing Analyzer Devrede' : 'Vishing Analyzer Active';
    final body = isTr 
        ? 'Güvenlik analizi arka planda çalışıyor...'
        : 'Security analysis is running in the background...';

    final AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
      'vishing_live_channel',
      channelName,
      channelDescription: channelDesc,
      importance: Importance.low,
      priority: Priority.low,
      ongoing: true,
      icon: '@mipmap/ic_launcher',
    );

    final NotificationDetails platformDetails = NotificationDetails(android: androidDetails);

    await _notificationsPlugin.show(
      id: 0,
      title: title,
      body: body,
      notificationDetails: platformDetails,
    );
  }

  /// Uyarı bildirimi: Yüksek risk tespit edildi! Sesli ve titreşimli
  Future<void> showHighRiskAlert() async {
    final lang = await _getLang();
    final isTr = lang == 'tr';

    final channelName = isTr ? 'Güvenlik Uyarıları' : 'Security Alerts';
    final channelDesc = isTr ? 'Kimlik avı tespiti uyarıları' : 'Voice phishing detection alerts';
    final title = isTr ? '🚨 KİMLİK AVI RİSKİ!' : '🚨 VOICE PHISHING RISK!';
    final body = isTr 
        ? 'Görüşülen kişinin şüpheli ifadeleri (vishing) tespit edildi.'
        : 'Suspicious phrases (vishing) from the caller were detected.';

    final AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
      'vishing_alert_channel',
      channelName,
      channelDescription: channelDesc,
      importance: Importance.max,
      priority: Priority.max,
      color: const Color(0xFFFF3B30),
      icon: '@mipmap/ic_launcher',
      enableVibration: true,
      playSound: true,
    );

    final NotificationDetails platformDetails = NotificationDetails(android: androidDetails);

    await _notificationsPlugin.show(
      id: 1,
      title: title,
      body: body,
      notificationDetails: platformDetails,
    );
  }

  /// Çağrı bittiğinde sessiz bildirimi kaldırır.
  Future<void> cancelAnalysisNotification() async {
    await _notificationsPlugin.cancel(id: 0);
  }

  /// GSM Çağrısı başladığında Hoparlörü Açın hatırlatması
  Future<void> showSpeakerModeReminder() async {
    final lang = await _getLang();
    final isTr = lang == 'tr';

    final channelName = isTr ? 'Arama Hatırlatıcıları' : 'Call Reminders';
    final channelDesc = isTr ? 'Hoparlör açma gibi hatırlatmalar' : 'Reminders like turning on speaker';
    final title = isTr ? 'Hoparlörü Açın' : 'Turn on Speaker';
    final body = isTr 
        ? 'Etkili analiz için lütfen telefonun hoparlörünü açın.'
        : 'Please turn on the speaker for effective analysis.';

    final AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
      'vishing_reminder_channel',
      channelName,
      channelDescription: channelDesc,
      importance: Importance.high,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
    );
    final NotificationDetails platformDetails = NotificationDetails(android: androidDetails);
    await _notificationsPlugin.show(
      id: 2,
      title: title,
      body: body,
      notificationDetails: platformDetails,
    );
  }

  /// VoIP Çağrısı tespit edildiğinde FullScreenIntent / Popup uyarısı
  Future<void> showVoipAnalysisPopup(String appName) async {
    final lang = await _getLang();
    final isTr = lang == 'tr';

    final channelName = isTr ? 'VoIP Analiz Uyarıları' : 'VoIP Analysis Alerts';
    final channelDesc = isTr 
        ? 'WhatsApp, Telegram vb. aramalar için analiz başlatma uyarısı'
        : 'Analysis start warning for WhatsApp, Telegram etc. calls';

    String displayName = isTr ? "Uygulama" : "Application";
    if (appName.contains("whatsapp")) displayName = "WhatsApp";
    if (appName.contains("telegram")) displayName = "Telegram";
    if (appName.contains("discord")) displayName = "Discord";

    final title = isTr ? 'VoIP Çağrısı Algılandı' : 'VoIP Call Detected';
    final body = isTr 
        ? '$displayName araması başladı. Analiz başlatılsın mı? (Açmak için dokunun)'
        : '$displayName call started. Start analysis? (Tap to open)';

    final AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
      'vishing_voip_channel',
      channelName,
      channelDescription: channelDesc,
      importance: Importance.max,
      priority: Priority.max,
      fullScreenIntent: true,
      icon: '@mipmap/ic_launcher',
    );
    final NotificationDetails platformDetails = NotificationDetails(android: androidDetails);
    
    await _notificationsPlugin.show(
      id: 3,
      title: title,
      body: body,
      notificationDetails: platformDetails,
    );
  }

  /// VoIP Arama Algılandı ama Mikrofon Meşgulse Uyarı Bildirimi
  Future<void> showMicOccupiedWarning() async {
    final lang = await _getLang();
    final isTr = lang == 'tr';

    final title = isTr ? "Mikrofon Engellendi" : "Microphone Blocked";
    final body = isTr
        ? "VoIP araması algılandı ancak mikrofon başka bir uygulama tarafından kullanılıyor. Kayıt devre dışı."
        : "VoIP call detected but microphone is occupied by another app. Recording disabled.";

    const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
      'vishing_warning_channel',
      'Security Warnings',
      channelDescription: 'Microphone and resource block warnings',
      importance: Importance.high,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
    );
    const NotificationDetails platformDetails = NotificationDetails(android: androidDetails);
    await _notificationsPlugin.show(
      id: 4,
      title: title,
      body: body,
      notificationDetails: platformDetails,
    );
  }
}
