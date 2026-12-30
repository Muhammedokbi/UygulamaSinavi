import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../data/store.dart';
import '../kopru/mutfak.dart';
import '../tarif_kutusu/models.dart' show Recipe;
import '../tarif_kutusu/tarif_kutusu.dart' show acilacakTarif;
import '../theme.dart';
import 'barkod_ekrani.dart';
import 'dolap_ekrani.dart';
import 'fis.dart';
import 'fis_ekrani.dart';
import 'parcalar.dart';
import 'tabak_ekrani.dart';
import 'tanima.dart';

/// Kamera sekmesi: tabak, buzdolabı, barkod ve fiş okuma.
class KameraTab extends StatefulWidget {
  final bool active;
  const KameraTab({super.key, required this.active});
  @override
  State<KameraTab> createState() => _KameraTabState();
}

class _KameraTabState extends State<KameraTab> {
  int _dolap = 0;
  List<(Recipe, List<String>)> _tarifler = const [];

  @override
  void didUpdateWidget(KameraTab old) {
    super.didUpdateWidget(old);
    if (widget.active && !old.active) _yenile();
  }

  Future<void> _yenile() async {
    final m = await Mutfak.ac(StoreScope.of(context));
    final d = await m.dolap();
    final t = await m.tarifler(enCok: 5);
    if (mounted) {
      setState(() {
        _dolap = d.length;
        _tarifler = t;
      });
    }
  }

  Future<void> _ac(Widget ekran) async {
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ekran));
    if (mounted) await _yenile();
  }

  Future<void> _tabak() async {
    final yol = (await taramaFotosu(context)).firstOrNull;
    if (yol != null && mounted) await _ac(TabakEkrani(yol));
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final yenen = store.todayMeals.reversed.take(4).toList();
    return ListView(
      padding: EdgeInsets.fromLTRB(16, MediaQuery.paddingOf(context).top + 18, 16, 28),
      children: [
        Text('Kamera', style: MFText.title),
        const SizedBox(height: 14),
        _TabakKapagi(onTap: _tabak),
        if (store.targets case final h?) ...[
          const SizedBox(height: 12),
          _GunOzeti(
              kcal: store.kcalToday,
              hedefKcal: h.calories,
              protein: store.proteinToday,
              hedefProtein: h.proteinGrams),
        ],
        const SizedBox(height: 12),
        FotoKapak(
            foto: 'assets/kamera/raf.webp',
            ad: 'Buzdolabı',
            alt: _dolap == 0 ? 'Rafları çek, tarif çıksın' : 'Dolabında $_dolap malzeme var',
            onTap: () => _ac(const DolapEkrani())),
        const SizedBox(height: 12),
        IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 12, children: [
            Expanded(
              child: _CizimKarti(
                  cizim: const _BarkodCizimi(),
                  ad: 'Barkod ve QR',
                  alt: 'Paketli ürünün değerleri',
                  onTap: () => _ac(const BarkodEkrani())),
            ),
            Expanded(
              child: _CizimKarti(
                  cizim: const _FisCizimi(),
                  ad: 'Market fişi',
                  alt: store.buAyMarket == 0
                      ? 'Aldıkların dolabına girsin'
                      : 'Bu ay ${tl(store.buAyMarket)}',
                  onTap: () => _ac(const FislerEkrani())),
            ),
          ]),
        ),
        if (_tarifler.isNotEmpty) ...[
          const SizedBox(height: 26),
          Text('Dolabındakilerle', style: MFText.heading),
          const SizedBox(height: 12),
          SizedBox(
            height: 190,
            child: ListView(
              scrollDirection: Axis.horizontal,
              clipBehavior: Clip.none,
              children: [
                for (final (r, eksik) in _tarifler)
                  Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: SizedBox(
                      width: 230,
                      child: FotoKapak(
                          foto: 'assets/tarif_kutusu/images/food_${r.id}.webp',
                          boy: 190,
                          ad: r.name,
                          adBoyu: 18,
                          alt: eksik.isEmpty
                              ? '${r.minutes} dk, hepsi dolabında'
                              : '${r.minutes} dk, ${eksik.length} eksik',
                          onTap: () => acilacakTarif.value = r.id),
                    ),
                  ),
              ],
            ),
          ),
        ],
        if (yenen.isNotEmpty) ...[
          const SizedBox(height: 26),
          Text('Bugün yediklerin', style: MFText.heading),
          const SizedBox(height: 4),
          for (final m in yenen)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(m.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                    Text('${m.protein} g protein', style: MFText.muted),
                  ]),
                ),
                const SizedBox(width: 12),
                Text('${m.kcal} kcal',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
              ]),
            ),
        ],
        const SizedBox(height: 22),
        _ModelSatiri(active: widget.active),
        const SizedBox(height: 14),
        Text(
            'Fotoğrafların telefonda işlenir, hiçbir yere gönderilmez. Barkod aranırken yalnızca '
            'barkodun sayısı gönderilir.',
            style: MFText.muted),
      ],
    );
  }
}

