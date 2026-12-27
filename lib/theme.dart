import 'package:material_ui/material_ui.dart';

/// All colours in one place. Blue and pink are used only for grammar:
/// blue = masculine (un, el), pink = feminine (una, la).
class Palette {
  final Color ground, panel, rule, ink, soft, accent, onAccent;
  final Color masculine, feminine, good, goodFill, bad, badFill;

  const Palette({
    required this.ground,
    required this.panel,
    required this.rule,
    required this.ink,
    required this.soft,
    required this.accent,
    required this.onAccent,
    required this.masculine,
    required this.feminine,
    required this.good,
    required this.goodFill,
    required this.bad,
    required this.badFill,
  });

  static const light = Palette(
    ground: Color(0xFFF3F7F5),
    panel: Color(0xFFFFFFFF),
    rule: Color(0xFFC9D5CF),
    ink: Color(0xFF15251E),
    soft: Color(0xFF52655C),
    accent: Color(0xFF0A7546),
    onAccent: Color(0xFFFFFFFF),
    masculine: Color(0xFF1B5CC4),
    feminine: Color(0xFFBF2C68),
    good: Color(0xFF0A7546),
    goodFill: Color(0xFFDDF1E6),
    bad: Color(0xFFA9331F),
    badFill: Color(0xFFFBE4DF),
  );

  /// For evening study: dark, but not black.
  static const dark = Palette(
    ground: Color(0xFF13201B),
    panel: Color(0xFF1D2D26),
    rule: Color(0xFF3D5248),
    ink: Color(0xFFE9F2ED),
    soft: Color(0xFFA6B8AF),
    accent: Color(0xFF62CC98),
    onAccent: Color(0xFF08251A),
    masculine: Color(0xFF94BDFF),
    feminine: Color(0xFFFF9DC3),
    good: Color(0xFF7ADBAB),
    goodFill: Color(0xFF1D4633),
    bad: Color(0xFFFFB1A1),
    badFill: Color(0xFF54291F),
  );

  static Palette of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? dark : light;
}

ThemeData buildTheme(Palette p, Brightness brightness) {
  const tall = Size(64, 56);
  final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(16));
  const label = TextStyle(
    fontFamily: 'AtkinsonNext',
    fontSize: 17,
    fontWeight: FontWeight.w600,
  );
  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    fontFamily: 'AtkinsonNext',
    scaffoldBackgroundColor: p.ground,
    colorScheme: ColorScheme.fromSeed(
      seedColor: p.accent,
      brightness: brightness,
      primary: p.accent,
      onPrimary: p.onAccent,
      surface: p.ground,
      onSurface: p.ink,
      onSurfaceVariant: p.soft,
      outline: p.rule,
      outlineVariant: p.rule,
      error: p.bad,
    ),
    textTheme: const TextTheme(
      displaySmall: TextStyle(
        fontSize: 44,
        fontWeight: FontWeight.w800,
        height: 1.1,
      ),
      headlineMedium: TextStyle(
        fontSize: 30,
        fontWeight: FontWeight.w600,
        height: 1.25,
      ),
      headlineSmall: TextStyle(
        fontSize: 25,
        fontWeight: FontWeight.w600,
        height: 1.3,
      ),
      titleLarge: TextStyle(
        fontSize: 21,
        fontWeight: FontWeight.w600,
        height: 1.3,
      ),
      titleMedium: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        height: 1.35,
      ),
      bodyLarge: TextStyle(fontSize: 18, height: 1.5),
      bodyMedium: TextStyle(fontSize: 16, height: 1.45),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: p.ground,
      foregroundColor: p.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: p.panel,
      indicatorColor: p.goodFill,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: tall,
        shape: shape,
        textStyle: label,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: tall,
        shape: shape,
        textStyle: label,
        foregroundColor: p.ink,
        side: BorderSide(color: p.rule, width: 2),
      ),
    ),
  );
}
