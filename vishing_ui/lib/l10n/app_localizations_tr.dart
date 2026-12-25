// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Turkish (`tr`).
class AppLocalizationsTr extends AppLocalizations {
  AppLocalizationsTr([String locale = 'tr']) : super(locale);

  @override
  String get onboardingTitle1 => 'Canlı Koruma';

  @override
  String get onboardingDesc1 =>
      'Telefon dolandırıcılığı (Vishing) çağrılarına karşı arka planda sizi sürekli korur.';

  @override
  String get onboardingTitle2 => 'Sistem Güvenlik Skoru';

  @override
  String get onboardingDesc2 =>
      'Güvenlik skoru, taranan temiz çağrılar ile engellenen tehditlerin oranını gösterir. Yeşil bölge güvende olduğunuzu belirtir.';

  @override
  String get onboardingTitle3 => 'Sürekli Analiz';

  @override
  String get onboardingDesc3 =>
      'Maliyet, kredi kartı veya dolandırıcılık teşebbüsü içeren konuşmaları kelime kelime yakalar ve anında uyarır.';

  @override
  String get onboardingTitle4 => 'Önemli Uyarılar';

  @override
  String get onboardingDesc4 =>
      'Uygulama arka planda casusluk yapmaz. Karşı tarafın sesi için telefonu HOPARLÖRE almanız şiddetle önerilir. Kesintisiz koruma için Pil Optimizasyonunu kapatın.';

  @override
  String get onboardingTitle5 => 'İzinler Gerekli';

  @override
  String get onboardingDesc5 =>
      'Sizi koruyabilmemiz için Mikrofon, Telefon ve Bildirim izinlerine ihtiyacımız var. Verileriniz tamamen cihazınızda kalır.';

  @override
  String get onboardingNext => 'İleri';

  @override
  String get onboardingStart => 'İzin Ver & Başla';

  @override
  String get onboardingPermRequired => 'Erişilebilirlik İzni Gerekli';

  @override
  String get onboardingPermDesc =>
      'Karşı tarafın sesini de analiz edebilmek için uygulamanın Android Erişilebilirlik ayarlarına ihtiyacı vardır. Lütfen ayarlara gidip \'Vishing Analyzer\' servisini aktif hale getirin.';

  @override
  String get onboardingBtnCancel => 'İptal';

  @override
  String get onboardingBtnSettings => 'Ayarlara Git';

  @override
  String get dashboardTitle => 'AI Control Center';

  @override
  String get dashboardSecurityScore => 'Sistem Güvenlik Skoru';

  @override
  String get dashboardProtectionActive => 'Güvenlik Aktif';

  @override
  String get dashboardActionRequired => 'Dikkat Gerekiyor';

  @override
  String get dashboardCriticalRisk => 'Kritik Risk';

  @override
  String dashboardScannedClean(String count) {
    return 'Taranan $count çağrı temiz';
  }

  @override
  String dashboardThreatsBlockedSub(String count) {
    return '$count tehdit engellendi';
  }

  @override
  String get dashboardScannedToday => 'Bugün Taranan';

  @override
  String get dashboardThreatsBlocked => 'Engellenen Tehditler';

  @override
  String get dashboardRecentIncidents => 'Son Olaylar';

  @override
  String get dashboardNoIncidents => 'Henüz olay kaydedilmedi.';

  @override
  String get dashboardSafe => 'GÜVENLİ';

  @override
  String get dashboardHighRisk => 'YÜKSEK RİSK';

  @override
  String get dashboardWarning => 'UYARI';

  @override
  String get dashboardListen => 'Dinle';

  @override
  String get dashboardLiveAnalysis => 'CANLI ANALİZ SÜRÜYOR';

  @override
  String get dashboardListeningPatterns => 'Ses kalıpları dinleniyor...';

  @override
  String get settingsTitle => 'Ayarlar';

  @override
  String get settingsAppearanceAndLanguage => 'Görünüm ve Dil';

  @override
  String get settingsLanguageSelection => 'Dil Seçimi / Language';

  @override
  String get settingsDarkMode => 'Koyu Tema';

  @override
  String get settingsDarkModeDesc => 'Göz yormayan karanlık arayüz.';

  @override
  String get settingsSecurity => 'Güvenlik';

  @override
  String get settingsAppLock => 'Uygulama Kilidi (PIN)';

