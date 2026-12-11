import 'package:flutter/material.dart';

/// "Lembar lapangan" theme, shared with the pemda web: warm paper, basalt ink,
/// one ink-blue accent. Level colours are reserved for official statuses and
/// always appear next to their text. Atkinson Hyperlegible is bundled (OFL)
/// so it works offline and stays legible for low-vision users.
abstract final class Palette {
  static const paper = Color(0xFFF4EFE4);
  static const sheet = Color(0xFFFBF8F1);
  static const rule = Color(0xFFD8CFBD);
  static const ink = Color(0xFF1F1D1A);
  static const inkSoft = Color(0xFF57524A);
  static const basalt = Color(0xFF2A2724);
  static const accent = Color(0xFF234A7A);
  static const danger = Color(0xFF9B2C1F);
  static const dangerWash = Color(0xFFF7E4DF);

  static const level = {
    1: Color(0xFF2F6B3A),
    2: Color(0xFFF2C230),
    3: Color(0xFFD9661C),
    4: Color(0xFFB3201B),
  };

  /// Text colour that keeps WCAG AA contrast on a level colour.
  static Color onLevel(int level) =>
      level == 2 || level == 3 ? ink : Colors.white;
}

ThemeData geosigaTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: Palette.accent,
    primary: Palette.accent,
    error: Palette.danger,
    surface: Palette.paper,
    onSurface: Palette.ink,
  );
  const shape = RoundedRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(4)),
  );
  const minSize = Size(48, 52);
  return ThemeData(
    colorScheme: scheme,
    fontFamily: 'Atkinson',
    scaffoldBackgroundColor: Palette.paper,
    textTheme: const TextTheme(
      headlineMedium: TextStyle(
        fontWeight: FontWeight.w700,
        color: Palette.basalt,
        height: 1.15,
      ),
      titleLarge: TextStyle(fontWeight: FontWeight.w700, color: Palette.basalt),
      titleMedium: TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
      bodyLarge: TextStyle(fontSize: 18, height: 1.5),
      bodyMedium: TextStyle(fontSize: 16, height: 1.5),
      bodySmall: TextStyle(fontSize: 14, height: 1.45, color: Palette.inkSoft),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Palette.basalt,
      foregroundColor: Palette.paper,
      titleTextStyle: TextStyle(
        fontFamily: 'Atkinson',
        fontWeight: FontWeight.w700,
        fontSize: 20,
        letterSpacing: 1.5,
        color: Palette.paper,
      ),
    ),
    cardTheme: const CardThemeData(
      color: Palette.sheet,
      elevation: 0,
      margin: EdgeInsets.symmetric(vertical: 6),
      shape: RoundedRectangleBorder(
        side: BorderSide(color: Palette.rule),
        borderRadius: BorderRadius.all(Radius.circular(4)),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: minSize,
        shape: shape,
        textStyle: const TextStyle(
          fontFamily: 'Atkinson',
          fontWeight: FontWeight.w700,
          fontSize: 17,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: minSize,
        shape: shape,
        foregroundColor: Palette.ink,
        side: const BorderSide(color: Palette.inkSoft),
        textStyle: const TextStyle(
          fontFamily: 'Atkinson',
          fontWeight: FontWeight.w700,
          fontSize: 17,
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: minSize,
        textStyle: const TextStyle(
          fontFamily: 'Atkinson',
          fontWeight: FontWeight.w700,
          fontSize: 16,
        ),
      ),
    ),
    inputDecorationTheme: const InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(4)),
      ),
    ),
    checkboxTheme: const CheckboxThemeData(
      materialTapTargetSize: MaterialTapTargetSize.padded,
    ),
  );
}
