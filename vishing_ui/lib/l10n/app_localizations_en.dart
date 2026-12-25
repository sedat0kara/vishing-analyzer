// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get onboardingTitle1 => 'Live Protection';

  @override
  String get onboardingDesc1 =>
      'Constantly protects you in the background against voice phishing (Vishing) calls.';

  @override
  String get onboardingTitle2 => 'System Security Score';

  @override
  String get onboardingDesc2 =>
      'The security score shows the ratio of safe calls to blocked threats. The green zone indicates you are safe.';

  @override
  String get onboardingTitle3 => 'Continuous Analysis';

  @override
  String get onboardingDesc3 =>
      'Instantly detects and warns you about conversations containing financial pressure, credit card requests, or scam attempts.';

  @override
  String get onboardingTitle4 => 'Important Notices';

  @override
  String get onboardingDesc4 =>
      'The app does not spy in the background. We strongly recommend turning on the SPEAKER for capturing the caller\'s voice. Disable Battery Optimization for uninterrupted protection.';

  @override
  String get onboardingTitle5 => 'Permissions Required';

  @override
  String get onboardingDesc5 =>
      'We need Microphone, Phone, and Notification permissions to protect you. Your data stays entirely on your device.';

  @override
  String get onboardingNext => 'Next';

  @override
  String get onboardingStart => 'Allow & Start';

  @override
  String get onboardingPermRequired => 'Accessibility Permission Required';

  @override
  String get onboardingPermDesc =>
      'The app needs Android Accessibility settings to analyze the other party\'s voice. Please go to settings and enable the \'Vishing Analyzer\' service.';

  @override
  String get onboardingBtnCancel => 'Cancel';

  @override
  String get onboardingBtnSettings => 'Go to Settings';

  @override
  String get dashboardTitle => 'AI Control Center';

  @override
  String get dashboardSecurityScore => 'System Security Score';

  @override
  String get dashboardProtectionActive => 'Protection Active';

  @override
  String get dashboardActionRequired => 'Action Required';

  @override
  String get dashboardCriticalRisk => 'Critical Risk';

  @override
  String dashboardScannedClean(String count) {
    return '$count scanned calls are clean';
  }

  @override
  String dashboardThreatsBlockedSub(String count) {
    return '$count threats blocked';
  }

  @override
  String get dashboardScannedToday => 'Scanned Today';

  @override
  String get dashboardThreatsBlocked => 'Threats Blocked';

  @override
  String get dashboardRecentIncidents => 'Recent Incidents';

  @override
  String get dashboardNoIncidents => 'No incidents logged.';

  @override
  String get dashboardSafe => 'SAFE';

  @override
  String get dashboardHighRisk => 'HIGH RISK';

  @override
  String get dashboardWarning => 'WARNING';

  @override
  String get dashboardListen => 'Listen';

  @override
  String get dashboardLiveAnalysis => 'LIVE ANALYSIS IN PROGRESS';

  @override
  String get dashboardListeningPatterns => 'Listening for voice patterns...';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsAppearanceAndLanguage => 'Appearance & Language';

  @override
  String get settingsLanguageSelection => 'Language Selection';

  @override
  String get settingsDarkMode => 'Dark Mode';

  @override
  String get settingsDarkModeDesc => 'Eye-friendly dark interface.';

  @override
  String get settingsSecurity => 'Security';

  @override
  String get settingsAppLock => 'App Lock (PIN)';

  @override
  String get settingsPinActive => 'PIN active. Tap to disable.';

  @override
  String get settingsPinInactive => 'Tap to set a PIN.';

  @override
  String get settingsPinRemoved => 'App lock disabled.';

  @override
  String get settingsProtectionSettings => 'Protection Settings';

  @override
  String get settingsCallsToAnalyze => 'Calls to Analyze';

  @override
  String get settingsAnalyzeAll => 'Analyze All Calls';

  @override
  String get settingsAnalyzeIncoming => 'Incoming Calls Only';

  @override
  String get settingsAnalyzeOutgoing => 'Outgoing Calls Only';

  @override
  String get settingsAnalyzeUnknown => 'Unknown Numbers Only';

  @override
  String get settingsCallRecorder => 'Record Calls';

  @override
  String get settingsCallRecorderDesc =>
      'Saves analyzed audio to the device as (.wav).';

  @override
  String get settingsAudioSource => 'Audio Source';

  @override
  String get settingsAudioSourceDefault => 'Default Microphone';

  @override
  String get settingsAudioSourceMic => 'Microphone (Mic)';

  @override
  String get settingsAudioSourceCall => 'Voice Call (Call)';

  @override
  String get settingsDataAndPrivacy => 'Data & Privacy';

  @override
  String get settingsClearHistory => 'Clear History';

  @override
  String get settingsClearHistoryDesc =>
      'All previous analysis records will be permanently deleted.';

  @override
  String get settingsClearHistoryDialogTitle => 'Clear History';

  @override
  String get settingsClearHistoryDialogContent =>
      'All call analysis records will be deleted. This cannot be undone. Are you sure?';

  @override
  String get settingsCancel => 'Cancel';

  @override
  String get settingsDelete => 'Delete';

  @override
  String get settingsHistoryClearedSuccess =>
      'History successfully cleared. Refresh the Dashboard to see changes.';

  @override
  String get settingsAbout => 'About';

  @override
  String get settingsVersionInfo => 'Version Information';

  @override
  String get settingsVersionDesc =>
      'Vishing Live Analyzer v1.0.0 (Graduation Project)';

  @override
  String get settingsFilterUpdated => 'Recording filter updated.';

  @override
  String get callStreamTitle => 'Vishing Live Analyzer';

  @override
  String get callStreamVoipDetected => 'VoIP Call Detected';

  @override
  String callStreamVoipContent(String appName) {
    return 'An incoming call via $appName is detected. Do you want to start analysis?';
  }

  @override
  String get callStreamStart => 'Start';

  @override
  String get navDashboard => 'Dashboard';

  @override
  String get navLiveScan => 'Live Scan';

  @override
  String get navSettings => 'Settings';

  @override
  String get threatChartTitle => 'Threat Activity (7 Days)';

  @override
  String threatChartTooltip(String count) {
    return '$count Threats';
  }

  @override
  String get dayMon => 'Mon';

  @override
  String get dayTue => 'Tue';

  @override
  String get dayWed => 'Wed';

  @override
  String get dayThu => 'Thu';

  @override
  String get dayFri => 'Fri';

  @override
  String get daySat => 'Sat';

  @override
  String get daySun => 'Sun';

  @override
  String get riskSecurityStatus => 'SECURITY STATUS';

  @override
  String get riskHighRisk => 'HIGH RISK';

  @override
  String get riskMediumRisk => 'MEDIUM RISK';

  @override
  String get riskSafe => 'SAFE';

  @override
  String get transcriptCenterTitle => 'LIVE TRANSCRIPT CENTER';

  @override
  String get transcriptConnected => 'Connected. Analyzing...';

  @override
  String get transcriptWaiting => 'Standing by for routine scan.';

  @override
  String get statusSystemListening => 'SYSTEM LISTENING';

  @override
  String get statusWaitingForCall => 'WAITING FOR CALL';

  @override
  String get settingsSimpleMode => 'Simple Mode (Elder Mode)';

  @override
  String get settingsSimpleModeDesc =>
      'Larger fonts, simplified screens, and higher security sensitivity.';

  @override
  String get settingsTrustedContact => 'Add Trusted Contact';

  @override
  String get settingsTrustedContactDesc =>
      'The person who will receive an automatic alert in case of threats.';

  @override
  String get settingsTrustedName => 'Contact\'s Name';

  @override
  String get settingsTrustedPhone => 'Contact\'s Phone';

  @override
  String get settingsAutoNotify => 'Automatically Warn Trusted Contact';

  @override
  String get settingsAutoNotifyDesc =>
      'Automatically simulates an SMS warning message to this person during suspicious calls.';

  @override
  String get settingsWarnSuspicious => 'Show Warning on Suspicious Call';

  @override
  String get settingsWarnSuspiciousDesc =>
      'Keeps risk warnings visible during live call analysis.';

  @override
  String get settingsSave => 'Save Settings';

  @override
  String get settingsSaved => 'Settings saved successfully.';

  @override
  String get settingsAdvancedOptions => 'Advanced Settings (Technical)';

  @override
  String get settingsEnterPin =>
      'Please verify your PIN to access advanced settings.';

  @override
  String get settingsIncorrectPin => 'Incorrect PIN! Please try again.';

  @override
  String get settingsSetPinFirst =>
      'You must set an App Lock PIN first in Settings to access advanced settings!';

  @override
  String get settingsExpertMode => 'Expert Mode Verification';

  @override
  String get settingsSimpleModeDisabled => 'Simple Mode disabled.';

  @override
  String get settingsSimpleModeEnabled => 'Simple Mode enabled.';

  @override
  String get advancedTitle => 'Advanced Technical Settings';

  @override
  String get advancedVadCalibration => 'VAD Calibration Settings';

  @override
  String get advancedQueueNetwork => 'Queue & Network Settings';

  @override
  String get advancedThresholds => 'Advanced Detection Thresholds';

  @override
  String get advancedStreamConfig => 'Backend Stream Configuration';

  @override
  String get advancedDebugDev => 'Developer / Debug Settings';

  @override
  String get alertFullscreenTitle => '🚨 SCAM WARNING DETECTED!';

  @override
  String get alertFullscreenBody =>
      'High-risk fraudulent activity (vishing) has been detected on this call. Please HANG UP the phone IMMEDIATELY!';

  @override
  String get alertFullscreenClose => 'Dismiss Warning';

  @override
  String alertSmsSent(String name) {
    return 'Warning message sent to your trusted contact ($name)!';
  }

  @override
  String get alertVoiceWarning => 'Warning, this call looks suspicious.';

  @override
  String get settingsProtectionStatus => 'PROTECTION STATUS';

  @override
  String get settingsThreatProtection => 'Threat Protection';

  @override
  String get settingsThreatProtectionDesc =>
      'Analyzes and protects phone calls in the background.';

  @override
  String get settingsSecurityAid => 'SECURITY AID';

  @override
  String get settingsNoContactAdded => 'No contact added yet.';

  @override
  String get settingsPinRequiredDesc => 'Requires PIN verification.';

  @override
  String get settingsOk => 'OK';

  @override
  String advancedRmsThreshold(String val) {
    return 'RMS Energy Threshold (Noise gate): $val';
  }

  @override
  String advancedSilenceDetection(String val, String sec) {
    return 'Silence Detection (Bytes): $val (approx. ${sec}s)';
  }

  @override
  String advancedMaxSpeechBuffer(String val, String sec) {
    return 'Max Speech Buffer (Bytes): $val (approx. ${sec}s)';
  }

  @override
  String get advancedSimulateHighRisk => 'Simulate High-Risk Log Entry';

  @override
  String get advancedSimulateHighRiskDesc =>
      'Creates a mock high-risk vishing incident log on Dashboard.';

  @override
  String get advancedSimulateSuccess =>
      'Mock high-risk log created successfully! Refresh dashboard.';

  @override
  String get historyManualTest => 'Manual Test Call';

  @override
  String get historySafeCall => 'Safe standard call.';

  @override
  String get historySuspiciousCall =>
      'Contains suspicious financial or personal terms.';

  @override
  String get historyVishingCall =>
      'High-risk voice phishing (vishing) detected.';

  @override
  String get historyBackgroundCall => 'Background Call';

  @override
  String get historyBackgroundCallAnalyzed => 'Automatic call analyzed.';

  @override
  String get historyBackgroundCallVishing =>
      'High-risk vishing (phishing) attempt.';

  @override
  String get historyBackgroundCallSuspicious =>
      'Suspicious financial words detected.';

  @override
  String get settingsStorageRetention => 'Recording Retention Period';

  @override
  String get settingsStorageRetentionDesc =>
      'Determines when audio recordings are automatically deleted.';

  @override
  String get settingsStorageStats => 'Storage Statistics';

  @override
  String get settingsTotalRecordings => 'Total Recordings';

  @override
  String get settingsTotalDiskUsage => 'Total Disk Usage';

  @override
  String get settingsLastCleanup => 'Last Cleanup Time';

  @override
  String get settingsNeverCleaned => 'Never cleaned';

  @override
  String get settingsCleanNow => 'Clean Up Now';

  @override
  String get settingsCleanNowSuccess =>
      'Old recordings cleaned up successfully.';

  @override
  String get settingsNever => 'Never (Keep)';

  @override
  String settingsDaysCount(Object count) {
    return '$count Days';
  }

  @override
  String get settingsCompatibilityCheckTitle => 'System Compatibility Test';

  @override
  String get settingsCompatibilityRefresh => 'Refresh Test';

  @override
  String get settingsCompatibilityAccessibility => 'Accessibility Service';

  @override
  String get settingsCompatibilityMicrophone => 'Microphone Permission';

  @override
  String get settingsCompatibilityPhone => 'Phone Permission';

  @override
  String get settingsCompatibilityNotification => 'Notification Permission';

  @override
  String get settingsCompatibilityBackground => 'Background Service';

  @override
  String get pinScreenAppLock => 'App Lock';

  @override
  String get pinScreenConfirmPin => 'Confirm your PIN';

  @override
  String get pinScreenSetNewPin => 'Set a new PIN';

  @override
  String get pinScreenSecurityVerification => 'Security Verification';

  @override
  String get pinScreenEnterPinToContinue => 'Enter PIN to continue';

  @override
  String get pinScreenSecureLogin => 'Secure Login';

  @override
  String get pinScreenCreatedSuccess => 'PIN Created Successfully!';

  @override
  String get pinScreenMismatch => 'PINs do not match, try again.';

  @override
  String get pinScreenLocked => 'Incorrect PIN 3 times. Locked for 30s.';

  @override
  String pinScreenIncorrectAttempts(Object count) {
    return 'Incorrect PIN! Remaining attempts: $count';
  }

  @override
  String pinScreenLockedOutText(Object seconds) {
    return 'Too many failed attempts. Wait ${seconds}s.';
  }

  @override
  String get audioPlayerTitle => 'Call Recording';

  @override
  String get audioPlayerSubtitle => 'Session playback';
}
