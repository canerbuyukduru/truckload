// lib/core/theme/app_theme.dart
//
// Modern, profesyonel lojistik teması:
// - Palet: Derin Lacivert (Navy), Saf Beyaz, Ölçülü Turkuaz & Zümrüt Yeşili
// - Tipografi: Başlıklar & Metrikler için Outfit, Gövde & Arayüz için Plus Jakarta Sans
// - Tasarım Dili: Yüksek kontrastlı, göz yormayan, ergonomik mobil arayüz

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  // ─── Derin Koyu & AMOLED Siyah Zemin Katmanları ────────────────────────────
  static const Color bgDeep = Color(0xFF090B10);          // En arka — saf derin gece
  static const Color bgSurface = Color(0xFF0E121A);       // Ana zemin — kusursuz koyu slate
  static const Color cardBackground = Color(0xFF141923);  // Yükseltilmiş kart ve paneller
  static const Color cardBackgroundAlt = Color(0xFF1C2331); // Çip, arama ve seçili ögeler
  static const Color divider = Color(0xFF263043);         // İnce, zarif, modern hat
  static const Color cardBorder = Color(0xFF263043);      // Vurgulu kart kenarlığı

  // ─── Lojistik Kehribar Altın & Modern İndigo Vurgu Renkleri ──────────────────
  static const Color primaryPurple = Color(0xFF6366F1);   // Modern İndigo (Asistan & AI)
  static const Color primaryPurpleLight = Color(0xFF818CF8); // Canlı İndigo
  static const Color primaryPurpleDark = Color(0xFF4F46E5);  // Derin İndigo
  static const Color primaryYellow = Color(0xFFF59E0B);   // Kehribar Altın (Lojistik Yüksek Görünürlük)
  static const Color primaryBlack = Color(0xFF090B10);    // Kehribar üstü derin koyu metin
  static const Color accentIndigo = Color(0xFF6366F1);    // İkincil Vurgu (CTA)
  static const Color accentTurquoise = Color(0xFF38BDF8); // Açık Gökyüzü / Vurgu

  // ─── Semantik ve Lojistik Durum Renkleri ─────────────────────────────────
  static const Color nearbyBlue = Color(0xFF38BDF8);      // "Yakın rota" gök mavisi
  static const Color successGreen = Color(0xFF10B981);    // Zümrüt yeşili (onay, fiyat, aktif)
  static const Color whatsappGreen = Color(0xFF25D366);   // Resmi WhatsApp yeşili
  static const Color errorRed = Color(0xFFEF4444);        // Hata & iptal kırmızısı
  static const Color warningOrange = Color(0xFFF97316);   // Uyarı kehribarı

  // ─── Metin Katmanları (WCAG AAA / AA Yüksek Kontrast) ───────────────────
  static const Color textLight = Color(0xFFF8FAFC);       // Parlak saf beyaz
  static const Color textMuted = Color(0xFF94A3B8);       // İkincil bilgi (Slate 400)
  static const Color textDim = Color(0xFF64748B);         // Pasif / zaman damgası (Slate 500)
  static const Color textDark = Color(0xFF090B10);        // Açık kart içi koyu metin

  // ─── Akıcı Gradyanlar ───────────────────────────────────────────────────
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [Color(0xFFF59E0B), Color(0xFFD97706)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient purplePillGradient = LinearGradient(
    colors: [Color(0xFF6366F1), Color(0xFF4F46E5)],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );

  static const LinearGradient navyCardGradient = LinearGradient(
    colors: [Color(0xFF141923), Color(0xFF0E121A)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient bgGradient = LinearGradient(
    colors: [Color(0xFF0E121A), Color(0xFF090B10)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static const LinearGradient emeraldGradient = LinearGradient(
    colors: [Color(0xFF10B981), Color(0xFF059669)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  // ─── Geçiş Süreleri ─────────────────────────────────────────────────────
  static const Duration motionFast = Duration(milliseconds: 150);
  static const Duration motionBase = Duration(milliseconds: 200);

  // ─── Kenar Yuvarlama Ölçeği ─────────────────────────────────────────────
  static const double radiusSm = 10;
  static const double radiusMd = 12;
  static const double radiusLg = 16;
  static const double radiusXl = 20;

  // ─── Boşluk Ölçeği (8 pt ergonomik ızgara) ──────────────────────────────
  static const double space1 = 4;
  static const double space2 = 8;
  static const double space3 = 12;
  static const double space4 = 16;
  static const double space5 = 20;
  static const double space6 = 24;
  static const double space8 = 32;
  static const double space10 = 40;

  // ─── Tema Tanımı ────────────────────────────────────────────────────────
  static ThemeData get lightTheme {
    final textTheme = TextTheme(
      headlineLarge: GoogleFonts.outfit(
        color: textLight,
        fontSize: 32,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.5,
        height: 1.2,
      ),
      headlineMedium: GoogleFonts.outfit(
        color: textLight,
        fontSize: 24,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.3,
        height: 1.25,
      ),
      headlineSmall: GoogleFonts.outfit(
        color: textLight,
        fontSize: 20,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.2,
        height: 1.3,
      ),
      titleLarge: GoogleFonts.outfit(
        color: textLight,
        fontSize: 18,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.1,
        height: 1.35,
      ),
      titleMedium: GoogleFonts.plusJakartaSans(
        color: textLight,
        fontSize: 16,
        fontWeight: FontWeight.w600,
        height: 1.4,
      ),
      titleSmall: GoogleFonts.plusJakartaSans(
        color: textLight,
        fontSize: 14,
        fontWeight: FontWeight.w600,
        height: 1.4,
      ),
      bodyLarge: GoogleFonts.plusJakartaSans(
        color: textLight,
        fontSize: 15,
        height: 1.5,
      ),
      bodyMedium: GoogleFonts.plusJakartaSans(
        color: textMuted,
        fontSize: 13,
        height: 1.5,
      ),
      bodySmall: GoogleFonts.plusJakartaSans(
        color: textDim,
        fontSize: 12,
        height: 1.4,
      ),
      labelLarge: GoogleFonts.plusJakartaSans(
        color: primaryBlack,
        fontSize: 15,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.1,
      ),
      labelMedium: GoogleFonts.plusJakartaSans(
        color: textMuted,
        fontSize: 12,
        fontWeight: FontWeight.w600,
      ),
      labelSmall: GoogleFonts.plusJakartaSans(
        color: textDim,
        fontSize: 11,
        fontWeight: FontWeight.w500,
      ),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: bgSurface,
      canvasColor: bgSurface,
      splashFactory: InkRipple.splashFactory,
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: CupertinoPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        },
      ),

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
        onError: textLight,
      ),

      appBarTheme: AppBarTheme(
        backgroundColor: bgSurface,
        foregroundColor: textLight,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        titleTextStyle: GoogleFonts.outfit(
          color: textLight,
          fontSize: 18,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.1,
        ),
        iconTheme: const IconThemeData(color: textLight, size: 22),
      ),

      cardTheme: CardThemeData(
        color: cardBackground,
        elevation: 0,
        margin: const EdgeInsets.symmetric(horizontal: space4, vertical: space2),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusLg),
          side: const BorderSide(color: divider, width: 1.2),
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
          textStyle: GoogleFonts.plusJakartaSans(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.1,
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
          side: const BorderSide(color: divider, width: 1.2),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusMd),
          ),
          textStyle: GoogleFonts.plusJakartaSans(
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
          animationDuration: motionFast,
        ),
      ),

      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: accentIndigo,
          foregroundColor: textLight,
          minimumSize: const Size(double.infinity, 52),
          textStyle: GoogleFonts.plusJakartaSans(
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
          textStyle: GoogleFonts.plusJakartaSans(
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
        fillColor: cardBackgroundAlt,
        hintStyle: GoogleFonts.plusJakartaSans(color: textDim, fontSize: 15),
        labelStyle: GoogleFonts.plusJakartaSans(color: textMuted, fontSize: 14),
        floatingLabelStyle: GoogleFonts.plusJakartaSans(
          color: primaryYellow,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
        prefixIconColor: textMuted,
        suffixIconColor: textMuted,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMd),
          borderSide: const BorderSide(color: divider, width: 1.2),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMd),
          borderSide: const BorderSide(color: divider, width: 1.2),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMd),
          borderSide: const BorderSide(color: primaryYellow, width: 1.6),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMd),
          borderSide: const BorderSide(color: errorRed, width: 1.2),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMd),
          borderSide: const BorderSide(color: errorRed, width: 1.6),
        ),
        errorStyle: GoogleFonts.plusJakartaSans(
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
        contentTextStyle: GoogleFonts.plusJakartaSans(
          color: textLight,
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
        actionTextColor: primaryYellow,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusMd),
          side: const BorderSide(color: divider, width: 1),
        ),
        elevation: 4,
      ),

      dividerTheme: const DividerThemeData(
        color: divider,
        thickness: 1,
        space: 1,
      ),

      chipTheme: ChipThemeData(
        backgroundColor: cardBackgroundAlt,
        selectedColor: primaryYellow.withValues(alpha: 0.18),
        secondarySelectedColor: primaryYellow.withValues(alpha: 0.18),
        side: const BorderSide(color: divider, width: 1),
        labelStyle: GoogleFonts.plusJakartaSans(
          color: textLight,
          fontSize: 13,
          fontWeight: FontWeight.w500,
        ),
        secondaryLabelStyle: GoogleFonts.plusJakartaSans(
          color: primaryYellow,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
        padding: const EdgeInsets.symmetric(horizontal: space3, vertical: space1),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusXl),
        ),
      ),

      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: cardBackground,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        dragHandleColor: divider,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(radiusXl)),
        ),
      ),

      dialogTheme: DialogThemeData(
        backgroundColor: cardBackground,
        surfaceTintColor: Colors.transparent,
        elevation: 8,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusLg),
          side: const BorderSide(color: divider, width: 1.2),
        ),
        titleTextStyle: GoogleFonts.outfit(
          color: textLight,
          fontSize: 19,
          fontWeight: FontWeight.w700,
        ),
        contentTextStyle: GoogleFonts.plusJakartaSans(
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
        backgroundColor: bgDeep,
        selectedItemColor: primaryYellow,
        unselectedItemColor: textMuted,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
      ),

      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: primaryYellow,
        foregroundColor: primaryBlack,
        elevation: 4,
        focusElevation: 4,
        hoverElevation: 6,
        highlightElevation: 2,
      ),
    );
  }
}
