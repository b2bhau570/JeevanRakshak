import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  const AppTheme._();

  static ThemeData light() {
    const seed = Color(0xFF0F766E);
    final ColorScheme scheme = ColorScheme.fromSeed(
      seedColor: seed,
      brightness: Brightness.light,
      primary: seed,
      secondary: const Color(0xFF0284C7),
      tertiary: const Color(0xFFEA580C),
    );

    return _baseTheme(scheme, Brightness.light).copyWith(
      scaffoldBackgroundColor: const Color(0xFFF5F8FA),
      cardTheme: const CardThemeData(
        elevation: 0,
        color: Colors.white,
        margin: EdgeInsets.zero,
      ),
    );
  }

  static ThemeData dark() {
    const seed = Color(0xFF2DD4BF);
    final ColorScheme scheme = ColorScheme.fromSeed(
      seedColor: seed,
      brightness: Brightness.dark,
      primary: const Color(0xFF5EEAD4),
      secondary: const Color(0xFF38BDF8),
      tertiary: const Color(0xFFF97316),
    );

    return _baseTheme(scheme, Brightness.dark).copyWith(
      scaffoldBackgroundColor: const Color(0xFF0F172A),
      cardTheme: const CardThemeData(
        elevation: 0,
        color: Color(0xFF111827),
        margin: EdgeInsets.zero,
      ),
    );
  }

  static ThemeData _baseTheme(ColorScheme scheme, Brightness brightness) {
    final TextTheme textTheme = GoogleFonts.manropeTextTheme().copyWith(
      headlineMedium: GoogleFonts.manrope(fontWeight: FontWeight.w700),
      titleLarge: GoogleFonts.manrope(fontWeight: FontWeight.w700),
      titleMedium: GoogleFonts.manrope(fontWeight: FontWeight.w700),
      bodyLarge: GoogleFonts.manrope(height: 1.4),
      bodyMedium: GoogleFonts.manrope(height: 1.4),
      labelLarge: GoogleFonts.manrope(fontWeight: FontWeight.w600),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      brightness: brightness,
      textTheme: textTheme,
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: scheme.primaryContainer,
        contentTextStyle: textTheme.bodyMedium?.copyWith(color: scheme.onPrimaryContainer),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: brightness == Brightness.light
            ? Colors.white
            : const Color(0xFF1E293B),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: scheme.primary, width: 1.5),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: scheme.surfaceContainerHighest,
        selectedColor: scheme.primaryContainer,
        labelStyle: textTheme.bodySmall!,
        side: BorderSide.none,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        type: BottomNavigationBarType.fixed,
        selectedItemColor: scheme.primary,
        unselectedItemColor: scheme.onSurfaceVariant,
      ),
    );
  }
}
