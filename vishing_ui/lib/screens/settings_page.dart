import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:provider/provider.dart';
import '../main.dart'; 
import '../core/locale_provider.dart';
import '../core/settings_provider.dart';
import '../services/history_service.dart';
import '../services/security_service.dart';
import '../screens/pin_screen.dart';
import '../screens/advanced_settings_page.dart';
import '../l10n/app_localizations.dart';
import '../services/biometric_service.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import '../services/audio_service.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  String _analysisMode = 'all';
  bool _recordCalls = false;
  int _audioSource = 0;
  bool _hasPin = false;
  bool _isProtectionActive = true;

  // Compatibility Check States
  bool? _isAccessibilityGranted;
  bool? _isMicrophoneGranted;
  bool? _isPhoneGranted;
  bool? _isNotificationGranted;
  bool? _isBackgroundServiceRunning;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final hasPin = await SecurityService.hasPin();
    setState(() {
      _analysisMode = prefs.getString('analysis_mode') ?? 'all';
      _recordCalls = prefs.getBool('record_calls') ?? false;
      _audioSource = prefs.getInt('audio_source') ?? 0;
      _isProtectionActive = prefs.getBool('is_protection_active') ?? true;
      _hasPin = hasPin;
    });
    await _runCompatibilityTest();
  }

  Future<void> _runCompatibilityTest() async {
    final hasAccessibility = await AudioService(onSentenceReady: (_) {}).checkAccessibilityPermission();
    final hasMicrophone = await Permission.microphone.isGranted;
    final hasPhone = await Permission.phone.isGranted;
    final hasNotification = await Permission.notification.isGranted;
    final isBgRunning = await FlutterBackgroundService().isRunning();

    if (mounted) {
      setState(() {
        _isAccessibilityGranted = hasAccessibility;
        _isMicrophoneGranted = hasMicrophone;
        _isPhoneGranted = hasPhone;
        _isNotificationGranted = hasNotification;
        _isBackgroundServiceRunning = isBgRunning;
      });
    }
  }

  Future<void> _saveAnalysisMode(String mode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('analysis_mode', mode);
    setState(() {
      _analysisMode = mode;
    });
    if (mounted) {
      final l10n = AppLocalizations.of(context)!;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.settingsFilterUpdated),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _saveRecordCalls(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('record_calls', value);
    setState(() {
      _recordCalls = value;
    });
  }

  Future<void> _saveAudioSource(int value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('audio_source', value);
    setState(() {
      _audioSource = value;
    });
  }

  Future<void> _saveProtectionActive(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('is_protection_active', value);
    setState(() {
      _isProtectionActive = value;
    });
  }

  void _showTrustedContactDialog(BuildContext context, SettingsProvider settingsProvider) {
    final nameController = TextEditingController(text: settingsProvider.trustedContactName);
    final phoneController = TextEditingController(text: settingsProvider.trustedContactPhone);
    final l10n = AppLocalizations.of(context)!;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Theme.of(context).colorScheme.surface,
        title: Text(l10n.settingsTrustedContact),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: InputDecoration(labelText: l10n.settingsTrustedName),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: phoneController,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(labelText: l10n.settingsTrustedPhone),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l10n.settingsCancel),
          ),
          ElevatedButton(
            onPressed: () async {
              final nav = Navigator.of(context);
              final messenger = ScaffoldMessenger.of(context);
              await settingsProvider.setTrustedContact(nameController.text, phoneController.text);
              nav.pop();
              messenger.showSnackBar(
                SnackBar(content: Text(l10n.settingsSaved)),
              );
            },
            child: Text(l10n.settingsSave),
          ),
        ],
      ),
    );
  }

  Future<void> _handleAdvancedSettingsAccess() async {
    final l10n = AppLocalizations.of(context)!;
    if (!_hasPin) {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: Theme.of(context).colorScheme.surface,
          title: Text(l10n.settingsSecurity),
          content: Text(l10n.settingsSetPinFirst),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(l10n.settingsOk),
            ),
          ],
        ),
      );
      return;
    }

    final verified = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => const PinScreen(isVerificationOnly: true),
      ),
    );

    if (verified == true && mounted) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const AdvancedSettingsPage()),
      );
    }
  }

  String _formatDateTime(String isoString, AppLocalizations l10n) {
    if (isoString.isEmpty) return l10n.settingsNeverCleaned;
    try {
      final dt = DateTime.parse(isoString).toLocal();
      final year = dt.year;
      final month = dt.month.toString().padLeft(2, '0');
      final day = dt.day.toString().padLeft(2, '0');
      final hour = dt.hour.toString().padLeft(2, '0');
      final minute = dt.minute.toString().padLeft(2, '0');
      return "$year-$month-$day $hour:$minute";
    } catch (_) {
      return isoString;
    }
  }

  Future<bool> _verifyCaregiverLock() async {
    final settingsProvider = Provider.of<SettingsProvider>(context, listen: false);
    if (!settingsProvider.isSimpleModeEnabled) return true;
    if (!_hasPin) return true;

    final hasBio = await BiometricService.hasBiometrics();
    if (hasBio) {
      final bioSuccess = await BiometricService.authenticate();
      if (bioSuccess) return true;
    }

    if (!mounted) return false;

    final verified = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => const PinScreen(isVerificationOnly: true),
      ),
    );

    return verified == true;
  }

  Widget _buildCompatibilityCheckCard(ThemeData theme, AppLocalizations l10n, double scale) {
    final isDark = theme.brightness == Brightness.dark;
    
    Widget statusRow(String title, bool? isOk, VoidCallback onRequest) {
      IconData icon;
      Color color;
      if (isOk == null) {
        icon = Icons.help_outline_rounded;
        color = Colors.grey;
      } else if (isOk) {
        icon = Icons.check_circle_rounded;
        color = Colors.green;
      } else {
        icon = Icons.error_rounded;
        color = Colors.redAccent;
      }

      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8.0),
        child: Row(
          children: [
            Icon(icon, color: color, size: 24 * scale),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 14 * scale,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            if (isOk == false)
              TextButton(
                onPressed: onRequest,
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Text(
                  l10n.onboardingBtnSettings,
                  style: TextStyle(fontSize: 12 * scale, fontWeight: FontWeight.bold),
                ),
              ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface.withValues(alpha: isDark ? 0.3 : 0.8),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.colorScheme.primary.withValues(alpha: 0.15)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(Icons.fact_check_rounded, color: theme.colorScheme.primary, size: 24 * scale),
                  const SizedBox(width: 12),
                  Text(
                    l10n.settingsCompatibilityCheckTitle,
                    style: TextStyle(fontSize: 16 * scale, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              IconButton(
                icon: Icon(Icons.refresh_rounded, color: theme.colorScheme.primary, size: 20 * scale),
                onPressed: _runCompatibilityTest,
                tooltip: l10n.settingsCompatibilityRefresh,
              ),
            ],
          ),
          const SizedBox(height: 12),
          statusRow(
            l10n.settingsCompatibilityAccessibility, 
            _isAccessibilityGranted, 
            () => AudioService(onSentenceReady: (_) {}).openAccessibilitySettings()
          ),
          const Divider(height: 8),
          statusRow(
            l10n.settingsCompatibilityMicrophone, 
            _isMicrophoneGranted, 
            () async {
              await Permission.microphone.request();
              _runCompatibilityTest();
            }
          ),
          const Divider(height: 8),
          statusRow(
            l10n.settingsCompatibilityPhone, 
            _isPhoneGranted, 
            () async {
              await Permission.phone.request();
              _runCompatibilityTest();
            }
          ),
          const Divider(height: 8),
          statusRow(
            l10n.settingsCompatibilityNotification, 
            _isNotificationGranted, 
            () async {
              await Permission.notification.request();
              _runCompatibilityTest();
            }
          ),
          const Divider(height: 8),
          statusRow(
            l10n.settingsCompatibilityBackground, 
            _isBackgroundServiceRunning, 
            () async {
              final service = FlutterBackgroundService();
              if (!await service.isRunning()) {
                await service.startService();
              }
              _runCompatibilityTest();
            }
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final l10n = AppLocalizations.of(context)!;
    final settingsProvider = context.watch<SettingsProvider>();
    final isSimpleMode = settingsProvider.isSimpleModeEnabled;

    double scale = isSimpleMode ? 1.3 : 1.0;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.settingsTitle, style: TextStyle(fontSize: 20 * scale)),
        centerTitle: false,
      ),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          // 1) Mode Switcher (Sık Sık Değiştirilebilir)
          SwitchListTile(
            title: Text(l10n.settingsSimpleMode, style: TextStyle(fontSize: 16 * scale, fontWeight: FontWeight.bold)),
            subtitle: Text(l10n.settingsSimpleModeDesc, style: TextStyle(fontSize: 12 * scale)),
            value: isSimpleMode,
            activeThumbColor: theme.colorScheme.primary,
            onChanged: (value) async {
              if (!value) {
                final verified = await _verifyCaregiverLock();
                if (!verified) return;
              }
              await settingsProvider.setSimpleModeEnabled(value);
              setState(() {});
            },
            secondary: Icon(Icons.accessibility_new_rounded, size: 24 * scale),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            tileColor: theme.colorScheme.surface.withValues(alpha: isDark ? 0.3 : 0.8),
          ),
          const SizedBox(height: 24),

          _buildCompatibilityCheckCard(theme, l10n, scale),
          const SizedBox(height: 24),

          // ──── BASİT GÖRÜNÜM (ELDER MODE) AKTİFSE ────
          if (isSimpleMode) ...[
            _buildSectionHeader(theme, l10n.settingsProtectionStatus, scale),
            SwitchListTile(
              title: Text(l10n.settingsThreatProtection, style: TextStyle(fontSize: 16 * scale, fontWeight: FontWeight.bold)),
              subtitle: Text(l10n.settingsThreatProtectionDesc, style: TextStyle(fontSize: 12 * scale)),
              value: _isProtectionActive,
              activeThumbColor: theme.colorScheme.primary,
              onChanged: (value) async {
                final verified = await _verifyCaregiverLock();
                if (!verified) return;
                await _saveProtectionActive(value);
              },
              secondary: Icon(Icons.security_rounded, size: 24 * scale, color: _isProtectionActive ? Colors.green : Colors.grey),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              tileColor: theme.colorScheme.surface.withValues(alpha: isDark ? 0.3 : 0.8),
            ),
            const SizedBox(height: 16),

            _buildSectionHeader(theme, l10n.settingsAppearanceAndLanguage, scale),
            // Language Selection
            Consumer<LocaleProvider>(
              builder: (context, localeProvider, child) {
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface.withValues(alpha: isDark ? 0.3 : 0.8),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: DropdownButtonFormField<String>(
                    isExpanded: true,
                    initialValue: localeProvider.locale.languageCode,
                    decoration: InputDecoration(
                      border: InputBorder.none,
                      labelText: l10n.settingsLanguageSelection,
                      labelStyle: TextStyle(fontWeight: FontWeight.bold, fontSize: 14 * scale),
                      icon: Icon(Icons.language_rounded, size: 24 * scale),
                    ),
                    items: [
                      DropdownMenuItem(value: 'tr', child: Text("Türkçe", style: TextStyle(fontSize: 14 * scale))),
                      DropdownMenuItem(value: 'en', child: Text("English", style: TextStyle(fontSize: 14 * scale))),
                    ],
                    onChanged: (val) {
                      if (val != null) {
                        localeProvider.setLocale(Locale(val));
                      }
                    },
                  ),
                );
              },
            ),
            const SizedBox(height: 16),
            
            // Dark Mode
            SwitchListTile(
              title: Text(l10n.settingsDarkMode, style: TextStyle(fontSize: 16 * scale, fontWeight: FontWeight.bold)),
              subtitle: Text(l10n.settingsDarkModeDesc, style: TextStyle(fontSize: 12 * scale)),
              value: isDark,
              activeThumbColor: theme.colorScheme.primary,
              onChanged: (value) async {
                themeNotifier.value = value ? ThemeMode.dark : ThemeMode.light;
                final prefs = await SharedPreferences.getInstance();
                await prefs.setString('theme_mode', value ? 'dark' : 'light');
              },
              secondary: Icon(isDark ? Icons.dark_mode_rounded : Icons.light_mode_rounded, size: 24 * scale),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              tileColor: theme.colorScheme.surface.withValues(alpha: isDark ? 0.3 : 0.8),
            ),
            const SizedBox(height: 16),

            _buildSectionHeader(theme, l10n.settingsSecurity, scale),
            // PIN Lock
            SwitchListTile(
              title: Text(l10n.settingsAppLock, style: TextStyle(fontSize: 16 * scale, fontWeight: FontWeight.bold)),
              subtitle: Text(_hasPin ? l10n.settingsPinActive : l10n.settingsPinInactive, style: TextStyle(fontSize: 12 * scale)),
              value: _hasPin,
              activeThumbColor: theme.colorScheme.primary,
              onChanged: (val) async {
                if (val) {
                  final result = await Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const PinScreen(isSettingPin: true)),
                  );
                  if (result == true) {
                    setState(() => _hasPin = true);
                  }
                } else {
                  final verified = await _verifyCaregiverLock();
                  if (!verified) return;
                  await SecurityService.deletePin();
                  setState(() => _hasPin = false);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(l10n.settingsPinRemoved)),
                    );
                  }
                }
              },
              secondary: Icon(Icons.lock_rounded, size: 24 * scale),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              tileColor: theme.colorScheme.surface.withValues(alpha: isDark ? 0.3 : 0.8),
            ),
            const SizedBox(height: 16),

            // Warn Suspicious Call Switch
            SwitchListTile(
              title: Text(l10n.settingsWarnSuspicious, style: TextStyle(fontSize: 16 * scale, fontWeight: FontWeight.bold)),
              subtitle: Text(l10n.settingsWarnSuspiciousDesc, style: TextStyle(fontSize: 12 * scale)),
              value: settingsProvider.showSuspiciousWarning,
              activeThumbColor: theme.colorScheme.primary,
              onChanged: (value) async {
                final verified = await _verifyCaregiverLock();
                if (!verified) return;
                await settingsProvider.setShowSuspiciousWarning(value);
              },
              secondary: Icon(Icons.warning_amber_rounded, size: 24 * scale),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              tileColor: theme.colorScheme.surface.withValues(alpha: isDark ? 0.3 : 0.8),
            ),
            const SizedBox(height: 16),

            // Trusted Contact Section
            _buildSectionHeader(theme, l10n.settingsSecurityAid, scale),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: theme.colorScheme.surface.withValues(alpha: isDark ? 0.3 : 0.8),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: theme.colorScheme.primary.withValues(alpha: 0.2)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.people_alt_rounded, color: theme.colorScheme.primary, size: 24 * scale),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          l10n.settingsTrustedContact,
                          style: TextStyle(fontSize: 16 * scale, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    l10n.settingsTrustedContactDesc,
                    style: TextStyle(fontSize: 12 * scale, color: theme.colorScheme.onSurface.withValues(alpha: 0.6)),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary.withValues(alpha: 0.05),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      settingsProvider.trustedContactName.isEmpty 
                        ? l10n.settingsNoContactAdded 
                        : "${settingsProvider.trustedContactName} - ${settingsProvider.trustedContactPhone}",
                      style: TextStyle(fontSize: 14 * scale, fontWeight: FontWeight.bold),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () async {
                        final verified = await _verifyCaregiverLock();
                        if (!verified) return;
                        if (context.mounted) {
                          _showTrustedContactDialog(context, settingsProvider);
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: Text(l10n.settingsSave, style: TextStyle(fontSize: 14 * scale)),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            
            // Trusted Contact Auto Notify Switch
            SwitchListTile(
              title: Text(l10n.settingsAutoNotify, style: TextStyle(fontSize: 16 * scale, fontWeight: FontWeight.bold)),
              subtitle: Text(l10n.settingsAutoNotifyDesc, style: TextStyle(fontSize: 12 * scale)),
              value: settingsProvider.autoNotifyTrustedContact,
              activeThumbColor: theme.colorScheme.primary,
              onChanged: (value) async {
                final verified = await _verifyCaregiverLock();
                if (!verified) return;
                await settingsProvider.setAutoNotifyTrustedContact(value);
              },
              secondary: Icon(Icons.sms_rounded, size: 24 * scale),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              tileColor: theme.colorScheme.surface.withValues(alpha: isDark ? 0.3 : 0.8),
            ),
            const SizedBox(height: 24),

            // Technical/Advanced settings entrance button
            ListTile(
              leading: Icon(Icons.settings_suggest_rounded, color: theme.colorScheme.primary, size: 24 * scale),
              title: Text(l10n.settingsAdvancedOptions, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16 * scale)),
              subtitle: Text(l10n.settingsPinRequiredDesc, style: TextStyle(fontSize: 12 * scale)),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              tileColor: theme.colorScheme.surface.withValues(alpha: isDark ? 0.3 : 0.8),
              trailing: Icon(Icons.arrow_forward_ios_rounded, size: 16 * scale),
              onTap: _handleAdvancedSettingsAccess,
            ),
            const SizedBox(height: 32),
          ]

          // ──── NORMAL GÖRÜNÜM (STANDART Mimarisi) ────
          else ...[
            _buildSectionHeader(theme, l10n.settingsAppearanceAndLanguage, scale),
            
            // Language Selection
            Consumer<LocaleProvider>(
              builder: (context, localeProvider, child) {
                return Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface.withValues(alpha: isDark ? 0.3 : 0.8),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: DropdownButtonFormField<String>(
                    isExpanded: true,
                    initialValue: localeProvider.locale.languageCode,
                    decoration: InputDecoration(
                      border: InputBorder.none,
                      labelText: l10n.settingsLanguageSelection,
                      labelStyle: const TextStyle(fontWeight: FontWeight.bold),
                      icon: const Icon(Icons.language_rounded),
                    ),
                    items: const [
                      DropdownMenuItem(value: 'tr', child: Text("Türkçe")),
                      DropdownMenuItem(value: 'en', child: Text("English")),
                    ],
                    onChanged: (val) {
                      if (val != null) {
                        localeProvider.setLocale(Locale(val));
                      }
                    },
                  ),
                );
              },
            ),
            
            SwitchListTile(
              title: Text(l10n.settingsDarkMode),
              subtitle: Text(l10n.settingsDarkModeDesc),
              value: isDark,
              activeThumbColor: theme.colorScheme.primary,
              onChanged: (value) async {
                themeNotifier.value = value ? ThemeMode.dark : ThemeMode.light;
                final prefs = await SharedPreferences.getInstance();
                await prefs.setString('theme_mode', value ? 'dark' : 'light');
              },
              secondary: Icon(isDark ? Icons.dark_mode_rounded : Icons.light_mode_rounded),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              tileColor: theme.colorScheme.surface.withValues(alpha: isDark ? 0.3 : 0.8),
            ),
            
            const SizedBox(height: 32),

            _buildSectionHeader(theme, l10n.settingsSecurity, scale),
            SwitchListTile(
              title: Text(l10n.settingsAppLock),
              subtitle: Text(_hasPin ? l10n.settingsPinActive : l10n.settingsPinInactive),
              value: _hasPin,
              activeThumbColor: theme.colorScheme.primary,
              onChanged: (val) async {
                if (val) {
                  final result = await Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const PinScreen(isSettingPin: true)),
                  );
                  if (result == true) {
                    setState(() => _hasPin = true);
                  }
                } else {
                  await SecurityService.deletePin();
                  setState(() => _hasPin = false);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(l10n.settingsPinRemoved)),
                    );
                  }
                }
              },
              secondary: const Icon(Icons.lock_rounded),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              tileColor: theme.colorScheme.surface.withValues(alpha: isDark ? 0.3 : 0.8),
            ),

            const SizedBox(height: 32),

            _buildSectionHeader(theme, l10n.settingsProtectionSettings, scale),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: theme.colorScheme.surface.withValues(alpha: isDark ? 0.3 : 0.8),
                borderRadius: BorderRadius.circular(16),
              ),
              child: DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: _analysisMode,
                decoration: InputDecoration(
                  border: InputBorder.none,
                  labelText: l10n.settingsCallsToAnalyze,
                  labelStyle: const TextStyle(fontWeight: FontWeight.bold),
                  icon: const Icon(Icons.record_voice_over_rounded),
                ),
                items: [
                  DropdownMenuItem(value: 'all', child: Text(l10n.settingsAnalyzeAll)),
                  DropdownMenuItem(value: 'incoming', child: Text(l10n.settingsAnalyzeIncoming)),
                  DropdownMenuItem(value: 'outgoing', child: Text(l10n.settingsAnalyzeOutgoing)),
                  DropdownMenuItem(value: 'unknown', child: Text(l10n.settingsAnalyzeUnknown)),
                ],
                onChanged: (val) {
                  if (val != null) _saveAnalysisMode(val);
                },
              ),
            ),
            
            const SizedBox(height: 16),
            SwitchListTile(
              title: Text(l10n.settingsCallRecorder),
              subtitle: Text(l10n.settingsCallRecorderDesc),
              value: _recordCalls,
              activeThumbColor: theme.colorScheme.primary,
              onChanged: _saveRecordCalls,
              secondary: const Icon(Icons.mic_external_on_rounded),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              tileColor: theme.colorScheme.surface.withValues(alpha: isDark ? 0.3 : 0.8),
            ),
            
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: theme.colorScheme.surface.withValues(alpha: isDark ? 0.3 : 0.8),
                borderRadius: BorderRadius.circular(16),
              ),
              child: DropdownButtonFormField<int>(
                isExpanded: true,
                initialValue: _audioSource,
                decoration: InputDecoration(
                  border: InputBorder.none,
                  labelText: l10n.settingsAudioSource,
                  labelStyle: const TextStyle(fontWeight: FontWeight.bold),
                  icon: const Icon(Icons.settings_voice_rounded),
                ),
                items: [
                  DropdownMenuItem(value: 0, child: Text(l10n.settingsAudioSourceDefault)),
                  DropdownMenuItem(value: 1, child: Text(l10n.settingsAudioSourceMic)),
                  DropdownMenuItem(value: 4, child: Text(l10n.settingsAudioSourceCall)),
                ],
                onChanged: (val) {
                  if (val != null) _saveAudioSource(val);
                },
              ),
            ),

            const SizedBox(height: 32),
            
            _buildSectionHeader(theme, l10n.settingsDataAndPrivacy, scale),

            // Storage Retention Dropdown
            Container(
              margin: const EdgeInsets.only(bottom: 16),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: theme.colorScheme.surface.withValues(alpha: isDark ? 0.3 : 0.8),
                borderRadius: BorderRadius.circular(16),
              ),
              child: DropdownButtonFormField<int>(
                isExpanded: true,
                initialValue: settingsProvider.recordingRetentionDays,
                decoration: InputDecoration(
                  border: InputBorder.none,
                  labelText: l10n.settingsStorageRetention,
                  labelStyle: const TextStyle(fontWeight: FontWeight.bold),
                  icon: const Icon(Icons.restore_from_trash_rounded),
                ),
                items: [
                  DropdownMenuItem(value: -1, child: Text(l10n.settingsNever)),
                  DropdownMenuItem(value: 7, child: Text(l10n.settingsDaysCount(7))),
                  DropdownMenuItem(value: 30, child: Text(l10n.settingsDaysCount(30))),
                  DropdownMenuItem(value: 90, child: Text(l10n.settingsDaysCount(90))),
                ],
                onChanged: (val) {
                  if (val != null) {
                    settingsProvider.setRecordingRetentionDays(val);
                  }
                },
              ),
            ),
            
            // Storage Statistics Card
            Container(
              margin: const EdgeInsets.only(bottom: 16),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: theme.colorScheme.surface.withValues(alpha: isDark ? 0.3 : 0.8),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: theme.colorScheme.primary.withValues(alpha: 0.1)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.sd_storage_rounded, color: theme.colorScheme.primary),
                      const SizedBox(width: 12),
                      Text(
                        l10n.settingsStorageStats,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(l10n.settingsTotalRecordings),
                      Text(
                        "${settingsProvider.totalRecordingsCount}",
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  const Divider(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(l10n.settingsTotalDiskUsage),
                      Text(
                        "${settingsProvider.totalDiskUsageMB.toStringAsFixed(2)} MB",
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  const Divider(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(l10n.settingsLastCleanup),
                      Expanded(
                        child: Text(
                          _formatDateTime(settingsProvider.lastCleanupTime, l10n),
                          style: const TextStyle(fontWeight: FontWeight.bold),
                          textAlign: TextAlign.end,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () async {
                        await settingsProvider.runAutoCleanup();
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(l10n.settingsCleanNowSuccess),
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                        }
                      },
                      icon: const Icon(Icons.cleaning_services_rounded),
                      label: Text(l10n.settingsCleanNow),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            ListTile(
              leading: const Icon(Icons.delete_sweep_rounded, color: Colors.redAccent),
              title: Text(l10n.settingsClearHistory, style: const TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
              subtitle: Text(l10n.settingsClearHistoryDesc),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              tileColor: theme.colorScheme.surface.withValues(alpha: isDark ? 0.3 : 0.8),
              onTap: () async {
                final bool? confirm = await showDialog(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    backgroundColor: theme.colorScheme.surface,
                    title: Text(l10n.settingsClearHistoryDialogTitle),
                    content: Text(l10n.settingsClearHistoryDialogContent),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx, false), 
                        child: Text(l10n.settingsCancel)
                      ),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
                        onPressed: () => Navigator.pop(ctx, true),
                        child: Text(l10n.settingsDelete, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                );

                if (confirm == true) {
                  await HistoryService().clearHistory();
                  await settingsProvider.loadStorageStats();
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(l10n.settingsHistoryClearedSuccess),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  }
                }
              },
            ),
            
            const SizedBox(height: 32),
            
            _buildSectionHeader(theme, l10n.settingsAbout, scale),
            ListTile(
              leading: const Icon(Icons.info_outline_rounded),
              title: Text(l10n.settingsVersionInfo, style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text(l10n.settingsVersionDesc),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              tileColor: theme.colorScheme.surface.withValues(alpha: isDark ? 0.3 : 0.8),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSectionHeader(ThemeData theme, String title, double scale) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12, left: 8),
      child: Text(
        title,
        style: TextStyle(
          color: theme.colorScheme.primary,
          fontWeight: FontWeight.bold,
          letterSpacing: 1.2,
          fontSize: 13 * scale,
        ),
      ),
    );
  }
}
