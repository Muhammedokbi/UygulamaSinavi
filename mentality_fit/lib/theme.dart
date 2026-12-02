import 'package:material_ui/material_ui.dart';

/// MENTALITY FIT paleti: turuncu, krem, beyaz.
/// Turuncu "enerji" rengi geniş yüzeylerde cesurca kullanılır,
/// krem zemin, beyaz içerik yüzeyi, sıcak koyu kahve metin.
class MFColors {
  static const blaze = Color(0xFFFF5B14); // ana turuncu
  static const ember = Color(0xFFB93B06); // koyu turuncu (basılı / vurgu metni)
  static const apricot = Color(0xFFFFC48F); // açık turuncu
  static const peach = Color(0xFFFFE3C7); // çok açık turuncu
  static const cream = Color(0xFFFFF1DE); // zemin
  static const paper = Color(0xFFFFFFFF); // yüzey
  static const ink = Color(0xFF24140A); // metin
  static const inkSoft = Color(0xFF7D6350); // ikincil metin
  static const line = Color(0xFFF1DEC4); // ayraç

  // Eski adlarla uyumluluk
  static const orange = blaze;
  static const orangeDark = ember;
  static const orangeSoft = peach;
  static const white = paper;
  static const creamDeep = line;
}

class MFText {
  static const display = TextStyle(
      fontSize: 44, height: 1.0, fontWeight: FontWeight.w900, letterSpacing: -1.5, color: MFColors.ink);
  static const title = TextStyle(
      fontSize: 28, height: 1.1, fontWeight: FontWeight.w900, letterSpacing: -0.8, color: MFColors.ink);
  static const heading = TextStyle(
      fontSize: 19, fontWeight: FontWeight.w800, letterSpacing: -0.3, color: MFColors.ink);
  static const body = TextStyle(fontSize: 15, height: 1.45, color: MFColors.ink);
  static const muted = TextStyle(fontSize: 14, height: 1.4, color: MFColors.inkSoft);
  static const small = TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: MFColors.inkSoft);
}

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: MFColors.blaze,
    primary: MFColors.blaze,
    onPrimary: MFColors.paper,
    secondary: MFColors.ember,
    surface: MFColors.cream,
    onSurface: MFColors.ink,
  );
  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: MFColors.cream,
    splashFactory: InkRipple.splashFactory,
    textSelectionTheme: const TextSelectionThemeData(cursorColor: MFColors.blaze),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: MFColors.blaze,
        foregroundColor: MFColors.paper,
        disabledBackgroundColor: MFColors.apricot,
        minimumSize: const Size.fromHeight(58),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: MFColors.paper,
      border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
      focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: MFColors.blaze, width: 2)),
    ),
    sliderTheme: const SliderThemeData(
      activeTrackColor: MFColors.blaze,
      inactiveTrackColor: MFColors.peach,
      thumbColor: MFColors.blaze,
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: MFColors.ink,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
  );
}
