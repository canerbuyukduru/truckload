// lib/core/theme/app_theme.dart
//
// Modern dark theme — Teal/Orange, Inter font, flat design.
//
// ui-ux-pro-max rehberinin önerisi:
// - Style: Flat Design (no gradient, no heavy shadow, 150-200ms transitions)
// - Palette: Teal #0D9488 primary + Orange #EA580C accent + Inter font
// - Dark-mode adapted: parlaklık arttırıldı, teal yerine #2DD4BF, kontrast 4.5:1+
//
// NOT: Değişken isimleri geçmişte "primaryYellow", "accentIndigo" olarak
// bırakıldı (136 referans var — rename refactor ayrı iş). İsimler legacy
// ama değerler modern Teal/Orange paletidir.

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  // ─── Yüzey katmanları (dark, deniz-slate tonları) ───────────────────────
  static const Color bgDeep = Color(0xFF0A0E13);          // En arka — amoled benzeri
  static const Color bgSurface = Color(0xFF0F1420);       // Scaffold
  static const Color cardBackground = Color(0xFF171D2C);  // Elevation 1 — kart, input
  static const Color cardBackgroundAlt = Color(0xFF212838); // Elevation 2 — chip, seçili
  static const Color divider = Color(0xFF2A3348);         // İnce border

  // ─── Brand (Teal — modern lojistik; eski amber yerine) ──────────────────
  static const Color primaryYellow = Color(0xFF2DD4BF);   // Bright teal, dark bg'de parlak
  static const Color primaryBlack = Color(0xFF001A17);    // Teal üstüne dark text

  // ─── Accent (Orange — CTA, "ara" butonu) ────────────────────────────────
  static const Color accentIndigo = Color(0xFFFB7A3C);    // Vivid orange

  // ─── Semantik renkler ───────────────────────────────────────────────────
  static const Color nearbyBlue = Color(0xFF60A5FA);      // "yakın" rota mavisi
  static const Color successGreen = Color(0xFF10B981);    // Emerald — eklendi
  static const Color whatsappGreen = Color(0xFF25D366);   // WA brand lock
  static const Color errorRed = Color(0xFFF87171);        // Dark-uyumlu kırmızı
  static const Color warningOrange = Color(0xFFFBBF24);   // Amber warning

  // ─── Metin katmanları (contrast 4.5:1+) ─────────────────────────────────
  static const Color textLight = Color(0xFFF1F5F9);
  static const Color textMuted = Color(0xFF94A3B8);
  static const Color textDim = Color(0xFF64748B);

  // Eski uyumluluk
  static const Color textDark = primaryBlack;

  // ─── Gradientlar (flat design yönünde, çok hafif) ───────────────────────
  // Legacy; mümkünse düz renk kullan. Buttona uygulanırsa "subtle" olacak.
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [Color(0xFF2DD4BF), Color(0xFF14B8A6)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient bgGradient = LinearGradient(
    colors: [Color(0xFF0A0E13), Color(0xFF0F1420)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  // Flat design: 150-200ms geçişler
  static const Duration motionFast = Duration(milliseconds: 150);
  static const Duration motionBase = Duration(milliseconds: 200);

  // Radius ölçeği (mobile modern)
  static const double radiusSm = 10;
  static const double radiusMd = 12;
  static const double radiusLg = 16;
  static const double radiusXl = 20;

  // Spacing ölçeği (8 pt grid)
  static const double space1 = 4;
  static const double space2 = 8;
  static const double space3 = 12;
  static const double space4 = 16;
  static const double space5 = 20;
  static const double space6 = 24;
  static const double space8 = 32;
  static const double space10 = 40;

  // ─── ThemeData ──────────────────────────────────────────────────────────
  static ThemeData get lightTheme {
    // Base Material textTheme + Inter uygulaması
    const base = TextTheme(
      headlineLarge: TextStyle(
        color: textLight,
        fontSize: 30,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.5,
        height: 1.2,
      ),
      headlineMedium: TextStyle(
        color: textLight,
        fontSize: 22,
        fontWeight: FontWeight.w700,
        height: 1.3,
      ),
      titleLarge: TextStyle(
        color: textLight,
        fontSize: 18,
        fontWeight: FontWeight.w600,
        height: 1.35,
      ),
      titleMedium: TextStyle(
        color: textLight,
        fontSize: 16,
        fontWeight: FontWeight.w600,
        height: 1.4,
      ),
      bodyLarge: TextStyle(color: textLight, fontSize: 15, height: 1.5),
      bodyMedium: TextStyle(color: textMuted, fontSize: 13, height: 1.5),
      labelLarge: TextStyle(
        color: primaryBlack,
        fontSize: 15,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.1,
      ),
    );

    final textTheme = GoogleFonts.interTextTheme(base).apply(
      bodyColor: textLight,
      displayColor: textLight,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: bgSurface,
      canvasColor: bgSurface,
      splashFactory: InkRipple.splashFactory,

      colorScheme: const ColorScheme.dark(
        primary: primaryYellow,
        onPrimary: primaryBlack,
        secondary: accentIndigo,
        onSecondary: textLight,
        tertiary: nearbyBlue,
        onTertiary: primaryBlack,
        surface: cardBackground,
        onSurface: textLight,
        surfaceContainerHighest: cardBackgroundAlt,
        onSurfaceVariant: textMuted,
        outline: divider,
        error: errorRed,
        onError: primaryBlack,
      ),

      appBarTheme: AppBarTheme(
        backgroundColor: bgSurface,
        foregroundColor: textLight,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        titleTextStyle: GoogleFonts.inter(
          color: textLight,
          fontSize: 17,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.2,
        ),
        iconTheme: const IconThemeData(color: textLight, size: 22),
      ),

      cardTheme: CardThemeData(
        color: cardBackground,
        elevation: 0,
        margin: const EdgeInsets.symmetric(horizontal: space4, vertical: space1 + 2),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusLg),
          side: const BorderSide(color: divider, width: 1),
        ),
        clipBehavior: Clip.antiAlias,
      ),

      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryYellow,
          foregroundColor: primaryBlack,
          disabledBackgroundColor: cardBackgroundAlt,
          disabledForegroundColor: textDim,
          minimumSize: const Size(double.infinity, 52),
          textStyle: GoogleFonts.inter(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.2,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusMd),
          ),
          elevation: 0,
          animationDuration: motionFast,
        ),
      ),

      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: textLight,
          minimumSize: const Size(double.infinity, 52),
          side: const BorderSide(color: divider, width: 1),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusMd),
          ),
          textStyle: GoogleFonts.inter(
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
          animationDuration: motionFast,
        ),
      ),

      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: accentIndigo,
          foregroundColor: primaryBlack,
          minimumSize: const Size(double.infinity, 52),
          textStyle: GoogleFonts.inter(
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusMd),
          ),
          animationDuration: motionFast,
        ),
      ),

      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: primaryYellow,
          textStyle: GoogleFonts.inter(
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
          animationDuration: motionFast,
        ),
      ),

      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          foregroundColor: textLight,
          minimumSize: const Size(44, 44),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusMd),
          ),
        ),
      ),

      textTheme: textTheme,

      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: cardBackground,
        hintStyle: GoogleFonts.inter(color: textDim, fontSize: 15),
        labelStyle: GoogleFonts.inter(color: textMuted, fontSize: 14),
        floatingLabelStyle: GoogleFonts.inter(
          color: primaryYellow,
          fontSize: 13,
          fontWeight: FontWeight.w500,
        ),
        prefixIconColor: textMuted,
        suffixIconColor: textMuted,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMd),
          borderSide: const BorderSide(color: divider),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMd),
          borderSide: const BorderSide(color: divider),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMd),
          borderSide: const BorderSide(color: primaryYellow, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMd),
          borderSide: const BorderSide(color: errorRed, width: 1.2),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMd),
          borderSide: const BorderSide(color: errorRed, width: 1.5),
        ),
        errorStyle: GoogleFonts.inter(
          color: errorRed,
          fontSize: 12,
          fontWeight: FontWeight.w500,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: space4,
          vertical: space4,
        ),
      ),

      snackBarTheme: SnackBarThemeData(
        backgroundColor: cardBackgroundAlt,
        contentTextStyle: GoogleFonts.inter(
          color: textLight,
          fontSize: 14,
        ),
        actionTextColor: primaryYellow,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusMd),
        ),
        elevation: 0,
      ),

      dividerTheme: const DividerThemeData(
        color: divider,
        thickness: 1,
        space: 1,
      ),

      chipTheme: ChipThemeData(
        backgroundColor: cardBackgroundAlt,
        selectedColor: primaryYellow,
        secondarySelectedColor: primaryYellow,
        side: BorderSide.none,
        labelStyle: GoogleFonts.inter(
          color: textLight,
          fontSize: 13,
          fontWeight: FontWeight.w500,
        ),
        secondaryLabelStyle: GoogleFonts.inter(
          color: primaryBlack,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
        padding: const EdgeInsets.symmetric(horizontal: space3, vertical: space1 + 2),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusXl + 4),
        ),
      ),

      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: cardBackground,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        dragHandleColor: divider,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(radiusXl)),
        ),
      ),

      dialogTheme: DialogThemeData(
        backgroundColor: cardBackground,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusLg),
          side: const BorderSide(color: divider, width: 1),
        ),
        titleTextStyle: GoogleFonts.inter(
          color: textLight,
          fontSize: 18,
          fontWeight: FontWeight.w700,
        ),
        contentTextStyle: GoogleFonts.inter(
          color: textMuted,
          fontSize: 14,
          height: 1.5,
        ),
      ),

      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: primaryYellow,
        linearTrackColor: cardBackgroundAlt,
        circularTrackColor: cardBackgroundAlt,
      ),

      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? primaryBlack : textMuted,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? primaryYellow : cardBackgroundAlt,
        ),
        trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
      ),

      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: cardBackground,
        selectedItemColor: primaryYellow,
        unselectedItemColor: textMuted,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
      ),

      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: accentIndigo,
        foregroundColor: primaryBlack,
        elevation: 0,
        focusElevation: 0,
        hoverElevation: 0,
        highlightElevation: 0,
      ),
    );
  }
}
