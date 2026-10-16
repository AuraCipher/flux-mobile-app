import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class FluxTheme {
  FluxTheme._();

  // ── INSTAGRAM EXACT COLORS ──────────────────────────
  static const Color black       = Color(0xFF000000);
  static const Color white       = Color(0xFFFFFFFF);
  static const Color surfaceDark = Color(0xFF121212);
  static const Color cardDark    = Color(0xFF1C1C1C);
  static const Color borderDark  = Color(0xFF262626);
  static const Color borderLight = Color(0xFFDBDBDB);
  static const Color textPrimary = Color(0xFFF5F5F5);
  static const Color textSecondary = Color(0xFFA8A8A8);
  static const Color textLight   = Color(0xFF000000);
  static const Color accent      = Color(0xFF0095F6); // Instagram blue
  static const Color accentLight = Color(0xFF1877F2); // slightly deeper
  static const Color error       = Color(0xFFED4956); // Instagram red
  static const Color verified    = Color(0xFF0095F6);

  // Instagram gradient colors
  static const Color gradStart   = Color(0xFFF58529);
  static const Color gradMid1    = Color(0xFFDD2A7B);
  static const Color gradMid2    = Color(0xFF8134AF);
  static const Color gradEnd     = Color(0xFF515BD4);

  static const LinearGradient instagramGradient = LinearGradient(
    begin: Alignment.bottomLeft,
    end: Alignment.topRight,
    colors: [gradStart, gradMid1, gradMid2, gradEnd],
  );

  // ── TYPOGRAPHY ───────────────────────────────────────
  // Urbanist for display/headings — the logo font
  // System font for body — faster rendering for chat messages
  static TextTheme _buildTextTheme(Color primary, Color secondary) {
    return TextTheme(
      // Display
      displayLarge: TextStyle(fontFamily: 'Urbanist', 
        fontSize: 32, fontWeight: FontWeight.w800,
        color: primary, letterSpacing: -0.5, height: 1.15,
      ),
      displayMedium: TextStyle(fontFamily: 'Urbanist', 
        fontSize: 26, fontWeight: FontWeight.w800,
        color: primary, letterSpacing: -0.3, height: 1.2,
      ),
      displaySmall: TextStyle(fontFamily: 'Urbanist', 
        fontSize: 22, fontWeight: FontWeight.w700,
        color: primary, letterSpacing: -0.2,
      ),
      headlineLarge: TextStyle(fontFamily: 'Urbanist', 
        fontSize: 20, fontWeight: FontWeight.w700,
        color: primary, letterSpacing: -0.2,
      ),
      headlineMedium: TextStyle(fontFamily: 'Urbanist', 
        fontSize: 17, fontWeight: FontWeight.w700,
        color: primary,
      ),
      headlineSmall: TextStyle(fontFamily: 'Urbanist', 
        fontSize: 15, fontWeight: FontWeight.w600,
        color: primary,
      ),
      // Body uses system font — faster for chat message rendering
      bodyLarge: TextStyle(
        fontSize: 15, fontWeight: FontWeight.w400,
        color: primary, height: 1.55,
      ),
      bodyMedium: TextStyle(
        fontSize: 14, fontWeight: FontWeight.w400,
        color: primary, height: 1.5,
      ),
      bodySmall: TextStyle(
        fontSize: 13, fontWeight: FontWeight.w400,
        color: secondary, height: 1.4,
      ),
      labelLarge: TextStyle(fontFamily: 'Urbanist', 
        fontSize: 14, fontWeight: FontWeight.w600,
        color: primary,
      ),
      labelMedium: TextStyle(
        fontSize: 12, fontWeight: FontWeight.w500,
        color: secondary,
      ),
      labelSmall: TextStyle(
        fontSize: 10, fontWeight: FontWeight.w600,
        color: secondary, letterSpacing: 0.3,
      ),
      titleLarge: TextStyle(fontFamily: 'Urbanist', 
        fontSize: 18, fontWeight: FontWeight.w700,
        color: primary,
      ),
      titleMedium: TextStyle(fontFamily: 'Urbanist', 
        fontSize: 16, fontWeight: FontWeight.w600,
        color: primary,
      ),
      titleSmall: TextStyle(fontFamily: 'Urbanist', 
        fontSize: 14, fontWeight: FontWeight.w600,
        color: primary,
      ),
    );
  }

  // ── INPUT DECORATION ─────────────────────────────────
  // Instagram: flat bottom border only, no box, no fill on dark
  static InputDecorationTheme _inputTheme(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final fillColor = isDark ? const Color(0xFF1C1C1C) : const Color(0xFFFAFAFA);
    final borderColor = isDark ? borderDark : borderLight;
    final labelColor = isDark ? textSecondary : const Color(0xFF737373);

    return InputDecorationTheme(
      filled: true,
      fillColor: fillColor,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      hintStyle: TextStyle(color: labelColor, fontSize: 14),
      labelStyle: TextStyle(color: labelColor, fontSize: 14),
      floatingLabelStyle: const TextStyle(color: accent, fontSize: 12),

      // Flat border with slight radius — Instagram style
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(6),
        borderSide: BorderSide(color: borderColor, width: 1),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(6),
        borderSide: BorderSide(color: borderColor, width: 1),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(6),
        borderSide: BorderSide(color: borderColor, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(6),
        borderSide: const BorderSide(color: error, width: 1),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(6),
        borderSide: const BorderSide(color: error, width: 1.5),
      ),
      disabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(6),
        borderSide: BorderSide(color: borderColor.withOpacity(0.4), width: 1),
      ),
    );
  }

  // ── APPBAR THEME ─────────────────────────────────────
  static AppBarTheme _appBarTheme(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    return AppBarTheme(
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
      backgroundColor: isDark ? black : white,
      foregroundColor: isDark ? textPrimary : textLight,
      surfaceTintColor: Colors.transparent,
      shadowColor: Colors.transparent,
      titleTextStyle: TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.w600,
        color: isDark ? textPrimary : textLight,
        letterSpacing: -0.1,
      ),
      systemOverlayStyle: isDark
          ? SystemUiOverlayStyle.light.copyWith(
              statusBarColor: Colors.transparent,
              systemNavigationBarColor: black,
            )
          : SystemUiOverlayStyle.dark.copyWith(
              statusBarColor: Colors.transparent,
              systemNavigationBarColor: white,
            ),
      iconTheme: IconThemeData(
        color: isDark ? textPrimary : textLight,
        size: 24,
      ),
    );
  }

  // ── BOTTOM NAVIGATION ────────────────────────────────
  static BottomNavigationBarThemeData _bottomNavTheme(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    return BottomNavigationBarThemeData(
      backgroundColor: isDark ? black : white,
      elevation: 0,
      selectedItemColor: isDark ? white : black,
      unselectedItemColor: textSecondary,
      showSelectedLabels: false,
      showUnselectedLabels: false,
      type: BottomNavigationBarType.fixed,
    );
  }

  // ── BUTTON THEMES ────────────────────────────────────
  static FilledButtonThemeData _filledButtonTheme() {
    return FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: accent,
        foregroundColor: white,
        minimumSize: const Size(double.infinity, 44),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
        textStyle: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          letterSpacing: 0,
        ),
        elevation: 0,
        shadowColor: Colors.transparent,
      ),
    );
  }

  static TextButtonThemeData _textButtonTheme(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    return TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: accent,
        textStyle: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
        minimumSize: const Size(0, 44),
        padding: const EdgeInsets.symmetric(horizontal: 8),
      ),
    );
  }

  static OutlinedButtonThemeData _outlinedButtonTheme(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final borderColor = isDark ? borderDark : borderLight;
    return OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: isDark ? textPrimary : textLight,
        side: BorderSide(color: borderColor, width: 1),
        minimumSize: const Size(double.infinity, 44),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
        textStyle: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  // ── DIVIDER ──────────────────────────────────────────
  static DividerThemeData _dividerTheme(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    return DividerThemeData(
      color: isDark ? borderDark : borderLight,
      thickness: 0.5, // Instagram hairline divider
      space: 0,
    );
  }

  // ── ICON THEME ───────────────────────────────────────
  static IconThemeData _iconTheme(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    return IconThemeData(
      color: isDark ? textPrimary : textLight,
      size: 24,
    );
  }

  // ── CHIP THEME ───────────────────────────────────────
  static ChipThemeData _chipTheme(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    return ChipThemeData(
      backgroundColor: isDark ? cardDark : const Color(0xFFF0F0F0),
      labelStyle: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w500,
        color: isDark ? textPrimary : textLight,
      ),
      side: BorderSide(
        color: isDark ? borderDark : borderLight,
        width: 0.5,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(999),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
    );
  }

  // ── LIST TILE THEME ──────────────────────────────────
  static ListTileThemeData _listTileTheme(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    return ListTileThemeData(
      minLeadingWidth: 0,
      horizontalTitleGap: 12,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16),
      titleTextStyle: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w500,
        color: isDark ? textPrimary : textLight,
      ),
      subtitleTextStyle: const TextStyle(
        fontSize: 13,
        color: textSecondary,
      ),
    );
  }

  // ── DIALOG THEME ─────────────────────────────────────
  static DialogThemeData _dialogTheme(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    return DialogThemeData(
      backgroundColor: isDark ? surfaceDark : white,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      titleTextStyle: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: isDark ? textPrimary : textLight,
      ),
      contentTextStyle: const TextStyle(
        fontSize: 14,
        color: textSecondary,
        height: 1.5,
      ),
    );
  }

  // ── SNACKBAR ─────────────────────────────────────────
  static SnackBarThemeData _snackBarTheme(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    return SnackBarThemeData(
      backgroundColor: isDark ? const Color(0xFF1C1C1C) : const Color(0xFF323232),
      contentTextStyle: const TextStyle(
        fontSize: 13,
        color: white,
        fontWeight: FontWeight.w400,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
      ),
      behavior: SnackBarBehavior.floating,
      elevation: 0,
    );
  }

  // ── SCROLL BEHAVIOR ──────────────────────────────────
  // Instagram uses bouncing scroll everywhere — even on Android
  static ScrollBehavior get scrollBehavior =>
      const _InstagramScrollBehavior();

  // ── BUILD FULL THEMES ────────────────────────────────
  static ThemeData get dark {
    const brightness = Brightness.dark;
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: const ColorScheme(
        brightness: brightness,
        primary: accent,
        onPrimary: white,
        secondary: accent,
        onSecondary: white,
        error: error,
        onError: white,
        surface: black,
        onSurface: textPrimary,
        surfaceContainerHighest: cardDark,
        outline: borderDark,
        outlineVariant: borderDark,
      ),
      scaffoldBackgroundColor: black,
      canvasColor: black,
      cardColor: surfaceDark,
      dividerColor: borderDark,
      textTheme: _buildTextTheme(textPrimary, textSecondary),
      appBarTheme: _appBarTheme(brightness),
      inputDecorationTheme: _inputTheme(brightness),
      filledButtonTheme: _filledButtonTheme(),
      textButtonTheme: _textButtonTheme(brightness),
      outlinedButtonTheme: _outlinedButtonTheme(brightness),
      dividerTheme: _dividerTheme(brightness),
      iconTheme: _iconTheme(brightness),
      chipTheme: _chipTheme(brightness),
      listTileTheme: _listTileTheme(brightness),
      dialogTheme: _dialogTheme(brightness),
      snackBarTheme: _snackBarTheme(brightness),
      bottomNavigationBarTheme: _bottomNavTheme(brightness),
      pageTransitionsTheme: _pageTransitions(),
      splashFactory: InkSparkle.splashFactory,
      highlightColor: Colors.transparent,
    );
  }

  static ThemeData get light {
    const brightness = Brightness.light;
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: const ColorScheme(
        brightness: brightness,
        primary: accent,
        onPrimary: white,
        secondary: accent,
        onSecondary: white,
        error: error,
        onError: white,
        surface: white,
        onSurface: textLight,
        surfaceContainerHighest: Color(0xFFFAFAFA),
        outline: borderLight,
        outlineVariant: borderLight,
      ),
      scaffoldBackgroundColor: white,
      canvasColor: white,
      cardColor: const Color(0xFFFAFAFA),
      dividerColor: borderLight,
      textTheme: _buildTextTheme(textLight, textSecondary),
      appBarTheme: _appBarTheme(brightness),
      inputDecorationTheme: _inputTheme(brightness),
      filledButtonTheme: _filledButtonTheme(),
      textButtonTheme: _textButtonTheme(brightness),
      outlinedButtonTheme: _outlinedButtonTheme(brightness),
      dividerTheme: _dividerTheme(brightness),
      iconTheme: _iconTheme(brightness),
      chipTheme: _chipTheme(brightness),
      listTileTheme: _listTileTheme(brightness),
      dialogTheme: _dialogTheme(brightness),
      snackBarTheme: _snackBarTheme(brightness),
      bottomNavigationBarTheme: _bottomNavTheme(brightness),
      pageTransitionsTheme: _pageTransitions(),
      splashFactory: InkSparkle.splashFactory,
      highlightColor: Colors.transparent,
    );
  }

  // ── PAGE TRANSITIONS ─────────────────────────────────
  // Cupertino slide on iOS, same on Android for Instagram feel
  static PageTransitionsTheme _pageTransitions() {
    return const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: CupertinoPageTransitionsBuilder(),
        TargetPlatform.iOS:     CupertinoPageTransitionsBuilder(),
      },
    );
  }
}

// Bouncing scroll physics everywhere (Instagram feel on Android)
class _InstagramScrollBehavior extends ScrollBehavior {
  const _InstagramScrollBehavior();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) =>
      const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      );

  @override
  Widget buildOverscrollIndicator(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) => child; // no glow effect — Instagram has none
}