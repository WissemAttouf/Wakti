import 'package:flutter/material.dart';

/// Charte reprise de la PWA Wakti : vert profond + or + crème.
class W {
  static const bg = Color(0xFF04201C);
  static const bg2 = Color(0xFF072F29);
  static const panel = Color(0xFF08302A);
  static const ink = Color(0xFFF3ECD8);
  static const muted = Color(0xFF9DB4AB);
  static const gold = Color(0xFFE6BD63);
  static const mint = Color(0xFF46D9B0);
  static const line = Color(0x33E6BD63);
  static const card = Color(0x0DFFFFFF);

  static ThemeData theme() {
    final base = ThemeData(brightness: Brightness.dark, useMaterial3: true);
    return base.copyWith(
      scaffoldBackgroundColor: bg,
      colorScheme: const ColorScheme.dark(
          primary: gold, onPrimary: Color(0xFF231A05), secondary: mint, surface: panel),
      textTheme: base.textTheme.apply(bodyColor: ink, displayColor: ink),
      appBarTheme: const AppBarTheme(
          backgroundColor: bg, elevation: 0, centerTitle: false, foregroundColor: ink),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: bg2,
        indicatorColor: gold.withValues(alpha: .18),
        labelTextStyle: WidgetStateProperty.all(const TextStyle(fontSize: 12, color: muted)),
        iconTheme: WidgetStateProperty.resolveWith((s) =>
            IconThemeData(color: s.contains(WidgetState.selected) ? gold : muted)),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? gold : muted),
        trackColor: WidgetStateProperty.resolveWith((s) =>
            s.contains(WidgetState.selected) ? gold.withValues(alpha: .35) : Colors.white12),
      ),
      cardTheme: CardThemeData(
          color: card,
          elevation: 0,
          margin: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: const BorderSide(color: line))),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: card,
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: line)),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: line)),
      ),
    );
  }
}

const arabicStyle = TextStyle(fontSize: 24, height: 2.0, color: W.ink);
