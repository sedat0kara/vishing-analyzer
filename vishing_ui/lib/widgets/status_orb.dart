import 'package:flutter/material.dart';
import '../l10n/app_localizations.dart';

class StatusOrb extends StatefulWidget {
  final bool isListening;

  const StatusOrb({super.key, required this.isListening});

  @override
  State<StatusOrb> createState() => _StatusOrbState();
}

class _StatusOrbState extends State<StatusOrb> with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    );
    _pulseAnimation = Tween<double>(begin: 0.8, end: 1.2).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    if (widget.isListening) {
      _pulseController.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(covariant StatusOrb oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isListening && !oldWidget.isListening) {
      _pulseController.repeat(reverse: true);
    } else if (!widget.isListening && oldWidget.isListening) {
      _pulseController.stop();
      _pulseController.animateTo(0.0, duration: const Duration(milliseconds: 500));
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final l10n = AppLocalizations.of(context)!;
    
    // Yüksek kontrastlı durum renkleri
    final idleColor = isDark ? Colors.blueGrey.shade700 : Colors.blueGrey.shade300;
    final activeColor = theme.colorScheme.primary;

    return AnimatedBuilder(
      animation: _pulseAnimation,
      builder: (context, child) {
        final scale = widget.isListening ? _pulseAnimation.value : 1.0;
        final color = widget.isListening ? activeColor : idleColor;

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Transform.scale(
              scale: scale,
              child: Container(
                height: 60,
                width: 60,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: color.withValues(alpha:isDark ? 0.3 : 0.8),
                  boxShadow: [
                    if (widget.isListening)
                      BoxShadow(
                        color: color.withValues(alpha:0.5),
                        blurRadius: 20 * scale,
                        spreadRadius: 8 * scale,
                      ),
                  ],
                  border: Border.all(
                    color: color,
                    width: 2,
                  ),
                ),
                child: Icon(
                  widget.isListening ? Icons.graphic_eq : Icons.mic_none,
                  color: isDark ? color : Colors.white,
                  size: 28,
                ),
              ),
            ),
            const SizedBox(height: 16),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              child: Text(
                widget.isListening ? l10n.statusSystemListening : l10n.statusWaitingForCall,
                key: ValueKey(widget.isListening),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 2,
                  color: widget.isListening ? color : theme.colorScheme.onSurface.withValues(alpha:0.5),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
