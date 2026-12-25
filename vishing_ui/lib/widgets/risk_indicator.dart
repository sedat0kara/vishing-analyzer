import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/settings_provider.dart';
import '../core/theme.dart';
import '../l10n/app_localizations.dart';

class RiskIndicator extends StatelessWidget {
  final String riskLevel;

  const RiskIndicator({
    super.key,
    required this.riskLevel,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final riskColor = AppTheme.riskColor(riskLevel);

    final l10n = AppLocalizations.of(context)!;
    final settingsProvider = context.watch<SettingsProvider>();
    final isSimpleMode = settingsProvider.isSimpleModeEnabled;
    final double scale = isSimpleMode ? 1.3 : 1.0;

    return TweenAnimationBuilder<Color?>(
      tween: ColorTween(begin: Colors.grey, end: riskColor),
      duration: const Duration(milliseconds: 500),
      builder: (context, color, child) {
        return Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 40),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface.withValues(alpha:isDark ? 0.5 : 1.0),
            borderRadius: BorderRadius.circular(32),
            border: Border.all(
              color: color!.withValues(alpha:isDark ? 0.3 : 0.1),
              width: 2,
            ),
            boxShadow: [
              BoxShadow(
                color: color.withValues(alpha:isDark ? 0.15 : 0.05),
                blurRadius: 30,
                spreadRadius: 5,
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: color.withValues(alpha:0.1),
                ),
                child: Icon(
                  _getRiskIcon(riskLevel),
                  size: 48 * scale,
                  color: color,
                ),
              ),
              const SizedBox(height: 24),
              Text(
                l10n.riskSecurityStatus,
                style: TextStyle(
                  fontSize: 12 * scale,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 2.5,
                  color: theme.colorScheme.onSurface.withValues(alpha:0.5),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _getRiskText(riskLevel, l10n),
                style: TextStyle(
                  fontSize: 32 * scale,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 2,
                  color: color,
                  shadows: isDark
                      ? [Shadow(color: color.withValues(alpha:0.5), blurRadius: 15)]
                      : null,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  IconData _getRiskIcon(String level) {
    switch (level.toUpperCase()) {
      case 'HIGH':
        return Icons.warning_rounded;
      case 'MEDIUM':
        return Icons.gpp_maybe_rounded;
      default:
        return Icons.gpp_good_rounded;
    }
  }

  String _getRiskText(String level, AppLocalizations l10n) {
    switch (level.toUpperCase()) {
      case 'HIGH':
        return l10n.riskHighRisk;
      case 'MEDIUM':
        return l10n.riskMediumRisk;
      default:
        return l10n.riskSafe;
    }
  }
}