/// Örnek bir tabağın taranmış hali ve tarama düğmesi.
class _TabakKapagi extends StatelessWidget {
  final VoidCallback onTap;
  const _TabakKapagi({required this.onTap});

  /// Tabak modelinin bu fotoğrafta bulduklarından birkaçı ve fotoğraftaki yerleri.
  static const _bulunan = [
    ('Yumurta', .30, .25),
    ('Mısır', .74, .40),
    ('Domates', .24, .56),
    ('Salatalık', .70, .70),
  ];

  @override
  Widget build(BuildContext context) => Material(
        color: MFDark.surface,
        borderRadius: BorderRadius.circular(28),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            ExcludeSemantics(
              child: AspectRatio(
                aspectRatio: 1.25,
                child: Stack(fit: StackFit.expand, children: [
                  Image.asset('assets/kamera/tabak.webp', fit: BoxFit.cover),
                  const Padding(
                      padding: EdgeInsets.all(18), child: CustomPaint(painter: _Koseler())),
                  for (final (ad, x, y) in _bulunan)
                    Align(
                      alignment: Alignment(x * 2 - 1, (y - .1) / .8 * 2 - 1),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                            color: MFDark.bg.withValues(alpha: .82),
                            borderRadius: BorderRadius.circular(14)),
                        child: Text(ad,
                            textScaler: TextScaler.noScaling,
                            style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: MFDark.text)),
                      ),
                    ),
                ]),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 16, 20),
              child: Row(children: [
                const Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Tabağını tara',
                        style: TextStyle(
                            fontSize: 26,
                            height: 1.1,
                            letterSpacing: -.7,
                            fontWeight: FontWeight.w900,
                            color: MFDark.text)),
                    SizedBox(height: 6),
                    Text('Yemekleri tek tek bulur, kalorisini ve proteinini hesaplar.',
                        style: TextStyle(fontSize: 14, height: 1.4, color: MFDark.textSoft)),
                  ]),
                ),
                const SizedBox(width: 14),
                Container(
                  width: 64,
                  height: 64,
                  decoration:
                      const BoxDecoration(color: MFColors.accent, shape: BoxShape.circle),
                  child: const Icon(Icons.photo_camera_rounded,
                      size: 30, color: MFColors.onAccent),
                ),
              ]),
            ),
          ]),
        ),
      );
}

/// Tarama çerçevesinin köşeleri.
class _Koseler extends CustomPainter {
  const _Koseler();
  @override
  void paint(Canvas canvas, Size s) {
    final p = Paint()
      ..color = MFColors.accent
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    const u = 26.0, r = Radius.circular(14);
    void kose(double x, double y, double dx, double dy) => canvas.drawPath(
        Path()
          ..moveTo(x, y + dy * u)
          ..lineTo(x, y + dy * 14)
          ..arcToPoint(Offset(x + dx * 14, y), radius: r, clockwise: dx * dy > 0)
          ..lineTo(x + dx * u, y),
        p);
    kose(0, 0, 1, 1);
    kose(s.width, 0, -1, 1);
    kose(0, s.height, 1, -1);
    kose(s.width, s.height, -1, -1);
  }

