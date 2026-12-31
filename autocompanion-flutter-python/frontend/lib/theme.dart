import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Exact AutoCompanion emerald/cyan/rose cockpit design system.
class CockpitColors {
  static const bg = Color(0xFF00110C);
  static const bgHeader = Color(0xE0001711);
  static const bgSidebarTop = Color(0xFF001711);
  static const bgSidebarMid = Color(0xFF021D1A);
  static const bgSidebarBottom = Color(0xFF07141A);
  static const card = Color(0xFF001E17);
  static const surfaceLow = Color(0xFF00251C);
  static const surfaceFocus = Color(0xFF002C22);
  static const border = Color(0xFF185142);

  static const mint = Color(0xFF00FEB4);
  static const mintHover = Color(0xFF45FFBA);
  static const mintInk = Color(0xFF003825);
  static const emerald = Color(0xFF00E29F);
  static const cyan = Color(0xFF6CD3F7);
  static const cyanInk = Color(0xFF002430);
  static const rose = Color(0xFFFF8890);
  static const roseDeep = Color(0xFF920028);
  static const roseBtn = Color(0xFFB90035);
  static const roseText = Color(0xFFFFEFEF);

  static const text = Color(0xFFC1FAE6);
  static const bright = Color(0xFFE6FFF4);
  static const muted = Color(0xFF7FB6A4);
  static const softText = Color(0xFF9BD1BE);

  static const LinearGradient pageGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF00110C), Color(0xFF07141A), Color(0xFF130916)],
  );

  static const LinearGradient gradEmerald = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF006948), Color(0xFF005137)],
  );

  static const LinearGradient gradCyan = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF006780), Color(0xFF004E61)],
  );

  static const LinearGradient gradRose = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFB90035), Color(0xFF920028)],
  );

  static const LinearGradient gradObsidian = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF001711), Color(0xFF002C22)],
  );

  static const LinearGradient sidebarGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [bgSidebarTop, bgSidebarMid, bgSidebarBottom],
  );
}

ThemeData buildCockpitTheme() {
  final baseText = GoogleFonts.dmSansTextTheme(ThemeData.dark().textTheme).apply(
    bodyColor: CockpitColors.text,
    displayColor: CockpitColors.bright,
  );

  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: CockpitColors.bg,
    colorScheme: const ColorScheme.dark(
      primary: CockpitColors.mint,
      onPrimary: CockpitColors.mintInk,
      secondary: CockpitColors.cyan,
      onSecondary: CockpitColors.cyanInk,
      error: CockpitColors.rose,
      surface: CockpitColors.card,
      onSurface: CockpitColors.text,
    ),
    textTheme: baseText.copyWith(
      displayLarge: GoogleFonts.outfit(color: CockpitColors.bright, fontWeight: FontWeight.w700),
      displayMedium: GoogleFonts.outfit(color: CockpitColors.bright, fontWeight: FontWeight.w700),
      headlineLarge: GoogleFonts.outfit(color: CockpitColors.bright, fontWeight: FontWeight.w700),
      headlineMedium: GoogleFonts.outfit(color: CockpitColors.bright, fontWeight: FontWeight.w600),
      titleLarge: GoogleFonts.outfit(color: CockpitColors.bright, fontWeight: FontWeight.w600),
      titleMedium: GoogleFonts.outfit(color: CockpitColors.bright, fontWeight: FontWeight.w600),
    ),
    dividerColor: CockpitColors.border,
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: CockpitColors.surfaceLow,
      hintStyle: TextStyle(color: CockpitColors.muted.withValues(alpha: 0.72), fontSize: 14),
      labelStyle: const TextStyle(color: CockpitColors.muted, fontSize: 13),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: CockpitColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: CockpitColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: CockpitColors.mint, width: 1.5),
      ),
    ),
    cardTheme: CardThemeData(
      color: CockpitColors.card,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: CockpitColors.border),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: CockpitColors.surfaceFocus,
      contentTextStyle: const TextStyle(color: CockpitColors.bright),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: CockpitColors.border),
      ),
      behavior: SnackBarBehavior.floating,
    ),
  );
}

BoxDecoration cockpitCardDecoration({Color? borderColor, double radius = 16}) {
  return BoxDecoration(
    color: CockpitColors.card,
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(color: borderColor ?? CockpitColors.border),
  );
}

BoxDecoration cockpitGradientDecoration(
  Gradient gradient, {
  Color? borderColor,
  double radius = 16,
}) {
  return BoxDecoration(
    gradient: gradient,
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(color: borderColor ?? CockpitColors.border),
  );
}

TextStyle monoStyle({double size = 12, Color color = CockpitColors.bright, FontWeight weight = FontWeight.w500}) {
  return GoogleFonts.jetBrainsMono(
    fontSize: size,
    color: color,
    fontWeight: weight,
    fontFeatures: const [FontFeature.tabularFigures()],
  );
}
