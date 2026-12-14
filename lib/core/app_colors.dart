import 'package:flutter/material.dart';

class KColors {
  static const Color primary = Color(0xFF0F766E);
  static const Color primaryDark = Color(0xFF115E59);
  static const Color primaryLight = Color(0xFFCCFBF1);
  static const Color background = Color(0xFFF5F6F8);
  static const Color card = Colors.white;
  static const Color textDark = Color(0xFF1F2937);
  static const Color textMuted = Color(0xFF6B7280);
  static const Color border = Color(0xFFE5E7EB);
}

/// Reemplazo compatible con todas las versiones de Flutter para `withOpacity`.
extension ColorSoft on Color {
  Color soft(double opacity) => withAlpha((opacity * 255).round());
}