  @override
  bool shouldRepaint(_Koseler old) => false;
}

/// Bugünün kalorisi halkada, proteini çubukta.
class _GunOzeti extends StatelessWidget {
  final int kcal, hedefKcal, protein, hedefProtein;
  const _GunOzeti(
      {required this.kcal,
      required this.hedefKcal,
      required this.protein,
      required this.hedefProtein});

  @override
  Widget build(BuildContext context) {
    final kalan = hedefKcal - kcal;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration:
          BoxDecoration(color: MFColors.surface, borderRadius: BorderRadius.circular(24)),
      child: Row(children: [
        SizedBox.square(
          dimension: 84,
          child: Stack(fit: StackFit.expand, children: [
            CircularProgressIndicator(
                value: (kcal / hedefKcal).clamp(0, 1).toDouble(),
                strokeWidth: 9,
                strokeCap: StrokeCap.round,
                color: MFColors.bright,
                backgroundColor: MFColors.tile),
            Center(
              child: Text('%${(kcal * 100 / hedefKcal).round()}',
                  textScaler: TextScaler.noScaling,
                  style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900)),
            ),
          ]),
        ),
        const SizedBox(width: 18),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(kalan >= 0 ? '$kalan kcal kaldı' : '${-kalan} kcal fazla',
                style: MFText.heading.copyWith(fontSize: 20)),
            Text('Bugün $kcal / $hedefKcal', style: MFText.muted),
            const SizedBox(height: 10),
            Text('Protein $protein / $hedefProtein g',
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            LinearProgressIndicator(
                value: (protein / hedefProtein).clamp(0, 1).toDouble(),
                minHeight: 7,
                borderRadius: BorderRadius.circular(4),
                color: MFColors.bright,
                backgroundColor: MFColors.tile),
          ]),
        ),
      ]),
    );
  }
}

/// Üstünde çizim, altında adı olan kart.
class _CizimKarti extends StatelessWidget {
  final CustomPainter cizim;
  final String ad;
  final String alt;
  final VoidCallback onTap;
  const _CizimKarti(
      {required this.cizim, required this.ad, required this.alt, required this.onTap});
  @override
  Widget build(BuildContext context) => Material(
        color: MFColors.surface,
        borderRadius: BorderRadius.circular(24),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Ink(
                height: 116,
                color: MFColors.dark ? MFDark.tile : MFDark.surface,
                child: CustomPaint(painter: cizim)),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 12, 16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(ad, style: MFText.heading.copyWith(fontSize: 17)),
                const SizedBox(height: 2),
                Text(alt, style: MFText.muted),
              ]),
            ),
          ]),
        ),
      );
}

class _BarkodCizimi extends CustomPainter {
  const _BarkodCizimi();
  static const _en = [2, 1, 3, 1, 1, 2, 1, 3, 2, 1, 1, 3, 1, 2, 2, 1, 3, 1, 1, 2, 3, 1, 2];
  @override
  void paint(Canvas canvas, Size s) {
    final toplam = _en.fold(0, (a, b) => a + b);
    final gen = s.width * .66, u = gen / toplam;
    final ust = s.height * .22, alt = s.height * .78;
    var x = (s.width - gen) / 2;
    final p = Paint()..color = MFDark.text;
    for (final (i, e) in _en.indexed) {
      if (i.isEven) canvas.drawRect(Rect.fromLTRB(x, ust, x + e * u, alt), p);
      x += e * u;
    }
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromCenter(
                center: Offset(s.width / 2, s.height / 2), width: s.width * .8, height: 4),
            const Radius.circular(2)),
        Paint()..color = MFColors.accent);
  }

  @override
  bool shouldRepaint(_BarkodCizimi old) => false;
}

