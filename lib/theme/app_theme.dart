import 'package:flutter/material.dart';

/// All the app's colours in one place.
class AppColors {
  static const background = Color(0xFF161512);
  static const surface = Color(0xFF262421);
  static const accent = Color(0xFF81B64C);

  // Board
  static const lightSquare = Color(0xFFEBECD0);
  static const darkSquare = Color(0xFF779556);
  static const selected = Color(0xB3F6F669); // yellow, mostly opaque
  static const lastMove = Color(0x66F6F669); // yellow, faint
  static const moveHint = Color(0x33000000); // dots and rings for legal moves
  static const check = Color(0xFFE53935);
}

class AppTheme {
  static ThemeData get dark {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.accent,
      brightness: Brightness.dark,
    ).copyWith(
      primary: AppColors.accent,
      onPrimary: Colors.white,
      surface: AppColors.surface,
    );

    final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(14));
    const padding = EdgeInsets.symmetric(horizontal: 24, vertical: 16);
    const textStyle = TextStyle(fontSize: 17, fontWeight: FontWeight.w600);

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.background,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.background,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          padding: padding,
          shape: shape,
          textStyle: textStyle,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          padding: padding,
          shape: shape,
          textStyle: textStyle,
          foregroundColor: Colors.white,
          side: const BorderSide(color: Colors.white24),
        ),
      ),
    );
  }
}
