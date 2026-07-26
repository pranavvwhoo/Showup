import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

/// Light mode is the default — dark mode available in profile settings.
final ValueNotifier<ThemeMode> themeNotifier =
    ValueNotifier<ThemeMode>(ThemeMode.light);

class AppColors {
  static bool get isDark => themeNotifier.value == ThemeMode.dark;

  // ── Brand (Zomato-energy + LinkedIn-trust + ShowUp identity) ─────────────
  static const Color primary = Color(0xFFE23744);
  static const Color primaryLight = Color(0xFFFF6B6B);
  static const Color primaryDark = Color(0xFFC62828);
  static const Color secondary = Color(0xFF0A66C2);
  static const Color secondaryLight = Color(0xFF378FE9);
  static const Color indigo = Color(0xFF6366F1);
  static const Color indigo2 = Color(0xFF818CF8);
  static const Color indigo3 = Color(0xFF4F46E5);
  static const Color volt = Color(0xFFFFB800);
  static const Color volt2 = Color(0xFFFFD54F);
  static const Color coral = Color(0xFFE23744);
  static const Color coral2 = Color(0xFFFF6B6B);
  static const Color mint = Color(0xFF10B981);
  static const Color mint2 = Color(0xFF059669);
  static const Color amber = Color(0xFFF59E0B);
  static const Color amber2 = Color(0xFFFBBF24);

  // ── Surfaces ────────────────────────────────────────────────────────────
  static Color get voidColor =>
      isDark ? const Color(0xFF0F0F14) : const Color(0xFFF8F9FB);
  static Color get void2 =>
      isDark ? const Color(0xFF16161F) : const Color(0xFFF1F3F6);
  static Color get void3 =>
      isDark ? const Color(0xFF1E1E2A) : const Color(0xFFE8ECF1);
  static Color get card =>
      isDark ? const Color(0xFF1A1A26) : const Color(0xFFFFFFFF);
  static Color get card2 =>
      isDark ? const Color(0xFF222233) : const Color(0xFFF5F7FA);
  static Color get card3 =>
      isDark ? const Color(0xFF2A2A3D) : const Color(0xFFEEF1F6);

  // ── Typography ────────────────────────────────────────────────────────────
  static Color get textPrimary =>
      isDark ? const Color(0xFFF9FAFB) : const Color(0xFF111827);
  static Color get textSecondary =>
      isDark ? const Color(0xFF9CA3AF) : const Color(0xFF6B7280);
  static Color get textMuted =>
      isDark ? const Color(0xFF6B7280) : const Color(0xFF9CA3AF);

  // Legacy alias
  static Color get white => textPrimary;

  // ── Opacity overlays ──────────────────────────────────────────────────────
  static Color get w60 => textPrimary.withValues(alpha: 0.6);
  static Color get w30 => textPrimary.withValues(alpha: 0.35);
  static Color get w12 => textPrimary.withValues(alpha: 0.12);
  static Color get w07 => textPrimary.withValues(alpha: 0.07);
  static Color get w04 => textPrimary.withValues(alpha: 0.04);

  static List<BoxShadow> get cardShadow => isDark
      ? []
      : [
          BoxShadow(
            color: const Color(0xFF111827).withValues(alpha: 0.06),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ];

  static LinearGradient get primaryGradient => const LinearGradient(
        colors: [primary, primaryLight],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      );

  static LinearGradient get heroGradient => LinearGradient(
        colors: isDark
            ? [const Color(0xFF1A1A2E), const Color(0xFF0F0F14)]
            : [const Color(0xFFFFF5F5), const Color(0xFFF8F9FB)],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      );
}

TextStyle poppins({
  double fontSize = 14,
  FontWeight fontWeight = FontWeight.w400,
  Color? color,
  double? letterSpacing,
  double? height,
}) =>
    GoogleFonts.poppins(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color ?? AppColors.textPrimary,
      letterSpacing: letterSpacing,
      height: height,
    );

class AppTheme {
  static ThemeData get lightTheme => _buildTheme(Brightness.light);
  static ThemeData get darkTheme => _buildTheme(Brightness.dark);

  static ThemeData _buildTheme(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final base = GoogleFonts.poppinsTextTheme(
      isDark ? ThemeData.dark().textTheme : ThemeData.light().textTheme,
    );

    return ThemeData(
      brightness: brightness,
      useMaterial3: true,
      scaffoldBackgroundColor: AppColors.voidColor,
      primaryColor: AppColors.primary,
      colorScheme: ColorScheme(
        brightness: brightness,
        primary: AppColors.primary,
        onPrimary: Colors.white,
        secondary: AppColors.secondary,
        onSecondary: Colors.white,
        error: AppColors.coral,
        onError: Colors.white,
        surface: AppColors.card,
        onSurface: AppColors.textPrimary,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.voidColor,
        elevation: 0,
        scrolledUnderElevation: 0,
        systemOverlayStyle: isDark
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark,
        titleTextStyle: poppins(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: AppColors.textPrimary,
        ),
      ),
      textTheme: base.apply(
        bodyColor: AppColors.textPrimary,
        displayColor: AppColors.textPrimary,
      ),
      cardTheme: CardThemeData(
        color: AppColors.card,
        elevation: isDark ? 0 : 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: poppins(fontSize: 15, fontWeight: FontWeight.w700),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.card,
        hintStyle: GoogleFonts.poppins(
          color: AppColors.textMuted,
          fontSize: 14,
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: AppColors.w12),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.coral),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      dividerTheme: DividerThemeData(color: AppColors.w07, thickness: 1),
    );
  }
}
