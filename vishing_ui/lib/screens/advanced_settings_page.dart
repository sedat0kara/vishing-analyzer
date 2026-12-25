import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/constants.dart';
import '../l10n/app_localizations.dart';
import '../services/history_service.dart';

class AdvancedSettingsPage extends StatefulWidget {
  const AdvancedSettingsPage({super.key});

  @override
  State<AdvancedSettingsPage> createState() => _AdvancedSettingsPageState();
}

class _AdvancedSettingsPageState extends State<AdvancedSettingsPage> {
  String _analysisMode = 'all';
  bool _recordCalls = false;
  int _audioSource = 0;

  // VAD & Network Settings
  double _energyThreshold = energyThreshold;
  int _silenceThreshold = silenceThresholdBytes;
  int _maxBufferLimit = maxBufferLimitBytes;
  final TextEditingController _backendUrlController = TextEditingController();

  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadAdvancedSettings();
  }

  Future<void> _loadAdvancedSettings() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _analysisMode = prefs.getString('analysis_mode') ?? 'all';
      _recordCalls = prefs.getBool('record_calls') ?? false;
      _audioSource = prefs.getInt('audio_source') ?? 0;

      _energyThreshold = prefs.getDouble('vad_energy_threshold') ?? energyThreshold;
      _silenceThreshold = prefs.getInt('vad_silence_threshold') ?? silenceThresholdBytes;
      _maxBufferLimit = prefs.getInt('vad_max_buffer_limit') ?? maxBufferLimitBytes;
      _backendUrlController.text = prefs.getString('backend_base_url') ?? backendBaseUrl;

      _isLoading = false;
    });
  }

  Future<void> _saveSetting<T>(String key, T value) async {
    final prefs = await SharedPreferences.getInstance();
    if (value is String) {
      await prefs.setString(key, value);
    } else if (value is bool) {
      await prefs.setBool(key, value);
    } else if (value is int) {
      await prefs.setInt(key, value);
    } else if (value is double) {
      await prefs.setDouble(key, value);
    }
  }

  void _showSavedSnackBar() {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context)!.settingsSaved),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  void dispose() {
    _backendUrlController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final l10n = AppLocalizations.of(context)!;

    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.advancedTitle),
        centerTitle: false,
      ),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          _buildSectionHeader(theme, l10n.settingsProtectionSettings),
          
          // Analysis Mode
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
                if (val != null) {
                  setState(() => _analysisMode = val);
                  _saveSetting('analysis_mode', val);
                  _showSavedSnackBar();
                }
              },
            ),
          ),
          const SizedBox(height: 16),

          // Call Recorder Switch
          SwitchListTile(
            title: Text(l10n.settingsCallRecorder),
            subtitle: Text(l10n.settingsCallRecorderDesc),
            value: _recordCalls,
            activeThumbColor: theme.colorScheme.primary,
            onChanged: (val) {
              setState(() => _recordCalls = val);
              _saveSetting('record_calls', val);
              _showSavedSnackBar();
            },
            secondary: const Icon(Icons.mic_external_on_rounded),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            tileColor: theme.colorScheme.surface.withValues(alpha: isDark ? 0.3 : 0.8),
          ),
          const SizedBox(height: 16),

          // Audio Source Selection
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
                if (val != null) {
                  setState(() => _audioSource = val);
                  _saveSetting('audio_source', val);
                  _showSavedSnackBar();
                }
              },
            ),
          ),
          const SizedBox(height: 24),

          // VAD Thresholds
          _buildSectionHeader(theme, l10n.advancedThresholds),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: theme.colorScheme.surface.withValues(alpha: isDark ? 0.3 : 0.8),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.advancedRmsThreshold(_energyThreshold.toStringAsFixed(4)),
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                ),
                Slider(
                  value: _energyThreshold,
                  min: 0.001,
                  max: 0.05,
                  onChanged: (val) {
                    setState(() => _energyThreshold = val);
                  },
                  onChangeEnd: (val) {
                    _saveSetting('vad_energy_threshold', val);
                    _showSavedSnackBar();
                  },
                ),
                const SizedBox(height: 8),
                Text(
                  l10n.advancedSilenceDetection(_silenceThreshold.toString(), (_silenceThreshold / 32000).toStringAsFixed(1)),
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                ),
                Slider(
                  value: _silenceThreshold.toDouble(),
                  min: 8000,
                  max: 48000,
                  divisions: 5,
                  onChanged: (val) {
                    setState(() => _silenceThreshold = val.toInt());
                  },
                  onChangeEnd: (val) {
                    _saveSetting('vad_silence_threshold', val.toInt());
                    _showSavedSnackBar();
                  },
                ),
                const SizedBox(height: 8),
                Text(
                  l10n.advancedMaxSpeechBuffer(_maxBufferLimit.toString(), (_maxBufferLimit / 32000).toStringAsFixed(1)),
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                ),
                Slider(
                  value: _maxBufferLimit.toDouble(),
                  min: 16000,
                  max: 96000,
                  divisions: 5,
                  onChanged: (val) {
                    setState(() => _maxBufferLimit = val.toInt());
                  },
                  onChangeEnd: (val) {
                    _saveSetting('vad_max_buffer_limit', val.toInt());
                    _showSavedSnackBar();
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Backend Stream Configuration
          _buildSectionHeader(theme, l10n.advancedStreamConfig),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: theme.colorScheme.surface.withValues(alpha: isDark ? 0.3 : 0.8),
              borderRadius: BorderRadius.circular(16),
            ),
            child: TextField(
              controller: _backendUrlController,
              decoration: const InputDecoration(
                border: InputBorder.none,
                labelText: "Backend Base URL",
                icon: Icon(Icons.dns_rounded),
              ),
              onChanged: (val) {
                _saveSetting('backend_base_url', val);
              },
            ),
          ),
          const SizedBox(height: 24),

          // Debug & Dev Options
          _buildSectionHeader(theme, l10n.advancedDebugDev),
          ListTile(
            leading: const Icon(Icons.bug_report_rounded, color: Colors.orangeAccent),
            title: Text(l10n.advancedSimulateHighRisk, style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text(l10n.advancedSimulateHighRiskDesc),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            tileColor: theme.colorScheme.surface.withValues(alpha: isDark ? 0.3 : 0.8),
            onTap: () async {
              final messenger = ScaffoldMessenger.of(context);
              await HistoryService().saveCallLog(
                name: l10n.historyBackgroundCall,
                risk: "HIGH",
                desc: l10n.historyBackgroundCallVishing,
              );
              messenger.showSnackBar(
                SnackBar(
                  content: Text(l10n.advancedSimulateSuccess),
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(ThemeData theme, String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12, left: 8),
      child: Text(
        title,
        style: TextStyle(
          color: theme.colorScheme.primary,
          fontWeight: FontWeight.bold,
          letterSpacing: 1.2,
          fontSize: 13,
        ),
      ),
    );
  }
}
