import 'package:material_ui/material_ui.dart';

/// MENTALITY FIT paleti: koyu mor zemin, lavanta metin.
/// Ana renkler [bg], [surface] ve [text]; diğerleri vurgu içindir.
class MFColors {
  static const bg = Color(0xFF0B0720); // zemin
  static const surface = Color(0xFF25134D); // kart, alt menü, giriş alanı
  static const text = Color(0xFFF2E9FF); // metin
  static const accent = Color(0xFF6A2FC8); // dolgulu düğme ve geniş vurgu yüzeyi
  static const bright = Color(0xFF9D71E8); // simge, ilerleme çubuğu, seçili öğe
  static const textSoft = Color(0xFFD1B8FF); // ikincil metin ve bağlantı

  // Paletin saydam tonları
  static const tile = Color(0x616A2FC8); // küçük görsellerin zemini
  static const line = Color(0x596A2FC8); // ayraç
}

class MFText {
  static const display = TextStyle(
      fontSize: 44, height: 1.0, fontWeight: FontWeight.w900, letterSpacing: -1.5, color: MFColors.text);
  static const title = TextStyle(
      fontSize: 28, height: 1.1, fontWeight: FontWeight.w900, letterSpacing: -0.8, color: MFColors.text);
  static const heading = TextStyle(
      fontSize: 19, fontWeight: FontWeight.w800, letterSpacing: -0.3, color: MFColors.text);
  static const body = TextStyle(fontSize: 15, height: 1.45, color: MFColors.text);
  static const muted = TextStyle(fontSize: 14, height: 1.4, color: MFColors.textSoft);
  static const small = TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: MFColors.textSoft);
}

ThemeData buildTheme() {
  const scheme = ColorScheme.dark(
    primary: MFColors.bright,
    onPrimary: MFColors.bg,
    secondary: MFColors.textSoft,
    onSecondary: MFColors.bg,
    secondaryContainer: MFColors.accent,
    onSecondaryContainer: MFColors.text,
    surface: MFColors.bg,
    onSurface: MFColors.text,
    onSurfaceVariant: MFColors.textSoft,
    surfaceContainerHighest: MFColors.surface,
    outline: MFColors.bright,
    outlineVariant: MFColors.line,
    inverseSurface: MFColors.text,
    onInverseSurface: MFColors.surface,
    surfaceTint: Colors.transparent,
    error: Color(0xFFFF8A8A),
  );
  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: MFColors.bg,
    splashFactory: InkRipple.splashFactory,
    textSelectionTheme: const TextSelectionThemeData(cursorColor: MFColors.bright),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: MFColors.accent,
        foregroundColor: MFColors.text,
        disabledBackgroundColor: MFColors.tile,
        disabledForegroundColor: MFColors.textSoft,
        minimumSize: const Size.fromHeight(58),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
      ),
    ),
    textButtonTheme:
        TextButtonThemeData(style: TextButton.styleFrom(foregroundColor: MFColors.textSoft)),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: MFColors.surface,
      border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
      focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: MFColors.bright, width: 2)),
    ),
    sliderTheme: const SliderThemeData(
      activeTrackColor: MFColors.bright,
      inactiveTrackColor: MFColors.tile,
      thumbColor: MFColors.bright,
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: MFColors.accent,
      contentTextStyle: const TextStyle(color: MFColors.text, fontSize: 14),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
  );
}
