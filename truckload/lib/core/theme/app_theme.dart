// lib/core/theme/app_theme.dart
// Modern koyu tema — daha yumuşak siyah, amber vurgu, indigo aksan.
// Yüksek kontrast, geniş radius, ince kart kenarları.

import 'package:flutter/material.dart';

class AppTheme {
  // Yüzey renkleri (koyu, katmanlı)
  static const Color bgDeep = Color(0xFF0B0D12);         // En arka
  static const Color bgSurface = Color(0xFF12151C);      // Scaffold
  static const Color cardBackground = Color(0xFF1A1F29); // Kart / input
  static const Color cardBackgroundAlt = Color(0xFF232935); // Chip / seçili
  static const Color divider = Color(0xFF2A3140);

  // Ana renkler
  static const Color primaryYellow = Color(0xFFFFB020);  // Sıcak amber
  static const Color primaryBlack = Color(0xFF0B0D12);   // Koyu
  static const Color accentIndigo = Color(0xFF6C7BFF);   // İkincil aksan
  static const Color nearbyBlue = Color(0xFF4C8DFF);
  static const Color successGreen = Color(0xFF34C77B);
  static const Color whatsappGreen = Color(0xFF25D366);
  static const Color errorRed = Color(0xFFFF5A5F);
  static const Color warningOrange = Color(0xFFFF9F43);

  // Metin
  static const Color textLight = Color(0xFFF2F4F8);
  static const Color textMuted = Color(0xFF8891A5);
  static const Color textDim = Color(0xFF5B6478);

  // Uyumluluk için — eski isim korundu
  static const Color textDark = primaryBlack;

  // Gradyanlar
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [Color(0xFFFFC947), Color(0xFFFF9F1A)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient bgGradient = LinearGradient(
    colors: [Color(0xFF0B0D12), Color(0xFF12151C)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: bgSurface,
      canvasColor: bgSurface,
      colorScheme: const ColorScheme.dark(
        primary: primaryYellow,
        onPrimary: primaryBlack,
        secondary: accentIndigo,
        onSecondary: textLight,
        surface: cardBackground,
        onSurface: textLight,
        error: errorRed,
        onError: textLight,
      ),

      appBarTheme: const AppBarTheme(
        backgroundColor: bgSurface,
        foregroundColor: textLight,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          color: textLight,
          fontSize: 18,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.8,
        ),
        iconTheme: IconThemeData(color: textLight),
      ),

      cardTheme: CardThemeData(
        color: cardBackground,
        elevation: 0,
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: divider, width: 1),
        ),
      ),

      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryYellow,
          foregroundColor: primaryBlack,
          minimumSize: const Size(double.infinity, 54),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.5,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          elevation: 0,
        ),
      ),

      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: textLight,
          minimumSize: const Size(double.infinity, 54),
          side: const BorderSide(color: divider, width: 1),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        ),
      ),

      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: primaryYellow,
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        ),
      ),

      textTheme: const TextTheme(
        headlineLarge: TextStyle(
          color: textLight,
          fontSize: 30,
          fontWeight: FontWeight.w900,
          letterSpacing: -0.5,
        ),
        headlineMedium: TextStyle(
          color: textLight,
          fontSize: 22,
          fontWeight: FontWeight.w800,
        ),
        titleLarge: TextStyle(
          color: textLight,
          fontSize: 18,
          fontWeight: FontWeight.w700,
        ),
        titleMedium: TextStyle(
          color: textLight,
          fontSize: 16,
          fontWeight: FontWeight.w600,
        ),
        bodyLarge: TextStyle(color: textLight, fontSize: 15),
        bodyMedium: TextStyle(color: textMuted, fontSize: 13),
        labelLarge: TextStyle(
          color: primaryBlack,
          fontSize: 15,
          fontWeight: FontWeight.w800,
        ),
      ),

      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: cardBackground,
        hintStyle: const TextStyle(color: textDim, fontSize: 15),
        labelStyle: const TextStyle(color: textMuted, fontSize: 14),
        floatingLabelStyle: const TextStyle(color: primaryYellow),
        prefixIconColor: textMuted,
        suffixIconColor: textMuted,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: divider),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: divider),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: primaryYellow, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: errorRed, width: 1.2),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: errorRed, width: 1.5),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      ),

      snackBarTheme: SnackBarThemeData(
        backgroundColor: cardBackgroundAlt,
        contentTextStyle: const TextStyle(color: textLight, fontSize: 14),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),

      dividerTheme: const DividerThemeData(color: divider, thickness: 1),

      chipTheme: ChipThemeData(
        backgroundColor: cardBackgroundAlt,
        side: BorderSide.none,
        labelStyle: const TextStyle(color: textLight, fontSize: 13),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
    );
  }
}
