import 'package:flutter/material.dart';

/// Spotify's palette, as roles rather than one-off colours.
class AppColors {
  static const Color bg = Color(0xFF121212);
  static const Color bgDeep = Color(0xFF000000);
  static const Color surface = Color(0xFF181818);
  static const Color surfaceHigh = Color(0xFF242424);
  static const Color accent = Color(0xFF1DB954);
  static const Color text = Color(0xFFFFFFFF);
  static const Color muted = Color(0xFFB3B3B3);
  static const Color faint = Color(0xFF7A7A7A);
  static const Color divider = Color(0xFF2A2A2A);
  static const Color nav = Color(0xFF0A0A0A);
  static const Color danger = Color(0xFFE91429);
  static const Color likedGradientStart = Color(0xFF450AF5);
  static const Color likedGradientEnd = Color(0xFFC4EFD9);
}

class AppSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;
}

ThemeData buildAppTheme() {
  final ThemeData base = ThemeData.dark(useMaterial3: false);
  return base.copyWith(
    scaffoldBackgroundColor: AppColors.bg,
    canvasColor: AppColors.bg,
    splashColor: Colors.transparent,
    highlightColor: Colors.transparent,
    colorScheme: base.colorScheme.copyWith(
      primary: AppColors.accent,
      secondary: AppColors.accent,
      surface: AppColors.surface,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.bg,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      centerTitle: false,
      foregroundColor: AppColors.text,
      titleTextStyle: TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w700,
        color: AppColors.text,
      ),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: AppColors.surfaceHigh,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
    ),
    dialogTheme: const DialogTheme(
      backgroundColor: AppColors.surfaceHigh,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        color: AppColors.text,
      ),
      contentTextStyle: TextStyle(fontSize: 14, color: AppColors.muted),
    ),
    sliderTheme: const SliderThemeData(
      trackHeight: 3,
      activeTrackColor: AppColors.text,
      inactiveTrackColor: Color(0xFF4D4D4D),
      thumbColor: AppColors.text,
      overlayColor: Colors.transparent,
      thumbShape: RoundSliderThumbShape(enabledThumbRadius: 6),
      overlayShape: RoundSliderOverlayShape(overlayRadius: 14),
    ),
    snackBarTheme: const SnackBarThemeData(
      backgroundColor: AppColors.surfaceHigh,
      contentTextStyle: TextStyle(color: AppColors.text),
      behavior: SnackBarBehavior.floating,
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: AppColors.accent,
    ),
    textTheme: base.textTheme.apply(
      bodyColor: AppColors.text,
      displayColor: AppColors.text,
    ),
  );
}
