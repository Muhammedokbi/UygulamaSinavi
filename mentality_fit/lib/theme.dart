import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// MENTALITY FIT paleti: kırmızı vurgu; açık temada krem, karanlıkta siyah zemin.
/// Ana renkler #D30000, #383838, #000000 ve #FFFFFF; açık temanın zemini krem.
class MFColors {
  /// Seçili tema. [AppStore.setDark] değiştirir ve ekranı yeniden çizdirir.
  static bool dark = false;

  static Color get bg => dark ? MFDark.bg : const Color(0xFFFFF8E9); // zemin
  static Color get surface => // kart, alt menü, giriş alanı
      dark ? MFDark.surface : const Color(0xFFF6EAD3);
  static Color get text => dark ? MFDark.text : const Color(0xFF000000);
  static Color get textSoft => // ikincil metin ve bağlantı
      dark ? MFDark.textSoft : const Color(0xFF383838);
  static Color get tile => // küçük görsellerin zemini
      dark ? MFDark.tile : const Color(0xFFE9D9BB);
  static Color get line => dark ? MFDark.line : const Color(0xFFE3D2B2); // ayraç

  static const accent = Color(0xFFD30000); // dolgulu düğme ve geniş vurgu yüzeyi
  static const onAccent = Color(0xFFFFFFFF); // [accent] üstündeki metin ve simge
  static const bright = accent; // simge ve ilerleme çubuğu; [accent] üstünde kullanılmaz

  static SystemUiOverlayStyle get overlay =>
      dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark;
}

/// Karanlık temanın sabit renkleri. Kamera ekranı her temada bunları kullanır.
class MFDark {
  static const bg = Color(0xFF000000);
  static const surface = Color(0xFF1A1A1A);
  static const text = Color(0xFFFFFFFF);
  static const textSoft = Color(0xFFC4C4C4);
  static const tile = Color(0xFF383838);
  static const line = Color(0xFF383838);
  static const accent = MFColors.accent;
  static const bright = MFColors.bright;
}

class MFText {
  static TextStyle get display => TextStyle(
      fontSize: 44, height: 1.0, fontWeight: FontWeight.w900, letterSpacing: -1.5, color: MFColors.text);
  static TextStyle get title => TextStyle(
      fontSize: 28, height: 1.1, fontWeight: FontWeight.w900, letterSpacing: -0.8, color: MFColors.text);
  static TextStyle get heading => TextStyle(
      fontSize: 19, fontWeight: FontWeight.w800, letterSpacing: -0.3, color: MFColors.text);
  static TextStyle get body => TextStyle(fontSize: 15, height: 1.45, color: MFColors.text);
  static TextStyle get muted => TextStyle(fontSize: 14, height: 1.4, color: MFColors.textSoft);
  static TextStyle get small =>
      TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: MFColors.textSoft);
}

/// Seçili temaya uyan logo.
class MFLogo extends StatelessWidget {
  const MFLogo({super.key});
  @override
  Widget build(BuildContext context) =>
      Image.asset(MFColors.dark ? 'assets/logo.png' : 'assets/logo_acik.png',
          semanticLabel: 'MENTALITY FIT');
}

ThemeData buildTheme() {
  final scheme = (MFColors.dark ? const ColorScheme.dark() : const ColorScheme.light()).copyWith(
    primary: MFColors.text,
    onPrimary: MFColors.bg,
    secondary: MFColors.textSoft,
    onSecondary: MFColors.bg,
    secondaryContainer: MFColors.accent,
    onSecondaryContainer: MFColors.onAccent,
    surface: MFColors.bg,
    onSurface: MFColors.text,
    onSurfaceVariant: MFColors.textSoft,
    surfaceContainerHighest: MFColors.surface,
    outline: MFColors.bright,
    outlineVariant: MFColors.line,
    inverseSurface: MFColors.text,
    onInverseSurface: MFColors.surface,
    surfaceTint: Colors.transparent,
    error: MFColors.dark ? const Color(0xFFFF8A8A) : const Color(0xFFB00020),
  );
  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: MFColors.bg,
    splashFactory: InkRipple.splashFactory,
    textSelectionTheme: const TextSelectionThemeData(cursorColor: MFColors.bright),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: MFColors.accent,
        foregroundColor: MFColors.onAccent,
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
    sliderTheme: SliderThemeData(
      activeTrackColor: MFColors.bright,
      inactiveTrackColor: MFColors.tile,
      thumbColor: MFColors.bright,
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: MFColors.accent,
      contentTextStyle: const TextStyle(color: MFColors.onAccent, fontSize: 14),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
  );
}
