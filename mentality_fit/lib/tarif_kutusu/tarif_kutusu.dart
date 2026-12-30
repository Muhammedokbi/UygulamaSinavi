import 'dart:math' as math;
import 'dart:async';
import 'dart:ui' show ImageFilter, FontFeature;

import 'package:material_ui/material_ui.dart';
import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoIcons, CupertinoPageRoute, CupertinoSwitch;
import 'package:flutter/physics.dart';
import 'package:flutter/gestures.dart' show DragStartBehavior;
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../theme.dart' show MFColors;
import 'baglanti.dart';
import 'models.dart';
import 'store.dart';
import 'clocks.dart';

part 'design.dart';
part 'instruments.dart';
part 'platter.dart';
part 'discover.dart';
part 'gunluk.dart';
part 'recipe.dart';
part 'album.dart';
part 'guide.dart';
part 'welcome.dart';
part 'house.dart';
part 'oven.dart';
part 'cooking.dart';
part 'compare.dart';
part 'profile.dart';
part 'kitchen.dart';
part 'island.dart';
part 'motion.dart';

// Renkler MENTALITY FIT ile aynıdır (lib/theme.dart): turuncu, krem, beyaz.
// Koyu görünüm aynı paletin sıcak kahve halidir.
bool _night = false;
Color get mist => _night ? const Color(0xff1a100a) : MFColors.cream;
Color get snow => _night ? const Color(0xff2e1d12) : MFColors.paper;
Color get ink => _night ? MFColors.cream : MFColors.ink;
Color get muted => _night ? const Color(0xffd3b8a0) : MFColors.inkSoft;
Color get line => _night ? const Color(0xff4a3324) : MFColors.line;

/// Dolgulu düğme ve çubukların turuncusu.
Color get blaze => _night ? MFColors.apricot : MFColors.blaze;
Color accentFor(bool dark) => dark ? MFColors.apricot : MFColors.ember;
Color accent(AppStore s) => accentFor(s.dark);
const sealNames = ['Pot', 'Compass', 'Tomato', 'Apron'];
// Rozetlerin turuncu ailesinden tonları.
const palette = [
  MFColors.ember,
  MFColors.blaze,
  Color(0xff8a4a1f),
  Color(0xffd9822b),
];
const nightPalette = [
  MFColors.apricot,
  Color(0xffff9a66),
  Color(0xffe0b48a),
  Color(0xffffd9a8),
];
const badgeTitles = [
  'İlk Tarif',
  'Tarif Kaşifi',
  'Favori Seçimi',
  'Görev Ustası',
  'Lezzet Avcısı',
  'Dolu Dolap',
  'İlk Not',
  'Hazır Sofra',
  'Usta Eli',
  'Koleksiyoncu',
  'Üç Gün',
  'Mutfak Yazarı',
  'Şefin İmzası',
  'Gurme',
  'Yedi Gün',
  'Baş Aşçı',
];
const badgeDescriptions = [
  'Bir tarif dene.',
  'Üç farklı tarif dene.',
  'Bir tarif favorile.',
  'Bir mutfak görevi tamamla.',
  'Beş favori biriktir.',
  'Dolabına on malzeme ekle.',
  'Bir tarife not yaz.',
  'İki mutfak görevini de tamamla.',
  'On farklı tarif dene.',
  'Bir koleksiyona tarif ekle.',
  'Üç farklı gün yemek yap.',
  'Beş farklı tarife not yaz.',
  'Yirmi farklı tarif dene.',
  'On favori biriktir.',
  'Yedi farklı gün yemek yap.',
  'Katalogdaki 48 tarifi de dene.',
];
const titles = [
  'Yeni Aşçı',
  'Kaşif',
  'Tadımcı',
  'Görev Ustası',
  'Lezzet Avcısı',
  'Kiler Ustası',
  'Çırak Yazar',
  'Sofra Ustası',
  'Şef',
  'Koleksiyoncu',
  'Müdavim',
  'Mutfak Yazarı',
  'Usta Şef',
  'Gurme',
  'Haftanın Şefi',
  'Baş Aşçı',
];

/// Tarif Kutusu'nun kökü. MENTALITY FIT'in Yemek sekmesinde çalıştığı için
/// ikinci bir MaterialApp yerine kendi teması, dili ve Navigator'ı vardır.
/// [active] false iken geri tuşu ve sensörler bu bölüme gelmez.
class TarifApp extends StatefulWidget {
  final Book book;
  final AppStore store;
  final bool active;
  const TarifApp({
    super.key,
    required this.book,
    required this.store,
    this.active = true,
  });
  @override
  State<TarifApp> createState() => _TarifAppState();
}

class _TarifAppState extends State<TarifApp> {
  final _nav = GlobalKey<NavigatorState>();
  final _heroes = MaterialApp.createMaterialHeroController();
  @override
  void dispose() {
    _heroes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.store,
    builder: (context, _) {
      final store = widget.store;
      _night = store.dark;
      final tint = accent(store);
      final colors =
          ColorScheme.fromSeed(
            seedColor: tint,
            brightness: store.dark ? Brightness.dark : Brightness.light,
          ).copyWith(
            surface: mist,
            primary: tint,
            onPrimary: snow,
            onSurface: ink,
            onSurfaceVariant: muted,
            outlineVariant: line,
            surfaceTint: Colors.transparent,
            secondaryContainer: Color.lerp(mist, tint, .13),
          );
      return Localizations.override(
        context: context,
        locale: const Locale('tr', 'TR'),
        delegates: GlobalMaterialLocalizations.delegates,
        child: Theme(
          data: ThemeData(
            colorScheme: colors,
            fontFamily: 'Manrope',
            scaffoldBackgroundColor: mist,
            splashFactory: NoSplash.splashFactory,
            dividerColor: line,
            iconTheme: IconThemeData(color: ink),
            appBarTheme: AppBarTheme(
              backgroundColor: mist,
              foregroundColor: ink,
              centerTitle: true,
              elevation: 0,
              scrolledUnderElevation: 0,
              titleTextStyle: TextStyle(
                fontFamily: 'Manrope',
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: ink,
              ),
            ),
            snackBarTheme: SnackBarThemeData(
              backgroundColor: ink,
              contentTextStyle: TextStyle(color: snow, fontFamily: 'Manrope'),
              behavior: SnackBarBehavior.floating,
              shape: StadiumBorder(),
            ),
            inputDecorationTheme: InputDecorationTheme(
              filled: true,
              fillColor: snow,
              hintStyle: body(15, muted),
              border: OutlineInputBorder(
                borderRadius: rad(19),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: rad(19),
                borderSide: BorderSide(color: tint),
              ),
            ),
          ),
          child: AnnotatedRegion<SystemUiOverlayStyle>(
            value: store.dark
                ? SystemUiOverlayStyle.light
                : SystemUiOverlayStyle.dark,
            child: ScaffoldMessenger(
              child: Island(
                NavigatorPopHandler(
                  enabled: widget.active,
                  onPopWithResult: (_) => _nav.currentState?.maybePop(),
                  child: HeroControllerScope(
                    controller: _heroes,
                    child: Navigator(
                      key: _nav,
                      onGenerateRoute: (settings) => MaterialPageRoute<void>(
                        settings: settings,
                        builder: (_) => ListenableBuilder(
                          listenable: store,
                          builder: (_, _) => store.introduced
                              ? Home(b: widget.book, s: store)
                              : Welcome(widget.book, store),
                        ),
                      ),
                    ),
                  ),
                ),
                store.clocks,
                store: store,
              ),
            ),
          ),
        ),
      );
    },
  );
}
