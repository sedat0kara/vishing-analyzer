import 'package:vibration/vibration.dart';

class HapticService {
  HapticService._();

  /// Sistem dinlemeye başladığında (çağrı açıldığında) ince ve zarif bir titreşim.
  static Future<void> playStartTick() async {
    final hasVibrator = await Vibration.hasVibrator();
    if (hasVibrator) {
      // 50ms titreşim, 50ms bekle, 50ms titreşim = Çok zarif çift dokunuş hissi.
      Vibration.vibrate(pattern: [0, 50, 50, 50]);
    }
  }

  /// Yüksek risk tespit edildiğinde agresif ve uyarıcı titreşim örüntüsü.
  static Future<void> playHighRiskAlert() async {
    final hasVibrator = await Vibration.hasVibrator();
    if (hasVibrator) {
      // Uzun ve sert bir titreşim dizisi. SOS gibi.
      Vibration.vibrate(pattern: [0, 500, 200, 500, 200, 1000]);
    }
  }
}