  @override
  String get settingsPinActive => 'PIN aktif. Kapatmak için dokunun.';

  @override
  String get settingsPinInactive => 'PIN belirlemek için dokunun.';

  @override
  String get settingsPinRemoved => 'Uygulama kilidi kaldırıldı.';

  @override
  String get settingsProtectionSettings => 'Koruma Ayarları';

  @override
  String get settingsCallsToAnalyze => 'Analiz Edilecek Çağrılar';

  @override
  String get settingsAnalyzeAll => 'Tüm Aramaları Analiz Et';

  @override
  String get settingsAnalyzeIncoming => 'Sadece Gelen Aramalar';

  @override
  String get settingsAnalyzeOutgoing => 'Sadece Giden Aramalar';

  @override
  String get settingsAnalyzeUnknown => 'Bilinmeyen Numaralar';

  @override
  String get settingsCallRecorder => 'Çağrıları Kaydet (Call Recorder)';

  @override
  String get settingsCallRecorderDesc =>
      'Analiz edilen sesleri cihaza (.wav) olarak kaydeder.';

  @override
  String get settingsAudioSource => 'Ses Kaynağı';

  @override
  String get settingsAudioSourceDefault => 'Varsayılan Mikrofon (Default)';

  @override
  String get settingsAudioSourceMic => 'Mikrofon (Mic)';

  @override
  String get settingsAudioSourceCall => 'Telefon Görüşmesi (Call)';

  @override
  String get settingsDataAndPrivacy => 'Veri ve Gizlilik';

  @override
  String get settingsClearHistory => 'Geçmişi Temizle';

  @override
  String get settingsClearHistoryDesc =>
      'Önceki analiz kayıtları cihazınızdan tamamen silinir.';

  @override
  String get settingsClearHistoryDialogTitle => 'Geçmişi Sil';

  @override
  String get settingsClearHistoryDialogContent =>
      'Tüm çağrı analiz kayıtları silinecek. Bu işlem geri alınamaz. Emin misiniz?';

  @override
  String get settingsCancel => 'İptal';

  @override
  String get settingsDelete => 'Sil';

  @override
  String get settingsHistoryClearedSuccess =>
      'Geçmiş başarıyla temizlendi. Görmek için Panel\'i yenileyin.';

  @override
  String get settingsAbout => 'Hakkında';

  @override
  String get settingsVersionInfo => 'Sürüm Bilgisi';

  @override
  String get settingsVersionDesc =>
      'Vishing Live Analyzer v1.0.0 (Bitirme Projesi)';

  @override
  String get settingsFilterUpdated => 'Kayıt filtresi güncellendi.';

  @override
  String get callStreamTitle => 'Vishing Live Analyzer';

  @override
  String get callStreamVoipDetected => 'VoIP Çağrısı Algılandı';

  @override
  String callStreamVoipContent(String appName) {
    return '$appName üzerinden arama yapılıyor. Analizi başlatmak ister misiniz?';
  }

  @override
  String get callStreamStart => 'Başlat';

  @override
  String get navDashboard => 'Panel';

  @override
  String get navLiveScan => 'Canlı Tarama';

  @override
  String get navSettings => 'Ayarlar';

  @override
  String get threatChartTitle => 'Tehdit Aktivitesi (7 Gün)';

  @override
  String threatChartTooltip(String count) {
    return '$count Tehdit';
  }

  @override
  String get dayMon => 'Pzt';

  @override
  String get dayTue => 'Sal';

  @override
  String get dayWed => 'Çar';

  @override
  String get dayThu => 'Per';

  @override
  String get dayFri => 'Cum';

  @override
  String get daySat => 'Cmt';

  @override
  String get daySun => 'Paz';

  @override
  String get riskSecurityStatus => 'GÜVENLİK DURUMU';

  @override
  String get riskHighRisk => 'YÜKSEK RİSK';

  @override
  String get riskMediumRisk => 'ORTA RİSK';

  @override
  String get riskSafe => 'GÜVENLİ';

  @override
  String get transcriptCenterTitle => 'CANLI TRANSKRİPT MERKEZİ';

  @override
  String get transcriptConnected => 'Bağlantı sağlandı. Analiz ediliyor...';

  @override
  String get transcriptWaiting => 'Rutin tarama için beklemede.';

  @override
  String get statusSystemListening => 'SİSTEM DİNLİYOR';

