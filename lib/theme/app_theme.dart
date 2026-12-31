import 'package:flutter/material.dart';

class MangaPrintPalette {
  final bool isDark;
  final Color bg;
  final Color surface;
  final Color surface2;
  final Color text;
  final Color muted;
  final Color accent;
  final Color success;
  final Color warning;
  final Color border;
  final Color shadow;
  final Color wantedBg;
  final Color wantedBorder;
  final Color wantedText;

  const MangaPrintPalette({
    required this.isDark,
    required this.bg,
    required this.surface,
    required this.surface2,
    required this.text,
    required this.muted,
    required this.accent,
    required this.success,
    required this.warning,
    required this.border,
    required this.shadow,
    required this.wantedBg,
    required this.wantedBorder,
    required this.wantedText,
  });

  /// Mix B+E Light: Warm Washi Paper + Crisp Ink + Vermilion
  static const light = MangaPrintPalette(
    isDark: false,
    bg: Color(0xFFF6F3EC),
    surface: Color(0xFFFFFFFF),
    surface2: Color(0xFFECE6DA),
    text: Color(0xFF1C1917),
    muted: Color(0xFF78716C),
    accent: Color(0xFFC83E2B),
    success: Color(0xFF15803D),
    warning: Color(0xFFB45309),
    border: Color(0xFF1C1917),
    shadow: Color(0xFF1C1917),
    wantedBg: Color(0xFFFEF3C7),
    wantedBorder: Color(0xFF1C1917),
    wantedText: Color(0xFF92400E),
  );

  /// Mix B+E Dark: Deep Sumi Ink + Warm Ivory + Crimson
  static const dark = MangaPrintPalette(
    isDark: true,
    bg: Color(0xFF111010),
    surface: Color(0xFF1B1918),
    surface2: Color(0xFF262321),
    text: Color(0xFFF4F0E8),
    muted: Color(0xFF9E968C),
    accent: Color(0xFFE63946),
    success: Color(0xFF34D399),
    warning: Color(0xFFFBBF24),
    border: Color(0xFF3D3833),
    shadow: Color(0xFF000000),
    wantedBg: Color(0xFF2A1D12),
    wantedBorder: Color(0xFFF59E0B),
    wantedText: Color(0xFFFBBF24),
  );

  static MangaPrintPalette of(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark ? dark : light;
  }

  /// Crisp 1.5px ink border + subtle 2px comic offset shadow (Mix B+E signature)
  BoxDecoration cardDecoration({
    double radius = 14,
    Color? color,
    Color? borderColor,
    bool withShadow = true,
  }) {
    return BoxDecoration(
      color: color ?? surface,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: borderColor ?? border, width: 1.5),
      boxShadow: withShadow
          ? [
              BoxShadow(
                color: isDark ? shadow.withValues(alpha: 0.7) : shadow,
                offset: const Offset(2, 2),
                blurRadius: 0,
              ),
            ]
          : null,
    );
  }
}

class AppTheme {
  static ThemeData get light => _build(MangaPrintPalette.light, Brightness.light);
  static ThemeData get dark => _build(MangaPrintPalette.dark, Brightness.dark);

  static ThemeData _build(MangaPrintPalette p, Brightness brightness) {
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      scaffoldBackgroundColor: p.bg,
      colorScheme: ColorScheme(
        brightness: brightness,
        primary: p.accent,
        onPrimary: Colors.white,
        secondary: p.accent,
        onSecondary: Colors.white,
        error: p.accent,
        onError: Colors.white,
        surface: p.surface,
        onSurface: p.text,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: p.bg,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        iconTheme: IconThemeData(color: p.text),
        titleTextStyle: TextStyle(
          color: p.text,
          fontSize: 20,
          fontWeight: FontWeight.w900,
          letterSpacing: 0.5,
        ),
      ),
      dividerColor: p.border.withValues(alpha: p.isDark ? 0.6 : 0.16),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.surface,
        hintStyle: TextStyle(color: p.muted),
        labelStyle: TextStyle(color: p.muted, fontWeight: FontWeight.w600),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: p.border, width: 1.5),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: p.border, width: 1.5),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: p.accent, width: 2),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: p.accent,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: p.border, width: 1.5),
          ),
          minimumSize: const Size(48, 48),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: p.surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: p.accent.withValues(alpha: p.isDark ? 0.22 : 0.14),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final isSelected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
            color: isSelected ? p.accent : p.muted,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final isSelected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: isSelected ? p.accent : p.muted,
            size: 22,
          );
        }),
      ),
    );
  }
}
