import 'package:flutter/material.dart';

/// GEOSIGA brand theme (UI-02, after referensi_UI_Mobile.jpeg): warm white
/// surfaces, white cards, the logo's lava orange for bars and primary actions.
/// Level colours are reserved for official statuses and always appear next to
/// their text. Atkinson Hyperlegible is bundled (OFL) so it works offline and
/// stays legible for low-vision users.
abstract final class Palette {
  /// Logo orange; white text on it is 4.6:1 (WCAG AA).
  static const brand = Color(0xFFC75000);
  static const brandDark = Color(0xFF9A3D00);

  /// Tint behind brand-coloured text and icons (brandDark on it is 6:1).
  static const brandWash = Color(0xFFFFF0E4);
  static const onBrand = Colors.white;
  static const paper = Color(0xFFFBF6F1);
  static const sheet = Colors.white;
  static const rule = Color(0xFFEEDFD2);
  static const ink = Color(0xFF231A14);
  static const inkSoft = Color(0xFF5E5047);
  static const basalt = Color(0xFF3A2A20);
  static const accent = brand;
  static const danger = Color(0xFFB3201B);
  static const dangerWash = Color(0xFFFBE5E2);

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

/// Accessibility options (UI-05): [highContrast] turns soft greys, borders
/// and the bar to black on white; [bigTargets] enlarges touch areas;
/// [reduceMotion] removes page transitions.
ThemeData geosigaTheme({
  bool highContrast = false,
  bool bigTargets = false,
  bool reduceMotion = false,
}) {
  final soft = highContrast ? Colors.black : Palette.inkSoft;
  final line = highContrast
      ? const BorderSide(color: Colors.black, width: 1.5)
      : const BorderSide(color: Palette.rule);
  final scheme = ColorScheme.fromSeed(
    seedColor: Palette.brand,
    primary: Palette.brand,
    onPrimary: Palette.onBrand,
    secondaryContainer: Palette.brandWash,
    onSecondaryContainer: Palette.brandDark,
    error: Palette.danger,
    surface: highContrast ? Colors.white : Palette.paper,
    onSurface: highContrast ? Colors.black : Palette.ink,
  );
  const radius = BorderRadius.all(Radius.circular(14));
  const shape = RoundedRectangleBorder(borderRadius: radius);
  final minSize = bigTargets ? const Size(64, 64) : const Size(48, 52);
  const label = TextStyle(
    fontFamily: 'Atkinson',
    fontWeight: FontWeight.w700,
    fontSize: 17,
  );
  return ThemeData(
    colorScheme: scheme,
    fontFamily: 'Atkinson',
    visualDensity: bigTargets
        ? const VisualDensity(horizontal: 3, vertical: 3)
        : null,
    materialTapTargetSize: MaterialTapTargetSize.padded,
    pageTransitionsTheme: reduceMotion
        ? const PageTransitionsTheme(
            builders: {
              TargetPlatform.android: _NoTransition(),
              TargetPlatform.iOS: _NoTransition(),
            },
          )
        : null,
    iconButtonTheme: bigTargets
        ? IconButtonThemeData(
            style: IconButton.styleFrom(minimumSize: const Size(56, 56)),
          )
        : null,
    scaffoldBackgroundColor: highContrast ? Colors.white : Palette.paper,
    textTheme: TextTheme(
      headlineMedium: TextStyle(
        fontWeight: FontWeight.w700,
        color: scheme.onSurface,
        height: 1.15,
      ),
      titleLarge: TextStyle(
        fontWeight: FontWeight.w700,
        color: scheme.onSurface,
      ),
      titleMedium: const TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
      bodyLarge: const TextStyle(fontSize: 18, height: 1.5),
      bodyMedium: const TextStyle(fontSize: 16, height: 1.5),
      bodySmall: TextStyle(fontSize: 14, height: 1.45, color: soft),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: highContrast ? Colors.black : Palette.brand,
      foregroundColor: Palette.onBrand,
      centerTitle: true,
      titleTextStyle: const TextStyle(
        fontFamily: 'Atkinson',
        fontWeight: FontWeight.w700,
        fontSize: 21,
        color: Palette.onBrand,
      ),
    ),
    cardTheme: CardThemeData(
      color: Palette.sheet,
      elevation: 0,
      margin: const EdgeInsets.symmetric(vertical: 6),
      shape: RoundedRectangleBorder(
        side: line,
        borderRadius: const BorderRadius.all(Radius.circular(16)),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: minSize,
        shape: shape,
        textStyle: label,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: minSize,
        shape: shape,
        foregroundColor: Palette.brandDark,
        side: const BorderSide(color: Palette.brand),
        textStyle: label,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: minSize,
        foregroundColor: Palette.brandDark,
        textStyle: label.copyWith(fontSize: 16),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: Palette.brandWash,
      side: line,
      labelStyle: const TextStyle(
        fontFamily: 'Atkinson',
        color: Palette.brandDark,
        fontSize: 15,
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Palette.sheet,
      indicatorColor: Palette.brandWash,
      iconTheme: WidgetStateProperty.resolveWith(
        (s) => IconThemeData(
          color: s.contains(WidgetState.selected) ? Palette.brandDark : soft,
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (s) => TextStyle(
          fontFamily: 'Atkinson',
          fontSize: 13,
          fontWeight: s.contains(WidgetState.selected)
              ? FontWeight.w700
              : FontWeight.w400,
          color: s.contains(WidgetState.selected) ? Palette.brandDark : soft,
        ),
      ),
    ),
    switchTheme: SwitchThemeData(
      trackColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? Palette.brand : null,
      ),
    ),
    inputDecorationTheme: const InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(borderRadius: radius),
    ),
    checkboxTheme: const CheckboxThemeData(
      materialTapTargetSize: MaterialTapTargetSize.padded,
    ),
  );
}

class _NoTransition extends PageTransitionsBuilder {
  const _NoTransition();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => child;
}