  @override
  String get statusWaitingForCall => 'ARAMA BEKLENİYOR';

  @override
  String get settingsSimpleMode => 'Basit Görünüm (Yaşlı Modu)';

  @override
  String get settingsSimpleModeDesc =>
      'Büyük yazılar, sadeleştirilmiş ekranlar ve yüksek güvenlik hassasiyeti.';

  @override
  String get settingsTrustedContact => 'Güvenilir Yakın Ekle';

  @override
  String get settingsTrustedContactDesc =>
      'Tehdit durumunda otomatik uyarı gidecek kişi.';

  @override
  String get settingsTrustedName => 'Yakınınızın Adı';

  @override
  String get settingsTrustedPhone => 'Yakınınızın Telefonu';

  @override
  String get settingsAutoNotify => 'Yakınıma Otomatik Uyarı Gönder';

  @override
  String get settingsAutoNotifyDesc =>
      'Şüpheli aramada bu kişiye otomatik SMS uyarı mesajı simüle edilir.';

  @override
  String get settingsWarnSuspicious => 'Şüpheli Aramada Uyarı Göster';

  @override
  String get settingsWarnSuspiciousDesc =>
      'Arama analizinde risk uyarı gösterimlerini aktif tutar.';

  @override
  String get settingsSave => 'Kaydet';

  @override
  String get settingsSaved => 'Ayarlar başarıyla kaydedildi.';

  @override
  String get settingsAdvancedOptions => 'Gelişmiş Ayarlar (Teknik)';

  @override
  String get settingsEnterPin =>
      'Gelişmiş ayarlara erişmek için lütfen PIN doğrulayın.';

  @override
  String get settingsIncorrectPin => 'Hatalı PIN! Lütfen tekrar deneyin.';

  @override
  String get settingsSetPinFirst =>
      'Gelişmiş ayarlara erişmek için önce bir PIN kilidi belirlemeniz gerekmektedir!';

  @override
  String get settingsExpertMode => 'Uzman Modu Doğrulaması';

  @override
  String get settingsSimpleModeDisabled =>
      'Basit Görünüm devre dışı bırakıldı.';

  @override
  String get settingsSimpleModeEnabled => 'Basit Görünüm aktif edildi.';

  @override
  String get advancedTitle => 'Gelişmiş Teknik Ayarlar';

  @override
  String get advancedVadCalibration => 'VAD Kalibrasyon Ayarları';

  @override
  String get advancedQueueNetwork => 'Kuyruk & Ağ Ayarları';

  @override
  String get advancedThresholds => 'Gelişmiş Tespit Eşikleri';

  @override
  String get advancedStreamConfig => 'Backend Stream Yapılandırması';

  @override
  String get advancedDebugDev => 'Geliştirici / Hata Ayıklama';

  @override
  String get alertFullscreenTitle => '🚨 DOLANDIRICILIK UYARISI!';

  @override
  String get alertFullscreenBody =>
      'Telefon görüşmenizde yüksek riskli dolandırıcılık tespiti yapılmıştır. Lütfen telefonu DERHAL kapatın!';

  @override
  String get alertFullscreenClose => 'Uyarıyı Kapat';

  @override
  String alertSmsSent(String name) {
    return 'Güvenilir yakınınıza ($name) uyarı mesajı gönderildi!';
  }

  @override
  String get alertVoiceWarning => 'Dikkat, bu arama şüpheli görünüyor.';

  @override
  String get settingsProtectionStatus => 'KORUMA DURUMU';

  @override
  String get settingsThreatProtection => 'Tehdit Koruması';

  @override
  String get settingsThreatProtectionDesc =>
      'Arka planda telefon aramalarını analiz eder ve korur.';

  @override
  String get settingsSecurityAid => 'GÜVENLİK YARDIMI';

  @override
  String get settingsNoContactAdded => 'Henüz bir yakın eklenmedi.';

  @override
  String get settingsPinRequiredDesc => 'PIN doğrulaması gerektirir.';

  @override
  String get settingsOk => 'Tamam';

  @override
  String advancedRmsThreshold(String val) {
    return 'RMS Enerji Eşiği (Gürültü kapısı): $val';
  }

  @override
  String advancedSilenceDetection(String val, String sec) {
    return 'Sessizlik Algılama (Byte): $val (yaklaşık ${sec}sn)';
  }

