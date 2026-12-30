import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'esya.dart';

/// Ejderhanın üstündekiler: alttan üste çizilecek katmanlar ve gövde rengi.
class PetLook {
  const PetLook([this.takilan = const []]);

  final List<Esya> takilan;

  Esya? _of(EsyaTuru t) => takilan.where((e) => e.tur == t).firstOrNull;

  /// Alttan üste: çizilecek resim ve renk süzgeci.
  List<(String, ColorFilter?)> get katmanlar => [for (final (ad, ton) in ham) (ad, _ton(ton))];

  /// Alttan üste: resmin adı ve ton kayması (derece).
  List<(String, double)> get ham {
    (String, double)? katman(EsyaTuru t) {
      final e = _of(t);
      return e?.gorsel == null ? null : (e!.gorsel!, e.ton);
    }

    return [
      ?katman(EsyaTuru.aura),
      ('ice_base', _of(EsyaTuru.renk)?.ton ?? 0),
      ?katman(EsyaTuru.zirh),
      ?katman(EsyaTuru.boyun),
      ?katman(EsyaTuru.gozluk),
      ?katman(EsyaTuru.migfer),
      ?katman(EsyaTuru.el),
    ];
  }
}

ColorFilter? _ton(double derece) => derece == 0 ? null : _tonKaydir(derece);

/// Renk tonunu parlaklığı koruyarak kaydırır (SVG hue-rotate matrisi).
ColorFilter _tonKaydir(double derece) {
  final a = derece * math.pi / 180, c = math.cos(a), s = math.sin(a);
  return ColorFilter.matrix([
    .213 + c * .787 - s * .213, .715 - c * .715 - s * .715, .072 - c * .072 + s * .928, 0, 0, //
    .213 - c * .213 + s * .143, .715 + c * .285 + s * .140, .072 - c * .072 - s * .283, 0, 0,
    .213 - c * .213 - s * .787, .715 - c * .715 + s * .715, .072 + c * .928 + s * .072, 0, 0,
    0, 0, 0, 1, 0,
  ]);
}

class PetView extends StatelessWidget {
  const PetView({super.key, required this.look, this.boy = 1});

  final PetLook look;
  final double boy;

  @override
  Widget build(BuildContext context) {
    return AnimatedScale(
      scale: boy,
      alignment: const Alignment(0, 0.85),
      duration: const Duration(milliseconds: 600),
      child: Stack(
        fit: StackFit.expand,
        children: [
          for (final (ad, suzgec) in look.katmanlar)
            if (suzgec != null)
              ColorFiltered(colorFilter: suzgec, child: Image.asset('assets/oyun/$ad.png'))
            else
              Image.asset('assets/oyun/$ad.png'),
        ],
      ),
    );
  }
}
