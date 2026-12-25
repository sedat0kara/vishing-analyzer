import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_tr.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('tr'),
  ];

  /// No description provided for @onboardingTitle1.
  ///
  /// In tr, this message translates to:
  /// **'Canlı Koruma'**
  String get onboardingTitle1;

  /// No description provided for @onboardingDesc1.
  ///
  /// In tr, this message translates to:
  /// **'Telefon dolandırıcılığı (Vishing) çağrılarına karşı arka planda sizi sürekli korur.'**
  String get onboardingDesc1;

  /// No description provided for @onboardingTitle2.
  ///
  /// In tr, this message translates to:
  /// **'Sistem Güvenlik Skoru'**
  String get onboardingTitle2;

  /// No description provided for @onboardingDesc2.
  ///
  /// In tr, this message translates to:
  /// **'Güvenlik skoru, taranan temiz çağrılar ile engellenen tehditlerin oranını gösterir. Yeşil bölge güvende olduğunuzu belirtir.'**
  String get onboardingDesc2;

  /// No description provided for @onboardingTitle3.
  ///
  /// In tr, this message translates to:
  /// **'Sürekli Analiz'**
  String get onboardingTitle3;

  /// No description provided for @onboardingDesc3.
  ///
  /// In tr, this message translates to:
  /// **'Maliyet, kredi kartı veya dolandırıcılık teşebbüsü içeren konuşmaları kelime kelime yakalar ve anında uyarır.'**
  String get onboardingDesc3;

  /// No description provided for @onboardingTitle4.
  ///
  /// In tr, this message translates to:
  /// **'Önemli Uyarılar'**
  String get onboardingTitle4;

  /// No description provided for @onboardingDesc4.
  ///
  /// In tr, this message translates to:
  /// **'Uygulama arka planda casusluk yapmaz. Karşı tarafın sesi için telefonu HOPARLÖRE almanız şiddetle önerilir. Kesintisiz koruma için Pil Optimizasyonunu kapatın.'**
  String get onboardingDesc4;

  /// No description provided for @onboardingTitle5.
  ///
  /// In tr, this message translates to:
  /// **'İzinler Gerekli'**
  String get onboardingTitle5;

  /// No description provided for @onboardingDesc5.
  ///
  /// In tr, this message translates to:
  /// **'Sizi koruyabilmemiz için Mikrofon, Telefon ve Bildirim izinlerine ihtiyacımız var. Verileriniz tamamen cihazınızda kalır.'**
  String get onboardingDesc5;

  /// No description provided for @onboardingNext.
  ///
  /// In tr, this message translates to:
  /// **'İleri'**
  String get onboardingNext;

  /// No description provided for @onboardingStart.
  ///
  /// In tr, this message translates to:
  /// **'İzin Ver & Başla'**
  String get onboardingStart;

  /// No description provided for @onboardingPermRequired.
  ///
  /// In tr, this message translates to:
  /// **'Erişilebilirlik İzni Gerekli'**
  String get onboardingPermRequired;

  /// No description provided for @onboardingPermDesc.
  ///
  /// In tr, this message translates to:
  /// **'Karşı tarafın sesini de analiz edebilmek için uygulamanın Android Erişilebilirlik ayarlarına ihtiyacı vardır. Lütfen ayarlara gidip \'Vishing Analyzer\' servisini aktif hale getirin.'**
  String get onboardingPermDesc;

  /// No description provided for @onboardingBtnCancel.
  ///
  /// In tr, this message translates to:
  /// **'İptal'**
  String get onboardingBtnCancel;

  /// No description provided for @onboardingBtnSettings.
  ///
  /// In tr, this message translates to:
  /// **'Ayarlara Git'**
  String get onboardingBtnSettings;

  /// No description provided for @dashboardTitle.
  ///
  /// In tr, this message translates to:
  /// **'AI Control Center'**
  String get dashboardTitle;

  /// No description provided for @dashboardSecurityScore.
  ///
  /// In tr, this message translates to:
  /// **'Sistem Güvenlik Skoru'**
  String get dashboardSecurityScore;

  /// No description provided for @dashboardProtectionActive.
  ///
  /// In tr, this message translates to:
  /// **'Güvenlik Aktif'**
  String get dashboardProtectionActive;

  /// No description provided for @dashboardActionRequired.
  ///
  /// In tr, this message translates to:
  /// **'Dikkat Gerekiyor'**
  String get dashboardActionRequired;

  /// No description provided for @dashboardCriticalRisk.
  ///
  /// In tr, this message translates to:
  /// **'Kritik Risk'**
  String get dashboardCriticalRisk;

  /// No description provided for @dashboardScannedClean.
  ///
  /// In tr, this message translates to:
  /// **'Taranan {count} çağrı temiz'**
  String dashboardScannedClean(String count);

  /// No description provided for @dashboardThreatsBlockedSub.
  ///
  /// In tr, this message translates to:
  /// **'{count} tehdit engellendi'**
  String dashboardThreatsBlockedSub(String count);

  /// No description provided for @dashboardScannedToday.
  ///
  /// In tr, this message translates to:
  /// **'Bugün Taranan'**
  String get dashboardScannedToday;

  /// No description provided for @dashboardThreatsBlocked.
  ///
  /// In tr, this message translates to:
  /// **'Engellenen Tehditler'**
  String get dashboardThreatsBlocked;

  /// No description provided for @dashboardRecentIncidents.
  ///
  /// In tr, this message translates to:
  /// **'Son Olaylar'**
  String get dashboardRecentIncidents;

  /// No description provided for @dashboardNoIncidents.
  ///
  /// In tr, this message translates to:
  /// **'Henüz olay kaydedilmedi.'**
  String get dashboardNoIncidents;

  /// No description provided for @dashboardSafe.
  ///
  /// In tr, this message translates to:
  /// **'GÜVENLİ'**
  String get dashboardSafe;

  /// No description provided for @dashboardHighRisk.
  ///
  /// In tr, this message translates to:
  /// **'YÜKSEK RİSK'**
  String get dashboardHighRisk;

  /// No description provided for @dashboardWarning.
  ///
  /// In tr, this message translates to:
  /// **'UYARI'**
  String get dashboardWarning;

  /// No description provided for @dashboardListen.
  ///
  /// In tr, this message translates to:
  /// **'Dinle'**
  String get dashboardListen;

  /// No description provided for @dashboardLiveAnalysis.
  ///
  /// In tr, this message translates to:
  /// **'CANLI ANALİZ SÜRÜYOR'**
  String get dashboardLiveAnalysis;

  /// No description provided for @dashboardListeningPatterns.
  ///
  /// In tr, this message translates to:
  /// **'Ses kalıpları dinleniyor...'**
  String get dashboardListeningPatterns;

  /// No description provided for @settingsTitle.
  ///
  /// In tr, this message translates to:
  /// **'Ayarlar'**
  String get settingsTitle;

  /// No description provided for @settingsAppearanceAndLanguage.
  ///
  /// In tr, this message translates to:
  /// **'Görünüm ve Dil'**
  String get settingsAppearanceAndLanguage;

  /// No description provided for @settingsLanguageSelection.
  ///
  /// In tr, this message translates to:
  /// **'Dil Seçimi / Language'**
  String get settingsLanguageSelection;

  /// No description provided for @settingsDarkMode.
  ///
  /// In tr, this message translates to:
  /// **'Koyu Tema'**
  String get settingsDarkMode;

  /// No description provided for @settingsDarkModeDesc.
  ///
  /// In tr, this message translates to:
  /// **'Göz yormayan karanlık arayüz.'**
  String get settingsDarkModeDesc;

  /// No description provided for @settingsSecurity.
  ///
  /// In tr, this message translates to:
  /// **'Güvenlik'**
  String get settingsSecurity;

  /// No description provided for @settingsAppLock.
  ///
  /// In tr, this message translates to:
  /// **'Uygulama Kilidi (PIN)'**
  String get settingsAppLock;

  /// No description provided for @settingsPinActive.
  ///
  /// In tr, this message translates to:
  /// **'PIN aktif. Kapatmak için dokunun.'**
  String get settingsPinActive;

  /// No description provided for @settingsPinInactive.
  ///
  /// In tr, this message translates to:
  /// **'PIN belirlemek için dokunun.'**
  String get settingsPinInactive;

  /// No description provided for @settingsPinRemoved.
  ///
  /// In tr, this message translates to:
  /// **'Uygulama kilidi kaldırıldı.'**
  String get settingsPinRemoved;

  /// No description provided for @settingsProtectionSettings.
  ///
  /// In tr, this message translates to:
  /// **'Koruma Ayarları'**
  String get settingsProtectionSettings;

  /// No description provided for @settingsCallsToAnalyze.
  ///
  /// In tr, this message translates to:
  /// **'Analiz Edilecek Çağrılar'**
  String get settingsCallsToAnalyze;

  /// No description provided for @settingsAnalyzeAll.
  ///
  /// In tr, this message translates to:
  /// **'Tüm Aramaları Analiz Et'**
  String get settingsAnalyzeAll;

  /// No description provided for @settingsAnalyzeIncoming.
  ///
  /// In tr, this message translates to:
  /// **'Sadece Gelen Aramalar'**
  String get settingsAnalyzeIncoming;

  /// No description provided for @settingsAnalyzeOutgoing.
  ///
  /// In tr, this message translates to:
  /// **'Sadece Giden Aramalar'**
  String get settingsAnalyzeOutgoing;

  /// No description provided for @settingsAnalyzeUnknown.
  ///
  /// In tr, this message translates to:
  /// **'Bilinmeyen Numaralar'**
  String get settingsAnalyzeUnknown;

  /// No description provided for @settingsCallRecorder.
  ///
  /// In tr, this message translates to:
  /// **'Çağrıları Kaydet (Call Recorder)'**
  String get settingsCallRecorder;

  /// No description provided for @settingsCallRecorderDesc.
  ///
  /// In tr, this message translates to:
  /// **'Analiz edilen sesleri cihaza (.wav) olarak kaydeder.'**
  String get settingsCallRecorderDesc;

  /// No description provided for @settingsAudioSource.
  ///
  /// In tr, this message translates to:
  /// **'Ses Kaynağı'**
  String get settingsAudioSource;

  /// No description provided for @settingsAudioSourceDefault.
  ///
  /// In tr, this message translates to:
  /// **'Varsayılan Mikrofon (Default)'**
  String get settingsAudioSourceDefault;

  /// No description provided for @settingsAudioSourceMic.
  ///
  /// In tr, this message translates to:
  /// **'Mikrofon (Mic)'**
  String get settingsAudioSourceMic;

  /// No description provided for @settingsAudioSourceCall.
  ///
  /// In tr, this message translates to:
  /// **'Telefon Görüşmesi (Call)'**
  String get settingsAudioSourceCall;

  /// No description provided for @settingsDataAndPrivacy.
  ///
  /// In tr, this message translates to:
  /// **'Veri ve Gizlilik'**
  String get settingsDataAndPrivacy;

  /// No description provided for @settingsClearHistory.
  ///
  /// In tr, this message translates to:
  /// **'Geçmişi Temizle'**
  String get settingsClearHistory;

  /// No description provided for @settingsClearHistoryDesc.
  ///
  /// In tr, this message translates to:
  /// **'Önceki analiz kayıtları cihazınızdan tamamen silinir.'**
  String get settingsClearHistoryDesc;

  /// No description provided for @settingsClearHistoryDialogTitle.
  ///
  /// In tr, this message translates to:
  /// **'Geçmişi Sil'**
  String get settingsClearHistoryDialogTitle;

  /// No description provided for @settingsClearHistoryDialogContent.
  ///
  /// In tr, this message translates to:
  /// **'Tüm çağrı analiz kayıtları silinecek. Bu işlem geri alınamaz. Emin misiniz?'**
  String get settingsClearHistoryDialogContent;

  /// No description provided for @settingsCancel.
  ///
  /// In tr, this message translates to:
  /// **'İptal'**
  String get settingsCancel;

  /// No description provided for @settingsDelete.
  ///
  /// In tr, this message translates to:
  /// **'Sil'**
  String get settingsDelete;

  /// No description provided for @settingsHistoryClearedSuccess.
  ///
  /// In tr, this message translates to:
  /// **'Geçmiş başarıyla temizlendi. Görmek için Panel\'i yenileyin.'**
  String get settingsHistoryClearedSuccess;

  /// No description provided for @settingsAbout.
  ///
  /// In tr, this message translates to:
  /// **'Hakkında'**
  String get settingsAbout;

  /// No description provided for @settingsVersionInfo.
  ///
  /// In tr, this message translates to:
  /// **'Sürüm Bilgisi'**
  String get settingsVersionInfo;

  /// No description provided for @settingsVersionDesc.
  ///
  /// In tr, this message translates to:
  /// **'Vishing Live Analyzer v1.0.0 (Bitirme Projesi)'**
  String get settingsVersionDesc;

  /// No description provided for @settingsFilterUpdated.
  ///
  /// In tr, this message translates to:
  /// **'Kayıt filtresi güncellendi.'**
  String get settingsFilterUpdated;

  /// No description provided for @callStreamTitle.
  ///
  /// In tr, this message translates to:
  /// **'Vishing Live Analyzer'**
  String get callStreamTitle;

  /// No description provided for @callStreamVoipDetected.
  ///
  /// In tr, this message translates to:
  /// **'VoIP Çağrısı Algılandı'**
  String get callStreamVoipDetected;

  /// No description provided for @callStreamVoipContent.
  ///
  /// In tr, this message translates to:
  /// **'{appName} üzerinden arama yapılıyor. Analizi başlatmak ister misiniz?'**
  String callStreamVoipContent(String appName);

  /// No description provided for @callStreamStart.
  ///
  /// In tr, this message translates to:
  /// **'Başlat'**
  String get callStreamStart;

  /// No description provided for @navDashboard.
  ///
  /// In tr, this message translates to:
  /// **'Panel'**
  String get navDashboard;

  /// No description provided for @navLiveScan.
  ///
  /// In tr, this message translates to:
  /// **'Canlı Tarama'**
  String get navLiveScan;

  /// No description provided for @navSettings.
  ///
  /// In tr, this message translates to:
  /// **'Ayarlar'**
  String get navSettings;

  /// No description provided for @threatChartTitle.
  ///
  /// In tr, this message translates to:
  /// **'Tehdit Aktivitesi (7 Gün)'**
  String get threatChartTitle;

  /// No description provided for @threatChartTooltip.
  ///
  /// In tr, this message translates to:
  /// **'{count} Tehdit'**
  String threatChartTooltip(String count);

  /// No description provided for @dayMon.
  ///
  /// In tr, this message translates to:
  /// **'Pzt'**
  String get dayMon;

  /// No description provided for @dayTue.
  ///
  /// In tr, this message translates to:
  /// **'Sal'**
  String get dayTue;

  /// No description provided for @dayWed.
  ///
  /// In tr, this message translates to:
  /// **'Çar'**
  String get dayWed;

  /// No description provided for @dayThu.
  ///
  /// In tr, this message translates to:
  /// **'Per'**
  String get dayThu;

  /// No description provided for @dayFri.
  ///
  /// In tr, this message translates to:
  /// **'Cum'**
  String get dayFri;

  /// No description provided for @daySat.
  ///
  /// In tr, this message translates to:
  /// **'Cmt'**
  String get daySat;

  /// No description provided for @daySun.
  ///
  /// In tr, this message translates to:
  /// **'Paz'**
  String get daySun;

  /// No description provided for @riskSecurityStatus.
  ///
  /// In tr, this message translates to:
  /// **'GÜVENLİK DURUMU'**
  String get riskSecurityStatus;

  /// No description provided for @riskHighRisk.
  ///
  /// In tr, this message translates to:
  /// **'YÜKSEK RİSK'**
  String get riskHighRisk;

  /// No description provided for @riskMediumRisk.
  ///
  /// In tr, this message translates to:
  /// **'ORTA RİSK'**
  String get riskMediumRisk;

  /// No description provided for @riskSafe.
  ///
  /// In tr, this message translates to:
  /// **'GÜVENLİ'**
  String get riskSafe;

  /// No description provided for @transcriptCenterTitle.
  ///
  /// In tr, this message translates to:
  /// **'CANLI TRANSKRİPT MERKEZİ'**
  String get transcriptCenterTitle;

  /// No description provided for @transcriptConnected.
  ///
  /// In tr, this message translates to:
  /// **'Bağlantı sağlandı. Analiz ediliyor...'**
  String get transcriptConnected;

  /// No description provided for @transcriptWaiting.
  ///
  /// In tr, this message translates to:
  /// **'Rutin tarama için beklemede.'**
  String get transcriptWaiting;

  /// No description provided for @statusSystemListening.
  ///
  /// In tr, this message translates to:
  /// **'SİSTEM DİNLİYOR'**
  String get statusSystemListening;

  /// No description provided for @statusWaitingForCall.
  ///
  /// In tr, this message translates to:
  /// **'ARAMA BEKLENİYOR'**
  String get statusWaitingForCall;

  /// No description provided for @settingsSimpleMode.
  ///
  /// In tr, this message translates to:
  /// **'Basit Görünüm (Yaşlı Modu)'**
  String get settingsSimpleMode;

  /// No description provided for @settingsSimpleModeDesc.
  ///
  /// In tr, this message translates to:
  /// **'Büyük yazılar, sadeleştirilmiş ekranlar ve yüksek güvenlik hassasiyeti.'**
  String get settingsSimpleModeDesc;

  /// No description provided for @settingsTrustedContact.
  ///
  /// In tr, this message translates to:
  /// **'Güvenilir Yakın Ekle'**
  String get settingsTrustedContact;

  /// No description provided for @settingsTrustedContactDesc.
  ///
  /// In tr, this message translates to:
  /// **'Tehdit durumunda otomatik uyarı gidecek kişi.'**
  String get settingsTrustedContactDesc;

  /// No description provided for @settingsTrustedName.
  ///
  /// In tr, this message translates to:
  /// **'Yakınınızın Adı'**
  String get settingsTrustedName;

  /// No description provided for @settingsTrustedPhone.
  ///
  /// In tr, this message translates to:
  /// **'Yakınınızın Telefonu'**
  String get settingsTrustedPhone;

  /// No description provided for @settingsAutoNotify.
  ///
  /// In tr, this message translates to:
  /// **'Yakınıma Otomatik Uyarı Gönder'**
  String get settingsAutoNotify;

  /// No description provided for @settingsAutoNotifyDesc.
  ///
  /// In tr, this message translates to:
  /// **'Şüpheli aramada bu kişiye otomatik SMS uyarı mesajı simüle edilir.'**
  String get settingsAutoNotifyDesc;

  /// No description provided for @settingsWarnSuspicious.
  ///
  /// In tr, this message translates to:
  /// **'Şüpheli Aramada Uyarı Göster'**
  String get settingsWarnSuspicious;

  /// No description provided for @settingsWarnSuspiciousDesc.
  ///
  /// In tr, this message translates to:
  /// **'Arama analizinde risk uyarı gösterimlerini aktif tutar.'**
  String get settingsWarnSuspiciousDesc;

  /// No description provided for @settingsSave.
  ///
  /// In tr, this message translates to:
  /// **'Kaydet'**
  String get settingsSave;

  /// No description provided for @settingsSaved.
  ///
  /// In tr, this message translates to:
  /// **'Ayarlar başarıyla kaydedildi.'**
  String get settingsSaved;

  /// No description provided for @settingsAdvancedOptions.
  ///
  /// In tr, this message translates to:
  /// **'Gelişmiş Ayarlar (Teknik)'**
  String get settingsAdvancedOptions;

  /// No description provided for @settingsEnterPin.
  ///
  /// In tr, this message translates to:
  /// **'Gelişmiş ayarlara erişmek için lütfen PIN doğrulayın.'**
  String get settingsEnterPin;

  /// No description provided for @settingsIncorrectPin.
  ///
  /// In tr, this message translates to:
  /// **'Hatalı PIN! Lütfen tekrar deneyin.'**
  String get settingsIncorrectPin;

  /// No description provided for @settingsSetPinFirst.
  ///
  /// In tr, this message translates to:
  /// **'Gelişmiş ayarlara erişmek için önce bir PIN kilidi belirlemeniz gerekmektedir!'**
  String get settingsSetPinFirst;

  /// No description provided for @settingsExpertMode.
  ///
  /// In tr, this message translates to:
  /// **'Uzman Modu Doğrulaması'**
  String get settingsExpertMode;

  /// No description provided for @settingsSimpleModeDisabled.
  ///
  /// In tr, this message translates to:
  /// **'Basit Görünüm devre dışı bırakıldı.'**
  String get settingsSimpleModeDisabled;

  /// No description provided for @settingsSimpleModeEnabled.
  ///
  /// In tr, this message translates to:
  /// **'Basit Görünüm aktif edildi.'**
  String get settingsSimpleModeEnabled;

  /// No description provided for @advancedTitle.
  ///
  /// In tr, this message translates to:
  /// **'Gelişmiş Teknik Ayarlar'**
  String get advancedTitle;

  /// No description provided for @advancedVadCalibration.
  ///
  /// In tr, this message translates to:
  /// **'VAD Kalibrasyon Ayarları'**
  String get advancedVadCalibration;

  /// No description provided for @advancedQueueNetwork.
  ///
  /// In tr, this message translates to:
  /// **'Kuyruk & Ağ Ayarları'**
  String get advancedQueueNetwork;

  /// No description provided for @advancedThresholds.
  ///
  /// In tr, this message translates to:
  /// **'Gelişmiş Tespit Eşikleri'**
  String get advancedThresholds;

  /// No description provided for @advancedStreamConfig.
  ///
  /// In tr, this message translates to:
  /// **'Backend Stream Yapılandırması'**
  String get advancedStreamConfig;

  /// No description provided for @advancedDebugDev.
  ///
  /// In tr, this message translates to:
  /// **'Geliştirici / Hata Ayıklama'**
  String get advancedDebugDev;

  /// No description provided for @alertFullscreenTitle.
  ///
  /// In tr, this message translates to:
  /// **'🚨 DOLANDIRICILIK UYARISI!'**
  String get alertFullscreenTitle;

  /// No description provided for @alertFullscreenBody.
  ///
  /// In tr, this message translates to:
  /// **'Telefon görüşmenizde yüksek riskli dolandırıcılık tespiti yapılmıştır. Lütfen telefonu DERHAL kapatın!'**
  String get alertFullscreenBody;

  /// No description provided for @alertFullscreenClose.
  ///
  /// In tr, this message translates to:
  /// **'Uyarıyı Kapat'**
  String get alertFullscreenClose;

  /// No description provided for @alertSmsSent.
  ///
  /// In tr, this message translates to:
  /// **'Güvenilir yakınınıza ({name}) uyarı mesajı gönderildi!'**
  String alertSmsSent(String name);

  /// No description provided for @alertVoiceWarning.
  ///
  /// In tr, this message translates to:
  /// **'Dikkat, bu arama şüpheli görünüyor.'**
  String get alertVoiceWarning;

  /// No description provided for @settingsProtectionStatus.
  ///
  /// In tr, this message translates to:
  /// **'KORUMA DURUMU'**
  String get settingsProtectionStatus;

  /// No description provided for @settingsThreatProtection.
  ///
  /// In tr, this message translates to:
  /// **'Tehdit Koruması'**
  String get settingsThreatProtection;

  /// No description provided for @settingsThreatProtectionDesc.
  ///
  /// In tr, this message translates to:
  /// **'Arka planda telefon aramalarını analiz eder ve korur.'**
  String get settingsThreatProtectionDesc;

  /// No description provided for @settingsSecurityAid.
  ///
  /// In tr, this message translates to:
  /// **'GÜVENLİK YARDIMI'**
  String get settingsSecurityAid;

  /// No description provided for @settingsNoContactAdded.
  ///
  /// In tr, this message translates to:
  /// **'Henüz bir yakın eklenmedi.'**
  String get settingsNoContactAdded;

  /// No description provided for @settingsPinRequiredDesc.
  ///
  /// In tr, this message translates to:
  /// **'PIN doğrulaması gerektirir.'**
  String get settingsPinRequiredDesc;

  /// No description provided for @settingsOk.
  ///
  /// In tr, this message translates to:
  /// **'Tamam'**
  String get settingsOk;

  /// No description provided for @advancedRmsThreshold.
  ///
  /// In tr, this message translates to:
  /// **'RMS Enerji Eşiği (Gürültü kapısı): {val}'**
  String advancedRmsThreshold(String val);

  /// No description provided for @advancedSilenceDetection.
  ///
  /// In tr, this message translates to:
  /// **'Sessizlik Algılama (Byte): {val} (yaklaşık {sec}sn)'**
  String advancedSilenceDetection(String val, String sec);

  /// No description provided for @advancedMaxSpeechBuffer.
  ///
  /// In tr, this message translates to:
  /// **'Maks Konuşma Arabelleği (Byte): {val} (yaklaşık {sec}sn)'**
  String advancedMaxSpeechBuffer(String val, String sec);

  /// No description provided for @advancedSimulateHighRisk.
  ///
  /// In tr, this message translates to:
  /// **'Yüksek Riskli Log Simüle Et'**
  String get advancedSimulateHighRisk;

  /// No description provided for @advancedSimulateHighRiskDesc.
  ///
  /// In tr, this message translates to:
  /// **'Panel\'de simüle edilmiş bir vishing olay logu oluşturur.'**
  String get advancedSimulateHighRiskDesc;

  /// No description provided for @advancedSimulateSuccess.
  ///
  /// In tr, this message translates to:
  /// **'Mock yüksek riskli log başarıyla oluşturuldu! Paneli yenileyin.'**
  String get advancedSimulateSuccess;

  /// No description provided for @historyManualTest.
  ///
  /// In tr, this message translates to:
  /// **'Manuel Test Araması'**
  String get historyManualTest;

  /// No description provided for @historySafeCall.
  ///
  /// In tr, this message translates to:
  /// **'Güvenli standart görüşme.'**
  String get historySafeCall;

  /// No description provided for @historySuspiciousCall.
  ///
  /// In tr, this message translates to:
  /// **'Şüpheli finansal veya kişisel terimler içeriyor.'**
  String get historySuspiciousCall;

  /// No description provided for @historyVishingCall.
  ///
  /// In tr, this message translates to:
  /// **'Yüksek riskli oltalama (vishing) tespit edildi.'**
  String get historyVishingCall;

  /// No description provided for @historyBackgroundCall.
  ///
  /// In tr, this message translates to:
  /// **'Arka Plan Çağrısı'**
  String get historyBackgroundCall;

  /// No description provided for @historyBackgroundCallAnalyzed.
  ///
  /// In tr, this message translates to:
  /// **'Otomatik arama analiz edildi.'**
  String get historyBackgroundCallAnalyzed;

  /// No description provided for @historyBackgroundCallVishing.
  ///
  /// In tr, this message translates to:
  /// **'Yüksek riskli vishing (oltalama) girişimi.'**
  String get historyBackgroundCallVishing;

  /// No description provided for @historyBackgroundCallSuspicious.
  ///
  /// In tr, this message translates to:
  /// **'Şüpheli finansal kelimeler tespit edildi.'**
  String get historyBackgroundCallSuspicious;

  /// No description provided for @settingsStorageRetention.
  ///
  /// In tr, this message translates to:
  /// **'Kayıtları Saklama Süresi'**
  String get settingsStorageRetention;

  /// No description provided for @settingsStorageRetentionDesc.
  ///
  /// In tr, this message translates to:
  /// **'Ses kayıtlarının otomatik silinme süresini belirler.'**
  String get settingsStorageRetentionDesc;

  /// No description provided for @settingsStorageStats.
  ///
  /// In tr, this message translates to:
  /// **'Depolama İstatistikleri'**
  String get settingsStorageStats;

  /// No description provided for @settingsTotalRecordings.
  ///
  /// In tr, this message translates to:
  /// **'Toplam Kayıt Sayısı'**
  String get settingsTotalRecordings;

  /// No description provided for @settingsTotalDiskUsage.
  ///
  /// In tr, this message translates to:
  /// **'Toplam Disk Kullanımı'**
  String get settingsTotalDiskUsage;

  /// No description provided for @settingsLastCleanup.
  ///
  /// In tr, this message translates to:
  /// **'Son Temizlik Zamanı'**
  String get settingsLastCleanup;

  /// No description provided for @settingsNeverCleaned.
  ///
  /// In tr, this message translates to:
  /// **'Hiç temizlik yapılmadı'**
  String get settingsNeverCleaned;

  /// No description provided for @settingsCleanNow.
  ///
  /// In tr, this message translates to:
  /// **'Şimdi Temizle'**
  String get settingsCleanNow;

  /// No description provided for @settingsCleanNowSuccess.
  ///
  /// In tr, this message translates to:
  /// **'Eski kayıtlar başarıyla temizlendi.'**
  String get settingsCleanNowSuccess;

  /// No description provided for @settingsNever.
  ///
  /// In tr, this message translates to:
  /// **'Asla (Silme)'**
  String get settingsNever;

  /// No description provided for @settingsDaysCount.
  ///
  /// In tr, this message translates to:
  /// **'{count} Gün'**
  String settingsDaysCount(Object count);

  /// No description provided for @settingsCompatibilityCheckTitle.
  ///
  /// In tr, this message translates to:
  /// **'Sistem Uyumluluk Testi'**
  String get settingsCompatibilityCheckTitle;

  /// No description provided for @settingsCompatibilityRefresh.
  ///
  /// In tr, this message translates to:
  /// **'Testi Yenile'**
  String get settingsCompatibilityRefresh;

  /// No description provided for @settingsCompatibilityAccessibility.
  ///
  /// In tr, this message translates to:
  /// **'Erişilebilirlik Servisi'**
  String get settingsCompatibilityAccessibility;

  /// No description provided for @settingsCompatibilityMicrophone.
  ///
  /// In tr, this message translates to:
  /// **'Mikrofon İzni'**
  String get settingsCompatibilityMicrophone;

  /// No description provided for @settingsCompatibilityPhone.
  ///
  /// In tr, this message translates to:
  /// **'Telefon İzni'**
  String get settingsCompatibilityPhone;

  /// No description provided for @settingsCompatibilityNotification.
  ///
  /// In tr, this message translates to:
  /// **'Bildirim İzni'**
  String get settingsCompatibilityNotification;

  /// No description provided for @settingsCompatibilityBackground.
  ///
  /// In tr, this message translates to:
  /// **'Arka Plan Servisi'**
  String get settingsCompatibilityBackground;

  /// No description provided for @pinScreenAppLock.
  ///
  /// In tr, this message translates to:
  /// **'Uygulama Kilidi'**
  String get pinScreenAppLock;

  /// No description provided for @pinScreenConfirmPin.
  ///
  /// In tr, this message translates to:
  /// **'PIN kodunu tekrar girin'**
  String get pinScreenConfirmPin;

  /// No description provided for @pinScreenSetNewPin.
  ///
  /// In tr, this message translates to:
  /// **'Yeni bir PIN belirleyin'**
  String get pinScreenSetNewPin;

  /// No description provided for @pinScreenSecurityVerification.
  ///
  /// In tr, this message translates to:
  /// **'Güvenlik Doğrulaması'**
  String get pinScreenSecurityVerification;

  /// No description provided for @pinScreenEnterPinToContinue.
  ///
  /// In tr, this message translates to:
  /// **'Devam etmek için PIN girin'**
  String get pinScreenEnterPinToContinue;

  /// No description provided for @pinScreenSecureLogin.
  ///
  /// In tr, this message translates to:
  /// **'Güvenli Giriş'**
  String get pinScreenSecureLogin;

  /// No description provided for @pinScreenCreatedSuccess.
  ///
  /// In tr, this message translates to:
  /// **'PIN Başarıyla Oluşturuldu!'**
  String get pinScreenCreatedSuccess;

  /// No description provided for @pinScreenMismatch.
  ///
  /// In tr, this message translates to:
  /// **'Şifreler eşleşmiyor, tekrar deneyin.'**
  String get pinScreenMismatch;

  /// No description provided for @pinScreenLocked.
  ///
  /// In tr, this message translates to:
  /// **'Şifre 3 kez hatalı. 30 sn kilitlendi.'**
  String get pinScreenLocked;

  /// No description provided for @pinScreenIncorrectAttempts.
  ///
  /// In tr, this message translates to:
  /// **'Hatalı Şifre! Kalan hak: {count}'**
  String pinScreenIncorrectAttempts(Object count);

  /// No description provided for @pinScreenLockedOutText.
  ///
  /// In tr, this message translates to:
  /// **'Çok fazla hatalı deneme. {seconds} sn bekleyin.'**
  String pinScreenLockedOutText(Object seconds);

  /// No description provided for @audioPlayerTitle.
  ///
  /// In tr, this message translates to:
  /// **'Arama Kaydı'**
  String get audioPlayerTitle;

  /// No description provided for @audioPlayerSubtitle.
  ///
  /// In tr, this message translates to:
  /// **'Kayıt oynatılıyor'**
  String get audioPlayerSubtitle;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'tr'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'tr':
      return AppLocalizationsTr();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
