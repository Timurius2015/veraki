import 'package:flutter/material.dart';

class VeraColors {
  // Light palette — warm alabaster + deep Alpine teal (calm, trustworthy precision)
  static const Color lightBg = Color(0xFFF7F6F2);
  static const Color lightSidebar = Color(0xFFEFECE6);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceSubtle = Color(0xFFF2F1EC);
  static const Color lightBorder = Color(0xFFE2DFD7);
  static const Color lightInk = Color(0xFF171A1F);
  static const Color lightMuted = Color(0xFF5F6672);
  static const Color lightAccent = Color(0xFF0F6B5D);
  static const Color lightAccentSoft = Color(0xFFE5F2EF);
  static const Color lightAccentInk = Color(0xFF0B4F45);

  // Dark palette — deep obsidian + crisp emerald teal
  static const Color darkBg = Color(0xFF101216);
  static const Color darkSidebar = Color(0xFF15181E);
  static const Color darkSurface = Color(0xFF1B1F27);
  static const Color darkSurfaceSubtle = Color(0xFF222732);
  static const Color darkBorder = Color(0xFF2A303D);
  static const Color darkInk = Color(0xFFF1F3F6);
  static const Color darkMuted = Color(0xFF9AA2B0);
  static const Color darkAccent = Color(0xFF2DB69E);
  static const Color darkAccentSoft = Color(0xFF152C28);
  static const Color darkAccentInk = Color(0xFF7BE0CE);

  // Model identities
  static const Color lovable = Color(0xFFD95F43);
  static const Color chatgpt = Color(0xFF1E7E6C);
  static const Color claude = Color(0xFFC47B3B);
  static const Color deepseek = Color(0xFF2B629E);

  // Semantic feedback
  static const Color success = Color(0xFF0E8A5F);
  static const Color successSoftLight = Color(0xFFE6F5EE);
  static const Color successSoftDark = Color(0xFF142E24);
  static const Color warning = Color(0xFFB86B1A);
  static const Color danger = Color(0xFFC0392B);
  static const Color dangerSoftLight = Color(0xFFFCECEB);
  static const Color dangerSoftDark = Color(0xFF331917);

  static Color forProvider(String id) {
    switch (id) {
      case 'lovable':
        return lovable;
      case 'chatgpt':
        return chatgpt;
      case 'claude':
        return claude;
      case 'deepseek':
        return deepseek;
      default:
        return lightAccent;
    }
  }
}

class VeraTheme {
  static ThemeData light() {
    const scheme = ColorScheme.light(
      primary: VeraColors.lightAccent,
      onPrimary: Colors.white,
      secondary: VeraColors.chatgpt,
      onSecondary: Colors.white,
      surface: VeraColors.lightSurface,
      onSurface: VeraColors.lightInk,
      error: VeraColors.danger,
      onError: Colors.white,
      outline: VeraColors.lightBorder,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: scheme,
      scaffoldBackgroundColor: VeraColors.lightBg,
      dividerColor: VeraColors.lightBorder,
      fontFamilyFallback: const [
        'Inter',
        'SF Pro Text',
        'Roboto',
        'Segoe UI',
        'Helvetica Neue',
        'sans-serif',
      ],
      appBarTheme: const AppBarTheme(
        backgroundColor: VeraColors.lightBg,
        foregroundColor: VeraColors.lightInk,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: VeraColors.lightSurface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: VeraColors.lightBorder),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: VeraColors.lightSurface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: VeraColors.lightBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: VeraColors.lightBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: VeraColors.lightAccent, width: 1.5),
        ),
        hintStyle: const TextStyle(color: VeraColors.lightMuted, fontSize: 14),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: VeraColors.lightAccent,
          foregroundColor: Colors.white,
          minimumSize: const Size(0, 46),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: const TextStyle(
            fontWeight: FontWeight.w500,
            fontSize: 14.5,
            letterSpacing: 0.15,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: VeraColors.lightInk,
          minimumSize: const Size(0, 46),
          side: const BorderSide(color: VeraColors.lightBorder),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: VeraColors.lightInk,
        contentTextStyle: const TextStyle(color: Colors.white, fontSize: 13.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  static ThemeData dark() {
    const scheme = ColorScheme.dark(
      primary: VeraColors.darkAccent,
      onPrimary: Color(0xFF06211C),
      secondary: VeraColors.darkAccent,
      onSecondary: Color(0xFF06211C),
      surface: VeraColors.darkSurface,
      onSurface: VeraColors.darkInk,
      error: Color(0xFFE57373),
      onError: Colors.black,
      outline: VeraColors.darkBorder,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: scheme,
      scaffoldBackgroundColor: VeraColors.darkBg,
      dividerColor: VeraColors.darkBorder,
      fontFamilyFallback: const [
        'Inter',
        'SF Pro Text',
        'Roboto',
        'Segoe UI',
        'Helvetica Neue',
        'sans-serif',
      ],
      appBarTheme: const AppBarTheme(
        backgroundColor: VeraColors.darkBg,
        foregroundColor: VeraColors.darkInk,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: VeraColors.darkSurface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: VeraColors.darkBorder),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: VeraColors.darkSurfaceSubtle,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: VeraColors.darkBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: VeraColors.darkBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: VeraColors.darkAccent, width: 1.5),
        ),
        hintStyle: const TextStyle(color: VeraColors.darkMuted, fontSize: 14),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: VeraColors.darkAccent,
          foregroundColor: const Color(0xFF06211C),
          minimumSize: const Size(0, 46),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 14.5,
            letterSpacing: 0.15,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: VeraColors.darkInk,
          minimumSize: const Size(0, 46),
          side: const BorderSide(color: VeraColors.darkBorder),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: VeraColors.darkSurfaceSubtle,
        contentTextStyle: const TextStyle(color: VeraColors.darkInk, fontSize: 13.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}

extension VeraPaletteExt on BuildContext {
  bool get isDark => Theme.of(this).brightness == Brightness.dark;
  Color get vkBg => isDark ? VeraColors.darkBg : VeraColors.lightBg;
  Color get vkSidebar => isDark ? VeraColors.darkSidebar : VeraColors.lightSidebar;
  Color get vkSurface => isDark ? VeraColors.darkSurface : VeraColors.lightSurface;
  Color get vkSubtle => isDark ? VeraColors.darkSurfaceSubtle : VeraColors.lightSurfaceSubtle;
  Color get vkBorder => isDark ? VeraColors.darkBorder : VeraColors.lightBorder;
  Color get vkInk => isDark ? VeraColors.darkInk : VeraColors.lightInk;
  Color get vkMuted => isDark ? VeraColors.darkMuted : VeraColors.lightMuted;
  Color get vkAccent => isDark ? VeraColors.darkAccent : VeraColors.lightAccent;
  Color get vkAccentSoft => isDark ? VeraColors.darkAccentSoft : VeraColors.lightAccentSoft;
  Color get vkAccentInk => isDark ? VeraColors.darkAccentInk : VeraColors.lightAccentInk;
  Color get vkSuccessSoft => isDark ? VeraColors.successSoftDark : VeraColors.successSoftLight;
  Color get vkDangerSoft => isDark ? VeraColors.dangerSoftDark : VeraColors.dangerSoftLight;
}
