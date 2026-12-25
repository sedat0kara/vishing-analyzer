import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;

/// [FAZ 3] Sabit hardcoded IP ve şifreler kaldırıldı.
/// Tüm ağ ve güvenlik ayarları .env dosyasından (asset bundle üzerinden) okunur.
class AppEnv {
  AppEnv._();

  static final Map<String, String> _values = <String, String>{};
  static bool _isLoaded = false;

  static bool get isLoaded => _isLoaded;

  /// .env dosyasını okur ve anahtar-değer çiftlerini belleğe yükler.
  static Future<void> load({String fileName = '.env'}) async {
    try {
      final raw = await rootBundle.loadString(fileName);
      for (final line in raw.split(RegExp(r'\r?\n'))) {
        final trimmed = line.trim();
        if (trimmed.isEmpty || trimmed.startsWith('#')) continue;
        final eqIndex = trimmed.indexOf('=');
        if (eqIndex <= 0) continue;
        final key = trimmed.substring(0, eqIndex).trim();
        var value = trimmed.substring(eqIndex + 1).trim();
        if ((value.startsWith('"') && value.endsWith('"')) ||
            (value.startsWith("'") && value.endsWith("'"))) {
          value = value.substring(1, value.length - 1);
        }
        _values[key] = value;
      }
      _isLoaded = true;
    } catch (e) {
      debugPrint('AppEnv: .env okuma uyarısı ($e) - varsayılan değerler kullanılacak.');
    }
  }

  static String? maybeGet(String key) => _values[key];
}

String get wsBaseUrl =>
    AppEnv.maybeGet('WS_BASE_URL')?.trim() ?? 'wss://api.vishinganalyzer.com';

String get backendBaseUrl =>
    AppEnv.maybeGet('API_BASE_URL')?.trim() ?? 'https://api.vishinganalyzer.com';

String get appApiKey =>
    AppEnv.maybeGet('APP_API_KEY')?.trim() ?? 'change_me_in_env';

/// VAD (Voice Activity Detection) sabitleri
/// 16000 Hz, 16-bit Mono seste 1 saniye = 32000 byte
const int silenceThresholdBytes = 16000; // 0.5 saniyelik sessizlik → cümle sonu
const int maxBufferLimitBytes = 48000; // 1.5 saniyelik konuşma → zorla böl
const double energyThreshold = 0.008; // RMS enerji eşiği