class _FisCizimi extends CustomPainter {
  const _FisCizimi();
  @override
  void paint(Canvas canvas, Size s) {
    const gen = 78.0, ust = 16.0;
    final x = (s.width - gen) / 2;
    // Alttan kesik uzun kağıt, üstü tırtıklı.
    final kagit = Path()..moveTo(x, s.height);
    kagit.lineTo(x, ust + 6);
    for (var i = 0; i < 6; i++) {
      kagit
        ..lineTo(x + gen / 12 * (2 * i + 1), ust)
        ..lineTo(x + gen / 12 * (2 * i + 2), ust + 6);
    }
    kagit
      ..lineTo(x + gen, s.height)
      ..close();
    canvas.drawPath(kagit, Paint()..color = const Color(0xFFFFF8E9));
    void cizgi(double y, double sol, double sag, Color c, double k) => canvas.drawLine(
        Offset(x + sol, y),
        Offset(x + sag, y),
        Paint()
          ..color = c
          ..strokeWidth = k
          ..strokeCap = StrokeCap.round);
    cizgi(ust + 18, 24, gen - 24, MFDark.bg, 4);
    for (final (i, w) in const [26.0, 34.0, 22.0].indexed) {
      final y = ust + 34 + i * 13;
      cizgi(y, 11, 11 + w, const Color(0xFF8A8172), 3);
      cizgi(y, gen - 24, gen - 11, const Color(0xFF8A8172), 3);
    }
    cizgi(ust + 78, 11, 32, MFDark.bg, 4.5);
    cizgi(ust + 78, gen - 32, gen - 11, MFColors.accent, 4.5);
  }

  @override
  bool shouldRepaint(_FisCizimi old) => false;
}

/// Türk yemekleri modelini indirme satırı; model inince kaybolur.
class _ModelSatiri extends StatefulWidget {
  final bool active;
  const _ModelSatiri({required this.active});
  @override
  State<_ModelSatiri> createState() => _ModelSatiriState();
}

class _ModelSatiriState extends State<_ModelSatiri> {
  ({bool hazir, bool iniyor, double oran, String? hata})? _d;
  Timer? _t;

  @override
  void initState() {
    super.initState();
    _bak();
  }

  @override
  void didUpdateWidget(_ModelSatiri old) {
    super.didUpdateWidget(old);
    if (widget.active && !old.active) _bak();
  }

  Future<void> _bak() async {
    final d = await Tanima.modelDurumu();
    if (!mounted) return;
    setState(() => _d = d);
    _t?.cancel();
    if (d.iniyor && widget.active) _t = Timer(const Duration(milliseconds: 700), _bak);
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final d = _d;
    if (d == null || d.hazir) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 14, 14, 14),
      decoration: BoxDecoration(
          border: Border.all(color: MFColors.line), borderRadius: BorderRadius.circular(22)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Türk yemeklerini de tanı',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
              Text(
                  d.hata ??
                      'Mantı, lahmacun, menemen gibi 25 yemek. Bir kez 62 MB iner, sonra '
                          'internet gerekmez.',
                  style: MFText.muted),
            ]),
          ),
          const SizedBox(width: 10),
          if (!d.iniyor)
            FilledButton(
                style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 44),
                    padding: const EdgeInsets.symmetric(horizontal: 18)),
                onPressed: () async {
                  await Tanima.modelIndir();
                  await _bak();
                },
                child: Text(d.hata == null ? 'İndir' : 'Yeniden dene')),
        ]),
        if (d.iniyor) ...[
          const SizedBox(height: 10),
          LinearProgressIndicator(
              value: d.oran.clamp(0, 1),
              color: MFColors.accent,
              backgroundColor: MFColors.tile,
              semanticsLabel: 'Model iniyor'),
        ],
      ]),
    );
  }
}
