import 'package:flutter/material.dart';

/// All the app's colours in one place.
class AppColors {
  static const background = Color(0xFF161512);
  static const surface = Color(0xFF262421);
  static const accent = Color(0xFF81B64C);

  // Board (classic grey, like the original version).
  // "lightSquare" is a8/h1's colour; in the original that was the darker grey.
  static const lightSquare = Color(0xFF757575); // grey 600
  static const darkSquare = Color(0xFFD6D6D6); // grey 350
  static const selected = Color(0xFF4CAF50); // green
  static const validMove = Color(0xFF81C784); // light green inset
  static const lastMove = Color(0x40FFEB3B); // faint yellow
  static const moveHint = Color(0x33000000); // dots and rings (modern style)
  static const check = Color(0xFFE53935);
}

/// Switches for how the board looks. Flip these to try the modern style.
class BoardStyle {
  /// Solid white/black piece silhouettes (original look) instead of the
  /// detailed white-*.png / black-*.png images.
  static const classicPieces = true;

  /// Green inset squares for legal moves (original look) instead of
  /// dots and rings.
  static const classicMoveHints = true;

  /// a-h and 1-8 labels around the edge of the board.
  static const showCoordinates = false;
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