  @override
  String advancedMaxSpeechBuffer(String val, String sec) {
    return 'Maks Konuşma Arabelleği (Byte): $val (yaklaşık ${sec}sn)';
  }

  @override
  String get advancedSimulateHighRisk => 'Yüksek Riskli Log Simüle Et';

  @override
  String get advancedSimulateHighRiskDesc =>
      'Panel\'de simüle edilmiş bir vishing olay logu oluşturur.';

  @override
  String get advancedSimulateSuccess =>
      'Mock yüksek riskli log başarıyla oluşturuldu! Paneli yenileyin.';

  @override
  String get historyManualTest => 'Manuel Test Araması';

  @override
  String get historySafeCall => 'Güvenli standart görüşme.';

  @override
  String get historySuspiciousCall =>
      'Şüpheli finansal veya kişisel terimler içeriyor.';

  @override
  String get historyVishingCall =>
      'Yüksek riskli oltalama (vishing) tespit edildi.';

  @override
  String get historyBackgroundCall => 'Arka Plan Çağrısı';

  @override
  String get historyBackgroundCallAnalyzed => 'Otomatik arama analiz edildi.';

  @override
  String get historyBackgroundCallVishing =>
      'Yüksek riskli vishing (oltalama) girişimi.';

  @override
  String get historyBackgroundCallSuspicious =>
      'Şüpheli finansal kelimeler tespit edildi.';

  @override
  String get settingsStorageRetention => 'Kayıtları Saklama Süresi';

  @override
  String get settingsStorageRetentionDesc =>
      'Ses kayıtlarının otomatik silinme süresini belirler.';

  @override
  String get settingsStorageStats => 'Depolama İstatistikleri';

  @override
  String get settingsTotalRecordings => 'Toplam Kayıt Sayısı';

  @override
  String get settingsTotalDiskUsage => 'Toplam Disk Kullanımı';

  @override
  String get settingsLastCleanup => 'Son Temizlik Zamanı';

  @override
  String get settingsNeverCleaned => 'Hiç temizlik yapılmadı';

  @override
  String get settingsCleanNow => 'Şimdi Temizle';

  @override
  String get settingsCleanNowSuccess => 'Eski kayıtlar başarıyla temizlendi.';

  @override
  String get settingsNever => 'Asla (Silme)';

  @override
  String settingsDaysCount(Object count) {
    return '$count Gün';
  }

  @override
  String get settingsCompatibilityCheckTitle => 'Sistem Uyumluluk Testi';

  @override
  String get settingsCompatibilityRefresh => 'Testi Yenile';

  @override
  String get settingsCompatibilityAccessibility => 'Erişilebilirlik Servisi';

  @override
  String get settingsCompatibilityMicrophone => 'Mikrofon İzni';

  @override
  String get settingsCompatibilityPhone => 'Telefon İzni';

  @override
  String get settingsCompatibilityNotification => 'Bildirim İzni';

  @override
  String get settingsCompatibilityBackground => 'Arka Plan Servisi';

  @override
  String get pinScreenAppLock => 'Uygulama Kilidi';

  @override
  String get pinScreenConfirmPin => 'PIN kodunu tekrar girin';

  @override
  String get pinScreenSetNewPin => 'Yeni bir PIN belirleyin';

  @override
  String get pinScreenSecurityVerification => 'Güvenlik Doğrulaması';

  @override
  String get pinScreenEnterPinToContinue => 'Devam etmek için PIN girin';

  @override
  String get pinScreenSecureLogin => 'Güvenli Giriş';

  @override
  String get pinScreenCreatedSuccess => 'PIN Başarıyla Oluşturuldu!';

  @override
  String get pinScreenMismatch => 'Şifreler eşleşmiyor, tekrar deneyin.';

  @override
  String get pinScreenLocked => 'Şifre 3 kez hatalı. 30 sn kilitlendi.';

  @override
  String pinScreenIncorrectAttempts(Object count) {
    return 'Hatalı Şifre! Kalan hak: $count';
  }

  @override
  String pinScreenLockedOutText(Object seconds) {
    return 'Çok fazla hatalı deneme. $seconds sn bekleyin.';
  }

  @override
  String get audioPlayerTitle => 'Arama Kaydı';

  @override
  String get audioPlayerSubtitle => 'Kayıt oynatılıyor';
}
