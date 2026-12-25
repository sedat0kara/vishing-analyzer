import 'package:flutter/material.dart';

class AppTheme {
  AppTheme._();

  /// Risk seviyesine göre renk döndürür. Işık temasına göre opacity/ton ayarlaması yapılabilir, 
  /// ancak ana renkler (Neon Kırmızı vs.) vurgu için sabit kalacak.
  static Color riskColor(String riskLevel) {
    switch (riskLevel.toUpperCase()) {
      case 'HIGH':
        return const Color(0xFFFF3B30); // Neon Kırmızı
      case 'MEDIUM':
        return const Color(0xFFFF9500); // Neon Turuncu
      default:
        return const Color(0xFF34C759); // Neon Yeşil / Düşük Risk
    }
  }

  /// Ekran Teması (Koyu)
  static ThemeData get darkTheme {
    return ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: const Color(0xFF0A0E17), // Derin Siber Siyah/Lacivert
      colorScheme: const ColorScheme.dark(
        primary: Color(0xFF1E3A8A), // Kurumsal Siber Mavi (Primary)
        secondary: Color(0xFF00E5FF), // Accent Cyan (Vurgu)
        surface: Color(0xFF141923), // Kart arka planı (Hafif gri/lacivert)
        onSurface: Colors.white,
      ),
      useMaterial3: true,
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: Colors.white,
          letterSpacing: 1.0,
        ),
        iconTheme: IconThemeData(color: Colors.white),
      ),
    );
  }

  /// Gündüz Teması 
  static ThemeData get lightTheme {
    return ThemeData(
      brightness: Brightness.light,
      scaffoldBackgroundColor: const Color(0xFFF5F7FA), 
      colorScheme: const ColorScheme.light(
        primary: Color(0xFF2962FF), 
        secondary: Color(0xFF00B0FF), 
        surface: Colors.white, 
        onSurface: Color(0xFF1C1C1E),
      ),
      useMaterial3: true,
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: Color(0xFF1C1C1E),
          letterSpacing: 1.0,
        ),
        iconTheme: IconThemeData(color: Color(0xFF1C1C1E)),
      ),
    );
  }
}
