import 'package:flutter/material.dart';
import 'package:syncfusion_flutter_gauges/gauges.dart';
import 'package:animate_do/animate_do.dart';
import 'package:provider/provider.dart';
import '../core/settings_provider.dart';
import '../l10n/app_localizations.dart';

class SecurityGauge extends StatelessWidget {
  final double score;
  final String statusText;
  final String subText;

  const SecurityGauge({
    super.key,
    required this.score,
    required this.statusText,
    required this.subText,
  });

  Color _getScoreColor(double val) {
    if (val >= 90) return const Color(0xFF34C759); // Safe (Yeşil)
    if (val >= 70) return const Color(0xFFFF9F0A); // Medium (Turuncu)
    return const Color(0xFFFF3B30); // High Risk (Kırmızı)
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    
    final settingsProvider = context.watch<SettingsProvider>();
    final isSimpleMode = settingsProvider.isSimpleModeEnabled;
    final double scale = isSimpleMode ? 1.3 : 1.0;

    // Yüzdeye göre renk bul
    final targetColor = _getScoreColor(score);

    return FadeInDown(
      duration: const Duration(milliseconds: 600),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 24),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface.withValues(alpha: isDark ? 0.3 : 1.0),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: targetColor.withValues(alpha: 0.3),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: targetColor.withValues(alpha: 0.1),
              blurRadius: 30,
              spreadRadius: 2,
            )
          ],
        ),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.security_rounded, color: targetColor, size: 28 * scale),
                const SizedBox(width: 8),
                Text(
                  AppLocalizations.of(context)!.dashboardSecurityScore,
                  style: TextStyle(
                    fontSize: 16 * scale,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1.2,
                    color: targetColor,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 200 + (20 * scale),
              child: SfRadialGauge(
                axes: <RadialAxis>[
                  RadialAxis(
                    minimum: 0,
                    maximum: 100,
                    showLabels: false,
                    showTicks: false,
                    axisLineStyle: AxisLineStyle(
                      thickness: 0.15,
                      cornerStyle: CornerStyle.bothCurve,
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.1),
                      thicknessUnit: GaugeSizeUnit.factor,
                    ),
                    pointers: <GaugePointer>[
                      RangePointer(
                        value: score,
                        cornerStyle: CornerStyle.bothCurve,
                        width: 0.15,
                        sizeUnit: GaugeSizeUnit.factor,
                        enableAnimation: true,
                        animationDuration: 1500,
                        animationType: AnimationType.easeOutBack,
                        gradient: SweepGradient(
                          colors: <Color>[
                            targetColor.withValues(alpha: 0.4),
                            targetColor,
                          ],
                          stops: const <double>[0.1, 1],
                        ),
                      ),
                    ],
                    annotations: <GaugeAnnotation>[
                      GaugeAnnotation(
                        positionFactor: 0.1,
                        angle: 90,
                        widget: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              "${score.toInt()}%",
                              style: TextStyle(
                                fontSize: 44 * scale,
                                fontWeight: FontWeight.bold,
                                color: theme.colorScheme.onSurface,
                              ),
                            ),
                            Text(
                              statusText,
                              style: TextStyle(
                                fontSize: 13 * scale,
                                color: theme.colorScheme.onSurface.withValues(alpha: 0.8),
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              subText,
                              style: TextStyle(
                                fontSize: 10 * scale,
                                color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                                fontWeight: FontWeight.w500,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
