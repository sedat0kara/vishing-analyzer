import 'dart:async';
import 'package:flutter/material.dart';
import 'package:animate_do/animate_do.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../l10n/app_localizations.dart';
import '../core/settings_provider.dart';
import '../services/history_service.dart';
import '../widgets/security_gauge.dart';
import '../widgets/threat_chart.dart';
import '../widgets/audio_player_sheet.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  final HistoryService _historyService = HistoryService();
  final _service = FlutterBackgroundService();
  StreamSubscription<Map<String, dynamic>?>? _liveSubscription;
  
  List<Map<String, dynamic>> _logs = [];
  Map<String, int> _stats = {"scanned": 0, "risk": 0};
  
  // Live Analysis States
  bool _isLiveActive = false;
  String _liveRisk = "LOW";
  String _liveTranscript = "";

  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
    _listenLiveCall();
  }

  void _listenLiveCall() {
    _liveSubscription = _service.on('update').listen((event) {
      if (event == null || !mounted) return;

      setState(() {
        if (event.containsKey('isListening')) {
          _isLiveActive = event['isListening'] as bool;
          // Eğer dinleme bitmişse (false) geçmişi hemen güncelle
          if (!_isLiveActive) {
            _loadData(); 
          }
        }
        if (event.containsKey('riskLevel')) {
          _liveRisk = event['riskLevel'].toString();
        }
        if (event.containsKey('transcript')) {
           final t = event['transcript'].toString();
           // Sadece son kelimeleri göstermek için (max 50 karakter)
           _liveTranscript = t.length > 50 ? "...${t.substring(t.length - 50)}" : t;
        }
      });
    });
  }

  Future<void> _loadData() async {
    final logs = await _historyService.getCallLogs();
    final stats = await _historyService.getStats();

    if (!mounted) return;
    setState(() {
      _logs = logs;
      _stats = stats;
      _isLoading = false;
    });
  }

  double _calculateSecurityScore() {
    if (_stats["scanned"] == 0) return 100.0;
    
    // Basit bir skor hesaplama: ((Taranan - Riskli) / Taranan) * 100
    final int safe = _stats["scanned"]! - _stats["risk"]!;
    double score = (safe / _stats["scanned"]!) * 100.0;
    
    // Güvenlik illüzyonu için asla tam 0 olmasın
    if (score < 15) score = 15;
    return score;
  }

  String _formatTime(String isoTime) {
    try {
      final date = DateTime.parse(isoTime);
      final now = DateTime.now();
      final difference = now.difference(date);

      if (difference.inMinutes < 60) {
        return "${difference.inMinutes}m ago";
      } else if (difference.inHours < 24) {
        return "${difference.inHours}h ago";
      }
      return DateFormat('MMM dd, HH:mm').format(date);
    } catch (_) {
      return "Unknown";
    }
  }

  @override
  void dispose() {
    _liveSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final settingsProvider = context.watch<SettingsProvider>();
    final isSimpleMode = settingsProvider.isSimpleModeEnabled;
    final double scale = isSimpleMode ? 1.3 : 1.0;

    final double score = _calculateSecurityScore();
    String statusText = l10n.dashboardProtectionActive;
    if (score < 70) statusText = l10n.dashboardActionRequired;
    if (score < 40) statusText = l10n.dashboardCriticalRisk;
    
    String subText = l10n.dashboardScannedClean(_stats["scanned"].toString());
    if (_stats["risk"]! > 0) {
      subText = l10n.dashboardThreatsBlockedSub(_stats["risk"].toString());
    }

    // Yaşlı modunda geçmiş aramaları filtreleyip sadece uyarıları gösterme veya tümünü sadeleştirme
    final displayLogs = isSimpleMode 
        ? _logs.where((l) => l["risk"] == "HIGH" || l["risk"] == "MEDIUM").toList()
        : _logs;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.dashboardTitle, style: TextStyle(fontSize: 20 * scale)),
        centerTitle: false,
        actions: [
          IconButton(
            icon: Icon(Icons.refresh_rounded, size: 24 * scale),
            onPressed: () {
              setState(() => _isLoading = true);
              _loadData();
            },
            tooltip: "Yenile",
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator()) 
        : RefreshIndicator(
            onRefresh: _loadData,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.only(left: 24.0, right: 24.0, top: 12.0, bottom: 40.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 1) Hero Section: Radial Gauge
                  SecurityGauge(
                    score: score, 
                    statusText: statusText,
                    subText: subText,
                  ),
                  
                  const SizedBox(height: 24),
                  
                  // 2) Live Analysis Banner (Eğer Aktifse)
                  if (_isLiveActive)
                    FadeInDown(
                      duration: const Duration(milliseconds: 400),
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 24),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: _liveRisk == "HIGH" 
                              ? const Color(0xFFFF3B30).withValues(alpha: 0.2)
                              : theme.colorScheme.secondary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: _liveRisk == "HIGH" 
                                ? const Color(0xFFFF3B30) 
                                : theme.colorScheme.secondary.withValues(alpha: 0.5),
                          ),
                        ),
                        child: Row(
                          children: [
                            Animate(
                              effects: const [ScaleEffect(duration: Duration(seconds: 1), begin: Offset(0.8, 0.8), end: Offset(1.2, 1.2), curve: Curves.easeInOut)],
                              child: Container(
                                width: 12 * scale, height: 12 * scale,
                                decoration: BoxDecoration(
                                  color: _liveRisk == "HIGH" ? const Color(0xFFFF3B30) : theme.colorScheme.secondary,
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    l10n.dashboardLiveAnalysis,
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: _liveRisk == "HIGH" ? const Color(0xFFFF3B30) : theme.colorScheme.secondary,
                                      fontSize: 12 * scale,
                                      letterSpacing: 1.5,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    _liveTranscript.isEmpty ? l10n.dashboardListeningPatterns : '"$_liveTranscript"',
                                    style: TextStyle(fontSize: 13 * scale, color: theme.colorScheme.onSurface.withValues(alpha: 0.8), fontStyle: FontStyle.italic),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  )
                                ],
                              ),
                            )
                          ],
                        ),
                      ),
                    ),
                  
                  // 3) Threat Statistics Graph (Basit modda gizlenir)
                  if (!isSimpleMode) ...[
                    ThreatChart(logs: _logs),
                    const SizedBox(height: 24),
                  ],
                  
                  // 4) Micro Stats
                  Row(
                    children: [
                      Expanded(
                        child: _buildMicroStat(
                          context,
                          title: l10n.dashboardScannedToday,
                          value: "${_stats["scanned"]}",
                          color: Colors.blueAccent,
                          scale: scale,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: _buildMicroStat(
                          context,
                          title: l10n.dashboardThreatsBlocked,
                          value: "${_stats["risk"]}",
                          color: const Color(0xFFFF3B30),
                          scale: scale,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 32),

                  _buildSectionTitle(theme, l10n.dashboardRecentIncidents, scale),
                  const SizedBox(height: 16),
                  
                  // 5) Loglar (Badge formatlı)
                  displayLogs.isEmpty 
                    ? Padding(
                        padding: const EdgeInsets.symmetric(vertical: 40),
                        child: Center(
                          child: Text(
                            l10n.dashboardNoIncidents,
                            style: TextStyle(color: theme.colorScheme.onSurface.withValues(alpha: 0.5), fontSize: 14 * scale),
                          ),
                        ),
                      )
                    : ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: displayLogs.length,
                        separatorBuilder: (context, index) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          return FadeInUp(
                            duration: Duration(milliseconds: 300 + (index * 100)),
                            child: _buildLogBadge(context, displayLogs[index], scale),
                          );
                        },
                      ),
                ],
              ),
            ),
          ),
    );
  }

  Widget _buildSectionTitle(ThemeData theme, String title, double scale) {
    return Row(
      children: [
        Icon(Icons.terminal_rounded, size: 20 * scale, color: theme.colorScheme.primary),
        const SizedBox(width: 8),
        Text(
          title.toUpperCase(),
          style: TextStyle(
            fontSize: 14 * scale,
            fontWeight: FontWeight.bold,
            color: theme.colorScheme.onSurface,
            letterSpacing: 1.5,
          ),
        ),
      ],
    );
  }

  Widget _buildMicroStat(BuildContext context, {required String title, required String value, required Color color, double scale = 1.0}) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    
    return Container(
      padding: EdgeInsets.symmetric(vertical: 16 * scale, horizontal: 20 * scale),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface.withValues(alpha: isDark ? 0.3 : 1.0),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: color.withValues(alpha: 0.3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: TextStyle(fontSize: 24 * scale, fontWeight: FontWeight.bold, color: color),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: TextStyle(fontSize: 12 * scale, color: theme.colorScheme.onSurface.withValues(alpha: 0.6), fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }

  Widget _buildLogBadge(BuildContext context, Map<String, dynamic> log, double scale) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final l10n = AppLocalizations.of(context)!;
    
    final isHigh = log["risk"] == "HIGH";
    final isMedium = log["risk"] == "MEDIUM";

    Color badgeColor = const Color(0xFF34C759); // LOW
    String badgeText = l10n.dashboardSafe;
    
    if (isHigh) {
      badgeColor = const Color(0xFFFF3B30);
      badgeText = l10n.dashboardHighRisk;
    } else if (isMedium) {
      badgeColor = const Color(0xFFFF9F0A);
      badgeText = l10n.dashboardWarning;
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface.withValues(alpha: isDark ? 0.4 : 1.0),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.colorScheme.onSurface.withValues(alpha: 0.05)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Sol Kısım: Rozet
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: badgeColor.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: badgeColor.withValues(alpha: 0.5)),
            ),
            child: Text(
              badgeText,
              style: TextStyle(color: badgeColor, fontSize: 10 * scale, fontWeight: FontWeight.bold, letterSpacing: 1),
            ),
          ),
          const SizedBox(width: 16),
          
          // Orta Kısım: Detay
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  log["name"] ?? "Unknown Source",
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15 * scale),
                ),
                const SizedBox(height: 4),
                Text(
                  log["desc"] ?? "Muted activity",
                  style: TextStyle(fontSize: 13 * scale, color: theme.colorScheme.onSurface.withValues(alpha: 0.6)),
                ),
              ],
            ),
          ),
          
          // Sağ Kısım: Zaman ve Oynatıcı Butonu
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                _formatTime(log["time"] ?? ""),
                style: TextStyle(fontSize: 11 * scale, color: theme.colorScheme.onSurface.withValues(alpha: 0.4), fontWeight: FontWeight.w600),
              ),
              if (log["audioPath"] != null) ...[
                const SizedBox(height: 12),
                InkWell(
                  onTap: () {
                    showModalBottomSheet(
                      context: context,
                      backgroundColor: Colors.transparent,
                      isScrollControlled: true,
                      builder: (ctx) => AudioPlayerSheet(audioPath: log["audioPath"]),
                    );
                  },
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.play_circle_fill_rounded, size: 14 * scale, color: theme.colorScheme.primary),
                        const SizedBox(width: 4),
                        Text(l10n.dashboardListen, style: TextStyle(fontSize: 10 * scale, fontWeight: FontWeight.bold, color: theme.colorScheme.primary)),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
