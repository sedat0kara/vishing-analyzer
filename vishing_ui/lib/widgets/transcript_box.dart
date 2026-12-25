import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/settings_provider.dart';
import '../l10n/app_localizations.dart';

class TranscriptBox extends StatelessWidget {
  final String transcript;
  final bool isListening;

  const TranscriptBox({
    super.key,
    required this.transcript,
    required this.isListening,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final l10n = AppLocalizations.of(context)!;
    final settingsProvider = context.watch<SettingsProvider>();
    final isSimpleMode = settingsProvider.isSimpleModeEnabled;
    final double scale = isSimpleMode ? 1.3 : 1.0;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface.withValues(alpha:isDark ? 0.6 : 1.0),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: theme.colorScheme.onSurface.withValues(alpha:isDark ? 0.1 : 0.05),
          width: 1.5,
        ),
        boxShadow: [
          if (!isDark)
            BoxShadow(
              color: Colors.black.withValues(alpha:0.03),
              blurRadius: 20,
              spreadRadius: 5,
              offset: const Offset(0, 10),
            ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.terminal_rounded,
                size: 16 * scale,
                color: theme.colorScheme.onSurface.withValues(alpha:0.5),
              ),
              const SizedBox(width: 8),
              Text(
                l10n.transcriptCenterTitle,
                style: TextStyle(
                  fontSize: 11 * scale,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.5,
                  color: theme.colorScheme.onSurface.withValues(alpha:0.5),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Expanded(
            child: SingleChildScrollView(
              child: transcript.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 40),
                        child: Text(
                          isListening
                              ? l10n.transcriptConnected
                              : l10n.transcriptWaiting,
                          style: TextStyle(
                            fontSize: 16 * scale,
                            color: theme.colorScheme.onSurface.withValues(alpha:0.4),
                            fontStyle: FontStyle.italic,
                            fontFamily: 'Courier',
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    )
                  : _buildHighlightedText(context, theme, isDark, scale),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHighlightedText(BuildContext context, ThemeData theme, bool isDark, double scale) {
    final lang = Localizations.localeOf(context).languageCode;
    
    // Vishing saldırılarında sık görülen kritik anahtar kelimeler (Türkçe & İngilizce)
    final List<String> dangerKeywords = lang == 'en'
        ? [
            "password", "pin", "card", "cvv", "account", "iban", "identity", "suspicious",
            "code", "verification", "bank", "credit", "cancel", "fine", "seizure", "police", "prosecutor"
          ]
        : [
            "şifre", "kart", "cvv", "hesap", "iban", "kimlik", "şüpheli", 
            "kod", "onay", "banka", "kredi", "iptal", "ceza", "haciz", "polis", "savcı"
          ];

    final defaultStyle = TextStyle(
      fontSize: 17 * scale,
      height: 1.6,
      color: theme.colorScheme.onSurface.withValues(alpha: 0.9),
      fontFamily: 'Courier',
      fontWeight: FontWeight.w500,
    );

    final highlightStyle = defaultStyle.copyWith(
      color: isDark ? const Color(0xFFFF5252) : const Color(0xFFD32F2F),
      fontWeight: FontWeight.w900,
      backgroundColor: isDark 
          ? const Color(0xFFFF5252).withValues(alpha: 0.15) 
          : const Color(0xFFFFEBEE),
    );

    // Bütün kelimeleri regex bar ile birleştiriyoruz. 
    // Türkçe sondan eklemeli bir dil olduğu için \b (tam kelime bitişi) kullanmıyoruz.
    // Böylece "şifrenizi" kelimesindeki "şifre" kökü de yakalanır.
    final String regexPattern = '(${dangerKeywords.join('|')})';
    final RegExp regExp = RegExp(regexPattern, caseSensitive: false, unicode: true);

    final List<TextSpan> spans = [];
    int start = 0;

    for (final Match match in regExp.allMatches(transcript)) {
      if (match.start > start) {
        spans.add(TextSpan(text: transcript.substring(start, match.start)));
      }
      spans.add(TextSpan(
        text: match.group(0),
        style: highlightStyle,
      ));
      start = match.end;
    }

    if (start < transcript.length) {
      spans.add(TextSpan(text: transcript.substring(start)));
    }

    return RichText(
      text: TextSpan(
        style: defaultStyle,
        children: spans,
      ),
    );
  }
}
