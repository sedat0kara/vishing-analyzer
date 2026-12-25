import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:animate_do/animate_do.dart';
import '../l10n/app_localizations.dart';

class ThreatChart extends StatelessWidget {
  final List<Map<String, dynamic>> logs;

  const ThreatChart({super.key, required this.logs});

  List<BarChartGroupData> _generateChartData(ThemeData theme) {
    // Son 7 günü temsil eden boş veri dizisi
    final now = DateTime.now();
    List<int> threatCountPerDay = List.filled(7, 0);

    for (var log in logs) {
      if (log['time'] == null || log['risk'] == 'LOW') continue;
      
      try {
        final date = DateTime.parse(log['time']);
        final diff = now.difference(date).inDays;
        
        // Sadece son 7 gün içindeki yüksek/orta riskli logları say
        if (diff >= 0 && diff < 7) {
          threatCountPerDay[6 - diff]++; // 6 = bugün, 0 = 6 gün önce
        }
      } catch (_) {}
    }

    return List.generate(7, (index) {
      final value = threatCountPerDay[index].toDouble();
      
      return BarChartGroupData(
        x: index,
        barRods: [
          BarChartRodData(
            toY: value,
            width: 14,
            gradient: LinearGradient(
              colors: [
                theme.colorScheme.primary.withValues(alpha: 0.5),
                theme.colorScheme.primary,
              ],
              begin: Alignment.bottomCenter,
              end: Alignment.topCenter,
            ),
            borderRadius: BorderRadius.circular(4),
            backDrawRodData: BackgroundBarChartRodData(
              show: true,
              toY: 10, // Maksimum Y varsayılan arka planı
              color: theme.colorScheme.onSurface.withValues(alpha: 0.05),
            ),
          ),
        ],
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final l10n = AppLocalizations.of(context)!;

    return FadeInUp(
      duration: const Duration(milliseconds: 600),
      delay: const Duration(milliseconds: 200),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface.withValues(alpha: isDark ? 0.3 : 1.0),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: theme.colorScheme.onSurface.withValues(alpha: 0.05),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.bar_chart_rounded, color: theme.colorScheme.primary),
                const SizedBox(width: 8),
                Text(
                  l10n.threatChartTitle,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            SizedBox(
              height: 150,
              child: BarChart(
                BarChartData(
                  alignment: BarChartAlignment.spaceAround,
                  maxY: 10,
                  barTouchData: BarTouchData(
                    enabled: true,
                    touchTooltipData: BarTouchTooltipData(
                      getTooltipColor: (_) => theme.colorScheme.surface,
                      getTooltipItem: (group, groupIndex, rod, rodIndex) {
                        return BarTooltipItem(
                          l10n.threatChartTooltip(rod.toY.toInt().toString()),
                          TextStyle(color: theme.colorScheme.primary, fontWeight: FontWeight.bold),
                        );
                      },
                    ),
                  ),
                  titlesData: FlTitlesData(
                    show: true,
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (value, meta) {
                          // [Audit #8] Dinamik gün etiketleri
                          final allDays = [
                            l10n.dayMon, l10n.dayTue, l10n.dayWed,
                            l10n.dayThu, l10n.dayFri, l10n.daySat, l10n.daySun
                          ];
                          final now = DateTime.now();
                          final dayIndex = now.subtract(Duration(days: 6 - value.toInt())).weekday - 1;
                          return Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(
                              allDays[dayIndex % 7],
                              style: TextStyle(
                                color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  ),
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    drawHorizontalLine: true,
                    horizontalInterval: 5,
                    getDrawingHorizontalLine: (value) => FlLine(
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.05),
                      strokeWidth: 1,
                      dashArray: [5, 5],
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  barGroups: _generateChartData(theme),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
