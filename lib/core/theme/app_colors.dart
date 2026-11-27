import 'package:flutter/material.dart';

/// CHALOO brand palette.
abstract final class AppColors {
  static const Color background = Color(0xFF050505);
  static const Color surface = Color(0xFF101010);
  static const Color card = Color(0xFF181818);
  static const Color cardElevated = Color(0xFF1F1F1F);

  static const Color orange = Color(0xFFFF7900);
  static const Color orangeDeep = Color(0xFFFF4D00);
  static const Color orangeSoft = Color(0x33FF7900);

  static const Color white = Color(0xFFFFFFFF);
  static const Color textSecondary = Color(0xFFB8B8B8);
  static const Color textMuted = Color(0xFF777777);

  static const Color border = Color(0xFF292929);
  static const Color success = Color(0xFF22C55E);
  static const Color error = Color(0xFFEF4444);
  static const Color warning = Color(0xFFF59E0B);
  static const Color info = Color(0xFF38BDF8);

  static const Color black = Color(0xFF000000);

  static const LinearGradient orangeGradient = LinearGradient(
    colors: [Color(0xFFFF8A1F), Color(0xFFFF4D00)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient heroFade = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0x00050505), Color(0xCC050505), Color(0xFF050505)],
    stops: [0.0, 0.62, 1.0],
  );
}
