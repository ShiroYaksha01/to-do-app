import 'package:flex_color_scheme/flex_color_scheme.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  static ThemeData get lightTheme {
    return FlexThemeData.light(
      colors: const FlexSchemeColor(
        primary: Color(0xFF3B63F7),
        primaryContainer: Color(0xFFEEF1FF),
        secondary: Color(0xFF6B8BFF),
        secondaryContainer: Color(0xFFEEF1FF),
        tertiary: Color(0xFF4CAF50),
        tertiaryContainer: Color(0xFFEEF1FF),
        appBarColor: Color(0xFF3B63F7),
        error: Color(0xFFF44336),
      ),
      surfaceMode: FlexSurfaceMode.highScaffoldLowSurface,
      blendLevel: 7,
      subThemesData: const FlexSubThemesData(
        cardRadius: 16,
        textButtonRadius: 12,
        filledButtonRadius: 12,
        elevatedButtonRadius: 12,
        outlinedButtonRadius: 12,
        inputDecoratorRadius: 12,
        bottomSheetRadius: 20,
        fabRadius: 18,
        chipRadius: 8,
      ),
      fontFamily: GoogleFonts.inter().fontFamily,
      textTheme: TextTheme(
        headlineLarge: GoogleFonts.nunito(fontWeight: FontWeight.w700, fontSize: 32),
        headlineMedium: GoogleFonts.nunito(fontWeight: FontWeight.w700, fontSize: 24),
        titleLarge: GoogleFonts.nunito(fontWeight: FontWeight.w700, fontSize: 22),
        titleMedium: GoogleFonts.nunito(fontWeight: FontWeight.w600, fontSize: 16),
        titleSmall: GoogleFonts.nunito(fontWeight: FontWeight.w600, fontSize: 14),
        bodyLarge: GoogleFonts.inter(fontWeight: FontWeight.w400, fontSize: 16),
        bodyMedium: GoogleFonts.inter(fontWeight: FontWeight.w400, fontSize: 14),
        bodySmall: GoogleFonts.inter(fontWeight: FontWeight.w400, fontSize: 12),
        labelLarge: GoogleFonts.nunito(fontWeight: FontWeight.w600, fontSize: 14),
      ),
    );
  }

  static ThemeData get darkTheme {
    return FlexThemeData.dark(
      colors: const FlexSchemeColor(
        primary: Color(0xFF6B8BFF),
        primaryContainer: Color(0xFF1E2640),
        secondary: Color(0xFF3B63F7),
        secondaryContainer: Color(0xFF1E2640),
        tertiary: Color(0xFF4CAF50),
        tertiaryContainer: Color(0xFF1E2640),
        error: Color(0xFFF44336),
      ),
      surfaceMode: FlexSurfaceMode.levelSurfacesLowScaffold,
      blendLevel: 13,
      subThemesData: const FlexSubThemesData(
        cardRadius: 16,
        textButtonRadius: 12,
        filledButtonRadius: 12,
        elevatedButtonRadius: 12,
        outlinedButtonRadius: 12,
        inputDecoratorRadius: 12,
        bottomSheetRadius: 20,
        fabRadius: 18,
        chipRadius: 8,
      ),
      fontFamily: GoogleFonts.inter().fontFamily,
      textTheme: TextTheme(
        headlineLarge: GoogleFonts.nunito(fontWeight: FontWeight.w700, fontSize: 32),
        headlineMedium: GoogleFonts.nunito(fontWeight: FontWeight.w700, fontSize: 24),
        titleLarge: GoogleFonts.nunito(fontWeight: FontWeight.w700, fontSize: 22),
        titleMedium: GoogleFonts.nunito(fontWeight: FontWeight.w600, fontSize: 16),
        titleSmall: GoogleFonts.nunito(fontWeight: FontWeight.w600, fontSize: 14),
        bodyLarge: GoogleFonts.inter(fontWeight: FontWeight.w400, fontSize: 16),
        bodyMedium: GoogleFonts.inter(fontWeight: FontWeight.w400, fontSize: 14),
        bodySmall: GoogleFonts.inter(fontWeight: FontWeight.w400, fontSize: 12),
        labelLarge: GoogleFonts.nunito(fontWeight: FontWeight.w600, fontSize: 14),
      ),
    );
  }
}
